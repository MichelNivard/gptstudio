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

make_offline_test_client <- function(provider_id,
                                     model_id,
                                     system_prompt = NULL,
                                     on_stream = NULL) {
  state <- new.env(parent = emptyenv())
  state$turns <- list()
  state$system_prompt <- system_prompt
  state$tools <- list()

  client <- new.env(parent = emptyenv())
  client$provider_id <- provider_id
  client$model_id <- model_id
  client$get_turns <- function(...) state$turns
  client$set_turns <- function(value) {
    state$turns <- value %||% list()
    invisible(client)
  }
  client$get_system_prompt <- function() state$system_prompt
  client$set_system_prompt <- function(value) {
    state$system_prompt <- value
    invisible(client)
  }
  client$get_tools <- function() state$tools
  client$set_tools <- function(tools) {
    state$tools <- tools %||% list()
    invisible(client)
  }
  client$get_model <- function() model_id
  client$get_tokens <- function(...) {
    data.frame(input = integer(), output = integer(), stringsAsFactors = FALSE)
  }
  client$get_cost <- function(...) 0
  client$last_turn <- function(...) NULL
  client$stream_async <- function(...) {
    if (is.function(on_stream)) {
      on_stream(provider_id = provider_id, model_id = model_id, ...)
    }
    paste0("offline reply from ", provider_id, ":", model_id)
  }
  client$clone <- function(...) {
    cloned <- make_offline_test_client(
      provider_id = provider_id,
      model_id = model_id,
      system_prompt = state$system_prompt,
      on_stream = on_stream
    )
    cloned$set_turns(state$turns)
    cloned$set_tools(state$tools)
    cloned
  }

  structure(client, class = "Chat")
}

test_that("startup waits for a local model and keeps an offline saved model", {
  withr::local_envvar(GPTSTUDIO_ALLOWED_MODELS = "", OLLAMA_HOST = "http://localhost:11434")
  withr::local_options(
    gptstudio.config_dir = withr::local_tempdir(),
    gptstudio.service = "ollama",
    gptstudio.model = NULL,
    gptstudio.allowed_models = NULL
  )
  local_mocked_bindings(
    get_available_models = function(service, ...) {
      if (service == "ollama") "local-model" else stop("Offline")
    },
    create_ellmer_client = function(service, model, system_prompt, ...) {
      make_offline_test_client(service, model, system_prompt)
    }
  )

  srv <- function(input, output, session) {
    chat_obj <- gptstudio_app_server(input, output, session, mode = "hosted", allow_tools = FALSE)
  }
  shiny::testServer(srv, {
    expect_s3_class(chat_obj$client, "gptstudio_unconfigured_chat")
    session$setInputs(service = "ollama")
    expect_identical(chat_obj$client$get_model(), "local-model")
  })

  withr::local_envvar(OPENAI_API_KEY = "sk-test")
  withr::local_options(gptstudio.service = "openai", gptstudio.model = "my-saved-model")
  shiny::testServer(srv, {
    session$setInputs(service = "openai")
    expect_identical(chat_obj$client$get_model(), "my-saved-model")
  })
})

test_that("failed provider setup blocks outbound requests and recovers on valid switch", {
  http_calls <- 0L
  recovered_turns <- character()

  local_mocked_bindings(
    req_perform = function(...) {
      http_calls <<- http_calls + 1L
      stop("Unexpected outbound HTTP request")
    },
    req_perform_promise = function(...) {
      http_calls <<- http_calls + 1L
      stop("Unexpected outbound async HTTP request")
    },
    .package = "httr2"
  )

  local_mocked_bindings(
    get_available_models = function(service, ...) {
      if (identical(service, "anthropic")) "claude-sonnet-4-5" else "gpt-4.1-mini"
    },
    create_ellmer_client = function(service, model = NULL, system_prompt = NULL, ...) {
      if (identical(service, "openai")) {
        stop("OPENAI_API_KEY is missing")
      }
      make_offline_test_client(
        provider_id = service,
        model_id = model,
        system_prompt = system_prompt,
        on_stream = function(provider_id, ...) {
          recovered_turns <<- c(recovered_turns, provider_id)
        }
      )
    }
  )

  withr::local_options(gptstudio.service = "openai", gptstudio.model = "gpt-4.1-mini")
  withr::local_envvar(OPENAI_API_KEY = "sk-test", ANTHROPIC_API_KEY = "ant-test")

  srv <- function(input, output, session) {
    chat_obj <- gptstudio_app_server(
      input = input,
      output = output,
      session = session,
      mode = "hosted",
      allow_tools = FALSE
    )
    invisible(chat_obj)
  }

  shiny::testServer(srv, {
    expect_s3_class(chat_obj$client, "gptstudio_unconfigured_chat")
    expect_s3_class(chat_obj$client, "Chat")

    suppressWarnings(session$setInputs(chat_user_input = list("secret prompt")))
    later::run_now()

    expect_equal(http_calls, 0L)
    expect_equal(chat_obj$status(), "idle")
    expect_match(
      conditionMessage(chat_obj$last_error()),
      "disabled|provider setup",
      ignore.case = TRUE
    )

    # Session remains recoverable when selecting a working provider
    session$setInputs(service = "anthropic")
    expect_equal(chat_obj$client$provider_id, "anthropic")
    expect_equal(chat_obj$client$get_model(), "claude-sonnet-4-5")

    session$setInputs(chat_user_input = list("after recovery"))
    later::run_now()
    expect_equal(recovered_turns, "anthropic")
    expect_equal(http_calls, 0L)
  })
})

test_that("allowed_models is enforced server-side at startup and on switch", {
  created_pairs <- character()

  local_mocked_bindings(
    get_available_models = function(service, ...) {
      if (identical(service, "openai")) {
        c("gpt-4.1-mini", "gpt-4o")
      } else {
        c("claude-sonnet-4-5")
      }
    },
    create_ellmer_client = function(service, model = NULL, system_prompt = NULL, ...) {
      created_pairs <<- c(created_pairs, paste0(service, ":", model))
      make_offline_test_client(service, model, system_prompt = system_prompt)
    }
  )

  withr::local_options(gptstudio.service = "openai", gptstudio.model = "gpt-4o")
  withr::local_envvar(OPENAI_API_KEY = "sk-test", ANTHROPIC_API_KEY = "ant-test")

  srv <- function(input, output, session) {
    chat_obj <- gptstudio_app_server(
      input = input,
      output = output,
      session = session,
      mode = "hosted",
      allow_tools = FALSE,
      allowed_models = list(openai = "gpt-4.1-mini")
    )
    invisible(chat_obj)
  }

  shiny::testServer(srv, {
    # Startup rejects disallowed saved default gpt-4o
    expect_equal(chat_obj$client$provider_id, "openai")
    expect_equal(chat_obj$client$get_model(), "gpt-4.1-mini")
    expect_equal(created_pairs, "openai:gpt-4.1-mini")

    # Initialize inputs, then submit a disallowed model and disallowed provider
    session$setInputs(service = "openai", model = "gpt-4.1-mini")
    session$setInputs(model = "gpt-4o")
    expect_equal(chat_obj$client$get_model(), "gpt-4.1-mini")
    expect_false("openai:gpt-4o" %in% created_pairs)

    session$setInputs(service = "anthropic", model = "claude-sonnet-4-5")
    expect_equal(chat_obj$client$provider_id, "openai")
    expect_equal(chat_obj$client$get_model(), "gpt-4.1-mini")
    expect_false(any(grepl("^anthropic:", created_pairs)))

    footer_html <- as.character(output$usage_footer$html)
    expect_match(footer_html, "gpt-4\\.1-mini")
    expect_no_match(footer_html, "gpt-4o")
  })
})

test_that("preconfigured client preserves its system prompt across startup and settings", {
  custom_prompt <- "You are a strict SQL reviewer. Only answer in SQL."
  custom_client <- make_offline_test_client(
    provider_id = "custom",
    model_id = "sql-model",
    system_prompt = custom_prompt
  )

  srv <- function(input, output, session) {
    chat_obj <- gptstudio_app_server(
      input = input,
      output = output,
      session = session,
      client = custom_client,
      mode = "hosted",
      allow_tools = FALSE
    )
    invisible(chat_obj)
  }

  shiny::testServer(srv, {
    # Initial delivery of default Settings inputs must not overwrite client prompt
    session$setInputs(
      `settings-task` = "coding",
      `settings-style` = "no preference",
      `settings-skill` = "beginner",
      `settings-custom_prompt` = "",
      `settings-audio_input` = FALSE,
      `settings-language` = "en"
    )
    expect_equal(chat_obj$client$get_system_prompt(), custom_prompt)
    expect_equal(custom_client$get_system_prompt(), custom_prompt)

    # Unrelated setting changes must also preserve the preconfigured prompt
    session$setInputs(`settings-audio_input` = TRUE, `settings-language` = "es")
    expect_equal(chat_obj$client$get_system_prompt(), custom_prompt)
  })
})

test_that("provider switch with identical model ID swaps active client and handles failure", {
  turn_providers <- character()

  local_mocked_bindings(
    get_available_models = function(service, ...) {
      if (identical(service, "anthropic")) {
        "claude-sonnet-5-5"
      } else {
        "gpt-6-luna"
      }
    },
    create_ellmer_client = function(service, model = NULL, system_prompt = NULL, ...) {
      if (identical(service, "anthropic")) {
        stop("Anthropic credentials missing")
      }
      make_offline_test_client(
        provider_id = service,
        model_id = model,
        system_prompt = system_prompt,
        on_stream = function(provider_id, ...) {
          turn_providers <<- c(turn_providers, provider_id)
        }
      )
    }
  )

  withr::local_options(gptstudio.service = "openai", gptstudio.model = "gpt-6-luna")
  withr::local_envvar(
    OPENAI_API_KEY = "sk-test",
    ANTHROPIC_API_KEY = ""
  )

  srv <- function(input, output, session) {
    chat_obj <- gptstudio_app_server(
      input = input,
      output = output,
      session = session,
      mode = "hosted",
      allow_tools = FALSE
    )
    invisible(chat_obj)
  }

  shiny::testServer(srv, {
    session$setInputs(service = "openai", model = "gpt-6-luna")
    expect_equal(chat_obj$client$provider_id, "openai")
    expect_match(as.character(output$usage_footer$html), "OpenAI.*gpt-6-luna")

    # Switch provider while keeping the exact same model ID
    session$setInputs(service = "openai_compatible")
    expect_equal(chat_obj$client$provider_id, "openai_compatible")
    expect_equal(chat_obj$client$get_model(), "gpt-6-luna")
    expect_match(as.character(output$usage_footer$html), "OpenAI-Compatible.*gpt-6-luna")

    session$setInputs(chat_user_input = list("hello gateway"))
    later::run_now()
    expect_equal(turn_providers, "openai_compatible")

    # Failed switch leaves active client and footer unchanged
    session$setInputs(service = "anthropic")
    expect_equal(chat_obj$client$provider_id, "openai_compatible")
    expect_match(as.character(output$usage_footer$html), "OpenAI-Compatible.*gpt-6-luna")
    expect_no_match(as.character(output$usage_footer$html), "Anthropic")
  })
})
