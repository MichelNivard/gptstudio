test_that("build_capability_tools() enforces allow_tools = FALSE hard gate", {
  btw_called <- FALSE
  mcp_called <- FALSE

  local_mocked_bindings(
    fetch_btw_tools = function(groups) {
      btw_called <<- TRUE
      list("fake_btw_tool")
    },
    fetch_mcp_tools = function(config = NULL) {
      mcp_called <<- TRUE
      list("fake_mcp_tool")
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

test_that("load_positron_mcp_tools() and load_live_session_mcp_tools() clean up temp files", {
  seen_paths <- character()
  seen_parsed <- list()

  local_mocked_bindings(
    fetch_mcp_tools = function(config = NULL) {
      seen_paths <<- c(seen_paths, config)
      seen_parsed[[length(seen_parsed) + 1L]] <<- jsonlite::fromJSON(config, simplifyVector = FALSE)
      list("mock_tool")
    }
  )

  pos_tools <- load_positron_mcp_tools(
    connection_input = "http://127.0.0.1:41234/mcp",
    token = "tok123"
  )
  expect_equal(pos_tools, list("mock_tool"))
  expect_equal(seen_parsed[[1L]]$mcpServers$positron$headers$Authorization, "Bearer tok123")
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
  local_mocked_bindings(
    fetch_btw_tools = function(groups) as.list(paste0("btw_", groups)),
    fetch_mcp_tools = function(config = NULL) list("mcp_positron")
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
