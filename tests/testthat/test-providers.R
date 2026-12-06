test_that("get_all_available_services() lists modern ellmer providers", {
  services <- get_all_available_services()
  expect_type(services, "character")
  expect_contains(
    services,
    c("openai", "anthropic", "google_gemini", "azure_openai", "ollama", "aws_bedrock", "databricks")
  )
})

test_that("normalize_service_name() handles canonical names and legacy aliases", {
  expect_equal(normalize_service_name("google"), "google_gemini")
  expect_equal(normalize_service_name("claude"), "anthropic")
  expect_equal(normalize_service_name("azure"), "azure_openai")
  expect_equal(normalize_service_name("bedrock"), "aws_bedrock")
  expect_equal(normalize_service_name("openai"), "openai")
  expect_error(normalize_service_name(""), "non-empty")
  expect_error(get_provider_spec("nonexistent_provider"), "Unknown AI service")
})

test_that("detect_configured_providers() reflects env vars without network calls", {
  withr::local_envvar(
    OPENAI_API_KEY = "sk-test",
    ANTHROPIC_API_KEY = "",
    GOOGLE_API_KEY = "goog-test",
    GEMINI_API_KEY = "",
    AZURE_OPENAI_ENDPOINT = "",
    AZURE_OPENAI_API_KEY = ""
  )

  detected <- detect_configured_providers(check_local = FALSE)
  expect_s3_class(detected, "data.frame")
  expect_true(detected$configured[detected$service == "openai"])
  expect_false(detected$configured[detected$service == "anthropic"])
  expect_true(detected$configured[detected$service == "google_gemini"])
  expect_false(detected$configured[detected$service == "azure_openai"])
})

test_that("get_available_models() uses ellmer::models_*() and supports metadata", {
  local_mocked_bindings(
    call_ellmer_models = function(fn_name, ...) {
      expect_equal(fn_name, "models_openai")
      data.frame(
        id = c("gpt-4o", "gpt-4.1-mini", "o4-mini"),
        name = c("GPT-4o", "GPT-4.1 mini", "o4-mini"),
        stringsAsFactors = FALSE
      )
    }
  )

  ids <- get_available_models("openai")
  expect_equal(ids, c("gpt-4.1-mini", "gpt-4o", "o4-mini"))

  meta <- get_available_models("openai", include_metadata = TRUE)
  expect_s3_class(meta, "data.frame")
  expect_equal(nrow(meta), 3L)
})

test_that("get_available_models() returns curated fallbacks and azure env deployment", {
  expect_contains(get_available_models("perplexity"), "sonar")
  expect_contains(get_available_models("huggingface"), "Qwen/Qwen2.5-Coder-32B-Instruct")

  withr::local_envvar(AZURE_OPENAI_DEPLOYMENT_NAME = "my-gpt4o-deploy")
  expect_equal(get_available_models("azure_openai"), "my-gpt4o-deploy")
})

test_that("create_ellmer_client() dispatches cleanly across providers", {
  calls <- list()
  fake_chat <- structure(list(provider = "fake"), class = "Chat")

  local_mocked_bindings(
    chat_openai = function(model = NULL, system_prompt = NULL, ...) {
      calls$openai <<- list(model = model, system_prompt = system_prompt)
      fake_chat
    },
    chat_openai_compatible = function(base_url, model = NULL, system_prompt = NULL, ...) {
      calls$compat <<- list(base_url = base_url, model = model, system_prompt = system_prompt)
      fake_chat
    },
    chat_anthropic = function(model = NULL, system_prompt = NULL, ...) {
      calls$anthropic <<- list(model = model, system_prompt = system_prompt)
      fake_chat
    },
    chat_azure_openai = function(endpoint, model = NULL, api_version = NULL,
                                 system_prompt = NULL, ...) {
      calls$azure <<- list(endpoint = endpoint, model = model, api_version = api_version)
      fake_chat
    },
    .package = "ellmer"
  )

  withr::local_options(gptstudio.openai_url = "https://api.openai.com/v1")
  res1 <- create_ellmer_client("openai", model = "gpt-4.1", system_prompt = "Be brief")
  expect_identical(res1, fake_chat)
  expect_equal(calls$openai$model, "gpt-4.1")
  expect_equal(calls$openai$system_prompt, "Be brief")

  # Custom OpenAI-compatible URL automatically routes to chat_openai_compatible
  withr::local_options(gptstudio.openai_url = "https://api.deepseek.com/v1")
  res2 <- create_ellmer_client("openai", model = "deepseek-chat")
  expect_identical(res2, fake_chat)
  expect_equal(calls$compat$base_url, "https://api.deepseek.com/v1")

  # Legacy alias "claude" routes to chat_anthropic
  res3 <- create_ellmer_client("claude", model = "claude-sonnet-4-5")
  expect_equal(calls$anthropic$model, "claude-sonnet-4-5")

  # Azure uses AZURE_OPENAI_DEPLOYMENT_NAME when model is placeholder
  withr::local_envvar(
    AZURE_OPENAI_ENDPOINT = "https://example.openai.azure.com",
    AZURE_OPENAI_DEPLOYMENT_NAME = "dep-4o",
    AZURE_OPENAI_API_VERSION = "2024-10-21"
  )
  res4 <- create_ellmer_client("azure_openai", model = "Using ENV variables")
  expect_equal(calls$azure$endpoint, "https://example.openai.azure.com")
  expect_equal(calls$azure$model, "dep-4o")
  expect_equal(calls$azure$api_version, "2024-10-21")
})

test_that("allowed_models policy precedence works (arg > env > option > config)", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir, gptstudio.allowed_models = NULL)
  withr::local_envvar(GPTSTUDIO_ALLOWED_MODELS = "")

  # 1. Config level via set_allowed_models()
  set_allowed_models("openai", c("gpt-4.1-mini"), check_available = FALSE)
  expect_equal(unlist(get_allowed_models("openai")), "gpt-4.1-mini")

  # 2. R option overrides config
  withr::with_options(list(gptstudio.allowed_models = list(openai = c("gpt-4o"))), {
    expect_equal(get_allowed_models("openai"), "gpt-4o")
  })

  # 3. Env var (JSON and compact) overrides option
  withr::with_envvar(
    list(GPTSTUDIO_ALLOWED_MODELS = '{"openai": ["o4-mini"]}'),
    expect_equal(get_allowed_models("openai"), "o4-mini")
  )
  withr::with_envvar(
    list(GPTSTUDIO_ALLOWED_MODELS = "google:gemini-2.5-flash,gemini-2.5-pro"),
    expect_equal(get_allowed_models("google_gemini"), c("gemini-2.5-flash", "gemini-2.5-pro"))
  )

  # 4. Explicit arg overrides env var
  withr::with_envvar(
    list(GPTSTUDIO_ALLOWED_MODELS = '{"openai": ["o4-mini"]}'),
    expect_equal(
      get_allowed_models("openai", allowed_models = list(openai = "gpt-4.1")),
      "gpt-4.1"
    )
  )
})

test_that("filter_allowed_models() separates valid and missing models", {
  res <- filter_allowed_models(
    service = "openai",
    available_models = c("gpt-4.1", "gpt-4.1-mini"),
    allowed_models = list(openai = c("gpt-4.1-mini", "retired-model"))
  )
  expect_equal(res$models, "gpt-4.1-mini")
  expect_equal(res$missing, "retired-model")
})

test_that("resolve_initial_provider_model() falls back when saved provider is unconfigured", {
  withr::local_envvar(
    OPENAI_API_KEY = "sk-test",
    AZURE_OPENAI_ENDPOINT = "",
    AZURE_OPENAI_API_KEY = "",
    AZURE_OPENAI_DEPLOYMENT_NAME = ""
  )

  res <- resolve_initial_provider_model(
    service = "azure_openai",
    model = "Using ENV variables",
    check_local = FALSE
  )

  expect_equal(res$service, "openai")
  expect_true(is.character(res$model) && nzchar(res$model))
  expect_true(res$fallback_used)
})

test_that("resolve_initial_provider_model() enforces allowed_models on saved defaults", {
  withr::local_envvar(
    OPENAI_API_KEY = "sk-test",
    ANTHROPIC_API_KEY = "ant-test"
  )

  # Disallowed saved model on an allowed provider is replaced with the allowlisted model
  res_mod <- resolve_initial_provider_model(
    service = "openai",
    model = "gpt-4o",
    allowed_models = list(openai = "gpt-4.1-mini"),
    check_local = FALSE
  )
  expect_equal(res_mod$service, "openai")
  expect_equal(res_mod$model, "gpt-4.1-mini")
  expect_true(res_mod$fallback_used)

  # Disallowed saved service falls back to an allowlisted provider + model
  res_svc <- resolve_initial_provider_model(
    service = "anthropic",
    model = "claude-sonnet-4-5",
    allowed_models = list(openai = "gpt-4.1-mini"),
    check_local = FALSE
  )
  expect_equal(res_svc$service, "openai")
  expect_equal(res_svc$model, "gpt-4.1-mini")
  expect_true(res_svc$fallback_used)

  expect_true(enforce_allowed_provider_model(
    "openai",
    "gpt-4.1-mini",
    allowed_models = list(openai = "gpt-4.1-mini")
  ))
  expect_error(
    enforce_allowed_provider_model(
      "openai",
      "gpt-4o",
      allowed_models = list(openai = "gpt-4.1-mini")
    ),
    "not allowed"
  )
  expect_error(
    enforce_allowed_provider_model(
      "anthropic",
      "claude-sonnet-4-5",
      allowed_models = list(openai = "gpt-4.1-mini")
    ),
    "not allowed"
  )
})

test_that("databricks and snowflake models are selectable and respect allowlists", {
  withr::local_envvar(
    DATABRICKS_SERVING_ENDPOINT = "dbx-custom-endpoint",
    DATABRICKS_MODEL = "",
    SNOWFLAKE_MODEL = "snowflake-custom-cortex",
    GPTSTUDIO_ALLOWED_MODELS = ""
  )
  withr::local_options(gptstudio.allowed_models = NULL)

  dbx_models <- get_available_models("databricks")
  expect_true(length(dbx_models) > 0L)
  expect_contains(dbx_models, "dbx-custom-endpoint")

  sf_models <- get_available_models("snowflake")
  expect_true(length(sf_models) > 0L)
  expect_contains(sf_models, "snowflake-custom-cortex")

  # Admin allowlists remain selectable even when discovery is unavailable
  dbx_policy <- list(databricks = "admin-dbx-endpoint")
  dbx_filtered <- filter_allowed_models(
    service = "databricks",
    available_models = character(),
    allowed_models = dbx_policy
  )
  expect_equal(dbx_filtered$models, "admin-dbx-endpoint")
  expect_equal(dbx_filtered$missing, character())
  expect_true(enforce_allowed_provider_model(
    "databricks", "admin-dbx-endpoint", allowed_models = dbx_policy
  ))
  expect_error(
    enforce_allowed_provider_model("databricks", "other-endpoint", allowed_models = dbx_policy),
    "not allowed"
  )

  sf_policy <- list(snowflake = "admin-cortex-model")
  sf_filtered <- filter_allowed_models(
    service = "snowflake",
    available_models = character(),
    allowed_models = sf_policy
  )
  expect_equal(sf_filtered$models, "admin-cortex-model")
  expect_equal(sf_filtered$missing, character())
  expect_true(enforce_allowed_provider_model(
    "snowflake", "admin-cortex-model", allowed_models = sf_policy
  ))
  expect_error(
    enforce_allowed_provider_model("snowflake", "other-cortex", allowed_models = sf_policy),
    "not allowed"
  )
})
