mod_capabilities_ui <- function(id,
                                translator = create_translator(),
                                project_instructions = NULL) {
  ns <- shiny::NS(id)
  t_txt <- function(key) safe_translate_text(translator, key)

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
        value = FALSE,
        width = "100%"
      ),
      bslib::input_switch(
        id = ns("enable_files"),
        label = info_tip(
          "Project Files",
          "Allow the assistant to list and read files in your working directory via {btw}."
        ),
        value = FALSE,
        width = "100%"
      ),
      bslib::input_switch(
        id = ns("enable_sessioninfo"),
        label = info_tip(
          "R Session & Installed Packages",
          "Allow the assistant to inspect R version, platform, and installed package versions."
        ),
        value = FALSE,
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

  mcp_section <- if (has_mcp) {
    htmltools::tagList(
      bslib::input_switch(
        id = ns("enable_mcp"),
        label = info_tip(
          "MCP Servers & Live IDE Session",
          paste(
            "Connect to Positron MCP, mcptools::mcp_session() in RStudio,",
            "or configured external MCP servers."
          )
        ),
        value = FALSE,
        width = "100%"
      ),
      shiny::conditionalPanel(
        condition = "input.enable_mcp == true",
        ns = ns,
        shiny::textInput(
          inputId = ns("mcp_config"),
          label = t_txt("MCP config JSON path (optional)"),
          value = "",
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
    htmltools::h6(class = "fw-semibold mb-2", t_txt("Model Context Protocol ({mcptools})")),
    mcp_section,
    shiny::uiOutput(ns("tools_summary"))
  )
}

mod_capabilities_server <- function(id,
                                    allow_tools = TRUE,
                                    translator = create_translator()) {
  shiny::moduleServer(id, function(input, output, session) {
    rv <- shiny::reactiveValues(
      enable_docs = FALSE,
      enable_files = FALSE,
      enable_sessioninfo = FALSE,
      enable_mcp = FALSE,
      mcp_config = "",
      tools = list(),
      active_labels = character(),
      updated = 0L
    )

    shiny::observe({
      rv$enable_docs <- isTRUE(allow_tools) && isTRUE(input$enable_docs)
      rv$enable_files <- isTRUE(allow_tools) && isTRUE(input$enable_files)
      rv$enable_sessioninfo <- isTRUE(allow_tools) && isTRUE(input$enable_sessioninfo)
      rv$enable_mcp <- isTRUE(allow_tools) && isTRUE(input$enable_mcp)
      rv$mcp_config <- input$mcp_config %||% ""

      rv$tools <- build_capability_tools(
        enable_docs = rv$enable_docs,
        enable_files = rv$enable_files,
        enable_sessioninfo = rv$enable_sessioninfo,
        enable_mcp = rv$enable_mcp,
        mcp_config = rv$mcp_config,
        allow_tools = allow_tools
      )

      rv$active_labels <- active_capability_labels(
        enable_docs = rv$enable_docs,
        enable_files = rv$enable_files,
        enable_sessioninfo = rv$enable_sessioninfo,
        enable_mcp = rv$enable_mcp,
        allow_tools = allow_tools
      )

      rv$updated <- rv$updated + 1L
    }) |>
      shiny::bindEvent(
        input$enable_docs,
        input$enable_files,
        input$enable_sessioninfo,
        input$enable_mcp,
        input$mcp_config,
        ignoreInit = TRUE
      )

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
