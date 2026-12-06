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
    enable_mcp = TRUE,
    allow_tools = FALSE
  )

  expect_equal(res, list())
  expect_false(btw_called)
  expect_false(mcp_called)
})

test_that("build_capability_tools() loads only explicitly enabled btw and mcp groups", {
  captured_groups <- NULL
  captured_mcp_cfg <- NULL

  local_mocked_bindings(
    fetch_btw_tools = function(groups) {
      captured_groups <<- groups
      list(docs_tool = "t1")
    },
    fetch_mcp_tools = function(config = NULL) {
      captured_mcp_cfg <<- config
      list(mcp_tool = "t2")
    }
  )

  # Privacy default: all OFF -> empty
  expect_equal(build_capability_tools(), list())

  # Enable docs + sessioninfo + mcp with custom config path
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
  expect_named(tools, c("docs_tool", "mcp_tool"))
})

test_that("active_capability_labels() reflects enabled capabilities cleanly", {
  expect_equal(active_capability_labels(), character())
  expect_equal(
    active_capability_labels(enable_docs = TRUE, enable_mcp = TRUE, allow_tools = TRUE),
    c("R Docs", "MCP")
  )
  expect_equal(
    active_capability_labels(enable_docs = TRUE, enable_mcp = TRUE, allow_tools = FALSE),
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

      # Initialize inputs (ignoreInit = TRUE skips first flush), then toggle Docs & MCP
      session$setInputs(
        enable_docs = FALSE, enable_files = FALSE,
        enable_sessioninfo = FALSE, enable_mcp = FALSE, mcp_config = ""
      )
      session$setInputs(enable_docs = TRUE, enable_mcp = TRUE)

      expect_equal(session$returned$active_labels, c("R Docs", "MCP"))
      expect_length(session$returned$tools, 2L)
    }
  )
})
