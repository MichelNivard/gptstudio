#' Chat in Source Addin
#'
#' Call this function as an RStudio addin or directly from the R console in
#' Positron / RStudio to send selected text to your configured `{ellmer}` model
#' and insert the response directly in your source file.
#'
#' @export
#'
#' @return Invisibly returns `NULL`.
#'
#' @examples
#' \dontrun{
#' gptstudio_chat_in_source_addin()
#' }
gptstudio_chat_in_source_addin <- function() {
  gptstudio_chat_in_source()
}

gptstudio_chat_in_source <- function(task = NULL, keep_selection = TRUE) {
  selection <- get_selection()
  service <- getOption("gptstudio.service", "openai")
  model <- getOption("gptstudio.model")
  task <- task %||% create_generic_task()

  cli::cli_progress_step(
    msg = "Sending query to {service}...",
    msg_done = "{service} responded",
    spinner = TRUE
  )

  cli::cli_progress_update()

  client <- create_ellmer_client(
    service = service,
    model = model,
    system_prompt = task
  )

  response_text <- client$chat(selection)
  text_to_insert <- as.character(response_text)

  if (isTRUE(keep_selection)) {
    text_to_insert <- c(selection, text_to_insert)
  }

  cli::cli_progress_done()
  insert_text(text_to_insert)
  invisible()
}

create_generic_task <- function() {
  file_ext <- get_file_extension()

  glue::glue(
    "You are an expert on following instructions without making conversation.",
    "Do the task specified in the user's message.",
    "Your response will go directly into an open .{file_ext} file in an IDE",
    "without any post processing.",
    "Output only plain text. Do not output markdown code fences.",
    .sep = " "
  )
}

get_file_extension <- function() {
  rlang::try_fetch(
    {
      doc_path <- rstudioapi::documentPath()
      ext <- tools::file_ext(doc_path)
      if (nzchar(ext)) ext else "R"
    },
    error = function(cnd) {
      cli::cli_alert_warning("Current document is not saved. Assuming .R file extension.")
      "R"
    }
  )
}
