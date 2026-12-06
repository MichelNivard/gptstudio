test_that("gptstudio_sitrep() runs offline with zero live API calls by default", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)
  withr::local_envvar(
    OPENAI_API_KEY = "sk-fake",
    ANTHROPIC_API_KEY = "",
    CONNECT_SERVER = "",
    SHINY_SERVER_VERSION = ""
  )

  api_called <- FALSE
  local_mocked_bindings(
    ollama_is_available = function(verbose = FALSE) FALSE,
    check_api_connection = function(...) {
      api_called <<- TRUE
      TRUE
    }
  )

  res <- suppressMessages(gptstudio_sitrep(verbose = TRUE, test_connections = FALSE))

  expect_false(api_called)
  expect_equal(res$mode, "local")
  expect_true(res$providers$configured[res$providers$service == "openai"])
  expect_named(res$optional_packages, c("btw", "mcptools", "ragnar"))
})

test_that("detect_deployment_mode() detects hosted environments", {
  withr::local_envvar(CONNECT_SERVER = "https://connect.example.com")
  expect_equal(detect_deployment_mode("auto"), "hosted")
  expect_equal(detect_deployment_mode("local"), "local")

  withr::local_envvar(CONNECT_SERVER = "", SHINY_SERVER_VERSION = "", RSTUDIO_CONNECT = "")
  expect_equal(detect_deployment_mode("auto"), "local")
  expect_equal(detect_deployment_mode("hosted"), "hosted")
})
