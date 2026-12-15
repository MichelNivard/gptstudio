.onLoad <- function(lib, pkg) {
  user_cfg <- read_user_config_file()
  defaults <- default_user_config()
  config <- utils::modifyList(defaults, user_cfg)

  saved_service <- normalize_service_name(config$service, default = "openai")
  service_val <- normalize_service_name(getOption("gptstudio.service"), default = saved_service)
  model_val <- if (identical(service_val, saved_service)) user_cfg$model
  if (is.null(model_val) || identical(model_val, "")) {
    model_val <- provider_default_model(service_val)
  }

  op <- options()

  op_gptstudio <- list(
    gptstudio.openai_url = Sys.getenv("OPENAI_API_URL", unset = "https://api.openai.com/v1"),
    gptstudio.code_style = config$code_style %||% "no preference",
    gptstudio.skill = config$skill %||% "beginner",
    gptstudio.task = config$task %||% "coding",
    gptstudio.language = config$language %||% "en",
    gptstudio.service = service_val,
    gptstudio.model = model_val,
    gptstudio.custom_prompt = config$custom_prompt %||% "",
    gptstudio.stream = config$stream %||% TRUE,
    gptstudio.read_docs = config$read_docs %||% FALSE,
    gptstudio.audio_input = config$audio_input %||% FALSE,
    gptstudio.use_project_instructions = config$use_project_instructions %||% TRUE
  )

  toset <- !(names(op_gptstudio) %in% names(op))
  if (any(toset)) {
    options(op_gptstudio[toset])
  }
  invisible()
}

utils::globalVariables(".rs.invokeShinyPaneViewer")
