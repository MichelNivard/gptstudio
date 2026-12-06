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
#'   `model`, optional `api_key` or `credentials`, and optional `class`
#'   metadata.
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
  creds <- extract_skeleton_credentials(skeleton)
  client <- create_ellmer_client(
    service = service,
    model = skeleton$model,
    credentials = creds
  )

  if (!is.null(all_turns) && length(all_turns) > 0L) {
    client$set_turns(all_turns)
  }

  client
}

extract_skeleton_credentials <- function(skeleton) {
  if (is.function(skeleton$credentials)) {
    return(skeleton$credentials)
  }
  if (rlang::is_scalar_character(skeleton$api_key) && nzchar(skeleton$api_key)) {
    api_key <- skeleton$api_key
    return(function() api_key)
  }
  NULL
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
#' @return A list matching the decoded Azure OpenAI completion response
#'   (including `choices` and `usage`).
#' @keywords internal
#' @export
create_completion_azure_openai <- function(
  prompt,
  task = Sys.getenv("AZURE_OPENAI_TASK"),
  base_url = Sys.getenv("AZURE_OPENAI_ENDPOINT"),
  deployment_name = Sys.getenv("AZURE_OPENAI_DEPLOYMENT_NAME"),
  api_key = Sys.getenv("AZURE_OPENAI_API_KEY"),
  api_version = Sys.getenv("AZURE_OPENAI_API_VERSION")
) {
  lifecycle::deprecate_warn(
    when = "0.5.0",
    what = "create_completion_azure_openai()",
    with = "ellmer::chat_azure_openai()"
  )

  creds <- if (rlang::is_scalar_character(api_key) && nzchar(api_key)) {
    key_val <- api_key
    function() key_val
  } else {
    NULL
  }

  client <- ellmer::chat_azure_openai(
    endpoint = base_url,
    model = deployment_name,
    api_version = if (nzchar(api_version)) api_version else NULL,
    credentials = creds,
    echo = "none"
  )

  reply <- client$chat(prompt)
  build_legacy_azure_response(
    client = client,
    reply = reply,
    deployment_name = deployment_name
  )
}

build_legacy_azure_response <- function(client, reply, deployment_name = NULL) {
  last_turn <- rlang::try_fetch(client$last_turn(), error = function(cnd) NULL)
  raw_json <- rlang::try_fetch(last_turn@json, error = function(cnd) NULL)
  if (is.list(raw_json) && !is.null(raw_json$choices)) {
    return(raw_json)
  }

  tokens <- rlang::try_fetch(client$get_tokens(), error = function(cnd) NULL)
  prompt_tokens <- 0L
  completion_tokens <- 0L
  if (is.data.frame(tokens) && nrow(tokens) > 0L) {
    prompt_tokens <- as.integer(sum(tokens$input %||% tokens$tokens_input %||% 0L, na.rm = TRUE))
    completion_tokens <- as.integer(
      sum(tokens$output %||% tokens$tokens_output %||% 0L, na.rm = TRUE)
    )
  } else if (!is.null(last_turn)) {
    turn_tokens <- rlang::try_fetch(last_turn@tokens, error = function(cnd) NULL)
    if (is.numeric(turn_tokens) && length(turn_tokens) >= 2L) {
      prompt_tokens <- as.integer(turn_tokens[[1L]])
      completion_tokens <- as.integer(turn_tokens[[2L]])
    }
  }

  list(
    id = paste0("chatcmpl-azure-", format(Sys.time(), "%Y%m%d%H%M%S", tz = "UTC")),
    object = "chat.completion",
    model = deployment_name,
    choices = list(
      list(
        index = 0L,
        message = list(
          role = "assistant",
          content = as.character(reply %||% "")
        ),
        finish_reason = "stop"
      )
    ),
    usage = list(
      prompt_tokens = prompt_tokens,
      completion_tokens = completion_tokens,
      total_tokens = prompt_tokens + completion_tokens
    )
  )
}
