.gptstudio_bg_env <- new.env(parent = emptyenv())

#' Run the gptstudio Chat App
#'
#' Launches the `gptstudio` Shiny chat application in a non-blocking background
#' R process (`callr::r_bg()`) on an available local port (`httpuv::randomPort()`)
#' and opens it in the RStudio or Positron Viewer pane (or system browser if
#' running outside an IDE). Re-running `gptstudio_chat()` while the background
#' app is already running re-opens the existing session instead of spawning
#' duplicate processes.
#'
#' @param host Character string specifying the host interface. Defaults to
#'   `getOption("shiny.host", "127.0.0.1")`.
#' @param port Optional integer port. When `NULL` (default), selects a verified
#'   available port via [httpuv::randomPort()].
#' @param background Logical. If `TRUE` (default), launches in a background R
#'   process so your R console stays free in both RStudio and Positron. Set
#'   `FALSE` to run in the foreground R process.
#' @param live_session Logical. If `TRUE` (and `{mcptools}` is installed),
#'   starts an `mcptools::mcp_session()` in the current interactive R console
#'   before launching the background chat app so you can opt into **Live R
#'   Console Session** in the Tools & Context drawer to inspect live objects or
#'   execute R code in your interactive session. Defaults to `FALSE`.
#' @param ... Additional arguments passed to [gptstudio_app()].
#'
#' @return Invisibly returns the app URL when `background = TRUE`, or runs the
#'   Shiny app in the foreground when `background = FALSE`.
#'
#' @seealso [gptstudio_app()], [gptstudio_stop_chat()]
#' @export
#'
#' @examples
#' \dontrun{
#' gptstudio_chat()
#' gptstudio_chat(live_session = TRUE)
#' gptstudio_stop_chat()
#' }
gptstudio_chat <- function(
  host = getOption("shiny.host", "127.0.0.1"),
  port = NULL,
  background = TRUE,
  live_session = FALSE,
  ...
) {
  ide_colors <- get_ide_theme_info()
  project_dir <- getwd()
  live_session_ready <- FALSE

  if (isTRUE(live_session)) {
    live_session_ready <- start_live_mcp_session()
  }

  if (!isTRUE(background)) {
    app <- gptstudio_app(
      ide_colors = ide_colors,
      project_dir = project_dir,
      host = host,
      port = port,
      ...
    )
    return(shiny::runApp(app, host = host, port = port %||% find_available_port(host = host)))
  }

  # Reuse an already-running background process if healthy
  if (is_bg_chat_alive()) {
    url <- .gptstudio_bg_env$url
    cli::cli_alert_info("gptstudio chat app is already running at {.url {url}}.")
    open_app_in_viewer(.gptstudio_bg_env$host, .gptstudio_bg_env$port, wait = FALSE)
    return(invisible(url))
  }

  port <- port %||% find_available_port(host = host)
  extra_args <- list(...)
  dev_pkg_path <- detect_dev_package_path()

  proc <- launch_bg_chat_process(
    host = host,
    port = port,
    ide_colors = ide_colors,
    project_dir = project_dir,
    extra_args = extra_args,
    dev_pkg_path = dev_pkg_path,
    live_session_ready = live_session_ready
  )

  url <- as.character(glue::glue("http://{host}:{port}"))
  .gptstudio_bg_env$process <- proc
  .gptstudio_bg_env$host <- host
  .gptstudio_bg_env$port <- port
  .gptstudio_bg_env$url <- url

  rlang::try_fetch(
    open_app_in_viewer(host, port, wait = TRUE, proc = proc),
    error = function(cnd) {
      if (is_bg_chat_alive()) {
        proc$kill()
      }
      .gptstudio_bg_env$process <- NULL
      .gptstudio_bg_env$url <- NULL
      rlang::cnd_signal(cnd)
    }
  )

  cli::cli_alert_success(paste(
    "gptstudio chat app started in background",
    "(stop anytime with {.run gptstudio::gptstudio_stop_chat()})."
  ))
  invisible(url)
}

#' Stop the Background gptstudio Chat App
#'
#' Terminates the background Shiny process started by [gptstudio_chat()].
#'
#' @return Invisibly returns `TRUE` if a running background process was stopped,
#'   or `FALSE` if none was running.
#' @export
#'
#' @examples
#' \dontrun{
#' gptstudio_stop_chat()
#' }
gptstudio_stop_chat <- function() {
  if (!is_bg_chat_alive()) {
    cli::cli_alert_info("No background gptstudio chat app is currently running.")
    return(invisible(FALSE))
  }

  .gptstudio_bg_env$process$kill()
  .gptstudio_bg_env$process <- NULL
  .gptstudio_bg_env$url <- NULL
  cli::cli_alert_success("Stopped background gptstudio chat app.")
  invisible(TRUE)
}

is_bg_chat_alive <- function() {
  proc <- .gptstudio_bg_env$process
  !is.null(proc) && isTRUE(proc$is_alive())
}

detect_dev_package_path <- function() {
  ns <- asNamespace("gptstudio")
  if (!is.null(ns$.__DEVTOOLS__)) {
    path <- getNamespaceInfo(ns, "path")
    has_desc <- rlang::is_scalar_character(path) &&
      nzchar(path) &&
      file.exists(file.path(path, "DESCRIPTION"))
    if (has_desc) {
      return(path)
    }
  }
  NULL
}

find_available_port <- function(host = "127.0.0.1") {
  httpuv::randomPort(host = host)
}

start_live_mcp_session <- function() {
  if (!rlang::is_installed("mcptools")) {
    cli::cli_warn(paste(
      "Install {.pkg mcptools} ({.code install.packages(\"mcptools\")})",
      "to enable {.arg live_session = TRUE}."
    ))
    return(FALSE)
  }

  rlang::try_fetch(
    {
      mcptools::mcp_session()
      cli::cli_alert_success(
        "Started live R console MCP session (enable {.strong Live R Console Session} in Tools)."
      )
      TRUE
    },
    error = function(cnd) {
      cli::cli_warn("Could not start live MCP session: {conditionMessage(cnd)}")
      FALSE
    }
  )
}

launch_bg_chat_process <- function(
  host,
  port,
  ide_colors,
  project_dir,
  extra_args = list(),
  dev_pkg_path = NULL,
  live_session_ready = FALSE
) {
  callr::r_bg(
    func = function(
      host,
      port,
      ide_colors,
      project_dir,
      extra_args,
      dev_pkg_path,
      live_session_ready
    ) {
      if (!is.null(dev_pkg_path) && requireNamespace("pkgload", quietly = TRUE)) {
        pkgload::load_all(dev_pkg_path, quiet = TRUE)
      }
      if (isTRUE(live_session_ready)) {
        options(gptstudio.live_session_ready = TRUE)
      }
      app <- do.call(
        gptstudio::gptstudio_app,
        c(
          list(
            mode = "local",
            ide_colors = ide_colors,
            project_dir = project_dir,
            host = host,
            port = port
          ),
          extra_args
        )
      )
      shiny::runApp(app, host = host, port = port, launch.browser = FALSE)
    },
    args = list(
      host = host,
      port = port,
      ide_colors = ide_colors,
      project_dir = project_dir,
      extra_args = extra_args,
      dev_pkg_path = dev_pkg_path,
      live_session_ready = live_session_ready
    ),
    supervise = TRUE
  )
}

open_app_in_viewer <- function(host, port, wait = TRUE, proc = NULL) {
  url <- as.character(glue::glue("http://{host}:{port}"))
  translated_url <- if (rstudioapi::isAvailable()) {
    rlang::try_fetch(
      rstudioapi::translateLocalUrl(url, absolute = TRUE),
      error = function(cnd) url
    )
  } else {
    url
  }

  if (isTRUE(wait)) {
    wait_for_bg_app(url, proc = proc)
  }

  if (rstudioapi::isAvailable()) {
    cli::cli_inform(c(
      "i" = "Opening gptstudio in Viewer pane ({.url {translated_url}}).",
      "i" = "Run {.run rstudioapi::viewer(\"{translated_url}\")} to reopen it."
    ))
    rstudioapi::viewer(translated_url)
  } else {
    cli::cli_alert_info("Opening gptstudio in browser at {.url {translated_url}}.")
    utils::browseURL(translated_url)
  }

  invisible(translated_url)
}

wait_for_bg_app <- function(url, proc = NULL, max_seconds = 15, interval = 0.2) {
  deadline <- Sys.time() + max_seconds
  last_error <- NULL

  while (Sys.time() < deadline) {
    if (!is.null(proc) && !isTRUE(proc$is_alive())) {
      err_out <- rlang::try_fetch(proc$read_all_error(), error = function(cnd) "")
      std_out <- rlang::try_fetch(proc$read_all_output(), error = function(cnd) "")
      details <- trimws(paste(c(err_out, std_out), collapse = "\n"))
      cli::cli_abort(c(
        "Background gptstudio app exited unexpectedly before becoming ready.",
        if (nzchar(details)) c("i" = details)
      ))
    }

    ready <- rlang::try_fetch(
      {
        resp <- httr2::request(url) |>
          httr2::req_timeout(1) |>
          httr2::req_error(is_error = function(resp) FALSE) |>
          httr2::req_perform()
        httr2::resp_status(resp) < 500L
      },
      error = function(cnd) {
        last_error <<- conditionMessage(cnd)
        FALSE
      }
    )

    if (isTRUE(ready)) {
      return(invisible(TRUE))
    }

    Sys.sleep(interval)
  }

  cli::cli_abort(c(
    "Timed out waiting for background gptstudio app at {.url {url}}.",
    if (!is.null(last_error)) c("i" = "Last connection error: {last_error}")
  ))
}
