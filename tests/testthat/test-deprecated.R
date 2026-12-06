test_that("ellmer_chat() emits a lifecycle deprecation warning and delegates", {
  fake_chat <- list(
    set_turns = function(turns) invisible(turns)
  )

  local_mocked_bindings(
    create_ellmer_client = function(service, model = NULL, ...) {
      list(service = service, model = model, set_turns = fake_chat$set_turns)
    }
  )

  skeleton <- structure(
    list(model = "gpt-4.1-mini"),
    class = c("gptstudio_request_openai", "gptstudio_request_skeleton")
  )

  expect_warning(
    res <- ellmer_chat(skeleton),
    class = "lifecycle_warning_deprecated"
  )
  expect_equal(res$service, "openai")
  expect_equal(res$model, "gpt-4.1-mini")
})

test_that("create_completion_azure_openai() emits a lifecycle deprecation warning", {
  local_mocked_bindings(
    chat_azure_openai = function(...) {
      list(chat = function(prompt) paste("echo:", prompt))
    },
    .package = "ellmer"
  )

  expect_warning(
    res <- create_completion_azure_openai(
      prompt = "hello",
      base_url = "https://example.openai.azure.com",
      deployment_name = "dep",
      api_key = "fake-key",
      api_version = "2024-10-21"
    ),
    class = "lifecycle_warning_deprecated"
  )
  expect_equal(res, "echo: hello")
})
