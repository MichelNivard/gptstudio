test_that("chat history uses the role-specific ellmer constructors", {
  if ("UserTurn" %in% getNamespaceExports("ellmer")) {
    original_turn <- ellmer::Turn
    # Model ellmer versions where Turn() no longer has a role argument.
    local_mocked_bindings(
      Turn = function(contents = list()) original_turn(contents = contents),
      .package = "ellmer"
    )
  }

  turns <- history_to_turns_list(list(
    list(role = "system", content = "System fixture"),
    list(role = "user", content = "User fixture"),
    list(role = "assistant", content = "Assistant fixture")
  ))

  expect_identical(
    vapply(turns, ellmer::contents_text, character(1)),
    c("System fixture", "User fixture", "Assistant fixture")
  )
  if ("UserTurn" %in% getNamespaceExports("ellmer")) {
    expect_s3_class(turns[[1]], "ellmer::SystemTurn")
    expect_s3_class(turns[[2]], "ellmer::UserTurn")
    expect_s3_class(turns[[3]], "ellmer::AssistantTurn")
  }
})

test_that("Gemini uses its configured key without a deprecation warning", {
  withr::local_options(
    gptstudio.read_docs = FALSE,
    lifecycle_verbosity = "warning"
  )
  withr::local_envvar(c(
    GOOGLE_API_KEY = "ambient-fixture-key",
    GEMINI_API_KEY = "ambient-fixture-key"
  ))
  skeleton <- structure(
    list(
      api_key = "explicit-fixture-key",
      model = "gemini-2.5-flash",
      prompt = "User fixture",
      history = list(list(role = "system", content = "System fixture")),
      stream = FALSE
    ),
    class = c("gptstudio_request_google", "gptstudio_request_skeleton")
  )
  recorded <- new.env(parent = emptyenv())
  perform <- function() {
    httr2::with_mocked_responses(
      function(req) {
        recorded$header_names <- names(req$headers)
        if ("req_get_headers" %in% getNamespaceExports("httr2")) {
          recorded$key <- httr2::req_get_headers(
            req,
            redacted = "reveal"
          )[["x-goog-api-key"]]
        }
        rlang::abort(
          "Intercepted Gemini fixture request.",
          class = "gptstudio_test_request_intercepted"
        )
      },
      gptstudio_request_perform(skeleton)
    )
  }

  expect_warning(
    expect_error(perform(), class = "gptstudio_test_request_intercepted"),
    NA
  )
  expect_true("x-goog-api-key" %in% recorded$header_names)
  if ("req_get_headers" %in% getNamespaceExports("httr2")) {
    expect_identical(recorded$key, "explicit-fixture-key")
  }
})
