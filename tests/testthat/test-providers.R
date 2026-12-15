test_that("get_all_available_services() lists modern ellmer providers", {
  services <- get_all_available_services()
  expect_type(services, "character")
  expect_contains(
    services,
    c("openai", "anthropic", "google_gemini", "azure_openai", "ollama", "aws_bedrock", "databricks")
  )
})

test_that("each curated list starts with the provider default", {
  for (spec in provider_registry()) {
    if (is.null(spec$default_model)) {
      expect_length(spec$default_models, 0L)
    } else {
      expect_identical(spec$default_models[[1L]], spec$default_model)
    }
  }
})

test_that("retired GitHub Models is never auto-selected from a GitHub token", {
  withr::local_envvar(GITHUB_PAT = "test-token", GPTSTUDIO_ALLOWED_MODELS = "")
  withr::local_options(
    gptstudio.config_dir = withr::local_tempdir(),
    gptstudio.allowed_models = NULL
  )
  expect_false("github" %in% get_all_available_services())
  detected <- detect_configured_providers(check_local = FALSE)
  expect_false("github" %in% detected$service)
  detected$configured <- FALSE
  local_mocked_bindings(detect_configured_providers = function(...) detected)

  selection <- resolve_initial_provider_model("github", "legacy-model")
  expect_identical(selection$service, "openai")
  expect_identical(selection$model, "gpt-6-luna")

  policy <- list(github = "legacy-model", anthropic = "allowed-model")
  restricted <- resolve_initial_provider_model("github", allowed_models = policy)
  expect_identical(restricted$service, "anthropic")
  expect_identical(restricted$model, "allowed-model")
  expect_error(
    resolve_initial_provider_model("github", allowed_models = policy["github"]),
    "does not include a supported provider"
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
        id = c("gpt-6.2-sol", "gpt-6-luna", "gpt-6.3-astra"),
        name = c("Sol", "Luna", "Astra"),
        stringsAsFactors = FALSE
      )
    }
  )

  ids <- get_available_models("openai")
  expect_equal(ids, c("gpt-6-luna", "gpt-6.2-sol", "gpt-6.3-astra"))

  meta <- get_available_models("openai", include_metadata = TRUE)
  expect_s3_class(meta, "data.frame")
  expect_equal(nrow(meta), 3L)
  expect_equal(meta$name[meta$id == "gpt-6-luna"], "Luna")
})

test_that("discovery prefers available defaults without inventing model IDs", {
  local_mocked_bindings(
    call_ellmer_models = function(fn_name, ...) {
      switch(fn_name,
        models_anthropic = c("claude-opus-5-5", "claude-sonnet-5-5"),
        models_google_gemini = c("gemini-4-neon", "gemini-4-hydrogen"),
        models_openai = "private-deployment"
      )
    }
  )
  expect_identical(get_available_models("claude")[[1L]], "claude-sonnet-5-5")
  expect_identical(get_available_models("google")[[1L]], "gemini-4-hydrogen")
  expect_identical(get_available_models("openai"), "private-deployment")
})

test_that("get_available_models() returns curated fallbacks and azure env deployment", {
  withr::local_envvar(COHERE_API_KEY = "", AZURE_OPENAI_DEPLOYMENT_NAME = "my-gpt4o-deploy")

  expect_identical(get_available_models("perplexity")[[1L]], "sonar")
  expect_identical(get_available_models("huggingface")[[1L]], "Qwen/Qwen4-35B-A3B")
  expect_identical(get_available_models("groq")[[1L]], "openai/gpt-oss-120b")
  expect_identical(get_available_models("openrouter")[[1L]], "anthropic/claude-sonnet-5.5")
  expect_identical(get_available_models("cohere")[[1L]], "command-a-plus-05-2026")
  expect_equal(get_available_models("azure_openai"), "my-gpt4o-deploy")
})

test_that("curated models preserve saved IDs and provider-specific restrictions", {
  withr::local_envvar(GPTSTUDIO_ALLOWED_MODELS = "")
  withr::local_options(
    gptstudio.service = "huggingface",
    gptstudio.model = "Qwen/Qwen2.5-Coder-32B-Instruct",
    gptstudio.allowed_models = list()
  )

  available <- get_available_models("huggingface")
  expect_contains(available, "Qwen/Qwen2.5-Coder-32B-Instruct")
  filtered <- filter_allowed_models(
    "huggingface", available,
    allowed_models = list(huggingface = "org/custom-model")
  )
  expect_identical(filtered$models, "org/custom-model")
  expect_length(filtered$missing, 0L)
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
  withr::local_options(gptstudio.service = "openai", gptstudio.model = "my-model")
  create_ellmer_client("openai")
  expect_identical(calls$openai$model, "my-model")
  create_ellmer_client("openai", model = NULL)
  expect_identical(calls$openai$model, "gpt-6-luna")
  create_ellmer_client("claude")
  expect_identical(calls$anthropic$model, "claude-sonnet-5-5")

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
  withr::local_options(
    gptstudio.config_dir = withr::local_tempdir(),
    gptstudio.allowed_models = NULL
  )
  withr::local_envvar(
    GPTSTUDIO_ALLOWED_MODELS = "",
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
  expect_identical(res$model, "gpt-6-luna")
  expect_true(res$fallback_used)
})

test_that("a provider change does not reuse the previous provider's default", {
  withr::local_options(
    gptstudio.config_dir = withr::local_tempdir(),
    gptstudio.service = "openai",
    gptstudio.model = "gpt-6-luna",
    gptstudio.allowed_models = NULL
  )
  withr::local_envvar(
    GPTSTUDIO_ALLOWED_MODELS = "",
    ANTHROPIC_API_KEY = "test",
    AZURE_OPENAI_ENDPOINT = "https://example.openai.azure.com",
    AZURE_OPENAI_API_KEY = "test",
    AZURE_OPENAI_DEPLOYMENT_NAME = "my-deployment"
  )

  expect_identical(resolve_initial_provider_model("claude")$model, "claude-sonnet-5-5")
  expect_identical(resolve_initial_provider_model("azure")$model, "my-deployment")
  expect_identical(resolve_initial_provider_model("claude", "custom")$model, "custom")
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
  expect_identical(provider_default_model("databricks"), "dbx-custom-endpoint")
  expect_true(length(dbx_models) > 0L)
  expect_contains(dbx_models, "dbx-custom-endpoint")

  sf_models <- get_available_models("snowflake")
  expect_identical(provider_default_model("snowflake"), "snowflake-custom-cortex")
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
