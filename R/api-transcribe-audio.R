#' Parse a Data URI
#'
#' Parses a base64-encoded data URI and returns its MIME type and raw binary
#' payload.
#'
#' @param data_uri A single character string in `data:<mime>;base64,<data>`
#'   format.
#'
#' @return A list with elements `mime_type` and `data` (raw vector).
#' @noRd
parse_data_uri <- function(data_uri) {
  if (is.null(data_uri) || !is.character(data_uri) || length(data_uri) != 1L) {
    cli::cli_abort("Invalid input: data_uri must be a single character string")
  }

  match <- regexec("^data:(.+);base64,(.*)$", data_uri)
  if (match[[1L]][1L] == -1L) {
    cli::cli_abort("Invalid data URI format")
  }
  groups <- regmatches(data_uri, match)[[1L]]
  mime_type <- groups[2L]
  b64data <- groups[3L]

  padding <- nchar(b64data) %% 4L
  if (padding > 0L) {
    b64data <- paste0(b64data, strrep("=", 4L - padding))
  }
  list(mime_type = mime_type, data = jsonlite::base64_dec(b64data))
}

mime_to_audio_ext <- function(mime_type) {
  clean <- tolower(sub(";.*$", "", trimws(mime_type %||% "")))
  switch(
    clean,
    "audio/webm" = ".webm",
    "audio/ogg" = ".ogg",
    "audio/wav" = ".wav",
    "audio/x-wav" = ".wav",
    "audio/mpeg" = ".mp3",
    "audio/mp3" = ".mp3",
    "audio/mp4" = ".mp4",
    "audio/m4a" = ".m4a",
    "audio/flac" = ".flac",
    ".webm"
  )
}

build_transcription_request <- function(audio_path,
                                        api_key = Sys.getenv("OPENAI_API_KEY"),
                                        model = getOption(
                                          "gptstudio.transcription_model",
                                          "gpt-4o-mini-transcribe"
                                        ),
                                        base_url = get_openai_base_url()) {
  if (!rlang::is_scalar_character(api_key) || !nzchar(api_key)) {
    cli::cli_abort(
      "An OpenAI API key ({.envvar OPENAI_API_KEY}) is required for audio transcription."
    )
  }

  httr2::request(base_url) |>
    httr2::req_url_path_append("audio", "transcriptions") |>
    httr2::req_auth_bearer_token(api_key) |>
    httr2::req_body_multipart(
      file = structure(
        list(path = audio_path, type = NULL, name = basename(audio_path)),
        class = "form_file"
      ),
      model = model,
      response_format = "text"
    )
}

#' Transcribe Audio from Data URI Using OpenAI's Transcription API
#'
#' Decodes a base64 audio data URI (such as `audio/webm` recorded by
#' [input_audio_clip()]) and sends it directly to the configured OpenAI
#' `/audio/transcriptions` endpoint—no `ffmpeg` installation is required for
#' standard browser formats (`webm`, `mp4`, `mp3`, `wav`, `ogg`).
#'
#' @param audio_input A single character string containing the audio data URI.
#' @param api_key Your OpenAI (or OpenAI-compatible) API key. Defaults to
#'   `Sys.getenv("OPENAI_API_KEY")`.
#' @param model Transcription model ID. Defaults to
#'   `getOption("gptstudio.transcription_model", "gpt-4o-mini-transcribe")`.
#' @param base_url Base API URL. Defaults to `getOption("gptstudio.openai_url")`
#'   or `OPENAI_API_URL` (`"https://api.openai.com/v1"`).
#'
#' @return A character string containing the transcribed text (returned
#'   invisibly).
#'
#' @export
#'
#' @examples
#' \dontrun{
#' audio_uri <- "data:audio/webm;base64,SGVsbG8gV29ybGQ="
#' transcription <- transcribe_audio(audio_uri)
#' }
transcribe_audio <- function(audio_input,
                             api_key = Sys.getenv("OPENAI_API_KEY"),
                             model = getOption(
                               "gptstudio.transcription_model",
                               "gpt-4o-mini-transcribe"
                             ),
                             base_url = get_openai_base_url()) {
  parsed <- parse_data_uri(audio_input)
  ext <- mime_to_audio_ext(parsed$mime_type)

  temp_audio <- tempfile(fileext = ext)
  on.exit(unlink(temp_audio), add = TRUE)
  writeBin(parsed$data, temp_audio)

  req <- build_transcription_request(
    audio_path = temp_audio,
    api_key = api_key,
    model = model,
    base_url = base_url
  )

  resp <- httr2::req_perform(req)
  if (httr2::resp_is_error(resp)) {
    cli::cli_abort("Audio transcription failed: {httr2::resp_status_desc(resp)}")
  }

  invisible(httr2::resp_body_string(resp))
}

transcribe_audio_async <- function(audio_input,
                                   api_key = Sys.getenv("OPENAI_API_KEY"),
                                   model = getOption(
                                     "gptstudio.transcription_model",
                                     "gpt-4o-mini-transcribe"
                                   ),
                                   base_url = get_openai_base_url()) {
  parsed <- parse_data_uri(audio_input)
  ext <- mime_to_audio_ext(parsed$mime_type)

  temp_audio <- tempfile(fileext = ext)
  cleanup_needed <- TRUE
  on.exit(
    if (isTRUE(cleanup_needed)) unlink(temp_audio),
    add = TRUE
  )
  writeBin(parsed$data, temp_audio)

  req <- build_transcription_request(
    audio_path = temp_audio,
    api_key = api_key,
    model = model,
    base_url = base_url
  )

  if (rlang::is_installed("promises")) {
    p <- httr2::req_perform_promise(req)
    p <- promises::finally(
      promises::then(p, function(resp) {
        if (httr2::resp_is_error(resp)) {
          cli::cli_abort("Audio transcription failed: {httr2::resp_status_desc(resp)}")
        }
        httr2::resp_body_string(resp)
      }),
      function() unlink(temp_audio)
    )
    cleanup_needed <- FALSE
    return(p)
  }

  resp <- httr2::req_perform(req)
  if (httr2::resp_is_error(resp)) {
    cli::cli_abort("Audio transcription failed: {httr2::resp_status_desc(resp)}")
  }
  httr2::resp_body_string(resp)
}
