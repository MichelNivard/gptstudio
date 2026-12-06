detect_ide_environment <- function() {
  if (nzchar(Sys.getenv("POSITRON", unset = ""))) {
    return("Positron")
  }
  if (rstudioapi::isAvailable()) {
    ver <- rlang::try_fetch(
      rstudioapi::versionInfo(),
      error = function(cnd) NULL
    )
    if (!is.null(ver) && identical(ver$mode, "server")) {
      return("RStudio Server")
    }
    return("RStudio")
  }
  "Terminal / Non-IDE R"
}

detect_deployment_mode <- function(mode = c("auto", "local", "hosted")) {
  mode <- rlang::arg_match(mode)
  if (!identical(mode, "auto")) {
    return(mode)
  }

  is_hosted <- nzchar(Sys.getenv("CONNECT_SERVER", unset = "")) ||
    nzchar(Sys.getenv("SHINY_SERVER_VERSION", unset = "")) ||
    nzchar(Sys.getenv("RSTUDIO_CONNECT", unset = ""))

  if (is_hosted) "hosted" else "local"
}

check_api_connection <- function(service, model = NULL) {
  spec <- get_provider_spec(service)
  id <- spec$id

  rlang::try_fetch(
    {
      client <- create_ellmer_client(service = id, model = model %||% spec$default_model)
      client$chat("Reply with the single digit 2 for 1+1.")
      cli::cli_alert_success("Successfully connected to {.val {id}}.")
      invisible(TRUE)
    },
    error = function(cnd) {
      cli::cli_alert_danger(
        "Failed to connect to {.val {id}}: {conditionMessage(cnd)}"
      )
      invisible(FALSE)
    }
  )
}

#' Current Configuration and Diagnostics for gptstudio
#'
#' Prints an instant, zero-cost diagnostic report covering your IDE environment
#' (RStudio / Positron), configuration paths, current settings, active
#' `allowed_models` policies, detected project instructions (`btw.md` /
#' `AGENTS.md`), configured `{ellmer}` providers, and optional ecosystem
#' packages (`{btw}`, `{mcptools}`, `{ragnar}`).
#'
#' @param verbose Logical. If `TRUE` (default), displays detected provider
#'   credentials and optional ecosystem package readiness. No billable LLM API
#'   calls are made unless `test_connections = TRUE`.
#' @param test_connections Logical. If `TRUE`, runs live minimal test requests
#'   against configured providers (may incur tiny API charges). Defaults to
#'   `FALSE`.
#'
#' @return Invisibly returns a list summarizing the diagnostic findings.
#'
#' @examples
#' \dontrun{
#' gptstudio_sitrep()
#' gptstudio_sitrep(test_connections = TRUE)
#' }
#' @export
gptstudio_sitrep <- function(verbose = TRUE, test_connections = FALSE) {
  cli::cli_h1("Configuration for gptstudio")

  ide <- detect_ide_environment()
  mode <- detect_deployment_mode("auto")
  user_config <- user_config_file()
  legacy_history <- file.path(
    tools::R_user_dir("gptstudio", which = "data"),
    "conversation_history.json"
  )
  proj_instructions <- find_project_instructions()

  cli::cli_h2("Environment & Paths")
  cli::cli_bullets(c(
    "*" = "IDE: {.val {ide}} (mode: {.val {mode}})",
    "*" = "R version: {.val {as.character(getRversion())}}",
    "*" = if (file.exists(user_config)) {
      "Config file: {.file {user_config}}"
    } else {
      "Config file: not created yet (using defaults; will save to {.file {user_config}})"
    },
    "*" = if (!is.null(proj_instructions)) {
      "Project instructions detected: {.file {proj_instructions}}"
    } else {
      "Project instructions: none found (no {.file btw.md} or {.file AGENTS.md})"
    }
  ))

  if (file.exists(legacy_history)) {
    cli::cli_alert_info(paste(
      "Legacy 0.4 conversation history found at {.file {legacy_history}}",
      "(will migrate automatically on launch)."
    ))
  }

  cli::cli_h2("Current Settings")
  policy <- get_allowed_models_policy()
  policy_summary <- if (is.null(policy)) { # nolint: object_usage_linter
    "unrestricted"
  } else {
    paste(names(policy), collapse = ", ")
  }

  cli::cli_bullets(c(
    "*" = "Service: {.val {getOption('gptstudio.service')}}",
    "*" = "Model: {.val {getOption('gptstudio.model')}}",
    "*" = "Task: {.val {getOption('gptstudio.task')}}",
    "*" = "Code style: {.val {getOption('gptstudio.code_style')}}",
    "*" = "Skill: {.val {getOption('gptstudio.skill')}}",
    "*" = "Language: {.val {getOption('gptstudio.language')}}",
    "*" = "Allowed models policy: {.val {policy_summary}}"
  ))

  providers <- NULL
  optional_pkgs <- NULL

  if (isTRUE(verbose)) {
    cli::cli_h2("Configured AI Providers (zero-cost check)")
    providers <- detect_configured_providers(check_local = TRUE)
    configured <- providers[providers$configured, , drop = FALSE]

    if (nrow(configured) > 0L) {
      for (i in seq_len(nrow(configured))) {
        lbl <- configured$label[i] # nolint: object_usage_linter
        svc <- configured$service[i]
        src <- configured$source[i] # nolint: object_usage_linter
        cli::cli_alert_success("{lbl} ({.val {svc}}) via {.code {src}}")
      }
    } else {
      cli::cli_alert_warning(
        "No AI provider credentials detected in environment variables and Ollama is not reachable."
      )
      cli::cli_inform(paste(
        "Set an API key such as {.envvar OPENAI_API_KEY}, {.envvar ANTHROPIC_API_KEY},",
        "or {.envvar GOOGLE_API_KEY} in {.file ~/.Renviron}."
      ))
    }

    if (isTRUE(test_connections) && nrow(configured) > 0L) {
      cli::cli_h2("Live Connection Tests")
      for (svc in configured$service) {
        check_api_connection(service = svc)
      }
    }

    cli::cli_h2("Optional ellmerverse Capabilities")
    optional_pkgs <- c(
      btw = rlang::is_installed("btw"),
      mcptools = rlang::is_installed("mcptools"),
      ragnar = rlang::is_installed("ragnar")
    )

    for (pkg in names(optional_pkgs)) {
      if (isTRUE(optional_pkgs[[pkg]])) {
        ver <- as.character(utils::packageVersion(pkg)) # nolint: object_usage_linter
        cli::cli_alert_success("{.pkg {pkg}} ({ver}) installed")
      } else {
        cli::cli_alert_info(
          "{.pkg {pkg}} not installed (optional; install with {.code install.packages(\"{pkg}\")})"
        )
      }
    }

    cli::cli_h2("Getting Help")
    cli::cli_inform(paste(
      "Launch the chat app with {.run gptstudio::gptstudio_chat()}",
      "or see {.url https://michelnivard.github.io/gptstudio/}."
    ))
  } else {
    cli::cli_text(paste(
      "Run {.run gptstudio::gptstudio_sitrep(verbose = TRUE)}",
      "to inspect providers and optional capabilities."
    ))
  }

  cli::cli_rule(left = "End of gptstudio configuration")

  invisible(list(
    ide = ide,
    mode = mode,
    config_file = user_config,
    project_instructions = proj_instructions,
    providers = providers,
    optional_packages = optional_pkgs
  ))
}
