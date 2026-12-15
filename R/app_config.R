save_user_config <- function(code_style = NULL,
                             skill = NULL,
                             task = NULL,
                             language = NULL,
                             service = NULL,
                             model = NULL,
                             custom_prompt = NULL,
                             stream = NULL,
                             read_docs = NULL,
                             audio_input = NULL,
                             use_project_instructions = NULL,
                             tools = NULL,
                             ...) {
  existing <- read_user_config_file()

  updates <- list(
    code_style = code_style,
    skill = skill,
    task = task,
    language = language,
    service = if (!is.null(service)) normalize_service_name(service) else NULL,
    model = model,
    custom_prompt = custom_prompt,
    stream = stream,
    read_docs = read_docs,
    audio_input = audio_input,
    use_project_instructions = use_project_instructions,
    tools = tools
  )

  extra <- list(...)
  if (length(extra) > 0L) {
    updates <- c(updates, extra)
  }

  for (nm in names(updates)) {
    if (!is.null(updates[[nm]])) {
      existing[[nm]] <- updates[[nm]]
    }
  }

  write_user_config_file(existing)
  set_user_options(existing)
  invisible(existing)
}

user_config_dir <- function() {
  path <- getOption(
    "gptstudio.config_dir",
    default = tools::R_user_dir("gptstudio", which = "config")
  )

  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE)
  }

  path
}

user_config_file <- function() {
  file.path(user_config_dir(), "config.yml")
}

default_user_config <- function() {
  path <- system.file("rstudio/config.yml", package = "gptstudio")
  if (nzchar(path) && file.exists(path)) {
    return(yaml::read_yaml(path))
  }
  list(
    code_style = "no preference",
    skill = "beginner",
    task = "coding",
    language = "en",
    service = "openai",
    model = get_provider_spec("openai")$default_model,
    custom_prompt = "",
    stream = TRUE,
    read_docs = FALSE,
    audio_input = FALSE,
    use_project_instructions = TRUE
  )
}

read_user_config_file <- function() {
  path <- user_config_file()
  if (!file.exists(path)) {
    return(list())
  }
  cfg <- yaml::read_yaml(path)
  if (!is.list(cfg)) {
    return(list())
  }
  cfg
}

write_user_config_file <- function(config) {
  path <- user_config_file()
  yaml::write_yaml(config, path)
  rlang::try_fetch(Sys.chmod(path, mode = "0600"), error = function(cnd) NULL)
  invisible(config)
}

default_tools_config <- function() {
  list(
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
}

read_saved_tools_config <- function(mode = "local") {
  defaults <- default_tools_config()
  if (!identical(mode, "local")) {
    return(defaults)
  }
  saved <- read_user_config_file()$tools
  if (!is.list(saved)) {
    return(defaults)
  }

  bool_keys <- c(
    "enable_docs",
    "enable_files",
    "enable_files_write",
    "enable_run_r",
    "enable_sessioninfo",
    "enable_live_session",
    "enable_positron_mcp",
    "enable_mcp"
  )
  for (k in bool_keys) {
    defaults[[k]] <- isTRUE(saved[[k]])
  }

  char_keys <- c("positron_mcp_input", "positron_mcp_token", "mcp_config")
  for (k in char_keys) {
    val <- as.character(saved[[k]] %||% "")
    defaults[[k]] <- if (length(val) == 0L || is.na(val[[1L]])) "" else val[[1L]]
  }

  defaults
}

set_user_options <- function(config) {
  service_val <- config$service
  if (rlang::is_scalar_character(service_val) && nzchar(service_val)) {
    service_val <- normalize_service_name(service_val)
  }

  op_gptstudio <- list(
    gptstudio.code_style = config$code_style,
    gptstudio.skill = config$skill,
    gptstudio.task = config$task,
    gptstudio.language = config$language,
    gptstudio.service = service_val,
    gptstudio.model = config$model,
    gptstudio.custom_prompt = config$custom_prompt,
    gptstudio.stream = config$stream,
    gptstudio.read_docs = config$read_docs,
    gptstudio.audio_input = config$audio_input,
    gptstudio.use_project_instructions = config$use_project_instructions %||% TRUE
  )

  op_gptstudio <- purrr::compact(op_gptstudio)
  if (length(op_gptstudio) > 0L) {
    options(op_gptstudio)
  }
  invisible()
}
