#' Create the gptstudio Shiny Chat Application
#'
#' Builds a modern Shiny chat application powered by `{shinychat}` (`page_chat()`
#' and `chat_server()`) and stateful `{ellmer}` chat clients. Works seamlessly in
#' local IDE sessions (RStudio and Positron) as well as multi-user hosted
#' environments (Posit Connect and Shiny Server).
#'
#' @param client Optional pre-configured `ellmer::Chat` object. When supplied,
#'   the app locks the provider/model to `client` (cloning it per Shiny session
#'   so multi-user hosted sessions remain isolated). When `NULL` (default),
#'   users pick from configured `{ellmer}` providers and models in the drawer.
#' @param mode Deployment mode: `"auto"` (default, detects Posit Connect / Shiny
#'   Server via environment variables), `"local"` (persists config and history
#'   in `tools::R_user_dir("gptstudio")` and enables opt-in local tools), or
#'   `"hosted"` (isolates per-user sessions, disables local disk config writes
#'   and host tools by default).
#' @param store Optional `shinychat::ConversationStore` (such as
#'   `shinychat::FileConversationStore$new(...)`) for conversation history. In
#'   `"local"` mode, defaults to a `FileConversationStore` in
#'   `tools::R_user_dir("gptstudio", "data")`. In `"hosted"` mode, defaults to
#'   `NULL` (per-session ephemeral history unless an admin passes a store, which
#'   is then scoped per `session$user`).
#' @param allowed_models Optional named list restricting allowed providers and
#'   models (e.g., `list(openai = c("gpt-6-luna", "gpt-6.2-sol"))`). Overrides
#'   `GPTSTUDIO_ALLOWED_MODELS`, `getOption("gptstudio.allowed_models")`, and
#'   `config.yml`.
#' @param allow_tools Logical or `NULL`. Controls whether the opt-in Tools &
#'   Context drawer (`{btw}` / `{mcptools}`) is available. Defaults to `TRUE` in
#'   `"local"` mode and `FALSE` in `"hosted"` mode.
#' @param on_turn Optional callback function `function(turn, client, session)`
#'   invoked after each assistant turn completes—useful for enterprise auditing
#'   or usage logging on Posit Connect.
#' @param ide_colors Optional list returned by [get_ide_theme_info()] to sync
#'   initial light/dark mode with the IDE.
#' @param project_dir Optional project directory used in `"local"` mode to
#'   auto-discover `btw.md` or `AGENTS.md` project instructions. Defaults to
#'   `getwd()` in local mode and `NULL` in hosted mode.
#' @inheritParams shiny::runApp
#'
#' @return A `shiny.appobj` object.
#' @export
#'
#' @examples
#' \dontrun{
#' # Local IDE usage
#' gptstudio_app()
#'
#' # Hosted Posit Connect deployment with admin-curated models
#' gptstudio_app(
#'   mode = "hosted",
#'   allowed_models = list(
#'     openai = c("gpt-6-luna", "gpt-6.2-sol"),
#'     anthropic = c("claude-sonnet-5-5")
#'   )
#' )
#'
#' # Locked pre-configured ellmer client
#' gptstudio_app(client = ellmer::chat_anthropic(model = "claude-sonnet-5-5"))
#' }
gptstudio_app <- function(client = NULL,
                          mode = c("auto", "local", "hosted"),
                          store = NULL,
                          allowed_models = NULL,
                          allow_tools = NULL,
                          on_turn = NULL,
                          ide_colors = NULL,
                          project_dir = NULL,
                          host = getOption("shiny.host", "127.0.0.1"),
                          port = getOption("shiny.port")) {
  resolved_mode <- detect_deployment_mode(mode)
  allow_tools <- allow_tools %||% identical(resolved_mode, "local")

  if (!is.null(client) && !inherits(client, "Chat")) {
    cli::cli_abort("{.arg client} must be an {.cls ellmer::Chat} object or {.code NULL}.")
  }

  if (!is.null(on_turn) && !is.function(on_turn)) {
    cli::cli_abort("{.arg on_turn} must be a function or {.code NULL}.")
  }

  if (identical(resolved_mode, "local")) {
    migrate_legacy_config()
    migrate_legacy_history()
  }

  ide_colors <- ide_colors %||% if (identical(resolved_mode, "local")) {
    get_ide_theme_info()
  } else {
    list(is_dark = FALSE, bg = "#FFFFFF", fg = "#222222")
  }

  effective_project_dir <- if (identical(resolved_mode, "local")) {
    project_dir %||% getwd()
  } else {
    NULL
  }

  proj_info <- if (!is.null(effective_project_dir)) {
    read_project_instructions(effective_project_dir)
  } else {
    NULL
  }

  history_opt <- build_history_options(mode = resolved_mode, store = store)

  ui <- function(req) {
    query <- if (!is.null(req$QUERY_STRING) && nzchar(req$QUERY_STRING)) {
      shiny::parseQueryString(req$QUERY_STRING)
    } else {
      list()
    }
    lang <- resolve_request_language(query$lang)

    gptstudio_app_ui(
      client_locked = !is.null(client),
      mode = resolved_mode,
      allow_tools = isTRUE(allow_tools),
      has_history = !isFALSE(history_opt),
      allowed_models = allowed_models,
      ide_colors = ide_colors,
      project_instructions = proj_info,
      language = lang
    )
  }

  server <- function(input, output, session) {
    query_str <- shiny::isolate(session$clientData$url_search) %||% ""
    query <- if (nzchar(query_str)) shiny::parseQueryString(query_str) else list()
    lang <- resolve_request_language(query$lang)

    gptstudio_app_server(
      input = input,
      output = output,
      session = session,
      client = client,
      mode = resolved_mode,
      allow_tools = isTRUE(allow_tools),
      history_opt = history_opt,
      allowed_models = allowed_models,
      on_turn = on_turn,
      project_dir = effective_project_dir,
      language = lang
    )
  }

  opts <- purrr::compact(list(host = host, port = port))
  shiny::shinyApp(ui = ui, server = server, options = opts)
}

resolve_request_language <- function(lang_param = NULL) {
  candidate <- if (rlang::is_scalar_character(lang_param) && nzchar(lang_param)) {
    normalize_language_code(lang_param)
  } else {
    normalize_language_code(getOption("gptstudio.language", "en"))
  }

  valid <- unname(supported_language_choices())
  if (candidate %in% valid) candidate else "en"
}

#' Run the gptstudio Chat App
#'
#' Backwards-compatible wrapper around [gptstudio_app()] that returns the
#' `gptstudio` Shiny app object.
#'
#' @param ide_colors List containing the colors of the IDE theme.
#' @param code_theme_url `r lifecycle::badge("deprecated")` No longer used;
#'   `{shinychat}` handles offline syntax highlighting automatically.
#' @param ... Additional arguments passed to [gptstudio_app()].
#' @inheritParams shiny::runApp
#'
#' @return A `shiny.appobj` object.
#'
#' @examples
#' \dontrun{
#' gptstudio_run_chat_app()
#' }
#'
#' @export
gptstudio_run_chat_app <- function(ide_colors = get_ide_theme_info(),
                                   code_theme_url = lifecycle::deprecated(),
                                   host = getOption("shiny.host", "127.0.0.1"),
                                   port = getOption("shiny.port"),
                                   ...) {
  if (lifecycle::is_present(code_theme_url)) {
    lifecycle::deprecate_warn(
      when = "0.5.0",
      what = "gptstudio_run_chat_app(code_theme_url)",
      details = "Syntax highlighting is now bundled offline by {shinychat}."
    )
  }

  gptstudio_app(
    ide_colors = ide_colors,
    host = host,
    port = port,
    ...
  )
}

build_history_options <- function(mode = "local", store = NULL) {
  if (identical(mode, "local")) {
    resolved_store <- store %||% shinychat::FileConversationStore$new(
      dir = gptstudio_history_dir()
    )
    return(shinychat::history_options(
      restore_mode = "browser",
      store = resolved_store,
      scope = "local"
    ))
  }

  if (is.null(store)) {
    return(FALSE)
  }

  shinychat::history_options(
    restore_mode = "browser",
    store = store,
    scope = function(session) session$user %||% session$token
  )
}

build_provider_choices <- function(allowed_models = NULL, check_local = FALSE) {
  detected <- detect_configured_providers(check_local = check_local)
  policy <- get_allowed_models_policy(allowed_models = allowed_models)

  if (is.list(policy) && isTRUE(attr(policy, "restrict_providers")) &&
        !is.null(names(policy)) && length(policy) > 0L) {
    detected <- detected[detected$service %in% names(policy), , drop = FALSE]
  }

  if (nrow(detected) == 0L) {
    return(stats::setNames(get_all_available_services(), get_all_available_services()))
  }

  configured <- detected[detected$configured, , drop = FALSE]
  unconfigured <- detected[!detected$configured, , drop = FALSE]

  as_optgroup <- function(df) {
    vals <- stats::setNames(df$service, df$label)
    if (length(vals) == 1L) as.list(vals) else vals
  }

  choices <- list()
  if (nrow(configured) > 0L) {
    choices[["Configured"]] <- as_optgroup(configured)
  }
  if (nrow(unconfigured) > 0L) {
    choices[["Other Providers"]] <- as_optgroup(unconfigured)
  }
  choices
}

format_model_label <- function(service, model) {
  spec <- rlang::try_fetch(get_provider_spec(service), error = function(cnd) NULL)
  svc_label <- if (!is.null(spec)) spec$label else service
  paste0(svc_label, " \u00b7 ", model)
}

gptstudio_app_ui <- function(client_locked = FALSE,
                             mode = "local",
                             allow_tools = TRUE,
                             has_history = TRUE,
                             allowed_models = NULL,
                             ide_colors = fallback_theme(),
                             project_instructions = NULL,
                             language = getOption("gptstudio.language", "en")) {
  translator <- create_translator(language = language)
  t_txt <- function(key) safe_translate_text(translator, key)

  provider_choices <- build_provider_choices(
    allowed_models = allowed_models,
    check_local = identical(mode, "local")
  )
  initial_selection <- resolve_initial_provider_model(
    allowed_models = allowed_models,
    check_local = identical(mode, "local")
  )
  default_service <- initial_selection$service
  default_model <- initial_selection$model

  drawer_tabs <- list()

  if (!isTRUE(client_locked)) {
    drawer_tabs <- c(
      drawer_tabs,
      list(
        bslib::nav_panel(
          title = t_txt("Model"),
          value = "model",
          icon = bsicons::bs_icon("cpu"),
          htmltools::div(
            class = "py-2",
            bs_select_input(
              inputId = "service",
              label = t_txt("Select API Service"),
              choices = provider_choices,
              selected = default_service,
              width = "100%"
            ),
            bs_select_input(
              inputId = "model",
              label = t_txt("Chat Model"),
              choices = default_model,
              selected = default_model,
              width = "100%"
            ),
            htmltools::div(
              class = paste(
                "d-flex align-items-center justify-content-between",
                "gap-2 pt-2 border-top mt-2"
              ),
              shiny::uiOutput("provider_status_hint", inline = TRUE),
              shiny::actionButton(
                inputId = "refresh_models",
                label = htmltools::tagList(
                  bsicons::bs_icon("arrow-clockwise"),
                  " ",
                  t_txt("Refresh")
                ),
                class = "btn-sm gptstudio-btn-subtle"
              )
            )
          )
        )
      )
    )
  }

  if (isTRUE(allow_tools)) {
    drawer_tabs <- c(
      drawer_tabs,
      list(
        bslib::nav_panel(
          title = t_txt("Tools"),
          value = "capabilities",
          icon = bsicons::bs_icon("tools"),
          mod_capabilities_ui(
            id = "capabilities",
            translator = translator,
            project_instructions = project_instructions,
            saved_tools = read_saved_tools_config(mode = mode)
          )
        )
      )
    )
  }

  drawer_tabs <- c(
    drawer_tabs,
    list(
      bslib::nav_panel(
        title = t_txt("Settings"),
        value = "settings",
        icon = bsicons::bs_icon("gear"),
        mod_settings_ui(
          id = "settings",
          translator = translator,
          mode = mode,
          project_instructions = project_instructions
        )
      )
    )
  )

  default_drawer_title <- if (!isTRUE(client_locked)) {
    t_txt("Model & Provider")
  } else {
    t_txt("Settings")
  }

  drawer_content <- shinychat::chat_drawer(
    do.call(
      bslib::navset_underline,
      c(list(id = "drawer_tabs"), drawer_tabs)
    ),
    title = default_drawer_title,
    width = 390,
    open = FALSE,
    resizable = TRUE
  )

  toolbar_items <- list()

  if (isTRUE(allow_tools)) {
    toolbar_items <- c(
      toolbar_items,
      list(
        bslib::toolbar_input_button(
          id = "open_capabilities",
          label = t_txt("Tools & Context"),
          icon = bsicons::bs_icon("tools"),
          show_label = FALSE,
          `aria-label` = t_txt("Tools & Context")
        )
      )
    )
  }

  toolbar_items <- c(
    toolbar_items,
    list(
      bslib::toolbar_input_button(
        id = "open_settings",
        label = t_txt("Settings"),
        icon = bsicons::bs_icon("gear"),
        show_label = FALSE,
        `aria-label` = t_txt("Settings")
      ),
      bslib::toolbar_divider(),
      bslib::input_dark_mode(
        id = "dark_mode",
        mode = if (isTRUE(ide_colors$is_dark)) "dark" else "light"
      )
    )
  )

  shinychat::page_chat(
    title = "gptstudio",
    icon = bsicons::bs_icon("stars"),
    id = "chat",
    theme = create_chat_app_theme(ide_colors),
    toolbar = do.call(bslib::toolbar, toolbar_items),
    toolbar_global = NULL,
    toolbar_input = shiny::uiOutput("voice_input_slot", inline = TRUE),
    sidebar = shinychat::chat_sidebar(
      history = has_history,
      width = 270,
      open = "auto",
      resizable = TRUE
    ),
    drawer = drawer_content,
    greeting = build_welcome_greeting(translator),
    placeholder = t_txt("Type anything to start our conversation."),
    allow_attachments = TRUE,
    footer = htmltools::tagList(
      shiny::uiOutput("usage_footer"),
      htmltools::singleton(
        htmltools::tags$script(htmltools::HTML(
          "document.addEventListener('click', function(e) {
            var sel = '#open_model, #open_capabilities, #open_settings';
            var btn = e.target && e.target.closest(sel);
            if (!btn) return;
            var page = document.querySelector('shiny-chat-page[data-mobile-menu-open]');
            if (!page) return;
            var closeSel = '#chat-sidebar-close, .shiny-chat-page-sidebar-close';
            var closeBtn = page.querySelector(closeSel);
            if (closeBtn) closeBtn.click();
          });"
        ))
      )
    )
  )
}

gptstudio_app_server <- function(input,
                                 output,
                                 session,
                                 client = NULL,
                                 mode = "local",
                                 allow_tools = TRUE,
                                 history_opt = FALSE,
                                 allowed_models = NULL,
                                 on_turn = NULL,
                                 project_dir = NULL,
                                 language = getOption("gptstudio.language", "en")) {
  translator <- create_translator(language = language)
  t_txt <- function(key) safe_translate_text(translator, key)
  client_locked <- !is.null(client)

  initial_selection <- resolve_initial_provider_model(
    allowed_models = allowed_models,
    check_local = identical(mode, "local")
  )
  active_service <- shiny::reactiveVal(initial_selection$service)
  active_model <- shiny::reactiveVal(initial_selection$model)
  selected_service <- shiny::reactiveVal(initial_selection$service)
  client_ready <- shiny::reactiveVal(TRUE)
  stale_local_services <- shiny::reactiveVal(character())

  locked_initial_prompt <- if (client_locked) {
    rlang::try_fetch(client$get_system_prompt(), error = function(cnd) NULL)
  } else {
    NULL
  }

  settings <- mod_settings_server(
    id = "settings",
    translator = translator,
    mode = mode,
    current_service = active_service,
    current_model = active_model,
    project_dir = project_dir,
    locked_system_prompt = locked_initial_prompt
  )

  build_active_system_prompt <- function() {
    chat_create_system_prompt(
      style = shiny::isolate(settings$style),
      skill = shiny::isolate(settings$skill),
      task = shiny::isolate(settings$task),
      custom_prompt = shiny::isolate(settings$custom_prompt),
      in_source = FALSE,
      project_dir = project_dir,
      include_project_instructions = identical(mode, "local") &&
        isTRUE(shiny::isolate(settings$use_project_instructions))
    )
  }

  enforce_session_model_policy <- function(svc, mod) {
    canonical <- normalize_service_name(svc)
    if (identical(mode, "local") && is.null(allowed_models) &&
          canonical %in% shiny::isolate(stale_local_services())) {
      policy <- get_allowed_models_policy(allowed_models = NULL)
      if (!isTRUE(attr(policy, "restrict_providers"))) {
        return(invisible(TRUE))
      }
    }
    enforce_allowed_provider_model(svc, mod, allowed_models = allowed_models)
  }

  initial_client <- if (client_locked) {
    client$clone()
  } else if (!nzchar(initial_selection$model)) {
    # Local servers and custom gateways supply their own models on discovery.
    client_ready(FALSE)
    create_fallback_placeholder_client(system_prompt = build_active_system_prompt())
  } else {
    rlang::try_fetch(
      {
        svc <- shiny::isolate(active_service())
        mod <- shiny::isolate(active_model())
        enforce_session_model_policy(svc, mod)
        create_ellmer_client(
          service = svc,
          model = mod,
          system_prompt = build_active_system_prompt()
        )
      },
      error = function(cnd) {
        client_ready(FALSE)
        gptstudio_toast(
          conditionMessage(cnd),
          header = t_txt("Provider setup"),
          type = "warning",
          duration_s = 6,
          id = "provider_setup",
          session = session
        )
        create_fallback_placeholder_client(
          system_prompt = build_active_system_prompt(),
          reason = conditionMessage(cnd)
        )
      }
    )
  }

  chat <- shinychat::chat_server(
    id = "chat",
    client = initial_client,
    greeting = build_welcome_greeting(translator),
    history = history_opt,
    session = session
  )

  if (!client_locked) {
    shiny::observe({
      if (isTRUE(client_ready())) {
        chat$update_user_input(
          placeholder = t_txt("Type anything to start our conversation.")
        )
      } else {
        chat$update_user_input(
          placeholder = t_txt("Provider setup failed. Select a working provider in the footer.")
        )
      }
    })

    shiny::observe({
      err <- chat$last_error()
      shiny::req(err, !isTRUE(client_ready()))
      gptstudio_toast(
        conditionMessage(err),
        header = t_txt("Provider setup"),
        type = "warning",
        duration_s = 6,
        id = "provider_setup",
        session = session
      )
    })
  }

  capabilities <- if (isTRUE(allow_tools)) {
    mod_capabilities_server(
      id = "capabilities",
      allow_tools = TRUE,
      translator = translator,
      mode = mode
    )
  } else {
    NULL
  }

  drawer_title_for_tab <- function(tab) {
    switch(
      tab %||% "settings",
      model = t_txt("Model & Provider"),
      capabilities = t_txt("Tools & Context"),
      settings = t_txt("Settings"),
      t_txt("Settings")
    )
  }

  open_drawer_tab <- function(tab) {
    bslib::nav_select("drawer_tabs", selected = tab, session = session)
    shinychat::chat_drawer_show("chat", title = drawer_title_for_tab(tab), session = session)
  }

  # Drawer controls ----
  if (!client_locked) {
    shiny::observe({
      shiny::req(isTRUE(input$open_model > 0L))
      open_drawer_tab("model")
    }) |>
      shiny::bindEvent(input$open_model, ignoreInit = TRUE)
  }

  shiny::observe({
    open_drawer_tab("settings")
  }) |>
    shiny::bindEvent(input$open_settings, ignoreInit = TRUE)

  shiny::observe({
    shiny::req(isTRUE(input$footer_project_btn > 0L))
    open_drawer_tab("settings")
  }) |>
    shiny::bindEvent(input$footer_project_btn, ignoreInit = TRUE)

  if (isTRUE(allow_tools)) {
    shiny::observe({
      open_drawer_tab("capabilities")
    }) |>
      shiny::bindEvent(input$open_capabilities, ignoreInit = TRUE)

    shiny::observe({
      shiny::req(isTRUE(input$footer_tools_btn > 0L))
      open_drawer_tab("capabilities")
    }) |>
      shiny::bindEvent(input$footer_tools_btn, ignoreInit = TRUE)

    shiny::observe({
      apply_tools_to_client(chat$client, capabilities$tools)
      n_active <- length(capabilities$active_labels)
      if (n_active > 0L) {
        bslib::update_toolbar_input_button(
          id = "open_capabilities",
          label = paste0(t_txt("Tools & Context"), " (", n_active, ")"),
          show_label = TRUE,
          session = session
        )
      } else {
        bslib::update_toolbar_input_button(
          id = "open_capabilities",
          label = t_txt("Tools & Context"),
          show_label = FALSE,
          session = session
        )
      }
    }) |>
      shiny::bindEvent(capabilities$updated, ignoreInit = TRUE)
  }

  shiny::observe({
    tab <- input$drawer_tabs
    shiny::req(tab)
    shinychat::chat_drawer_update("chat", title = drawer_title_for_tab(tab), session = session)
  }) |>
    shiny::bindEvent(input$drawer_tabs, ignoreInit = TRUE)

  # Dynamic model loading & non-destructive hot-swapping ----
  if (!client_locked) {
    switch_active_client <- function(svc, mod) {
      if (!rlang::is_scalar_character(svc) || !nzchar(svc) ||
            !rlang::is_scalar_character(mod) || !nzchar(mod)) {
        return(invisible(FALSE))
      }

      if (identical(svc, shiny::isolate(active_service())) &&
            identical(mod, shiny::isolate(active_model())) &&
            isTRUE(shiny::isolate(client_ready()))) {
        return(invisible(TRUE))
      }

      new_client <- rlang::try_fetch(
        {
          enforce_session_model_policy(svc, mod)
          create_ellmer_client(
            service = svc,
            model = mod,
            system_prompt = build_active_system_prompt()
          )
        },
        error = function(cnd) {
          gptstudio_toast(
            conditionMessage(cnd),
            header = t_txt("Could not switch model"),
            type = "danger",
            duration_s = NA,
            id = "model_switch_err",
            session = session
          )
          NULL
        }
      )

      if (is.null(new_client)) {
        return(invisible(FALSE))
      }

      if (isTRUE(allow_tools) && !is.null(capabilities)) {
        apply_tools_to_client(new_client, shiny::isolate(capabilities$tools))
      }
      chat$set_client(new_client, sync = TRUE)
      active_service(svc)
      active_model(mod)
      client_ready(TRUE)
      if (identical(mode, "local")) {
        save_user_config(service = svc, model = mod)
      }
      invisible(TRUE)
    }

    load_models_for_service <- function(svc) {
      spec <- get_provider_spec(svc)
      available <- rlang::try_fetch(
        get_available_models(svc),
        error = function(cnd) {
          gptstudio_toast(
            cli::ansi_strip(conditionMessage(cnd)),
            header = spec$label,
            type = "warning",
            duration_s = 5,
            id = "model_load_status",
            session = session
          )
          fallback_models(spec, allowed_models)
        }
      )

      filtered <- filter_allowed_models(
        service = svc,
        available_models = available,
        allowed_models = allowed_models
      )
      models <- filtered$models

      if (length(models) == 0L && length(filtered$missing) > 0L) {
        policy <- get_allowed_models_policy(allowed_models = allowed_models)
        if (identical(mode, "local") && is.null(allowed_models) &&
              !isTRUE(attr(policy, "restrict_providers"))) {
          stale_local_services(unique(c(shiny::isolate(stale_local_services()), spec$id)))
          gptstudio_toast(
            paste0(
              "Saved allowed_models for '", svc, "' (",
              paste(filtered$missing, collapse = ", "),
              ") did not match available models; showing all models. ",
              "Run set_allowed_models('", svc, "', NULL) to clear."
            ),
            header = spec$label,
            type = "warning",
            duration_s = 7,
            id = "allowed_models_stale",
            session = session
          )
          models <- available
        } else {
          gptstudio_toast(
            paste0("No allowed models are currently available for '", svc, "'."),
            header = spec$label,
            type = "danger",
            duration_s = NA,
            id = "allowed_models_empty",
            session = session
          )
        }
      } else {
        stale_local_services(setdiff(shiny::isolate(stale_local_services()), spec$id))
      }

      if (length(models) > 0L) {
        preferred <- shiny::isolate(active_model())
        selected_model <- if (preferred %in% models) preferred else models[[1L]]
        shiny::updateSelectInput(
          session = session,
          inputId = "model",
          choices = models,
          selected = selected_model
        )
        return(selected_model)
      }

      shiny::updateSelectInput(
        session = session,
        inputId = "model",
        choices = character(),
        selected = NULL
      )
      NULL
    }

    service_init_state <- new.env(parent = emptyenv())
    service_init_state$done <- FALSE

    shiny::observe({
      svc <- input$service
      shiny::req(svc)
      is_initial <- !isTRUE(service_init_state$done) &&
        identical(svc, shiny::isolate(active_service())) &&
        !isTRUE(input$refresh_models > 0L)
      service_init_state$done <- TRUE
      selected_service(svc)
      chosen_model <- load_models_for_service(svc)
      if (!is.null(chosen_model) && nzchar(chosen_model)) {
        should_swap <- !is_initial || !nzchar(initial_selection$model) ||
          (isTRUE(shiny::isolate(client_ready())) &&
             !identical(chosen_model, shiny::isolate(active_model())))
        if (should_swap) {
          switch_active_client(svc, chosen_model)
        }
      }
    }) |>
      shiny::bindEvent(input$service, input$refresh_models)

    shiny::observe({
      svc <- input$service
      mod <- input$model
      shiny::req(svc, mod, nzchar(mod))
      selected_service(svc)
      switch_active_client(svc, mod)
    }) |>
      shiny::bindEvent(input$model, ignoreInit = TRUE)

    output$provider_status_hint <- shiny::renderUI({
      svc <- selected_service()
      detected <- detect_configured_providers(check_local = identical(mode, "local"))
      row <- detected[detected$service == svc, , drop = FALSE]
      if (nrow(row) > 0L && isTRUE(row$configured[[1L]])) {
        htmltools::tags$span(
          class = "small text-success d-inline-flex align-items-center gap-1",
          bsicons::bs_icon("check-circle-fill"),
          row$source[[1L]]
        )
      } else {
        spec <- get_provider_spec(svc)
        env_hint <- paste(spec$env_vars, collapse = " / ")
        htmltools::tags$span(
          class = "small text-warning d-inline-flex align-items-center gap-1",
          bsicons::bs_icon("exclamation-triangle-fill"),
          env_hint
        )
      }
    })
  }

  # In-place system prompt updates ----
  shiny::observe({
    new_prompt <- build_active_system_prompt()
    rlang::try_fetch(
      chat$client$set_system_prompt(new_prompt),
      error = function(cnd) NULL
    )
  }) |>
    shiny::bindEvent(settings$prompt_updated, ignoreInit = TRUE)

  # Persistent footer status & usage bar + enterprise on_turn callback ----
  usage_tick <- shiny::reactiveVal(0L)

  shiny::observe({
    turn <- chat$last_turn()
    shiny::req(turn)
    usage_tick(usage_tick() + 1L)

    if (is.function(on_turn)) {
      rlang::try_fetch(
        on_turn(turn = turn, client = chat$client, session = session),
        error = function(cnd) {
          cli::cli_warn("Error in {.arg on_turn} callback: {conditionMessage(cnd)}")
        }
      )
    }
  }) |>
    shiny::bindEvent(chat$last_turn(), ignoreInit = TRUE)

  output$usage_footer <- shiny::renderUI({
    usage_tick()

    svc <- active_service()
    mod <- active_model()
    model_lbl <- if (client_locked) {
      rlang::try_fetch(chat$client$get_model(), error = function(cnd) "Custom client")
    } else {
      format_model_label(svc, mod)
    }

    model_pill <- if (client_locked) {
      htmltools::tags$span(
        class = "gptstudio-footer-pill",
        bsicons::bs_icon("lock", size = "0.85em"),
        model_lbl
      ) |>
        bslib::tooltip(t_txt("Model locked by app configuration"))
    } else {
      detected <- detect_configured_providers(check_local = identical(mode, "local"))
      row <- detected[detected$service == svc, , drop = FALSE]
      is_configured <- isTRUE(client_ready()) &&
        nrow(row) > 0L &&
        isTRUE(row$configured[[1L]])
      status_hint <- if (is_configured) {
        paste0(row$source[[1L]], " \u00b7 ", t_txt("Click to switch provider or model"))
      } else {
        spec <- rlang::try_fetch(get_provider_spec(svc), error = function(cnd) NULL)
        env_hint <- if (!is.null(spec)) paste(spec$env_vars, collapse = " / ") else ""
        paste0(env_hint, " \u00b7 ", t_txt("Click to switch provider or model"))
      }

      shiny::actionButton(
        inputId = "open_model",
        label = htmltools::tagList(
          if (is_configured) {
            bsicons::bs_icon("cpu", size = "0.85em")
          } else {
            bsicons::bs_icon("exclamation-triangle-fill", size = "0.85em", class = "text-warning")
          },
          htmltools::tags$span(model_lbl),
          bsicons::bs_icon("chevron-down", size = "0.75em", class = "gptstudio-footer-chevron")
        ),
        class = "gptstudio-footer-btn",
        `aria-label` = paste0(model_lbl, " - ", t_txt("Click to switch provider or model"))
      ) |>
        bslib::tooltip(status_hint)
    }

    use_proj <- identical(mode, "local") &&
      isTRUE(settings$use_project_instructions) &&
      !is.null(project_dir)
    proj <- if (use_proj) {
      read_project_instructions(project_dir)
    } else {
      NULL
    }

    project_pill <- if (!is.null(proj)) {
      shiny::actionButton(
        inputId = "footer_project_btn",
        label = htmltools::tagList(
          bsicons::bs_icon("file-earmark-text", size = "0.85em"),
          htmltools::tags$span(proj$filename)
        ),
        class = "gptstudio-footer-btn"
      ) |>
        bslib::tooltip(paste0(t_txt("Project instructions active:"), " ", proj$filename))
    }

    tool_labels <- if (!is.null(capabilities)) capabilities$active_labels else character()
    tools_pill <- if (length(tool_labels) > 0L) {
      shiny::actionButton(
        inputId = "footer_tools_btn",
        label = htmltools::tagList(
          bsicons::bs_icon("tools", size = "0.85em"),
          htmltools::tags$span(paste(tool_labels, collapse = ", "))
        ),
        class = "gptstudio-footer-btn"
      ) |>
        bslib::tooltip(t_txt("Click to manage Tools & Context"))
    }

    usage_text <- format_usage_summary(chat$client)

    htmltools::div(
      class = "gptstudio-footer-bar",
      model_pill,
      project_pill,
      tools_pill,
      if (nzchar(usage_text)) {
        htmltools::tags$span(class = "gptstudio-footer-pill", usage_text)
      }
    )
  })

  # Opt-in inline voice input ----
  output$voice_input_slot <- shiny::renderUI({
    if (!isTRUE(settings$audio_input)) {
      return(NULL)
    }
    input_audio_clip(
      id = "clip",
      record_label = t_txt("Voice input"),
      stop_label = t_txt("Stop and transcribe"),
      show_mic_settings = FALSE,
      compact = TRUE
    )
  })

  shiny::observe({
    err <- input$clip_error
    shiny::req(err)
    gptstudio_toast(
      err$message %||% "Microphone unavailable or permission denied.",
      header = t_txt("Microphone error"),
      type = "warning",
      duration_s = 6,
      id = "audio_mic_err",
      session = session
    )
  }) |>
    shiny::bindEvent(input$clip_error, ignoreInit = TRUE)

  shiny::observe({
    shiny::req(input$clip)
    clip_data <- input$clip

    reset_voice_ui <- function() {
      if (!inherits(session, "MockShinySession")) {
        session$sendCustomMessage("gptstudio-voice-state", list(id = "clip", state = "idle"))
      }
    }

    res <- rlang::try_fetch(
      transcribe_audio_async(clip_data),
      error = function(cnd) {
        reset_voice_ui()
        gptstudio_toast(
          conditionMessage(cnd),
          header = t_txt("Audio transcription failed"),
          type = "danger",
          duration_s = NA,
          id = "audio_err",
          session = session
        )
        NULL
      }
    )

    handle_transcript <- function(text) {
      reset_voice_ui()
      if (!is.null(text) && nzchar(trimws(text))) {
        chat$update_user_input(value = trimws(text), submit = FALSE, focus = TRUE)
      }
    }

    if (inherits(res, "promise")) {
      promises::then(
        res,
        onFulfilled = handle_transcript,
        onRejected = function(err) {
          reset_voice_ui()
          gptstudio_toast(
            conditionMessage(err),
            header = t_txt("Audio transcription failed"),
            type = "danger",
            duration_s = NA,
            id = "audio_err",
            session = session
          )
        }
      )
    } else {
      handle_transcript(res)
    }
  }) |>
    shiny::bindEvent(input$clip, ignoreInit = TRUE)

  invisible(chat)
}

format_usage_summary <- function(client) {
  if (is.null(client)) {
    return("")
  }

  tokens <- rlang::try_fetch(client$get_tokens(), error = function(cnd) NULL)
  if (is.null(tokens) || !is.data.frame(tokens) || nrow(tokens) == 0L) {
    return("")
  }

  in_tok <- sum(tokens$input %||% tokens$tokens_input %||% 0, na.rm = TRUE)
  out_tok <- sum(tokens$output %||% tokens$tokens_output %||% 0, na.rm = TRUE)
  if ((in_tok + out_tok) <= 0) {
    return("")
  }

  cost <- rlang::try_fetch(client$get_cost(), error = function(cnd) NULL)
  cost_str <- if (is.numeric(cost) && length(cost) == 1L && !is.na(cost) && cost > 0) {
    sprintf(" \u00b7 Est. cost: $%.4f", cost)
  } else {
    ""
  }

  sprintf(
    "Session tokens: %s in / %s out%s",
    format(in_tok, big.mark = ","),
    format(out_tok, big.mark = ","),
    cost_str
  )
}

create_fallback_placeholder_client <- function(system_prompt = NULL, reason = NULL) {
  state <- new.env(parent = emptyenv())
  state$turns <- list()
  state$system_prompt <- system_prompt
  state$tools <- list()
  state$reason <- reason %||% paste(
    "No AI provider is configured.",
    "Open Model & Provider in the footer to choose a working provider."
  )

  fail_offline <- function(...) {
    cli::cli_abort(c(
      "Chat submission is disabled because provider setup failed.",
      "i" = state$reason,
      "i" = "Select a configured provider and model in the Model drawer to continue."
    ))
  }

  client <- new.env(parent = emptyenv())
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
  client$get_model <- function() "Not configured"
  client$get_tokens <- function(...) {
    data.frame(
      input = integer(),
      output = integer(),
      stringsAsFactors = FALSE
    )
  }
  client$get_cost <- function(...) 0
  client$last_turn <- function(...) NULL
  client$chat <- fail_offline
  client$chat_async <- fail_offline
  client$stream <- fail_offline
  client$stream_async <- fail_offline
  client$clone <- function(...) {
    cloned <- create_fallback_placeholder_client(
      system_prompt = state$system_prompt,
      reason = state$reason
    )
    cloned$set_turns(state$turns)
    cloned$set_tools(state$tools)
    cloned
  }

  structure(client, class = c("gptstudio_unconfigured_chat", "Chat"))
}
