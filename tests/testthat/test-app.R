test_that("build_history_options() isolates hosted mode from local disk", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.history_dir = tmp_dir)

  local_opt <- build_history_options(mode = "local")
  expect_true(is.list(local_opt))
  expect_equal(local_opt$scope, "local")

  hosted_default <- build_history_options(mode = "hosted")
  expect_false(hosted_default)

  custom_store <- shinychat::FileConversationStore$new(dir = tmp_dir)
  hosted_with_store <- build_history_options(mode = "hosted", store = custom_store)
  expect_true(is.list(hosted_with_store))
  expect_true(is.function(hosted_with_store$scope))
  expect_equal(hosted_with_store$scope(list(user = "alice", token = "tok1")), "alice")
  expect_equal(hosted_with_store$scope(list(user = NULL, token = "tok1")), "tok1")
})

test_that("build_provider_choices() prioritizes configured providers and respects allowed_models", {
  withr::local_envvar(
    OPENAI_API_KEY = "sk-test",
    ANTHROPIC_API_KEY = "",
    GOOGLE_API_KEY = "",
    GEMINI_API_KEY = ""
  )

  choices <- build_provider_choices(
    allowed_models = list(openai = "gpt-4.1-mini", anthropic = "claude-sonnet-4-5"),
    check_local = FALSE
  )

  expect_named(choices, c("Configured", "Other Providers"))
  expect_equal(unlist(choices$Configured, use.names = FALSE), "openai")
  expect_equal(unlist(choices$`Other Providers`, use.names = FALSE), "anthropic")
  # Single-element optgroups are wrapped in list() for Shiny selectInput()
  expect_true(is.list(choices$Configured))
  expect_true(is.list(choices$`Other Providers`))
})

test_that("config.yml allowed_models for one provider does not hide other providers", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir, gptstudio.allowed_models = NULL)
  withr::local_envvar(
    GPTSTUDIO_ALLOWED_MODELS = "",
    OPENAI_API_KEY = "sk-test",
    ANTHROPIC_API_KEY = "ant-test"
  )

  set_allowed_models("openai", "gpt-4.1-mini", check_available = FALSE)
  choices <- build_provider_choices(check_local = FALSE)
  configured_vals <- unlist(choices$Configured, use.names = FALSE)
  expect_contains(configured_vals, c("openai", "anthropic"))
})

test_that("gptstudio_app() returns a shiny.appobj and validates arguments", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.history_dir = file.path(tmp_dir, "history"),
    gptstudio.legacy_history_file = file.path(tmp_dir, "conversation_history.json")
  )

  app_local <- gptstudio_app(mode = "local")
  expect_s3_class(app_local, "shiny.appobj")

  app_hosted <- gptstudio_app(mode = "hosted")
  expect_s3_class(app_hosted, "shiny.appobj")

  expect_error(gptstudio_app(client = "not-a-chat"), "ellmer::Chat")
  expect_error(gptstudio_app(on_turn = "not-a-fn"), "function")
})

test_that("gptstudio_run_chat_app() deprecates code_theme_url cleanly", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.history_dir = file.path(tmp_dir, "history"),
    gptstudio.legacy_history_file = file.path(tmp_dir, "conversation_history.json")
  )

  expect_warning(
    app <- gptstudio_run_chat_app(
      code_theme_url = "https://example.com/theme.css",
      mode = "hosted"
    ),
    class = "lifecycle_warning_deprecated"
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("format_usage_summary() formats token and cost output cleanly", {
  fake_client <- list(
    get_tokens = function() data.frame(input = c(100, 50), output = c(25, 25)),
    get_cost = function() 0.0042
  )
  expect_equal(
    format_usage_summary(fake_client),
    "Session tokens: 150 in / 50 out \u00b7 Est. cost: $0.0042"
  )

  empty_client <- list(
    get_tokens = function() data.frame(input = numeric(), output = numeric()),
    get_cost = function() 0
  )
  expect_equal(format_usage_summary(empty_client), "")
})

test_that("mod_settings_server() saves in local mode and stays session-only in hosted", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.code_style = "no preference",
    gptstudio.language = "en"
  )

  # Hosted mode: updates reactive values but NEVER writes config.yml
  shiny::testServer(
    mod_settings_server,
    args = list(mode = "hosted"),
    {
      session$setInputs(
        task = "coding", style = "no preference", skill = "beginner",
        custom_prompt = "", audio_input = FALSE, language = "en"
      )
      session$setInputs(style = "tidyverse", language = "es", audio_input = TRUE)
      expect_equal(session$returned$style, "tidyverse")
      expect_equal(session$returned$language, "es")
      expect_true(session$returned$audio_input)
      expect_false(file.exists(file.path(tmp_dir, "config.yml")))
    }
  )

  # Local mode: persists style, language, and audio_input while preserving allowed_models
  set_allowed_models("openai", "gpt-4.1-mini", check_available = FALSE)
  shiny::testServer(
    mod_settings_server,
    args = list(mode = "local"),
    {
      session$setInputs(
        task = "coding", style = "no preference", skill = "beginner",
        custom_prompt = "", audio_input = FALSE, language = "en",
        use_project_instructions = TRUE
      )
      session$setInputs(style = "base", language = "de", audio_input = TRUE)
      cfg <- read_user_config_file()
      expect_equal(cfg$code_style, "base")
      expect_equal(cfg$language, "de")
      expect_true(cfg$audio_input)
      expect_equal(unlist(cfg$allowed_models$openai), "gpt-4.1-mini")
    }
  )
})
