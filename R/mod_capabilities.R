mod_capabilities_ui <- function(
  id,
  translator = create_translator(),
  project_instructions = NULL,
  saved_tools = default_tools_config()
) {
  ns <- shiny::NS(id)
  t_txt <- function(key) safe_translate_text(translator, key)
  saved <- utils::modifyList(default_tools_config(), saved_tools %||% list())

  info_tip <- function(label_key, tip_key) {
    tip_text <- t_txt(tip_key)
    htmltools::tags$span(
      t_txt(label_key),
      bslib::tooltip(
        htmltools::tags$button(
          type = "button",
          class = "btn btn-link btn-sm p-0 ms-1 gptstudio-info-btn",
          `aria-label` = paste0(t_txt("More information"), ": ", t_txt(label_key)),
          bsicons::bs_icon("info-circle", title = t_txt("More information"))
        ),
        tip_text
      )
    )
  }

  has_btw <- rlang::is_installed("btw")
  has_mcp <- rlang::is_installed("mcptools")
  live_ready <- isTRUE(getOption("gptstudio.live_session_ready", FALSE))

  proj_banner <- if (!is.null(project_instructions)) {
    htmltools::div(
      class = "alert alert-info py-2 px-3 small mb-3 d-flex align-items-center gap-2",
      bsicons::bs_icon("file-earmark-text"),
      htmltools::tags$span(
        t_txt("Project instructions active:"),
        " ",
        htmltools::tags$code(project_instructions$filename)
      )
    )
  } else {
    htmltools::div(
      class = "small text-muted mb-3",
      t_txt("No btw.md or AGENTS.md found in this project.")
    )
  }

  btw_section <- if (has_btw) {
    htmltools::tagList(
      bslib::input_switch(
        id = ns("enable_docs"),
        label = info_tip(
          "R Documentation & Vignettes",
          "Allow the assistant to look up installed R help pages and vignettes via {btw}."
        ),
        value = isTRUE(saved$enable_docs),
        width = "100%"
      ),
      bslib::input_switch(
        id = ns("enable_files"),
        label = info_tip(
          "Read Project Files",
          "Allow the assistant to list and read files in your working directory (read-only)."
        ),
        value = isTRUE(saved$enable_files),
        width = "100%"
      ),
      bslib::input_switch(
        id = ns("enable_sessioninfo"),
        label = info_tip(
          "R Session & Installed Packages",
          "Allow the assistant to inspect R version, platform, and installed package versions."
        ),
        value = isTRUE(saved$enable_sessioninfo),
        width = "100%"
      ),
      htmltools::h6(
        class = "fw-semibold mt-3 mb-2 d-flex align-items-center gap-1",
        bsicons::bs_icon("exclamation-triangle", size = "0.9em", class = "text-warning"),
        t_txt("Write & Execute ({btw})")
      ),
      bslib::input_switch(
        id = ns("enable_files_write"),
        label = info_tip(
          "Edit & Write Project Files",
          paste(
            "Allow the assistant to create, edit, replace, or patch files",
            "in your working directory via {btw}."
          )
        ),
        value = isTRUE(saved$enable_files_write),
        width = "100%"
      ),
      bslib::input_switch(
        id = ns("enable_run_r"),
        label = info_tip(
          "Run R Code (Background R)",
          paste(
            "Execute R code and render plots inside gptstudio's background R process.",
            "For your interactive IDE console, enable Live R Console or Positron MCP below."
          )
        ),
        value = isTRUE(saved$enable_run_r),
        width = "100%"
      )
    )
  } else {
    htmltools::div(
      class = "alert alert-secondary py-2 px-3 small",
      t_txt(paste(
        "Install the {btw} package to enable opt-in",
        "R documentation, project file, and session tools:"
      )),
      htmltools::tags$pre(class = "mb-0 mt-1", 'install.packages("btw")')
    )
  }

  live_status_hint <- if (live_ready) {
    htmltools::div(
      class = "small text-success mb-2 d-flex align-items-center gap-1",
      bsicons::bs_icon("check-circle-fill", size = "0.85em"),
      t_txt("Live R console session is active and ready to connect.")
    )
  } else {
    htmltools::div(
      class = "small text-muted mb-2",
      t_txt(paste(
        "Run mcptools::mcp_session() in RStudio/Positron",
        "or launch gptstudio_chat(live_session = TRUE)."
      ))
    )
  }

  positron_mcp_section <- htmltools::tagList(
    bslib::input_switch(
      id = ns("enable_positron_mcp"),
      label = info_tip(
        "Positron MCP",
        paste(
          "Connect to Positron's built-in MCP server to run R/Python code",
          "and inspect plots in your active Positron consoles."
        )
      ),
      value = isTRUE(saved$enable_positron_mcp),
      width = "100%"
    ),
    shiny::conditionalPanel(
      condition = "input.enable_positron_mcp == true",
      ns = ns,
      htmltools::div(
        class = "ps-2 border-start mb-3",
        htmltools::div(
          class = "small text-muted mb-2",
          t_txt(paste(
            "In Positron, enable ai.mcp.enabled, run",
            "Positron MCP: Show Connected Agents -> Copy Connection Details,",
            "and paste it below."
          ))
        ),
        shiny::textAreaInput(
          inputId = ns("positron_mcp_input"),
          label = t_txt("Positron MCP connection details"),
          value = saved$positron_mcp_input %||% "",
          placeholder = paste(
            "export POSITRON_MCP_URL=http://127.0.0.1:.../mcp/...",
            "export POSITRON_MCP_TOKEN=...",
            sep = "\n"
          ),
          rows = 3,
          width = "100%"
        ),
        shiny::uiOutput(ns("positron_mcp_status")),
        htmltools::tags$details(
          class = "mb-2",
          htmltools::tags$summary(
            class = "small text-muted",
            t_txt("Separate bearer token (optional, for plain URLs)")
          ),
          htmltools::div(
            class = "mt-2",
            shiny::passwordInput(
              inputId = ns("positron_mcp_token"),
              label = NULL,
              value = saved$positron_mcp_token %||% "",
              placeholder = t_txt("Paste bearer token"),
              width = "100%"
            )
          )
        ),
        shiny::actionButton(
          inputId = ns("connect_positron_mcp"),
          label = htmltools::tagList(
            bsicons::bs_icon("plug"),
            " ",
            t_txt("Connect Positron MCP")
          ),
          class = "btn-sm gptstudio-btn-subtle w-100"
        )
      )
    )
  )

  mcp_section <- if (has_mcp) {
    htmltools::tagList(
      bslib::input_switch(
        id = ns("enable_live_session"),
        label = info_tip(
          "Live R Console Session",
          paste(
            "Bridge into your interactive RStudio or Positron R console",
            "to inspect live objects, read the active editor, and run R code in place."
          )
        ),
        value = isTRUE(saved$enable_live_session),
        width = "100%"
      ),
      shiny::conditionalPanel(
        condition = "input.enable_live_session == true",
        ns = ns,
        live_status_hint
      ),
      bslib::input_switch(
        id = ns("enable_mcp"),
        label = info_tip(
          "External MCP Servers",
          paste(
            "Connect to external MCP servers defined in",
            "~/.config/mcptools/config.json or a custom JSON file."
          )
        ),
        value = isTRUE(saved$enable_mcp),
        width = "100%"
      ),
      shiny::conditionalPanel(
        condition = "input.enable_mcp == true",
        ns = ns,
        shiny::textInput(
          inputId = ns("mcp_config"),
          label = t_txt("MCP config JSON path (optional)"),
          value = saved$mcp_config %||% "",
          placeholder = t_txt("Leave blank for default mcptools config"),
          width = "100%"
        )
      )
    )
  } else {
    htmltools::div(
      class = "alert alert-secondary py-2 px-3 small",
      t_txt(paste(
        "Install {mcptools} to bridge Positron MCP,",
        "live RStudio sessions, or external MCP servers:"
      )),
      htmltools::tags$pre(class = "mb-0 mt-1", 'install.packages("mcptools")')
    )
  }

  htmltools::div(
    class = "py-2",
    proj_banner,
    htmltools::p(
      class = "small text-muted mb-3",
      t_txt(paste(
        "All tools are off by default for privacy.",
        "Enable only what you want shared with the model."
      ))
    ),
    htmltools::h6(class = "fw-semibold mb-2", t_txt("Local R Tools ({btw})")),
    btw_section,
    htmltools::tags$hr(class = "my-3"),
    htmltools::h6(class = "fw-semibold mb-2", t_txt("Live IDE Console & MCP ({mcptools})")),
    positron_mcp_section,
    mcp_section,
    shiny::uiOutput(ns("tools_summary"))
  )
}

mod_capabilities_server <- function(
  id,
  allow_tools = TRUE,
  translator = create_translator(),
  mode = "local",
  saved_tools = NULL
) {
  shiny::moduleServer(id, function(input, output, session) {
    t_txt <- function(key) safe_translate_text(translator, key)

    init_tools <- if (isTRUE(allow_tools) && identical(mode, "local")) {
      utils::modifyList(
        default_tools_config(),
        saved_tools %||% read_saved_tools_config(mode = "local")
      )
    } else {
      default_tools_config()
    }

    rv <- shiny::reactiveValues(
      enable_docs = isTRUE(init_tools$enable_docs),
      enable_files = isTRUE(init_tools$enable_files),
      enable_files_write = isTRUE(init_tools$enable_files_write),
      enable_run_r = isTRUE(init_tools$enable_run_r),
      enable_sessioninfo = isTRUE(init_tools$enable_sessioninfo),
      enable_live_session = isTRUE(init_tools$enable_live_session),
      enable_positron_mcp = isTRUE(init_tools$enable_positron_mcp),
      positron_mcp_input = init_tools$positron_mcp_input %||% "",
      positron_mcp_token = init_tools$positron_mcp_token %||% "",
      last_auto_positron_input = trimws(init_tools$positron_mcp_input %||% ""),
      positron_connected_url = NULL,
      positron_using_env = FALSE,
      enable_mcp = isTRUE(init_tools$enable_mcp),
      mcp_config = init_tools$mcp_config %||% "",
      tools = list(),
      active_labels = character(),
      updated = 0L
    )

    refresh_tools <- function(
      connect_positron = FALSE,
      auto_connect = FALSE,
      persist = TRUE,
      from_saved = FALSE
    ) {
      if (!isTRUE(from_saved)) {
        rv$enable_docs <- isTRUE(allow_tools) && isTRUE(input$enable_docs)
        rv$enable_files <- isTRUE(allow_tools) && isTRUE(input$enable_files)
        rv$enable_files_write <- isTRUE(allow_tools) && isTRUE(input$enable_files_write)
        rv$enable_run_r <- isTRUE(allow_tools) && isTRUE(input$enable_run_r)
        rv$enable_sessioninfo <- isTRUE(allow_tools) && isTRUE(input$enable_sessioninfo)
        rv$enable_live_session <- isTRUE(allow_tools) && isTRUE(input$enable_live_session)
        rv$enable_positron_mcp <- isTRUE(allow_tools) && isTRUE(input$enable_positron_mcp)
        rv$enable_mcp <- isTRUE(allow_tools) && isTRUE(input$enable_mcp)
        rv$mcp_config <- input$mcp_config %||% ""

        if (isTRUE(connect_positron)) {
          rv$positron_mcp_input <- input$positron_mcp_input %||% ""
          rv$positron_mcp_token <- if (isTRUE(auto_connect)) {
            ""
          } else {
            input$positron_mcp_token %||% ""
          }
        } else if (
          isTRUE(rv$enable_positron_mcp) &&
            !nzchar(trimws(rv$positron_mcp_input)) &&
            is_complete_positron_mcp_paste(input$positron_mcp_input)
        ) {
          rv$positron_mcp_input <- input$positron_mcp_input %||% ""
          rv$positron_mcp_token <- ""
          connect_positron <- TRUE
        }
      }

      has_input <- nzchar(trimws(rv$positron_mcp_input))
      env_cfg <- if (!has_input) detect_positron_mcp_env() else NULL
      using_env <- !has_input && !is.null(env_cfg)
      eff_input <- if (has_input) {
        rv$positron_mcp_input
      } else if (using_env) {
        env_cfg$url
      } else {
        ""
      }
      eff_token <- if (has_input) {
        rv$positron_mcp_token
      } else if (using_env) {
        env_cfg$token
      } else {
        ""
      }

      if (isTRUE(connect_positron) && !nzchar(trimws(eff_input))) {
        gptstudio_toast(
          safe_translate_text(
            translator,
            "Paste Positron MCP connection details or a URL first."
          ),
          header = safe_translate_text(translator, "Positron MCP"),
          type = "warning",
          duration_s = 4,
          id = "positron_mcp_status",
          session = session
        )
      }

      pos_active <- isTRUE(rv$enable_positron_mcp) && nzchar(trimws(eff_input))

      warnings_seen <- character()
      rv$tools <- withCallingHandlers(
        build_capability_tools(
          enable_docs = rv$enable_docs,
          enable_files = rv$enable_files,
          enable_files_write = rv$enable_files_write,
          enable_run_r = rv$enable_run_r,
          enable_sessioninfo = rv$enable_sessioninfo,
          enable_live_session = rv$enable_live_session,
          enable_positron_mcp = pos_active,
          positron_mcp_input = eff_input,
          positron_mcp_token = eff_token,
          enable_mcp = rv$enable_mcp,
          mcp_config = rv$mcp_config,
          allow_tools = allow_tools
        ),
        warning = function(w) {
          warnings_seen <<- c(warnings_seen, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      )

      pos_warned <- any(grepl("Positron MCP", warnings_seen, fixed = TRUE))
      prev_connected <- !is.null(rv$positron_connected_url)
      if (isTRUE(pos_active) && !pos_warned) {
        display_url <- rlang::try_fetch(
          extract_positron_mcp_display_url(
            parse_positron_mcp_config(eff_input, token = eff_token)
          ),
          error = function(cnd) NULL
        )
        rv$positron_connected_url <- display_url %||% eff_input
        rv$positron_using_env <- using_env
      } else {
        rv$positron_connected_url <- NULL
        rv$positron_using_env <- FALSE
      }

      if (length(warnings_seen) > 0L) {
        gptstudio_toast(
          paste(unique(warnings_seen), collapse = "\n"),
          header = safe_translate_text(translator, "Tools & Context"),
          type = "warning",
          duration_s = 7,
          id = "tools_warning",
          session = session
        )
      } else if (
        !is.null(rv$positron_connected_url) &&
          length(rv$tools) > 0L &&
          (isTRUE(connect_positron) || (!prev_connected && isTRUE(using_env)))
      ) {
        gptstudio_toast(
          safe_translate_text(translator, "Connected to Positron MCP."),
          header = safe_translate_text(translator, "Positron MCP"),
          type = "success",
          duration_s = 4,
          id = "positron_mcp_status",
          session = session
        )
      }

      rv$active_labels <- active_capability_labels(
        enable_docs = rv$enable_docs,
        enable_files = rv$enable_files,
        enable_files_write = rv$enable_files_write,
        enable_run_r = rv$enable_run_r,
        enable_sessioninfo = rv$enable_sessioninfo,
        enable_live_session = rv$enable_live_session,
        enable_positron_mcp = !is.null(rv$positron_connected_url),
        enable_mcp = rv$enable_mcp,
        allow_tools = allow_tools
      )

      if (isTRUE(persist) && isTRUE(allow_tools) && identical(mode, "local")) {
        save_user_config(
          tools = list(
            enable_docs = rv$enable_docs,
            enable_files = rv$enable_files,
            enable_files_write = rv$enable_files_write,
            enable_run_r = rv$enable_run_r,
            enable_sessioninfo = rv$enable_sessioninfo,
            enable_live_session = rv$enable_live_session,
            enable_positron_mcp = rv$enable_positron_mcp,
            positron_mcp_input = rv$positron_mcp_input,
            positron_mcp_token = rv$positron_mcp_token,
            enable_mcp = rv$enable_mcp,
            mcp_config = rv$mcp_config
          )
        )
      }

      rv$updated <- rv$updated + 1L
    }

    has_saved_active <- isTRUE(allow_tools) && any(c(
      init_tools$enable_docs,
      init_tools$enable_files,
      init_tools$enable_files_write,
      init_tools$enable_run_r,
      init_tools$enable_sessioninfo,
      init_tools$enable_live_session,
      init_tools$enable_positron_mcp,
      init_tools$enable_mcp
    ))
    if (isTRUE(has_saved_active)) {
      shiny::observeEvent(
        TRUE,
        {
          refresh_tools(
            connect_positron = FALSE,
            persist = FALSE,
            from_saved = TRUE
          )
        },
        once = TRUE
      )
    }

    shiny::observe({
      refresh_tools(connect_positron = FALSE)
    }) |>
      shiny::bindEvent(
        input$enable_docs,
        input$enable_files,
        input$enable_files_write,
        input$enable_run_r,
        input$enable_sessioninfo,
        input$enable_live_session,
        input$enable_positron_mcp,
        input$enable_mcp,
        input$mcp_config,
        ignoreInit = TRUE
      )

    shiny::observe({
      if (!isTRUE(allow_tools) || !isTRUE(input$enable_positron_mcp)) {
        return()
      }
      trimmed <- trimws(input$positron_mcp_input %||% "")
      if (
        !identical(trimmed, rv$last_auto_positron_input) &&
          is_complete_positron_mcp_paste(trimmed)
      ) {
        rv$last_auto_positron_input <- trimmed
        refresh_tools(connect_positron = TRUE, auto_connect = TRUE)
      }
    }) |>
      shiny::bindEvent(input$positron_mcp_input, ignoreInit = TRUE)

    shiny::observe({
      refresh_tools(connect_positron = TRUE)
    }) |>
      shiny::bindEvent(input$connect_positron_mcp, ignoreInit = TRUE)

    output$positron_mcp_status <- shiny::renderUI({
      if (!is.null(rv$positron_connected_url)) {
        msg <- if (isTRUE(rv$positron_using_env)) {
          t_txt("Using POSITRON_MCP_URL from environment.")
        } else {
          t_txt("Connected to Positron MCP.")
        }
        return(
          htmltools::div(
            class = "small text-success mb-2",
            htmltools::div(
              class = "d-flex align-items-center gap-1",
              bsicons::bs_icon("check-circle-fill", size = "0.85em"),
              htmltools::tags$span(msg)
            ),
            htmltools::tags$code(
              class = "d-block text-truncate mt-1",
              rv$positron_connected_url
            )
          )
        )
      }

      if (!is.null(detect_positron_mcp_env())) {
        return(
          htmltools::div(
            class = "small text-success mb-2 d-flex align-items-center gap-1",
            bsicons::bs_icon("check-circle-fill", size = "0.85em"),
            htmltools::tags$span(
              t_txt("Detected POSITRON_MCP_URL in your environment.")
            )
          )
        )
      }

      NULL
    })

    output$tools_summary <- shiny::renderUI({
      n_tools <- length(rv$tools)
      if (n_tools == 0L) {
        return(NULL)
      }
      htmltools::div(
        class = "small text-muted mt-3 pt-2 border-top d-flex align-items-center gap-1",
        bsicons::bs_icon("check-circle"),
        sprintf(" %d tool%s registered on active chat.", n_tools, if (n_tools == 1L) "" else "s")
      )
    })

    rv
  })
}
