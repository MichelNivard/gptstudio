#' Chat Interface for gptstudio
#'
#' Internal programmatic helper that creates a stateful `{ellmer}` client,
#' optionally hydrates prior turns, and returns the model response.
#'
#' @noRd
chat <- function(prompt,
                 service = getOption("gptstudio.service", "openai"),
                 history = list(list(role = "system", content = "You are an R chat assistant")),
                 stream = FALSE,
                 model = saved_model_for_service(service) %||% provider_default_model(service),
                 skill = getOption("gptstudio.skill"),
                 style = getOption("gptstudio.code_style", "no preference"),
                 task = getOption("gptstudio.task", "coding"),
                 custom_prompt = NULL,
                 process_response = FALSE,
                 session = NULL,
                 ...) {
  prepared <- prepare_chat_history(
    history = history %||% list(),
    style = style,
    skill = skill,
    task = task,
    custom_prompt = custom_prompt
  )

  system_msgs <- purrr::keep(prepared, ~ identical(.x$role, "system"))
  system_prompt <- if (length(system_msgs) > 0L) {
    paste(purrr::map_chr(system_msgs, "content"), collapse = "\n\n")
  } else {
    NULL
  }

  non_system <- purrr::discard(prepared, ~ identical(.x$role, "system"))

  client <- create_ellmer_client(
    service = service,
    model = model,
    system_prompt = system_prompt,
    ...
  )

  if (length(non_system) > 0L) {
    client$set_turns(history_to_ellmer_turns(non_system))
  }

  response <- client$chat(prompt)

  if (!isTRUE(process_response)) {
    return(response)
  }

  updated_history <- chat_history_append(
    history = prepared,
    role = "user",
    name = "user_message",
    content = prompt
  ) |>
    chat_history_append(
      role = "assistant",
      name = "assistant",
      content = response
    )

  list(
    service = normalize_service_name(service),
    model = model,
    history = updated_history,
    response = response,
    client = client
  )
}

chat_history_append <- function(history, role, content, name = NULL) {
  new_message <- purrr::compact(list(
    role = role,
    content = content,
    name = name
  ))
  c(history, list(new_message))
}

history_to_ellmer_turns <- function(history) {
  purrr::compact(purrr::map(history, function(msg) {
    role <- msg$role %||% "user"
    content <- as.character(msg$content %||% "")
    contents <- list(ellmer::ContentText(content))

    switch(
      role,
      user = ellmer::UserTurn(contents = contents),
      assistant = ellmer::AssistantTurn(contents = contents),
      system = ellmer::SystemTurn(contents = contents),
      NULL
    )
  }))
}
