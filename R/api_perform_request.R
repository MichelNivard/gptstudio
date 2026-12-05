#' Perform API Request
#'
#' This function provides a wrapper for calling different APIs
#' (e.g., OpenAI, HuggingFace, Google AI Studio). It dispatches the actual API
#' calls to the relevant ellmer chat.
#'
#' @param skeleton A `gptstudio_request_skeleton` object
#' @param shiny_session Shiny session to send messages to. Only relevant if skeleton$stream is TRUE.
#'
#' @return A list with a skeleton and and the last response
#'
gptstudio_request_perform <- function(skeleton, shiny_session = NULL) {

  if (getOption("gptstudio.read_docs")) {
    skeleton$history <- add_docs_messages_to_history(
      skeleton_history = skeleton$history,
      last_user_message = skeleton$prompt
    )
  }

  # Translate request
  current_chat <- ellmer_chat(
    skeleton = skeleton,
    all_turns = history_to_turns_list(skeleton$history)
  )

  skeleton$history <- chat_history_append(
    history = skeleton$history,
    role = "user",
    name = "user_message",
    content = skeleton$prompt
  )

  # Perform request
  response <- NULL

  if (isTRUE(skeleton$stream)) {
    if (is.null(shiny_session)) stop("Stream requires a shiny session object")

    message_buffer <- Buffer$new()
    stream <- current_chat$stream(skeleton$prompt)

    coro::loop(for (chunk in stream) {
      message_buffer$add_chunk(chunk)

      shiny_session$sendCustomMessage(
        type = "render-stream",
        message = list(
          user = skeleton$prompt,
          assistant = shiny::markdown(message_buffer$value)
        )
      )
    })

    response <- message_buffer$value

  } else {
    response <- current_chat$chat(skeleton$prompt)
  }
  # return value
  list(
    skeleton = skeleton,
    response = response
  )
}

#' Message Buffer
#'
#' @description
#' A message buffer
#'
#' @importFrom R6 R6Class
#'
Buffer <- R6Class( # nolint: object_name_linter
  classname = "Buffer",
  public = list(
    #' @field value Placeholder for the message
    value = "",

    #' @description
    #' Add a message chunk
    #'
    #' @param chunk A message chunk
    #'
    add_chunk = function(chunk) {
      self$value <- paste0(self$value, chunk)
    }
  )
)

history_to_turns_list <- function(skeleton_history) {
  use_role_turns <- "UserTurn" %in% getNamespaceExports("ellmer")

  purrr::map(skeleton_history, function(turn) {
    contents <- list(ellmer::ContentText(turn$content))
    if (!use_role_turns) {
      return(ellmer::Turn(role = turn$role, contents = contents))
    }

    switch(
      turn$role,
      system = ellmer::SystemTurn(contents = contents),
      user = ellmer::UserTurn(contents = contents),
      assistant = ellmer::AssistantTurn(contents = contents),
      cli::cli_abort("Unsupported chat history role {.val {turn$role}}.")
    )
  })
}

#' Create Chat Client for Different API Providers
#'
#' This function provides a generic interface for creating chat clients
#' for different API providers (e.g., OpenAI, HuggingFace, Google AI Studio).
#' It dispatches the actual client creation to the relevant method based on
#' the `class` of the `skeleton` argument.
#'
#' @param skeleton A `gptstudio_request_skeleton` object containing API configuration
#' @param all_turns A list of conversation turns formatted for the ellmer package
#'
#' @return An ellmer chat client object for the specific API provider
#'
#' @export
ellmer_chat <- function(skeleton, all_turns) {
  if (!inherits(skeleton, "gptstudio_request_skeleton")) {
    cli::cli_abort("Skeleton must be a 'gptstudio_request_skeleton' or a child class")
  }
  UseMethod("ellmer_chat")
}


#' @export
ellmer_chat.default <- function(skeleton, ...) {
  cli_abort(
    c(
      "x" = "This API service is not implemented or is missing.",
      "i" = "Class attribute for `prompt`: {class(prompt)}"
    )
  )
}

#' @export
ellmer_chat.gptstudio_request_openai <- function(skeleton, all_turns) {
  chat <- ellmer::chat_openai(
    base_url = getOption("gptstudio.openai_url"),
    api_key = skeleton$api_key,
    model = skeleton$model
  )

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_google <- function(skeleton, all_turns) {
  api_key <- skeleton$api_key
  if ("credentials" %in% names(formals(ellmer::chat_google_gemini))) {
    credentials <- if (!is.null(api_key)) {
      function() list("x-goog-api-key" = api_key)
    }
    chat <- ellmer::chat_google_gemini(
      credentials = credentials,
      model = skeleton$model
    )
  } else {
    chat <- ellmer::chat_google_gemini(
      api_key = api_key,
      model = skeleton$model
    )
  }

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_ollama <- function(skeleton, all_turns) {
  chat <- ellmer::chat_ollama(
    base_url = Sys.getenv("OLLAMA_HOST", unset = "http://localhost:11434"),
    model = skeleton$model
  )

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_anthropic <- function(skeleton, all_turns) {
  chat <- ellmer::chat_anthropic(
    model = skeleton$model
  )

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_perplexity <- function(skeleton, all_turns) {
  chat <- ellmer::chat_perplexity(
    model = skeleton$model
  )

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_huggingface <- function(skeleton, all_turns) {
  # huggingface API is not compatible with system prompts
  skeleton$history <- skeleton$history |>
    purrr::discard(~.x$role == "system")

  cli::cli_alert_warning(
    "Discarding system propmt because of incompatibility with Huggingface API"
  )

  chat <- ellmer::chat_huggingface(
    api_key = skeleton$api_key,
    model = skeleton$model
  )

  chat$set_turns(history_to_turns_list(skeleton$history))
}

#' @export
ellmer_chat.gptstudio_request_cohere <- function(skeleton, all_turns) {
  chat <- ellmer::chat_openai(
    base_url = "https://api.cohere.ai/compatibility/v1",
    api_key = skeleton$api_key,
    model = skeleton$model,
    api_args = list(
      stream_options = NULL # the Cohere API doesn't support this options
    )
  )

  chat$set_turns(all_turns)
}

#' @export
ellmer_chat.gptstudio_request_azure_openai <- function(skeleton, all_turns) {
  # Extract Azure-specific configuration from skeleton
  endpoint <- skeleton$extras$extras$endpoint
  deployment_id <- skeleton$extras$extras$deployment_name
  api_version <- skeleton$extras$extras$api_version %||% "2024-10-21"

  chat <- ellmer::chat_azure_openai(
    endpoint = endpoint,
    deployment_id = deployment_id,
    api_version = api_version,
    api_key = skeleton$api_key,
    credentials = skeleton$credentials
  )

  chat$set_turns(all_turns)
}
