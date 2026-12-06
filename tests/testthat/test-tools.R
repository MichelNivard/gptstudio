test_that("build_capability_tools() enforces allow_tools = FALSE hard gate", {
  btw_called <- FALSE
  mcp_called <- FALSE
  http_mcp_called <- FALSE

  local_mocked_bindings(
    fetch_btw_tools = function(groups) {
      btw_called <<- TRUE
      list("fake_btw_tool")
    },
    fetch_mcp_tools = function(config = NULL) {
      mcp_called <<- TRUE
      list("fake_mcp_tool")
    },
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) {
      http_mcp_called <<- TRUE
      list("fake_http_mcp_tool")
    }
  )

  res <- build_capability_tools(
    enable_docs = TRUE,
    enable_files = TRUE,
    enable_files_write = TRUE,
    enable_run_r = TRUE,
    enable_live_session = TRUE,
    enable_positron_mcp = TRUE,
    positron_mcp_input = "http://127.0.0.1:4321/mcp",
    enable_mcp = TRUE,
    allow_tools = FALSE
  )

  expect_equal(res, list())
  expect_false(btw_called)
  expect_false(mcp_called)
  expect_false(http_mcp_called)
})

test_that("build_capability_tools() separates read-only files from edit/write and run_r", {
  captured_groups <- NULL
  captured_mcp_cfg <- NULL

  local_mocked_bindings(
    fetch_btw_tools = function(groups) {
      captured_groups <<- groups
      as.list(paste0("btw_", groups))
    },
    fetch_mcp_tools = function(config = NULL) {
      captured_mcp_cfg <<- config
      list(mcp_tool = "t2")
    }
  )

  # Privacy default: all OFF -> empty
  expect_equal(build_capability_tools(), list())

  # Read-only files only requests list + read (never write/edit)
  build_capability_tools(enable_files = TRUE, allow_tools = TRUE)
  expect_equal(captured_groups, c("files_list", "files_read"))

  # Write/edit files + Run R Code explicitly enabled
  build_capability_tools(
    enable_files_write = TRUE,
    enable_run_r = TRUE,
    allow_tools = TRUE
  )
  expect_equal(
    captured_groups,
    c("files_edit", "files_replace", "files_patch", "files_write", "run")
  )

  # Enable docs + sessioninfo + external mcp with custom config path
  tools <- build_capability_tools(
    enable_docs = TRUE,
    enable_files = FALSE,
    enable_sessioninfo = TRUE,
    enable_mcp = TRUE,
    mcp_config = "/tmp/mcp.json",
    allow_tools = TRUE
  )

  expect_equal(captured_groups, c("docs", "sessioninfo"))
  expect_equal(captured_mcp_cfg, "/tmp/mcp.json")
  expect_length(tools, 3L)
})

test_that("real btw read-only files selection excludes write tools when btw is installed", {
  skip_if_not_installed("btw")

  read_tools <- build_capability_tools(enable_files = TRUE, allow_tools = TRUE)
  read_names <- vapply(read_tools, function(t) t@name, character(1))
  expect_true(all(c("btw_tool_files_list", "btw_tool_files_read") %in% read_names))
  expect_false(any(c(
    "btw_tool_files_edit",
    "btw_tool_files_write",
    "btw_tool_files_patch",
    "btw_tool_files_replace"
  ) %in% read_names))

  write_tools <- build_capability_tools(enable_files_write = TRUE, allow_tools = TRUE)
  write_names <- vapply(write_tools, function(t) t@name, character(1))
  expect_true("btw_tool_files_edit" %in% write_names)
  expect_true("btw_tool_files_write" %in% write_names)

  run_tools <- build_capability_tools(enable_run_r = TRUE, allow_tools = TRUE)
  run_names <- unname(vapply(run_tools, function(t) t@name, character(1)))
  expect_equal(run_names, "btw_tool_run_r")
})

test_that("parse_positron_mcp_config() handles URL, Bearer token, and JSON formats", {
  # Plain URL without token
  cfg1 <- parse_positron_mcp_config("http://127.0.0.1:41234/mcp")
  expect_equal(cfg1$mcpServers$positron$url, "http://127.0.0.1:41234/mcp")
  expect_null(cfg1$mcpServers$positron$headers)

  # Plain URL with token (auto-prefixes Bearer)
  cfg2 <- parse_positron_mcp_config("http://127.0.0.1:41234/mcp", token = "secret123")
  expect_equal(cfg2$mcpServers$positron$headers$Authorization, "Bearer secret123")

  # Preserves existing Bearer prefix
  cfg3 <- parse_positron_mcp_config("http://127.0.0.1:41234/mcp", token = "Bearer already")
  expect_equal(cfg3$mcpServers$positron$headers$Authorization, "Bearer already")

  # Single server JSON object
  cfg4 <- parse_positron_mcp_config(
    '{"url": "http://127.0.0.1:5000/mcp", "headers": {"Authorization": "Bearer abc"}}'
  )
  expect_equal(cfg4$mcpServers$positron$url, "http://127.0.0.1:5000/mcp")
  expect_equal(cfg4$mcpServers$positron$headers$Authorization, "Bearer abc")

  # Full mcpServers JSON object
  cfg5 <- parse_positron_mcp_config(
    '{"mcpServers": {"pos": {"url": "http://127.0.0.1:5000/mcp"}}}'
  )
  expect_equal(cfg5$mcpServers$pos$url, "http://127.0.0.1:5000/mcp")

  # Invalid inputs error cleanly
  expect_error(parse_positron_mcp_config(""), "Positron MCP URL")
  expect_error(parse_positron_mcp_config("not-a-url"), "http\\(s\\)://")
  expect_error(parse_positron_mcp_config("{bad json"), "invalid")
  expect_error(parse_positron_mcp_config('{"foo": 1}'), "mcpServers")
})

test_that("parse_positron_mcp_config() handles env export, PowerShell, CMD, and Fish snippets", {
  # Exact Positron Copy Connection Details snippet
  snippet <- paste(
    "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs",
    "export POSITRON_MCP_TOKEN=abc+def/123==",
    sep = "\n"
  )
  cfg <- parse_positron_mcp_config(snippet)
  expect_equal(
    cfg$mcpServers$positron$url,
    "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs"
  )
  expect_equal(cfg$mcpServers$positron$headers$Authorization, "Bearer abc+def/123==")

  # Quoted values, CRLF line endings, comments, and single-line semicolon-separated
  cfg_q <- parse_positron_mcp_config(
    paste(
      "# Positron MCP",
      "export POSITRON_MCP_URL=\"http://127.0.0.1:5000/mcp/w/abc\"",
      "export POSITRON_MCP_TOKEN='tok with spaces'",
      sep = "\r\n"
    )
  )
  expect_equal(cfg_q$mcpServers$positron$url, "http://127.0.0.1:5000/mcp/w/abc")
  expect_equal(cfg_q$mcpServers$positron$headers$Authorization, "Bearer tok with spaces")

  cfg_semi <- parse_positron_mcp_config(
    "export POSITRON_MCP_URL=http://127.0.0.1:5000/mcp; export POSITRON_MCP_TOKEN=tok1"
  )
  expect_equal(cfg_semi$mcpServers$positron$url, "http://127.0.0.1:5000/mcp")
  expect_equal(cfg_semi$mcpServers$positron$headers$Authorization, "Bearer tok1")

  # PowerShell, CMD, Fish, and bare KEY=VALUE
  cfg_ps <- parse_positron_mcp_config(paste(
    "$env:POSITRON_MCP_URL=\"http://127.0.0.1:5001/mcp\"",
    "$env:POSITRON_MCP_TOKEN=\"pstok\"",
    sep = "\n"
  ))
  expect_equal(cfg_ps$mcpServers$positron$url, "http://127.0.0.1:5001/mcp")
  expect_equal(cfg_ps$mcpServers$positron$headers$Authorization, "Bearer pstok")

  cfg_cmd <- parse_positron_mcp_config(paste(
    "set POSITRON_MCP_URL=http://127.0.0.1:5002/mcp",
    "set POSITRON_MCP_TOKEN=cmdtok",
    sep = "\n"
  ))
  expect_equal(cfg_cmd$mcpServers$positron$url, "http://127.0.0.1:5002/mcp")
  expect_equal(cfg_cmd$mcpServers$positron$headers$Authorization, "Bearer cmdtok")

  cfg_fish <- parse_positron_mcp_config(paste(
    "set -gx POSITRON_MCP_URL http://127.0.0.1:5003/mcp",
    "set -gx POSITRON_MCP_TOKEN fishtok",
    sep = "\n"
  ))
  expect_equal(cfg_fish$mcpServers$positron$url, "http://127.0.0.1:5003/mcp")
  expect_equal(cfg_fish$mcpServers$positron$headers$Authorization, "Bearer fishtok")

  cfg_bare <- parse_positron_mcp_config(paste(
    "POSITRON_MCP_URL=http://127.0.0.1:5004/mcp",
    "POSITRON_MCP_TOKEN=baretok",
    sep = "\n"
  ))
  expect_equal(cfg_bare$mcpServers$positron$url, "http://127.0.0.1:5004/mcp")
  expect_equal(cfg_bare$mcpServers$positron$headers$Authorization, "Bearer baretok")

  # Empty token assignment must not capture across newline
  cfg_empty_tok <- parse_positron_mcp_config(paste(
    "export POSITRON_MCP_TOKEN=",
    "export POSITRON_MCP_URL=http://127.0.0.1:5005/mcp",
    sep = "\n"
  ))
  expect_equal(cfg_empty_tok$mcpServers$positron$url, "http://127.0.0.1:5005/mcp")
  expect_null(cfg_empty_tok$mcpServers$positron$headers)

  # URL-only export with separate token argument, and explicit token override
  cfg_url_only <- parse_positron_mcp_config(
    "export POSITRON_MCP_URL=http://127.0.0.1:5006/mcp",
    token = "sep-tok"
  )
  expect_equal(cfg_url_only$mcpServers$positron$headers$Authorization, "Bearer sep-tok")

  cfg_override <- parse_positron_mcp_config(snippet, token = "override-tok")
  expect_equal(cfg_override$mcpServers$positron$headers$Authorization, "Bearer override-tok")

  # Existing Bearer prefix inside POSITRON_MCP_TOKEN is not doubled
  cfg_bearer <- parse_positron_mcp_config(paste(
    "export POSITRON_MCP_URL=http://127.0.0.1:5007/mcp",
    "export POSITRON_MCP_TOKEN=\"Bearer already-prefixed\"",
    sep = "\n"
  ))
  expect_equal(cfg_bearer$mcpServers$positron$headers$Authorization, "Bearer already-prefixed")

  # Errors cleanly when URL is missing or non-http(s)
  expect_error(
    parse_positron_mcp_config("export POSITRON_MCP_TOKEN=only"),
    "POSITRON_MCP_URL"
  )
  expect_error(
    parse_positron_mcp_config("export POSITRON_MCP_URL=ftp://bad"),
    "http\\(s\\)://"
  )
})

test_that("is_complete_positron_mcp_paste() distinguishes complete pastes from partials", {
  expect_false(is_complete_positron_mcp_paste(""))
  expect_false(is_complete_positron_mcp_paste("http://127.0.0.1:65055/mcp"))
  expect_false(is_complete_positron_mcp_paste("export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp"))
  expect_false(is_complete_positron_mcp_paste("export POSITRON_MCP_TOKEN=tok"))
  expect_false(is_complete_positron_mcp_paste("{bad json}"))
  expect_false(is_complete_positron_mcp_paste('{"foo": 1}'))

  expect_true(is_complete_positron_mcp_paste(paste(
    "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs",
    "export POSITRON_MCP_TOKEN=tok123",
    sep = "\n"
  )))
  expect_true(is_complete_positron_mcp_paste('{"url": "http://127.0.0.1:5000/mcp"}'))
  expect_true(
    is_complete_positron_mcp_paste('{"mcpServers": {"pos": {"url": "http://127.0.0.1:5000/mcp"}}}')
  )
})

test_that("detect_positron_mcp_env() and load_positron_mcp_tools() pick up env vars", {
  withr::local_envvar(POSITRON_MCP_URL = "", POSITRON_MCP_TOKEN = "")
  expect_null(detect_positron_mcp_env())

  withr::local_envvar(
    POSITRON_MCP_URL = "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs",
    POSITRON_MCP_TOKEN = "env-tok"
  )
  env_cfg <- detect_positron_mcp_env()
  expect_equal(env_cfg$url, "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs")
  expect_equal(env_cfg$token, "env-tok")

  seen_url <- NULL
  seen_headers <- NULL
  local_mocked_bindings(
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) {
      seen_url <<- url
      seen_headers <<- headers
      list("env_mcp_tool")
    }
  )

  tools <- load_positron_mcp_tools()
  expect_equal(tools, list("env_mcp_tool"))
  expect_equal(seen_url, "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs")
  expect_equal(seen_headers$Authorization, "Bearer env-tok")
})

test_that("load_positron_mcp_tools() routes HTTP directly and cleans stdio temp files", {
  seen_http <- NULL
  seen_paths <- character()
  seen_parsed <- list()

  local_mocked_bindings(
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) {
      seen_http <<- list(url = url, headers = headers)
      list("mock_http_tool")
    },
    fetch_mcp_tools = function(config = NULL) {
      seen_paths <<- c(seen_paths, config)
      seen_parsed[[length(seen_parsed) + 1L]] <<- jsonlite::fromJSON(
        config,
        simplifyVector = FALSE
      )
      list("mock_tool")
    }
  )

  pos_tools <- load_positron_mcp_tools(
    connection_input = "http://127.0.0.1:41234/mcp",
    token = "tok123"
  )
  expect_equal(pos_tools, list("mock_http_tool"))
  expect_equal(seen_http$url, "http://127.0.0.1:41234/mcp")
  expect_equal(seen_http$headers$Authorization, "Bearer tok123")
  expect_length(seen_paths, 0L)

  skip_if_not_installed("mcptools")

  stdio_tools <- load_positron_mcp_tools(connection_input = '{"command": "echo"}')
  expect_equal(stdio_tools, list("mock_tool"))
  expect_equal(seen_parsed[[1L]]$mcpServers$positron$command, "echo")
  expect_false(file.exists(seen_paths[[1L]]))

  live_tools <- load_live_session_mcp_tools()
  expect_equal(live_tools, list("mock_tool"))
  expect_true("live_r_session" %in% names(seen_parsed[[2L]]$mcpServers))
  expect_false(file.exists(seen_paths[[2L]]))
})

test_that("build_live_session_mcp_config() targets mcptools::mcp_server()", {
  cfg_btw <- build_live_session_mcp_config(has_btw = TRUE)
  expect_true(grepl("btw_tools", cfg_btw$mcpServers$live_r_session$args[[2L]]))

  cfg_plain <- build_live_session_mcp_config(has_btw = FALSE)
  expect_equal(cfg_plain$mcpServers$live_r_session$args[[2L]], "mcptools::mcp_server()")
})

test_that("active_capability_labels() reflects all enabled capabilities cleanly", {
  expect_equal(active_capability_labels(), character())
  expect_equal(
    active_capability_labels(
      enable_docs = TRUE,
      enable_files = TRUE,
      enable_files_write = TRUE,
      enable_run_r = TRUE,
      enable_live_session = TRUE,
      enable_positron_mcp = TRUE,
      enable_mcp = TRUE,
      allow_tools = TRUE
    ),
    c("R Docs", "Read Files", "Edit Files", "Run R", "Live R", "Positron MCP", "MCP")
  )
  expect_equal(
    active_capability_labels(
      enable_docs = TRUE,
      enable_files_write = TRUE,
      enable_run_r = TRUE,
      enable_positron_mcp = TRUE,
      allow_tools = FALSE
    ),
    character()
  )
})

test_that("mod_capabilities_server() starts privacy-off and toggles tools reactively", {
  withr::local_envvar(POSITRON_MCP_URL = "", POSITRON_MCP_TOKEN = "")
  withr::local_options(gptstudio.config_dir = withr::local_tempdir())

  local_mocked_bindings(
    fetch_btw_tools = function(groups) as.list(paste0("btw_", groups)),
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) list("mcp_positron"),
    fetch_mcp_tools = function(config = NULL) list("mcp_other")
  )

  shiny::testServer(
    mod_capabilities_server,
    args = list(allow_tools = TRUE),
    {
      expect_equal(session$returned$tools, list())
      expect_equal(session$returned$active_labels, character())

      # Initialize inputs (ignoreInit = TRUE skips first flush)
      session$setInputs(
        enable_docs = FALSE,
        enable_files = FALSE,
        enable_files_write = FALSE,
        enable_run_r = FALSE,
        enable_sessioninfo = FALSE,
        enable_live_session = FALSE,
        enable_positron_mcp = FALSE,
        positron_mcp_input = "",
        positron_mcp_token = "",
        enable_mcp = FALSE,
        mcp_config = ""
      )

      session$setInputs(enable_docs = TRUE, enable_run_r = TRUE)
      expect_equal(session$returned$active_labels, c("R Docs", "Run R"))
      expect_length(session$returned$tools, 2L)

      # Connect Positron MCP via explicit connect button
      session$setInputs(
        enable_positron_mcp = TRUE,
        positron_mcp_input = "http://127.0.0.1:41234/mcp",
        positron_mcp_token = "tok",
        connect_positron_mcp = 1L
      )
      expect_equal(session$returned$active_labels, c("R Docs", "Run R", "Positron MCP"))
      expect_length(session$returned$tools, 3L)
    }
  )
})

test_that("mod_capabilities_server() auto-connects on pasted export snippet and env vars", {
  seen_http <- list()

  local_mocked_bindings(
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) {
      seen_http[[length(seen_http) + 1L]] <<- list(url = url, headers = headers)
      list("mcp_positron")
    }
  )

  # 1. Pasting export POSITRON_MCP_URL / POSITRON_MCP_TOKEN auto-connects without button click
  withr::with_options(
    list(gptstudio.config_dir = withr::local_tempdir()),
    withr::with_envvar(
      c(POSITRON_MCP_URL = "", POSITRON_MCP_TOKEN = ""),
      shiny::testServer(
        mod_capabilities_server,
        args = list(allow_tools = TRUE, translator = create_translator("en")),
        {
          session$setInputs(
            enable_docs = FALSE,
            enable_files = FALSE,
            enable_files_write = FALSE,
            enable_run_r = FALSE,
            enable_sessioninfo = FALSE,
            enable_live_session = FALSE,
            enable_positron_mcp = FALSE,
            positron_mcp_input = "",
            positron_mcp_token = "",
            enable_mcp = FALSE,
            mcp_config = ""
          )

          session$setInputs(enable_positron_mcp = TRUE)
          expect_equal(session$returned$active_labels, character())

          session$setInputs(
            positron_mcp_input = paste(
              "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs",
              "export POSITRON_MCP_TOKEN=pasted-secret",
              sep = "\n"
            )
          )
          expect_equal(session$returned$active_labels, "Positron MCP")
          expect_equal(session$returned$tools, list("mcp_positron"))
          expect_equal(
            session$returned$positron_connected_url,
            "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs"
          )
          status_html <- as.character(output$positron_mcp_status$html)
          expect_true(grepl("Connected to Positron MCP", status_html, fixed = TRUE))
          expect_true(grepl(
            "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs",
            status_html,
            fixed = TRUE
          ))
        }
      )
    )
  )

  expect_equal(seen_http[[1L]]$url, "http://127.0.0.1:65055/mcp/w/gptstudio-u2e2rs")
  expect_equal(seen_http[[1L]]$headers$Authorization, "Bearer pasted-secret")

  # 2. Env vars start off by default, then connect immediately when toggled ON
  withr::with_options(
    list(gptstudio.config_dir = withr::local_tempdir()),
    withr::with_envvar(
      c(
        POSITRON_MCP_URL = "http://127.0.0.1:65055/mcp/w/env-ws",
        POSITRON_MCP_TOKEN = "env-secret"
      ),
      shiny::testServer(
        mod_capabilities_server,
        args = list(allow_tools = TRUE, translator = create_translator("en")),
        {
          expect_equal(session$returned$tools, list())
          expect_equal(session$returned$active_labels, character())

          session$setInputs(
            enable_docs = FALSE,
            enable_files = FALSE,
            enable_files_write = FALSE,
            enable_run_r = FALSE,
            enable_sessioninfo = FALSE,
            enable_live_session = FALSE,
            enable_positron_mcp = FALSE,
            positron_mcp_input = "",
            positron_mcp_token = "",
            enable_mcp = FALSE,
            mcp_config = ""
          )

          session$setInputs(enable_positron_mcp = TRUE)
          expect_equal(session$returned$active_labels, "Positron MCP")
          expect_equal(session$returned$tools, list("mcp_positron"))
          expect_true(session$returned$positron_using_env)
          expect_equal(
            session$returned$positron_connected_url,
            "http://127.0.0.1:65055/mcp/w/env-ws"
          )
          status_html <- as.character(output$positron_mcp_status$html)
          expect_true(grepl("Using POSITRON_MCP_URL from environment", status_html, fixed = TRUE))
          expect_true(grepl("http://127.0.0.1:65055/mcp/w/env-ws", status_html, fixed = TRUE))
        }
      )
    )
  )

  expect_equal(seen_http[[2L]]$url, "http://127.0.0.1:65055/mcp/w/env-ws")
  expect_equal(seen_http[[2L]]$headers$Authorization, "Bearer env-secret")
})

test_that("fetch_http_mcp_tools() handles JSON and SSE with null fields and auth errors", {
  start_mock_mcp_server <- function(mode = "json") {
    port <- httpuv::randomPort()
    srv <- callr::r_bg(
      function(port, mode) {
        app <- list(
          call = function(req) {
            auth <- req$HTTP_AUTHORIZATION %||% ""
            if (!identical(auth, "Bearer expected-tok")) {
              return(list(
                status = 401L,
                headers = list("Content-Type" = "text/plain"),
                body = "Unauthorized"
              ))
            }
            body <- paste(req$rook.input$read_lines(), collapse = "\n")
            msg <- jsonlite::fromJSON(body, simplifyVector = FALSE)
            reply <- function(payload, extra_headers = list()) {
              json_str <- as.character(
                jsonlite::toJSON(payload, auto_unbox = TRUE, null = "null")
              )
              if (identical(mode, "sse")) {
                return(list(
                  status = 200L,
                  headers = c(
                    list("Content-Type" = "text/event-stream"),
                    extra_headers
                  ),
                  body = paste0("event: message\ndata: ", json_str, "\n\n")
                ))
              }
              list(
                status = 200L,
                headers = c(
                  list("Content-Type" = "application/json"),
                  extra_headers
                ),
                body = json_str
              )
            }
            if (identical(msg$method, "initialize")) {
              return(reply(
                list(
                  jsonrpc = "2.0",
                  id = msg$id,
                  result = list(
                    protocolVersion = "2025-03-26",
                    capabilities = list(tools = stats::setNames(list(), character())),
                    serverInfo = list(name = "mock-positron", version = NULL)
                  )
                ),
                extra_headers = list("Mcp-Session-Id" = "sess-xyz")
              ))
            }
            if (identical(msg$method, "notifications/initialized")) {
              return(list(status = 202L, headers = list(), body = ""))
            }
            if (identical(msg$method, "tools/list")) {
              return(reply(list(
                jsonrpc = "2.0",
                id = msg$id,
                result = list(
                  nextCursor = NULL,
                  tools = list(
                    list(
                      name = "run_code",
                      title = NULL,
                      description = "Run code in Positron",
                      inputSchema = list(
                        type = "object",
                        properties = list(
                          code = list(type = "string", description = "Code", default = NULL),
                          opt = list(type = "string", description = "Optional")
                        ),
                        required = list("code")
                      )
                    ),
                    list(
                      name = "get_plot",
                      description = "Return plot image",
                      inputSchema = list(
                        type = "object",
                        properties = stats::setNames(list(), character())
                      )
                    )
                  )
                )
              )))
            }
            if (identical(msg$method, "tools/call")) {
              if (identical(msg$params$name, "run_code")) {
                has_opt <- "opt" %in% names(msg$params$arguments)
                txt <- paste0("ran:", msg$params$arguments$code, "|opt:", has_opt)
                return(reply(list(
                  jsonrpc = "2.0",
                  id = msg$id,
                  result = list(
                    content = list(list(type = "text", text = txt)),
                    isError = FALSE
                  )
                )))
              }
              if (identical(msg$params$name, "get_plot")) {
                return(reply(list(
                  jsonrpc = "2.0",
                  id = msg$id,
                  result = list(
                    content = list(
                      list(type = "image", mimeType = "image/png", data = "iVBORw0KGgo=")
                    )
                  )
                )))
              }
            }
            list(status = 404L, headers = list(), body = "")
          }
        )
        httpuv::runServer("127.0.0.1", port, app)
      },
      args = list(port = port, mode = mode),
      supervise = TRUE
    )
    url <- sprintf("http://127.0.0.1:%d/mcp/w/test", port)
    deadline <- Sys.time() + 5
    ready <- FALSE
    while (Sys.time() < deadline) {
      ok <- rlang::try_fetch(
        {
          httr2::request(url) |>
            httr2::req_error(is_error = function(resp) FALSE) |>
            httr2::req_timeout(1) |>
            httr2::req_perform()
          TRUE
        },
        error = function(cnd) FALSE
      )
      if (isTRUE(ok)) {
        ready <- TRUE
        break
      }
      Sys.sleep(0.1)
    }
    expect_true(ready)
    list(srv = srv, url = url)
  }

  # 1. JSON mode with null fields, optional arg omission, text + image tool calls, and 401
  json_srv <- start_mock_mcp_server("json")
  withr::defer(json_srv$srv$kill())

  snippet <- paste(
    paste0("export POSITRON_MCP_URL=", json_srv$url),
    "export POSITRON_MCP_TOKEN=expected-tok",
    sep = "\n"
  )
  tools <- load_positron_mcp_tools(connection_input = snippet)
  expect_length(tools, 2L)
  expect_equal(tools[[1L]]@name, "run_code")
  expect_equal(tools[[1L]](code = "1 + 1"), "ran:1 + 1|opt:FALSE")
  img <- tools[[2L]]()
  expect_true(inherits(img, "ellmer::ContentImageInline"))
  expect_equal(img@data, "iVBORw0KGgo=")

  bad_snippet <- paste(
    paste0("export POSITRON_MCP_URL=", json_srv$url),
    "export POSITRON_MCP_TOKEN=wrong-tok",
    sep = "\n"
  )
  expect_warning(
    bad_tools <- load_positron_mcp_tools(connection_input = bad_snippet),
    "Authorization failed \\(HTTP 401\\)"
  )
  expect_equal(bad_tools, list())

  # 2. SSE mode with null fields and Mcp-Session-Id
  sse_srv <- start_mock_mcp_server("sse")
  withr::defer(sse_srv$srv$kill())

  sse_snippet <- paste(
    paste0("export POSITRON_MCP_URL=", sse_srv$url),
    "export POSITRON_MCP_TOKEN=expected-tok",
    sep = "\n"
  )
  sse_tools <- load_positron_mcp_tools(connection_input = sse_snippet)
  expect_length(sse_tools, 2L)
  expect_equal(sse_tools[[1L]](code = "2 + 2", opt = "hi"), "ran:2 + 2|opt:TRUE")
})

test_that("mcp_tool_to_ellmer() unwraps nullable schemas into native ellmer types", {
  tool_def <- list(
    name = "evaluate_code",
    description = "Evaluate code in Positron",
    inputSchema = list(
      type = "object",
      properties = list(
        code = list(type = "string", description = "Code"),
        session_id = list(
          type = list("string", "null"),
          description = "Optional session ID"
        ),
        runtime = list(
          description = "Optional runtime",
          anyOf = list(
            list(type = "string"),
            list(type = "null")
          )
        ),
        lang = list(
          type = "string",
          enum = list("r", "python"),
          description = "Language"
        ),
        tags = list(
          type = "array",
          items = list(type = "string")
        ),
        opts = list(
          type = "object",
          properties = list(
            timeout = list(type = list("integer", "null"))
          )
        )
      ),
      required = list("code", "session_id", "runtime")
    )
  )

  tool <- mcp_tool_to_ellmer(tool_def, client = new.env(parent = emptyenv()))
  props <- tool@arguments@properties

  expect_s3_class(props$code, "ellmer::TypeBasic")
  expect_true(props$code@required)
  expect_equal(props$code@type, "string")

  expect_s3_class(props$session_id, "ellmer::TypeBasic")
  expect_false(props$session_id@required)
  expect_equal(props$session_id@type, "string")

  expect_s3_class(props$runtime, "ellmer::TypeBasic")
  expect_false(props$runtime@required)
  expect_equal(props$runtime@type, "string")
  expect_equal(props$runtime@description, "Optional runtime")

  expect_s3_class(props$lang, "ellmer::TypeEnum")
  expect_false(props$lang@required)
  expect_equal(props$lang@values, c("r", "python"))

  expect_s3_class(props$tags, "ellmer::TypeArray")
  expect_s3_class(props$opts, "ellmer::TypeObject")
  expect_s3_class(props$opts@properties$timeout, "ellmer::TypeBasic")
  expect_false(props$opts@properties$timeout@required)
  expect_equal(props$opts@properties$timeout@type, "integer")
})

test_that("mcp_tool_to_ellmer() avoids raw TypeJsonSchema on empty items and untyped props", {
  tool_def <- list(
    name = "run_positron_command",
    description = "Run a Positron command",
    inputSchema = list(
      type = "object",
      properties = list(
        command = list(type = "string"),
        args = list(type = "array", items = list()),
        blank = list(),
        any_val = list(description = "Any"),
        multi = list(anyOf = list(list(type = "string"), list(type = "number"))),
        empty_obj = list(type = "object", properties = list())
      ),
      required = list("command")
    )
  )

  tool <- mcp_tool_to_ellmer(tool_def, client = new.env(parent = emptyenv()))
  props <- tool@arguments@properties

  expect_s3_class(props$args, "ellmer::TypeArray")
  expect_s3_class(props$args@items, "ellmer::TypeBasic")
  expect_equal(props$args@items@type, "string")

  expect_s3_class(props$blank, "ellmer::TypeBasic")
  expect_equal(props$blank@type, "string")

  expect_s3_class(props$any_val, "ellmer::TypeBasic")
  expect_equal(props$any_val@type, "string")
  expect_equal(props$any_val@description, "Any")

  expect_s3_class(props$multi, "ellmer::TypeBasic")
  expect_equal(props$multi@type, "string")

  expect_s3_class(props$empty_obj, "ellmer::TypeObject")
})

test_that("mcp_result_to_ellmer() always returns string-safe outputs for providers", {
  # structuredContent without content blocks -> scalar JSON string
  res_struct_only <- mcp_result_to_ellmer(list(
    result = list(structuredContent = list(stdout = "hi", exit_code = 0L))
  ))
  expect_type(res_struct_only, "character")
  expect_length(res_struct_only, 1L)
  expect_equal(jsonlite::fromJSON(res_struct_only), list(stdout = "hi", exit_code = 0L))

  # structuredContent with text content blocks -> scalar JSON string (no S7 extra)
  res_struct_text <- mcp_result_to_ellmer(list(
    result = list(
      content = list(list(type = "text", text = "hi")),
      structuredContent = list(stdout = "hi", exit_code = 0L)
    )
  ))
  expect_type(res_struct_text, "character")
  expect_length(res_struct_text, 1L)
  expect_equal(jsonlite::fromJSON(res_struct_text), list(stdout = "hi", exit_code = 0L))

  # structuredContent with image content block -> list(ContentText, ContentImageInline)
  res_struct_img <- mcp_result_to_ellmer(list(
    result = list(
      content = list(
        list(type = "text", text = "plot ready"),
        list(type = "image", mimeType = "image/png", data = "iVBORw0KGgo=")
      ),
      structuredContent = list(plotted = TRUE)
    )
  ))
  expect_type(res_struct_img, "list")
  expect_length(res_struct_img, 2L)
  expect_true(inherits(res_struct_img[[1L]], "ellmer::ContentText"))
  expect_true(inherits(res_struct_img[[2L]], "ellmer::ContentImageInline"))
  expect_equal(res_struct_img[[2L]]@data, "iVBORw0KGgo=")

  # Bare result without content/structuredContent -> scalar JSON string
  res_bare <- mcp_result_to_ellmer(list(result = list(ok = TRUE)))
  expect_type(res_bare, "character")
  expect_length(res_bare, 1L)
  expect_equal(jsonlite::fromJSON(res_bare), list(ok = TRUE))

  # isError = TRUE -> ContentToolResult with non-empty @error string
  res_err <- mcp_result_to_ellmer(list(
    result = list(isError = TRUE, structuredContent = list(message = "boom"))
  ))
  expect_true(inherits(res_err, "ellmer::ContentToolResult"))
  expect_type(res_err@error, "character")
  expect_true(grepl("boom", res_err@error, fixed = TRUE))

  # Round-trip serialization matching shinychat::FileConversationStore$put()
  req <- ellmer::ContentToolRequest(
    id = "call_1",
    name = "evaluate_code",
    arguments = list(code = "1+1")
  )
  for (val in list(res_struct_only, res_struct_text, res_struct_img, res_bare, res_err)) {
    ctr <- if (inherits(val, "ellmer::ContentToolResult")) {
      ellmer::ContentToolResult(error = val@error, request = req)
    } else {
      ellmer::ContentToolResult(value = val, request = req)
    }
    rec <- ellmer::contents_record(ellmer::UserTurn(list(ctr)))
    expect_no_error(jsonlite::serializeJSON(rec, digits = 17))
  }
})

test_that("mod_capabilities_server() persists and restores tools only in local mode", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)
  withr::local_envvar(POSITRON_MCP_URL = "", POSITRON_MCP_TOKEN = "")

  seen_http <- list()
  local_mocked_bindings(
    fetch_btw_tools = function(groups) as.list(paste0("btw_", groups)),
    fetch_http_mcp_tools = function(url, headers = list(), timeout = 60) {
      seen_http[[length(seen_http) + 1L]] <<- list(url = url, headers = headers)
      list("mcp_positron")
    }
  )

  # Hosted mode never writes config.yml
  shiny::testServer(
    mod_capabilities_server,
    args = list(allow_tools = TRUE, mode = "hosted", translator = create_translator("en")),
    {
      session$setInputs(
        enable_docs = FALSE,
        enable_files = FALSE,
        enable_files_write = FALSE,
        enable_run_r = FALSE,
        enable_sessioninfo = FALSE,
        enable_live_session = FALSE,
        enable_positron_mcp = FALSE,
        positron_mcp_input = "",
        positron_mcp_token = "",
        enable_mcp = FALSE,
        mcp_config = ""
      )
      session$setInputs(enable_docs = TRUE)
      expect_equal(session$returned$active_labels, "R Docs")
      expect_false(file.exists(file.path(tmp_dir, "config.yml")))
    }
  )

  # Local mode persists enabled tools and Positron MCP snippet to config.yml
  shiny::testServer(
    mod_capabilities_server,
    args = list(allow_tools = TRUE, mode = "local", translator = create_translator("en")),
    {
      session$setInputs(
        enable_docs = FALSE,
        enable_files = FALSE,
        enable_files_write = FALSE,
        enable_run_r = FALSE,
        enable_sessioninfo = FALSE,
        enable_live_session = FALSE,
        enable_positron_mcp = FALSE,
        positron_mcp_input = "",
        positron_mcp_token = "",
        enable_mcp = FALSE,
        mcp_config = ""
      )

      session$setInputs(enable_docs = TRUE, enable_positron_mcp = TRUE)
      session$setInputs(
        positron_mcp_input = paste(
          "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/saved-ws",
          "export POSITRON_MCP_TOKEN=saved-secret",
          sep = "\n"
        )
      )
      expect_equal(session$returned$active_labels, c("R Docs", "Positron MCP"))
    }
  )

  saved <- read_saved_tools_config(mode = "local")
  expect_true(saved$enable_docs)
  expect_true(saved$enable_positron_mcp)
  expect_true(grepl("saved-secret", saved$positron_mcp_input, fixed = TRUE))

  # New session in local mode automatically restores and reconnects saved tools
  shiny::testServer(
    mod_capabilities_server,
    args = list(allow_tools = TRUE, mode = "local", translator = create_translator("en")),
    {
      session$flushReact()
      expect_equal(session$returned$active_labels, c("R Docs", "Positron MCP"))
      expect_equal(session$returned$tools, list("btw_docs", "mcp_positron"))
      expect_equal(
        session$returned$positron_connected_url,
        "http://127.0.0.1:65055/mcp/w/saved-ws"
      )
    }
  )

  expect_length(seen_http, 2L)
  expect_equal(seen_http[[2L]]$headers$Authorization, "Bearer saved-secret")
})
