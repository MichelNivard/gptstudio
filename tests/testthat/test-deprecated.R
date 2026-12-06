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

test_that("ellmer_chat() honors skeleton credentials over env vars for OpenAI and Google", {
  withr::local_options(gptstudio.openai_url = "https://api.openai.com/v1")
  withr::local_envvar(
    OPENAI_API_KEY = "env-openai-key",
    GOOGLE_API_KEY = "env-google-key",
    GEMINI_API_KEY = "env-gemini-key"
  )

  openai_skeleton <- structure(
    list(model = "gpt-4.1-mini", api_key = "skeleton-openai-key"),
    class = c("gptstudio_request_openai", "gptstudio_request_skeleton")
  )
  expect_warning(
    openai_chat <- ellmer_chat(openai_skeleton),
    class = "lifecycle_warning_deprecated"
  )
  expect_equal(openai_chat$get_provider()@credentials(), "skeleton-openai-key")

  google_skeleton <- structure(
    list(model = "gemini-2.5-flash", api_key = "skeleton-google-key"),
    class = c("gptstudio_request_google", "gptstudio_request_skeleton")
  )
  expect_warning(
    google_chat <- ellmer_chat(google_skeleton),
    class = "lifecycle_warning_deprecated"
  )
  expect_equal(google_chat$get_provider()@credentials(), "skeleton-google-key")
})

test_that("create_completion_azure_openai() preserves legacy Azure response structure", {
  raw_azure_json <- list(
    id = "chatcmpl-123",
    object = "chat.completion",
    model = "dep",
    choices = list(
      list(
        index = 0L,
        message = list(role = "assistant", content = "echo: hello"),
        finish_reason = "stop"
      )
    ),
    usage = list(prompt_tokens = 12L, completion_tokens = 5L, total_tokens = 17L)
  )
  fake_turn <- ellmer::AssistantTurn(
    contents = list(ellmer::ContentText("echo: hello")),
    json = raw_azure_json,
    tokens = c(12L, 5L, 0L)
  )

  local_mocked_bindings(
    chat_azure_openai = function(...) {
      list(
        chat = function(prompt) paste("echo:", prompt),
        last_turn = function() fake_turn
      )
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
  expect_equal(res$id, "chatcmpl-123")
  expect_equal(res$choices[[1]]$message$content, "echo: hello")
  expect_equal(res$usage$prompt_tokens, 12L)
  expect_equal(res$usage$completion_tokens, 5L)
  expect_equal(res$usage$total_tokens, 17L)
})

test_that("create_completion_azure_openai() reconstructs choices and usage without raw json", {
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
  expect_equal(res$choices[[1]]$message$content, "echo: hello")
  expect_named(res$usage, c("prompt_tokens", "completion_tokens", "total_tokens"))
})
