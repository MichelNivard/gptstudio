test_that("find_available_port() returns a valid port via httpuv", {
  port <- find_available_port()
  expect_true(is.numeric(port))
  expect_true(port >= 1024L && port <= 65535L)
})

test_that("gptstudio_chat() launches, reuses active process, and stops cleanly", {
  # Ensure clean bg state
  .gptstudio_bg_env$process <- NULL
  .gptstudio_bg_env$url <- NULL
  withr::defer({
    .gptstudio_bg_env$process <- NULL
    .gptstudio_bg_env$url <- NULL
  })

  alive <- TRUE
  killed <- FALSE
  launch_count <- 0L
  viewer_calls <- 0L

  fake_proc <- list(
    is_alive = function() alive,
    kill = function() {
      alive <<- FALSE
      killed <<- TRUE
      TRUE
    }
  )

  local_mocked_bindings(
    get_ide_theme_info = function() list(is_dark = TRUE, bg = "#181818", fg = "#C1C1C1"),
    find_available_port = function(host = "127.0.0.1") 4321L,
    launch_bg_chat_process = function(...) {
      launch_count <<- launch_count + 1L
      fake_proc
    },
    open_app_in_viewer = function(host, port, wait = TRUE, proc = NULL) {
      viewer_calls <<- viewer_calls + 1L
      paste0("http://", host, ":", port)
    }
  )

  url1 <- suppressMessages(gptstudio_chat())
  expect_equal(url1, "http://127.0.0.1:4321")
  expect_equal(launch_count, 1L)
  expect_equal(viewer_calls, 1L)

  # Second call reuses live background process instead of spawning a duplicate
  url2 <- suppressMessages(gptstudio_chat())
  expect_equal(url2, "http://127.0.0.1:4321")
  expect_equal(launch_count, 1L)
  expect_equal(viewer_calls, 2L)

  stopped <- suppressMessages(gptstudio_stop_chat())
  expect_true(stopped)
  expect_true(killed)

  # Calling stop again is a safe no-op
  expect_false(suppressMessages(gptstudio_stop_chat()))
})

test_that("open_app_in_viewer() uses rstudioapi viewer when available and browseURL otherwise", {
  opened_viewer <- NULL
  opened_browser <- NULL

  local_mocked_bindings(
    isAvailable = function(...) TRUE,
    translateLocalUrl = function(url, absolute = TRUE) url,
    viewer = function(url, ...) opened_viewer <<- url,
    .package = "rstudioapi"
  )
  local_mocked_bindings(
    wait_for_bg_app = function(...) NULL
  )

  suppressMessages(open_app_in_viewer("127.0.0.1", 4321L, wait = TRUE))
  expect_equal(opened_viewer, "http://127.0.0.1:4321")

  local_mocked_bindings(
    isAvailable = function(...) FALSE,
    .package = "rstudioapi"
  )
  local_mocked_bindings(
    browseURL = function(url, ...) opened_browser <<- url,
    .package = "utils"
  )

  suppressMessages(open_app_in_viewer("127.0.0.1", 4321L, wait = FALSE))
  expect_equal(opened_browser, "http://127.0.0.1:4321")
})

test_that("wait_for_bg_app() retries transient errors and surfaces dead process errors", {
  attempts <- 0L
  local_mocked_bindings(
    req_perform = function(req) {
      attempts <<- attempts + 1L
      if (attempts < 3L) {
        stop("Failed to connect to 127.0.0.1")
      }
      httr2::response(status_code = 200L)
    },
    .package = "httr2"
  )

  alive_proc <- list(is_alive = function() TRUE)
  expect_true(wait_for_bg_app(
    "http://127.0.0.1:9999",
    proc = alive_proc,
    max_seconds = 5,
    interval = 0.01
  ))
  expect_equal(attempts, 3L)

  dead_proc <- list(
    is_alive = function() FALSE,
    read_all_error = function() "boom: missing package",
    read_all_output = function() ""
  )
  expect_error(
    wait_for_bg_app("http://127.0.0.1:9999", proc = dead_proc, max_seconds = 5, interval = 0.01),
    "boom: missing package"
  )
})

test_that("gptstudio_chat(live_session = TRUE) starts live session and passes flag to bg app", {
  .gptstudio_bg_env$process <- NULL
  .gptstudio_bg_env$url <- NULL
  withr::defer({
    .gptstudio_bg_env$process <- NULL
    .gptstudio_bg_env$url <- NULL
  })

  live_started <- FALSE
  passed_live_flag <- NULL

  local_mocked_bindings(
    get_ide_theme_info = function() list(is_dark = TRUE, bg = "#181818", fg = "#C1C1C1"),
    find_available_port = function(host = "127.0.0.1") 4322L,
    start_live_mcp_session = function() {
      live_started <<- TRUE
      TRUE
    },
    launch_bg_chat_process = function(..., live_session_ready = FALSE) {
      passed_live_flag <<- live_session_ready
      list(is_alive = function() TRUE, kill = function() TRUE)
    },
    open_app_in_viewer = function(host, port, wait = TRUE, proc = NULL) {
      paste0("http://", host, ":", port)
    }
  )

  url <- suppressMessages(gptstudio_chat(live_session = TRUE))
  expect_equal(url, "http://127.0.0.1:4322")
  expect_true(live_started)
  expect_true(passed_live_flag)
})
