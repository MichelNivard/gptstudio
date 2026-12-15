#' Provider registry for ellmer backends
#'
#' Internal single source of truth mapping gptstudio service names to ellmer
#' constructors, model listing helpers, credential env vars, and curated
#' fallbacks.
#'
#' @noRd
provider_registry <- function() {
  list(
    openai = list(
      label = "OpenAI",
      chat_fn = "chat_openai",
      models_fn = "models_openai",
      env_vars = "OPENAI_API_KEY",
      default_model = "gpt-6-luna",
      default_models = c("gpt-6-luna", "gpt-6.1-terra", "gpt-6.2-sol", "gpt-6.3-astra"),
      local = FALSE
    ),
    anthropic = list(
      label = "Anthropic (Claude)",
      chat_fn = "chat_anthropic",
      models_fn = "models_anthropic",
      env_vars = "ANTHROPIC_API_KEY",
      default_model = "claude-sonnet-5-5",
      default_models = c("claude-sonnet-5-5", "claude-opus-5-5", "claude-haiku-5-5"),
      local = FALSE
    ),
    google_gemini = list(
      label = "Google Gemini",
      chat_fn = "chat_google_gemini",
      models_fn = "models_google_gemini",
      env_vars = c("GOOGLE_API_KEY", "GEMINI_API_KEY"),
      default_model = "gemini-4-hydrogen",
      default_models = c("gemini-4-hydrogen", "gemini-4-neon", "gemini-4-carbon"),
      local = FALSE
    ),
    azure_openai = list(
      label = "Azure OpenAI",
      chat_fn = "chat_azure_openai",
      models_fn = NULL,
      env_vars = c("AZURE_OPENAI_ENDPOINT", "AZURE_OPENAI_API_KEY"),
      default_model = NULL,
      default_models = character(),
      local = FALSE
    ),
    ollama = list(
      label = "Ollama (Local)",
      chat_fn = "chat_ollama",
      models_fn = "models_ollama",
      env_vars = c("OLLAMA_BASE_URL", "OLLAMA_HOST"),
      default_model = NULL,
      default_models = character(),
      local = TRUE
    ),
    aws_bedrock = list(
      label = "AWS Bedrock",
      chat_fn = "chat_aws_bedrock",
      models_fn = "models_aws_bedrock",
      env_vars = c("AWS_ACCESS_KEY_ID", "AWS_PROFILE", "AWS_BEARER_TOKEN_BEDROCK"),
      default_model = NULL,
      default_models = character(),
      local = FALSE
    ),
    databricks = list(
      label = "Databricks",
      chat_fn = "chat_databricks",
      models_fn = NULL,
      env_vars = c("DATABRICKS_HOST", "DATABRICKS_TOKEN"),
      default_model = "databricks-claude-sonnet-5-5",
      default_models = c("databricks-claude-sonnet-5-5", "databricks-claude-sonnet-5"),
      local = FALSE
    ),
    groq = list(
      label = "Groq",
      chat_fn = "chat_groq",
      models_fn = NULL,
      env_vars = "GROQ_API_KEY",
      default_model = "openai/gpt-oss-120b",
      default_models = c("openai/gpt-oss-120b", "openai/gpt-oss-20b"),
      local = FALSE
    ),
    huggingface = list(
      label = "Hugging Face",
      chat_fn = "chat_huggingface",
      models_fn = NULL,
      env_vars = c("HF_API_KEY", "HUGGINGFACE_API_KEY"),
      default_model = "Qwen/Qwen4-35B-A3B",
      default_models = c(
        "Qwen/Qwen4-35B-A3B",
        "Qwen/Qwen3-Coder-Next",
        "openai/gpt-oss-120b"
      ),
      local = FALSE
    ),
    lmstudio = list(
      label = "LM Studio (Local)",
      chat_fn = "chat_lmstudio",
      models_fn = "models_lmstudio",
      env_vars = "LMSTUDIO_BASE_URL",
      default_model = NULL,
      default_models = character(),
      local = TRUE
    ),
    mistral = list(
      label = "Mistral",
      chat_fn = "chat_mistral",
      models_fn = "models_mistral",
      env_vars = "MISTRAL_API_KEY",
      default_model = "mistral-large-4-0",
      default_models = c("mistral-large-4-0", "mistral-small-latest"),
      local = FALSE
    ),
    openrouter = list(
      label = "OpenRouter",
      chat_fn = "chat_openrouter",
      models_fn = NULL,
      env_vars = "OPENROUTER_API_KEY",
      default_model = "anthropic/claude-sonnet-5.5",
      default_models = c(
        "anthropic/claude-sonnet-5.5",
        "openai/gpt-6-luna",
        "google/gemini-4-hydrogen"
      ),
      local = FALSE
    ),
    perplexity = list(
      label = "Perplexity",
      chat_fn = "chat_perplexity",
      models_fn = NULL,
      env_vars = "PERPLEXITY_API_KEY",
      default_model = "sonar",
      default_models = c(
        "sonar",
        "sonar-pro",
        "sonar-reasoning-pro",
        "sonar-deep-research"
      ),
      local = FALSE
    ),
    snowflake = list(
      label = "Snowflake Cortex",
      chat_fn = "chat_snowflake",
      models_fn = NULL,
      env_vars = "SNOWFLAKE_ACCOUNT",
      default_model = "claude-sonnet-5-5",
      default_models = "claude-sonnet-5-5",
      local = FALSE
    ),
    cohere = list(
      label = "Cohere",
      chat_fn = "chat_openai_compatible",
      models_fn = NULL,
      env_vars = "COHERE_API_KEY",
      default_model = "command-a-plus-05-2026",
      default_models = c("command-a-plus-05-2026", "command-a-03-2025", "command-r7b-12-2024"),
      local = FALSE
    ),
    openai_compatible = list(
      label = "OpenAI-Compatible",
      chat_fn = "chat_openai_compatible",
      models_fn = "models_openai",
      env_vars = c("OPENAI_API_URL", "OPENAI_API_KEY"),
      default_model = NULL,
      default_models = character(),
      local = FALSE
    )
  )
}

normalize_service_name <- function(service, default = NULL) {
  if (is.null(service) || !rlang::is_scalar_character(service) || !nzchar(service)) {
    if (!is.null(default)) {
      return(default)
    }
    cli::cli_abort("{.arg service} must be a non-empty character string.")
  }

  aliases <- c(
    google = "google_gemini",
    gemini = "google_gemini",
    claude = "anthropic",
    azure = "azure_openai",
    bedrock = "aws_bedrock"
  )

  if (service %in% names(aliases)) {
    return(unname(aliases[[service]]))
  }

  service
}

get_provider_spec <- function(service) {
  canonical <- normalize_service_name(service)
  registry <- provider_registry()

  if (identical(canonical, "github")) {
    cli::cli_abort("GitHub Models has been retired. Please choose another provider.")
  }

  if (!canonical %in% names(registry)) {
    cli::cli_abort(c(
      "Unknown AI service {.val {service}}.",
      "i" = "Run {.run gptstudio::get_all_available_services()} to see supported services."
    ))
  }

  spec <- registry[[canonical]]
  spec$id <- canonical
  spec
}

provider_endpoints <- function(service) {
  vars <- switch(service,
    azure_openai = "AZURE_OPENAI_DEPLOYMENT_NAME",
    databricks = c("DATABRICKS_MODEL", "DATABRICKS_SERVING_ENDPOINT"),
    snowflake = "SNOWFLAKE_MODEL",
    return(character())
  )
  endpoints <- Sys.getenv(vars, unset = "")
  unname(endpoints[nzchar(endpoints)])
}

provider_default_model <- function(service) {
  service <- normalize_service_name(service)
  endpoints <- provider_endpoints(service)
  if (length(endpoints) > 0L) {
    return(endpoints[[1L]])
  }
  provider_registry()[[service]]$default_model
}

saved_model_for_service <- function(service) {
  saved_service <- normalize_service_name(getOption("gptstudio.service"), default = "openai")
  if (identical(normalize_service_name(service, default = "openai"), saved_service)) {
    getOption("gptstudio.model")
  }
}

# A curated list is not an exhaustive catalog. Keep configured IDs selectable
# when the provider has no discovery API or discovery is offline.
fallback_models <- function(spec, allowed_models = NULL) {
  saved <- as.character(saved_model_for_service(spec$id))
  allowed <- as.character(get_allowed_models(spec$id, allowed_models = allowed_models))
  ids <- if (spec$id %in% c("databricks", "snowflake")) {
    c(provider_endpoints(spec$id), allowed, saved, spec$default_models)
  } else {
    c(spec$default_models, saved, allowed)
  }
  unique(ids[nzchar(ids)])
}

#' List supported service providers
#'
#' List the names of all AI service providers supported by `gptstudio` via
#' `{ellmer}`.
#'
#' @returns A character vector of supported service names.
#'
#' @examples
#' get_all_available_services()
#'
#' @export
get_all_available_services <- function() {
  names(provider_registry())
}

detect_configured_providers <- function(check_local = TRUE) {
  registry <- provider_registry()

  rows <- purrr::imap(registry, function(spec, id) {
    if (isTRUE(spec$local)) {
      configured <- if (check_local && identical(id, "ollama")) {
        ollama_is_available(verbose = FALSE)
      } else {
        any(nzchar(Sys.getenv(spec$env_vars, unset = "")))
      }
      source <- if (configured) "local" else "not detected"
    } else if (identical(id, "openai_compatible")) {
      url <- get_openai_base_url()
      configured <- !identical(url, "https://api.openai.com/v1") && nzchar(url)
      source <- if (configured) "OPENAI_API_URL" else "not configured"
    } else if (identical(id, "azure_openai")) {
      configured <- nzchar(Sys.getenv("AZURE_OPENAI_ENDPOINT", unset = "")) &&
        nzchar(Sys.getenv("AZURE_OPENAI_API_KEY", unset = ""))
      source <- if (configured) "AZURE_OPENAI_ENDPOINT" else "not configured"
    } else {
      matched <- spec$env_vars[nzchar(Sys.getenv(spec$env_vars, unset = ""))]
      configured <- length(matched) > 0L
      source <- if (configured) paste(matched, collapse = ", ") else "not configured"
    }

    data.frame(
      service = id,
      label = spec$label,
      configured = configured,
      local = isTRUE(spec$local),
      source = source,
      stringsAsFactors = FALSE
    )
  })

  do.call(rbind, unname(rows))
}

get_openai_base_url <- function() {
  opt_url <- getOption("gptstudio.openai_url")
  if (rlang::is_scalar_character(opt_url) && nzchar(opt_url)) {
    return(opt_url)
  }
  Sys.getenv("OPENAI_API_URL", unset = "https://api.openai.com/v1")
}

get_ollama_base_url <- function() {
  base_url <- Sys.getenv("OLLAMA_BASE_URL", unset = "")
  if (nzchar(base_url)) {
    return(base_url)
  }
  Sys.getenv("OLLAMA_HOST", unset = "http://localhost:11434")
}

ollama_is_available <- function(verbose = FALSE) {
  url <- get_ollama_base_url()
  req <- httr2::request(url) |>
    httr2::req_timeout(2)

  check_value <- FALSE

  rlang::try_fetch(
    {
      response <- httr2::req_perform(req) |>
        httr2::resp_body_string()

      if (verbose) {
        cli::cli_alert_success(response)
      }
      check_value <- TRUE
    },
    error = function(cnd) {
      if (verbose) {
        if (inherits(cnd, "httr2_failure")) {
          cli::cli_alert_danger(
            "Couldn't connect to Ollama at {.url {url}}. Is it running?"
          )
        } else {
          cli::cli_alert_danger(conditionMessage(cnd))
        }
      }
      check_value <<- FALSE
    }
  )

  invisible(check_value)
}

call_ellmer_models <- function(fn_name, ...) {
  fn <- utils::getFromNamespace(fn_name, "ellmer")
  fn(...)
}

extract_model_ids <- function(models_tbl) {
  if (is.character(models_tbl)) {
    return(models_tbl)
  }
  if (is.data.frame(models_tbl) && "id" %in% names(models_tbl)) {
    return(as.character(models_tbl$id))
  }
  if (is.data.frame(models_tbl) && "name" %in% names(models_tbl)) {
    return(as.character(models_tbl$name))
  }
  character()
}

#' List supported models
#'
#' Get a list of models for the selected AI service provider. When the provider
#' supports discovery, the vector of model IDs lists the default first if it
#' is available. Providers without discovery use a curated list that can include
#' configured IDs. These IDs have not been verified against your account.
#'
#' @param service The AI service provider name (see
#'   [get_all_available_services()]). Legacy aliases such as `"google"` are
#'   accepted.
#' @param include_metadata Logical. If `TRUE`, returns the full data frame
#'   returned by `ellmer::models_*()` when available (or a single-column data
#'   frame with `id` for fallback providers). Defaults to `FALSE`, returning a
#'   character vector of model IDs.
#'
#' @return A character vector of model IDs (or a data frame when
#'   `include_metadata = TRUE`).
#' @export
#'
#' @seealso [get_all_available_services()], [set_allowed_models()]
#'
#' @examples
#' \dontrun{
#' get_available_models("openai")
#' get_available_models("anthropic")
#' }
get_available_models <- function(service, include_metadata = FALSE) {
  spec <- get_provider_spec(service)
  id <- spec$id

  if (identical(id, "azure_openai")) {
    models <- provider_default_model(id) %||% "Using ENV variables"
    return(format_models_output(models, include_metadata = include_metadata))
  }

  if (identical(id, "cohere")) {
    models <- list_cohere_models(fallback_models(spec))
    models <- prefer_default_model(models, spec$default_model)
    return(format_models_output(models, include_metadata = include_metadata))
  }

  if (!is.null(spec$models_fn)) {
    res <- fetch_ellmer_models(id, spec$models_fn)
    if (isTRUE(include_metadata)) {
      if (is.data.frame(res)) {
        return(res)
      }
      return(data.frame(id = extract_model_ids(res), stringsAsFactors = FALSE))
    }

    return(prefer_default_model(extract_model_ids(res), spec$default_model))
  }

  format_models_output(fallback_models(spec), include_metadata = include_metadata)
}

prefer_default_model <- function(ids, default) {
  if (is.null(default) || !default %in% ids) {
    return(ids)
  }
  c(default, setdiff(ids, default))
}

format_models_output <- function(models, include_metadata = FALSE) {
  if (isTRUE(include_metadata)) {
    return(data.frame(id = as.character(models), stringsAsFactors = FALSE))
  }
  as.character(models)
}

fetch_ellmer_models <- function(id, models_fn) {
  if (identical(id, "ollama")) {
    if (!ollama_is_available(verbose = FALSE)) {
      cli::cli_abort("Couldn't find Ollama running at {.url {get_ollama_base_url()}}.")
    }
    return(call_ellmer_models(models_fn, base_url = get_ollama_base_url()))
  }

  if (identical(id, "openai") || identical(id, "openai_compatible")) {
    return(call_ellmer_models(models_fn, base_url = get_openai_base_url()))
  }

  if (identical(id, "lmstudio")) {
    base_url <- Sys.getenv("LMSTUDIO_BASE_URL", unset = "http://localhost:1234")
    return(call_ellmer_models(models_fn, base_url = base_url))
  }

  call_ellmer_models(models_fn)
}

list_cohere_models <- function(fallback) {
  api_key <- Sys.getenv("COHERE_API_KEY", unset = "")
  if (!nzchar(api_key)) {
    return(fallback)
  }

  rlang::try_fetch(
    {
      httr2::request("https://api.cohere.ai/v1/models") |>
        httr2::req_url_query(endpoint = "chat") |>
        httr2::req_headers(
          accept = "application/json",
          Authorization = paste("Bearer", api_key)
        ) |>
        httr2::req_perform() |>
        httr2::resp_body_json() |>
        purrr::pluck("models") |>
        purrr::map_chr("name")
    },
    error = function(cnd) fallback
  )
}

#' Create a stateful ellmer Chat client
#'
#' Internal factory translating gptstudio provider settings into a modern
#' stateful `ellmer::Chat` R6 object.
#'
#' @noRd
create_ellmer_client <- function(service = getOption("gptstudio.service", "openai"),
                                 model = saved_model_for_service(service),
                                 system_prompt = NULL,
                                 params = NULL,
                                 credentials = NULL,
                                 echo = "none",
                                 ...) {
  spec <- get_provider_spec(service)
  id <- spec$id

  if (is.character(model) && length(model) == 1L && !nzchar(model)) {
    model <- NULL
  }
  model <- model %||% provider_default_model(id)

  if (identical(id, "openai")) {
    base_url <- get_openai_base_url()
    if (!identical(base_url, "https://api.openai.com/v1")) {
      return(ellmer::chat_openai_compatible(
        base_url = base_url,
        model = model,
        system_prompt = system_prompt,
        params = params,
        credentials = credentials %||% make_env_credentials("OPENAI_API_KEY"),
        echo = echo,
        ...
      ))
    }

    return(ellmer::chat_openai(
      model = model,
      system_prompt = system_prompt,
      params = params,
      credentials = credentials,
      echo = echo,
      ...
    ))
  }

  if (identical(id, "openai_compatible")) {
    return(ellmer::chat_openai_compatible(
      base_url = get_openai_base_url(),
      model = model,
      system_prompt = system_prompt,
      params = params,
      credentials = credentials %||% make_env_credentials("OPENAI_API_KEY"),
      echo = echo,
      ...
    ))
  }

  if (identical(id, "cohere")) {
    return(ellmer::chat_openai_compatible(
      base_url = "https://api.cohere.ai/compatibility/v1",
      name = "Cohere",
      model = model,
      system_prompt = system_prompt,
      params = params,
      credentials = credentials %||% make_env_credentials("COHERE_API_KEY"),
      api_args = list(stream_options = NULL),
      echo = echo,
      ...
    ))
  }

  if (identical(id, "azure_openai")) {
    azure_model <- model
    if (identical(azure_model, "Using ENV variables")) {
      azure_model <- provider_default_model(id)
    }
    if (is.null(azure_model)) {
      cli::cli_abort(paste(
        "No Azure OpenAI deployment configured.",
        "Set {.envvar AZURE_OPENAI_DEPLOYMENT_NAME} or choose another provider."
      ))
    }
    api_version <- Sys.getenv("AZURE_OPENAI_API_VERSION", unset = "")
    api_version <- if (nzchar(api_version)) api_version else NULL

    return(ellmer::chat_azure_openai(
      endpoint = Sys.getenv("AZURE_OPENAI_ENDPOINT", unset = ""),
      model = azure_model,
      api_version = api_version,
      system_prompt = system_prompt,
      params = params,
      credentials = credentials,
      echo = echo,
      ...
    ))
  }

  if (identical(id, "ollama")) {
    if (is.null(model)) {
      cli::cli_abort(paste(
        "No Ollama model selected.",
        "Pull a model with {.code ollama pull} and select it."
      ))
    }
    return(ellmer::chat_ollama(
      base_url = get_ollama_base_url(),
      model = model,
      system_prompt = system_prompt,
      params = params,
      echo = echo,
      ...
    ))
  }

  if (identical(id, "huggingface")) {
    hf_creds <- credentials %||% make_env_credentials(c("HF_API_KEY", "HUGGINGFACE_API_KEY"))
    return(ellmer::chat_huggingface(
      model = model,
      system_prompt = system_prompt,
      params = params,
      credentials = hf_creds,
      echo = echo,
      ...
    ))
  }

  chat_fn <- utils::getFromNamespace(spec$chat_fn, "ellmer")
  fn_args <- list(
    model = model,
    system_prompt = system_prompt,
    params = params,
    echo = echo,
    ...
  )
  if (!is.null(credentials)) {
    if ("credentials" %in% names(formals(chat_fn))) {
      fn_args$credentials <- credentials
    } else if ("token" %in% names(formals(chat_fn)) && is.function(credentials)) {
      fn_args$token <- credentials()
    }
  }
  fn_args <- fn_args[names(fn_args) %in% names(formals(chat_fn)) | names(fn_args) == ""]
  do.call(chat_fn, fn_args)
}

make_env_credentials <- function(env_vars) {
  function() {
    for (var in env_vars) {
      val <- Sys.getenv(var, unset = "")
      if (nzchar(val)) {
        return(val)
      }
    }
    NULL
  }
}

resolve_initial_provider_model <- function(service = getOption("gptstudio.service", "openai"),
                                           model = saved_model_for_service(service),
                                           allowed_models = NULL,
                                           check_local = FALSE) {
  canonical <- normalize_service_name(service, default = "openai")
  detected <- detect_configured_providers(check_local = check_local)
  policy <- get_allowed_models_policy(allowed_models = allowed_models)

  is_allowed_svc <- function(svc) {
    is_service_allowed(svc, allowed_models = allowed_models, policy = policy)
  }

  is_ready <- function(svc) {
    row <- detected[detected$service == svc, , drop = FALSE]
    if (nrow(row) == 0L || !isTRUE(row$configured[[1L]])) {
      return(FALSE)
    }
    azure_dep <- Sys.getenv("AZURE_OPENAI_DEPLOYMENT_NAME", unset = "")
    if (identical(svc, "azure_openai") && !nzchar(azure_dep)) {
      return(FALSE)
    }
    TRUE
  }

  chosen_service <- canonical
  chosen_model <- model
  fallback_used <- FALSE

  if (!is_allowed_svc(chosen_service) || !is_ready(chosen_service)) {
    candidates <- detected$service[detected$configured]
    keep <- vapply(
      candidates,
      function(s) is_allowed_svc(s) && is_ready(s),
      logical(1)
    )
    candidates <- candidates[keep]
    if (length(candidates) == 0L && (!is_allowed_svc(canonical) || canonical == "github")) {
      if (isTRUE(attr(policy, "restrict_providers")) && length(names(policy)) > 0L) {
        candidates <- intersect(names(policy), detected$service)
        if (length(candidates) == 0L) {
          cli::cli_abort("The model policy does not include a supported provider.")
        }
      } else {
        candidates <- "openai"
      }
    }
    if (length(candidates) > 0L) {
      chosen_service <- candidates[[1L]]
      chosen_model <- NULL
      fallback_used <- !identical(chosen_service, canonical)
    }
  }

  allowed_for_svc <- get_allowed_models(chosen_service, allowed_models = allowed_models)
  missing_model <- is.null(chosen_model) ||
    !nzchar(as.character(chosen_model)) ||
    identical(chosen_model, "Using ENV variables")
  disallowed_model <- !is.null(allowed_for_svc) &&
    length(allowed_for_svc) > 0L &&
    !(as.character(chosen_model %||% "") %in% as.character(allowed_for_svc))

  if (missing_model || disallowed_model) {
    chosen_model <- if (length(allowed_for_svc) > 0L) {
      as.character(allowed_for_svc[[1L]])
    } else {
      provider_default_model(chosen_service) %||% ""
    }
    if (disallowed_model) {
      fallback_used <- TRUE
    }
  }

  list(
    service = chosen_service,
    model = chosen_model,
    fallback_used = fallback_used
  )
}

parse_allowed_models_env <- function(raw = Sys.getenv("GPTSTUDIO_ALLOWED_MODELS", unset = "")) {
  if (!nzchar(trimws(raw))) {
    return(NULL)
  }

  # Support JSON object like '{"openai": ["gpt-6-luna"]}'
  if (startsWith(trimws(raw), "{")) {
    parsed <- rlang::try_fetch(
      jsonlite::fromJSON(raw, simplifyVector = TRUE),
      error = function(cnd) {
        cli::cli_warn(
          "Could not parse {.envvar GPTSTUDIO_ALLOWED_MODELS} as JSON: {conditionMessage(cnd)}"
        )
        NULL
      }
    )
    if (is.list(parsed)) {
      names(parsed) <- vapply(names(parsed), normalize_service_name, character(1))
      return(parsed)
    }
    return(NULL)
  }

  # Support compact syntax like 'openai:gpt-6-luna,gpt-6.2-sol;anthropic:claude-sonnet-5-5'
  entries <- strsplit(raw, ";", fixed = TRUE)[[1]]
  result <- list()
  for (entry in entries) {
    entry <- trimws(entry)
    if (!nzchar(entry)) next
    parts <- strsplit(entry, ":", fixed = TRUE)[[1]]
    if (length(parts) < 2L) next
    svc <- normalize_service_name(trimws(parts[1]))
    mods <- trimws(strsplit(paste(parts[-1], collapse = ":"), ",", fixed = TRUE)[[1]])
    mods <- mods[nzchar(mods)]
    if (length(mods) > 0L) {
      result[[svc]] <- mods
    }
  }
  if (length(result) == 0L) NULL else result
}

get_allowed_models_policy <- function(allowed_models = NULL) {
  if (!is.null(allowed_models)) {
    if (is.list(allowed_models) && !is.null(names(allowed_models))) {
      names(allowed_models) <- vapply(
        names(allowed_models),
        normalize_service_name,
        character(1)
      )
    }
    attr(allowed_models, "restrict_providers") <- TRUE
    return(allowed_models)
  }

  env_policy <- parse_allowed_models_env()
  if (!is.null(env_policy)) {
    attr(env_policy, "restrict_providers") <- TRUE
    return(env_policy)
  }

  opt_policy <- getOption("gptstudio.allowed_models")
  if (!is.null(opt_policy) && is.list(opt_policy)) {
    if (!is.null(names(opt_policy))) {
      names(opt_policy) <- vapply(names(opt_policy), normalize_service_name, character(1))
    }
    attr(opt_policy, "restrict_providers") <- FALSE
    return(opt_policy)
  }

  cfg <- read_user_config_file()
  cfg_policy <- cfg$allowed_models
  if (!is.null(cfg_policy) && is.list(cfg_policy) && !is.null(names(cfg_policy))) {
    names(cfg_policy) <- vapply(names(cfg_policy), normalize_service_name, character(1))
    attr(cfg_policy, "restrict_providers") <- FALSE
    return(cfg_policy)
  }

  NULL
}

get_allowed_models <- function(service, allowed_models = NULL) {
  spec <- get_provider_spec(service)
  policy <- get_allowed_models_policy(allowed_models = allowed_models)
  if (is.null(policy)) {
    return(NULL)
  }
  if (is.character(policy)) {
    return(policy)
  }
  policy[[spec$id]]
}

is_service_allowed <- function(service, allowed_models = NULL, policy = NULL) {
  policy <- policy %||% get_allowed_models_policy(allowed_models = allowed_models)
  if (is.null(policy) || !isTRUE(attr(policy, "restrict_providers")) ||
        !is.list(policy) || is.null(names(policy)) || length(policy) == 0L) {
    return(TRUE)
  }
  canonical <- rlang::try_fetch(
    normalize_service_name(service),
    error = function(cnd) ""
  )
  canonical %in% names(policy)
}

is_model_allowed <- function(service, model, allowed_models = NULL) {
  policy <- get_allowed_models_policy(allowed_models = allowed_models)
  if (!is_service_allowed(service, allowed_models = allowed_models, policy = policy)) {
    return(FALSE)
  }
  allowed <- get_allowed_models(service, allowed_models = allowed_models)
  if (is.null(allowed)) {
    return(TRUE)
  }
  if (length(allowed) == 0L) {
    return(FALSE)
  }
  rlang::is_scalar_character(model) && nzchar(model) &&
    (model %in% as.character(allowed))
}

enforce_allowed_provider_model <- function(service, model, allowed_models = NULL) {
  policy <- get_allowed_models_policy(allowed_models = allowed_models)
  if (!is_service_allowed(service, allowed_models = allowed_models, policy = policy)) {
    cli::cli_abort("Provider {.val {service}} is not allowed by the active model policy.")
  }
  if (!is_model_allowed(service, model, allowed_models = allowed_models)) {
    cli::cli_abort(
      "Model {.val {model}} is not allowed for provider {.val {service}} by the active policy."
    )
  }
  invisible(TRUE)
}

filter_allowed_models <- function(service, available_models, allowed_models = NULL) {
  spec <- get_provider_spec(service)
  if (!is_service_allowed(spec$id, allowed_models = allowed_models)) {
    return(list(models = character(), missing = character()))
  }
  allowed <- get_allowed_models(service, allowed_models = allowed_models)
  if (is.null(allowed)) {
    return(list(models = available_models, missing = character()))
  }
  allowed <- as.character(allowed)
  # Without discovery, the administrator's list defines the selectable IDs.
  if (is.null(spec$models_fn) && spec$id != "cohere") {
    return(list(models = unique(allowed), missing = character()))
  }
  list(
    models = intersect(allowed, available_models),
    missing = setdiff(allowed, available_models)
  )
}

#' Set allowed models by provider
#'
#' @description
#' `r lifecycle::badge("experimental")`
#'
#' Restricts the models shown in the chat app selector for a given AI service.
#' Values are stored in the user's `config.yml` and are preserved when other app
#' settings change. For Posit Connect or enterprise deployments, you can also
#' set the `GPTSTUDIO_ALLOWED_MODELS` environment variable or pass
#' `allowed_models` directly to [gptstudio_run_chat_app()].
#'
#' @param service The AI service provider name.
#' @param models A character vector of allowed model IDs for `service`. If
#'   `NULL` (default), removes any restriction for `service`.
#' @param check_available Logical. If `TRUE` (default), validates `models`
#'   against [get_available_models()]. Set `FALSE` to configure restrictions
#'   offline.
#'
#' @returns Invisibly returns `NULL`.
#'
#' @examples
#' \dontrun{
#' set_allowed_models("openai", c("gpt-6-luna", "gpt-6.2-sol"))
#' set_allowed_models("openai", NULL)
#' }
#'
#' @export
set_allowed_models <- function(service, models = NULL, check_available = TRUE) {
  spec <- get_provider_spec(service)
  service_id <- spec$id

  current_config <- read_user_config_file()

  if (is.null(models)) {
    if (interactive()) {
      cli::cli_alert_warning(
        "This will allow all available models for {.val {service_id}}."
      )
      continue <- utils::menu(
        choices = c("Yes", "No"),
        title = "Do you want to continue?"
      )
      if (!identical(continue, 1L)) {
        return(invisible())
      }
    }

    if (is.list(current_config$allowed_models)) {
      current_config$allowed_models[[service_id]] <- NULL
    }
    write_user_config_file(config = current_config)
    cli::cli_alert_info("You can now use all available models for {.val {service_id}}.")
    return(invisible())
  }

  if (!rlang::is_bare_character(models) || rlang::is_empty(models)) {
    cli::cli_abort("{.arg models} must be a non-empty character vector or {.code NULL}.")
  }

  if (isTRUE(check_available)) {
    cli::cli_alert_info("Checking available models for service {.val {service_id}}")
    available_models <- get_available_models(service_id)
    diff <- setdiff(models, available_models)

    if (!rlang::is_empty(diff)) {
      cli::cli_abort(c(
        "{.val {diff}} {?is/are} not on the list of available models for {.val {service_id}}.",
        "i" = "Run {.run gptstudio::get_available_models(\"{service_id}\")} to see the full list."
      ))
    }
  }

  allowed_models <- current_config$allowed_models %||% list()
  allowed_models[[service_id]] <- as.list(models)
  current_config$allowed_models <- allowed_models

  write_user_config_file(config = current_config)
  cli::cli_alert_info("Saved allowed models for {.val {service_id}}: {.val {models}}")
  invisible()
}
