test_that("chat() uses stateful ellmer client with system_prompt and turns", {
  captured <- list()

  fake_client <- list(
    set_turns = function(turns) {
      captured$turns <<- turns
      invisible(NULL)
    },
    chat = function(prompt) {
      captured$prompt <<- prompt
      "2"
    }
  )

  local_mocked_bindings(
    create_ellmer_client = function(service, model = NULL, system_prompt = NULL, ...) {
      captured$service <<- service
      captured$model <<- model
      captured$system_prompt <<- system_prompt
      fake_client
    }
  )

  res <- chat(
    prompt = "What is 1+1?",
    service = "openai",
    model = "gpt-4.1-mini",
    history = list(
      list(role = "user", content = "Hi"),
      list(role = "assistant", content = "Hello!")
    ),
    task = "general",
    process_response = TRUE
  )

  expect_equal(res$response, "2")
  expect_equal(captured$service, "openai")
  expect_equal(captured$model, "gpt-4.1-mini")
  expect_equal(captured$system_prompt, "You are a helpful chat assistant.")
  expect_length(captured$turns, 2L)
  expect_true(inherits(captured$turns[[1L]], "ellmer::UserTurn"))
  expect_true(inherits(captured$turns[[2L]], "ellmer::AssistantTurn"))
})
