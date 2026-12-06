#' Create Chat Client for Different API Providers
#'
#' @description
#' `r lifecycle::badge("deprecated")`
#'
#' `ellmer_chat()` was deprecated in gptstudio 0.5.0 because `gptstudio` now
#' uses stateful `{ellmer}` chat clients directly. Use [ellmer::chat()] or a
#' provider constructor such as [ellmer::chat_openai()] directly instead.
#'
#' @param skeleton A legacy `gptstudio_request_skeleton` list containing
#'   `model` and optional `class` metadata.
#' @param all_turns Optional list of `ellmer` turns to apply via `$set_turns()`.
#'
#' @return An `ellmer::Chat` client object.
#' @keywords internal
#' @export
ellmer_chat <- function(skeleton, all_turns = NULL) {
  lifecycle::deprecate_warn(
    when = "0.5.0",
    what = "ellmer_chat()",
    with = "ellmer::chat()"
  )

  if (!is.list(skeleton)) {
    cli::cli_abort("{.arg skeleton} must be a list or legacy request skeleton.")
  }

  service <- infer_service_from_skeleton(skeleton)
  client <- create_ellmer_client(
    service = service,
    model = skeleton$model
  )

  if (!is.null(all_turns) && length(all_turns) > 0L) {
    client$set_turns(all_turns)
  }

  client
}

infer_service_from_skeleton <- function(skeleton) {
  cls <- class(skeleton)
  match_cls <- grep("^gptstudio_request_", cls, value = TRUE)
  match_cls <- setdiff(match_cls, "gptstudio_request_skeleton")
  if (length(match_cls) > 0L) {
    return(sub("^gptstudio_request_", "", match_cls[1L]))
  }
  skeleton$service %||% getOption("gptstudio.service", "openai")
}

#' Generate text using Azure OpenAI's API
#'
#' @description
#' `r lifecycle::badge("deprecated")`
#'
#' `create_completion_azure_openai()` was deprecated in gptstudio 0.5.0.
#' Use [ellmer::chat_azure_openai()] directly instead.
#'
#' @param prompt A character string prompt.
#' @param task Unused; kept for backwards compatibility.
#' @param base_url Azure OpenAI endpoint URL.
#' @param deployment_name Azure OpenAI deployment/model name.
#' @param api_key Azure OpenAI API key.
#' @param api_version Azure OpenAI API version.
#'
#' @return A character string response from Azure OpenAI.
#' @keywords internal
#' @export
create_completion_azure_openai <- function(
    prompt,
    task = Sys.getenv("AZURE_OPENAI_TASK"),
    base_url = Sys.getenv("AZURE_OPENAI_ENDPOINT"),
    deployment_name = Sys.getenv("AZURE_OPENAI_DEPLOYMENT_NAME"),
    api_key = Sys.getenv("AZURE_OPENAI_API_KEY"),
    api_version = Sys.getenv("AZURE_OPENAI_API_VERSION")) {
  lifecycle::deprecate_warn(
    when = "0.5.0",
    what = "create_completion_azure_openai()",
    with = "ellmer::chat_azure_openai()"
  )

  creds <- if (nzchar(api_key)) function() api_key else NULL
  client <- ellmer::chat_azure_openai(
    endpoint = base_url,
    model = deployment_name,
    api_version = if (nzchar(api_version)) api_version else NULL,
    credentials = creds,
    echo = "none"
  )

  client$chat(prompt)
}
