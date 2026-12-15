test_that("parse_data_uri correctly parses valid data URIs", {
  uri1 <- "data:text/plain;base64,SGVsbG8gV29ybGQ="
  result1 <- parse_data_uri(uri1)
  expect_equal(result1$mime_type, "text/plain")
  expect_equal(result1$data, charToRaw("Hello World"))

  uri2 <- paste0(
    "data:image/png;base64,",
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg=="
  )
  result2 <- parse_data_uri(uri2)
  expect_equal(result2$mime_type, "image/png")
  expect_true(length(result2$data) > 0)

  uri3 <- "data:audio/mp3;base64,AAAAHGZ0eXBNNEEgAAAAAE00QSBtcDQyaXNvbQ"
  result3 <- parse_data_uri(uri3)
  expect_equal(result3$mime_type, "audio/mp3")
  expect_true(length(result3$data) > 0)
})

test_that("parse_data_uri handles invalid inputs and edge cases", {
  expect_error(parse_data_uri("not a data uri"), "Invalid data URI format")
  expect_error(parse_data_uri(""), "Invalid data URI format")
  expect_error(parse_data_uri(NULL), "Invalid input: data_uri must be a single character string")
  expect_error(parse_data_uri(123), "Invalid input: data_uri must be a single character string")
  expect_error(
    parse_data_uri(c("data:text/plain;base64,SGVsbG8=", "data:text/plain;base64,V29ybGQ=")),
    "Invalid input: data_uri must be a single character string"
  )

  uri_empty <- "data:text/plain;base64,"
  res_empty <- parse_data_uri(uri_empty)
  expect_equal(res_empty$mime_type, "text/plain")
  expect_equal(res_empty$data, raw(0))
})

test_that("mime_to_audio_ext maps browser audio MIME types cleanly", {
  expect_equal(mime_to_audio_ext("audio/webm;codecs=opus"), ".webm")
  expect_equal(mime_to_audio_ext("audio/mp4"), ".mp4")
  expect_equal(mime_to_audio_ext("audio/wav"), ".wav")
  expect_equal(mime_to_audio_ext("audio/unknown"), ".webm")
})

test_that("transcription requests use the current default and preserve overrides", {
  withr::local_options(gptstudio.transcription_model = NULL)
  audio_path <- withr::local_tempfile(fileext = ".webm")
  writeBin(charToRaw("audio"), audio_path)

  request_model <- function(...) {
    req <- build_transcription_request(audio_path, api_key = "sk-fake", ...)
    req$body$data$model
  }
  expect_identical(request_model(), "gpt-transcribe")
  withr::local_options(gptstudio.transcription_model = "option-model")
  expect_identical(request_model(), "option-model")
  expect_identical(request_model(model = "custom-transcriber"), "custom-transcriber")
})

test_that("transcribe_audio sends WebM directly without ffmpeg and respects base_url", {
  withr::local_options(gptstudio.transcription_model = NULL)
  captured_req <- NULL

  local_mocked_bindings(
    req_perform = function(req) {
      captured_req <<- req
      httr2::response(status_code = 200L, body = charToRaw("hello from voice"))
    },
    .package = "httr2"
  )

  res <- transcribe_audio(
    audio_input = "data:audio/webm;base64,SGVsbG8=",
    api_key = "sk-fake",
    base_url = "https://custom.openai.example/v1"
  )

  expect_equal(res, "hello from voice")
  expect_equal(captured_req$url, "https://custom.openai.example/v1/audio/transcriptions")
  expect_equal(captured_req$body$data$model, "gpt-transcribe")
  expect_equal(captured_req$body$data$response_format, "text")
  expect_match(captured_req$body$data$file$path, "\\.webm$")
  # Temp file cleaned up via on.exit()
  expect_false(file.exists(captured_req$body$data$file$path))
})

test_that("transcribe_audio errors cleanly when API key is missing", {
  expect_error(
    transcribe_audio("data:audio/webm;base64,SGVsbG8=", api_key = ""),
    "OPENAI_API_KEY"
  )
})

test_that("transcribe_audio_async cleans up temp recording on synchronous setup failure", {
  before_files <- list.files(tempdir(), pattern = "\\.webm$", full.names = TRUE)

  expect_error(
    transcribe_audio_async("data:audio/webm;base64,SGVsbG8=", api_key = ""),
    "OPENAI_API_KEY"
  )

  after_files <- list.files(tempdir(), pattern = "\\.webm$", full.names = TRUE)
  expect_equal(setdiff(after_files, before_files), character())
})

test_that("transcribe_audio_async keeps recording during upload and removes it on settle", {
  skip_if_not_installed("promises")
  skip_if_not_installed("later")

  withr::local_options(gptstudio.transcription_model = NULL)

  # Case 1: promise fulfillment
  captured_path <- NULL
  captured_model <- NULL
  resolve_fn <- NULL
  local_mocked_bindings(
    req_perform_promise = function(req) {
      captured_path <<- req$body$data$file$path
      captured_model <<- req$body$data$model
      promises::promise(function(resolve, reject) {
        resolve_fn <<- resolve
      })
    },
    .package = "httr2"
  )

  p <- transcribe_audio_async(
    audio_input = "data:audio/webm;base64,SGVsbG8=",
    api_key = "sk-fake"
  )
  expect_true(inherits(p, "promise"))
  expect_true(file.exists(captured_path))
  expect_equal(captured_model, "gpt-transcribe")

  transcript <- NULL
  promises::then(p, function(val) {
    transcript <<- val
  })
  resolve_fn(httr2::response(status_code = 200L, body = charToRaw("async voice")))
  while (!later::loop_empty()) {
    later::run_now()
  }

  expect_equal(transcript, "async voice")
  expect_false(file.exists(captured_path))

  # Case 2: promise rejection
  captured_err_path <- NULL
  reject_fn <- NULL
  local_mocked_bindings(
    req_perform_promise = function(req) {
      captured_err_path <<- req$body$data$file$path
      promises::promise(function(resolve, reject) {
        reject_fn <<- reject
      })
    },
    .package = "httr2"
  )

  p_err <- transcribe_audio_async(
    audio_input = "data:audio/webm;base64,SGVsbG8=",
    api_key = "sk-fake"
  )
  expect_true(file.exists(captured_err_path))

  caught_err <- NULL
  promises::catch(p_err, function(err) {
    caught_err <<- conditionMessage(err)
  })
  reject_fn(simpleError("upload failed"))
  while (!later::loop_empty()) {
    later::run_now()
  }

  expect_equal(caught_err, "upload failed")
  expect_false(file.exists(captured_err_path))
})
