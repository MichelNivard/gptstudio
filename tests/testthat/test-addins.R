test_that("gptstudio_chat_in_source() sends selection with system_prompt and inserts response", {
  captured <- list()
  inserted <- NULL

  local_mocked_bindings(
    get_selection = function() "x <- 1 + 1",
    get_file_extension = function() "R",
    insert_text = function(text) inserted <<- text,
    create_ellmer_client = function(service, model = NULL, system_prompt = NULL, ...) {
      captured$service <<- service
      captured$system_prompt <<- system_prompt
      list(chat = function(prompt) {
        captured$prompt <<- prompt
        "# adds 1 + 1\nx <- 1 + 1"
      })
    }
  )

  withr::local_options(gptstudio.service = "openai", gptstudio.model = "gpt-4.1-mini")

  suppressMessages(gptstudio_comment_code())
  expect_equal(captured$service, "openai")
  expect_equal(captured$prompt, "x <- 1 + 1")
  expect_match(captured$system_prompt, "Add comments")
  expect_equal(inserted, "# adds 1 + 1\nx <- 1 + 1")

  suppressMessages(gptstudio_chat_in_source(task = "Explain", keep_selection = TRUE))
  expect_equal(inserted, c("x <- 1 + 1", "# adds 1 + 1\nx <- 1 + 1"))
})

test_that("get_file_extension() falls back to R when document is unsaved", {
  local_mocked_bindings(
    documentPath = function(...) stop("not saved"),
    .package = "rstudioapi"
  )
  expect_equal(suppressMessages(get_file_extension()), "R")
})
