mod_settings_ui <- function(id,
                            translator = create_translator(),
                            mode = "local",
                            project_instructions = NULL) {
  ns <- shiny::NS(id)
  t_txt <- function(key) safe_translate_text(translator, key)

  saved_prompts <- get_custom_prompts()
  prompt_choices <- c(
    stats::setNames("", t_txt("(None)")),
    stats::setNames(names(saved_prompts), names(saved_prompts))
  )

  project_toggle <- if (identical(mode, "local")) {
    proj_label <- if (!is.null(project_instructions)) {
      htmltools::tags$span(
        t_txt("Use project instructions"),
        htmltools::tags$code(
          class = "ms-1 small",
          project_instructions$filename
        )
      )
    } else {
      htmltools::tags$span(
        t_txt("Auto-load project instructions"),
        htmltools::tags$span(
          class = "text-muted small ms-1",
          "(btw.md / AGENTS.md)"
        )
      )
    }

    bslib::input_switch(
      id = ns("use_project_instructions"),
      label = proj_label,
      value = isTRUE(getOption("gptstudio.use_project_instructions", TRUE)),
      width = "100%"
    )
  }

  custom_preset_controls <- if (identical(mode, "local")) {
    htmltools::tagList(
      bs_select_input(
        inputId = ns("preset_select"),
        label = t_txt("Saved prompt presets"),
        choices = prompt_choices,
        selected = "",
        width = "100%"
      ),
      htmltools::div(
        class = "d-flex align-items-center gap-1 mb-3 gptstudio-preset-row",
        shiny::textInput(
          inputId = ns("preset_name"),
          label = NULL,
          placeholder = t_txt("Preset name..."),
          width = "100%"
        ),
        shiny::actionButton(
          inputId = ns("save_preset"),
          label = bsicons::bs_icon("bookmark-plus", title = t_txt("Save custom prompt preset")),
          class = "btn-sm gptstudio-btn-subtle",
          `aria-label` = t_txt("Save custom prompt preset")
        ) |>
          bslib::tooltip(t_txt("Save custom prompt preset")),
        shiny::actionButton(
          inputId = ns("delete_preset"),
          label = bsicons::bs_icon("trash", title = t_txt("Delete selected preset")),
          class = "btn-sm gptstudio-btn-subtle",
          `aria-label` = t_txt("Delete selected preset")
        ) |>
          bslib::tooltip(t_txt("Delete selected preset"))
      )
    )
  }

  bslib::accordion(
    id = ns("settings_accordion"),
    open = c("Assistant behavior"),
    multiple = TRUE,
    bslib::accordion_panel(
      title = t_txt("Assistant behavior"),
      value = "Assistant behavior",
      icon = bsicons::bs_icon("robot"),
      bs_select_input(
        inputId = ns("task"),
        label = t_txt("Task"),
        choices = stats::setNames(
          c("coding", "general", "advanced developer", "custom"),
          c(
            t_txt("Coding"),
            t_txt("General"),
            t_txt("Advanced developer"),
            t_txt("Custom")
          )
        ),
        selected = getOption("gptstudio.task", "coding"),
        width = "100%"
      ),
      shiny::conditionalPanel(
        condition = "input.task == 'coding'",
        ns = ns,
        bs_select_input(
          inputId = ns("style"),
          label = t_txt("Programming Style"),
          choices = stats::setNames(
            c("tidyverse", "base", "no preference"),
            c(
              t_txt("Tidyverse"),
              t_txt("Base R"),
              t_txt("No preference")
            )
          ),
          selected = getOption("gptstudio.code_style", "no preference"),
          width = "100%"
        ),
        bs_select_input(
          inputId = ns("skill"),
          label = t_txt("Programming Skill"),
          choices = stats::setNames(
            c("beginner", "intermediate", "advanced", "genius"),
            c(
              t_txt("Beginner"),
              t_txt("Intermediate"),
              t_txt("Advanced"),
              t_txt("Genius")
            )
          ),
          selected = getOption("gptstudio.skill", "beginner"),
          width = "100%"
        )
      ),
      shiny::conditionalPanel(
        condition = "input.task == 'custom'",
        ns = ns,
        shiny::textAreaInput(
          inputId = ns("custom_prompt"),
          label = t_txt("Custom Prompt"),
          value = getOption("gptstudio.custom_prompt", ""),
          rows = 4,
          width = "100%"
        ),
        custom_preset_controls
      ),
      project_toggle
    ),
    bslib::accordion_panel(
      title = t_txt("UI & Input"),
      value = "UI & Input",
      icon = bsicons::bs_icon("sliders"),
      bslib::input_switch(
        id = ns("audio_input"),
        label = t_txt("Audio as Input"),
        value = isTRUE(getOption("gptstudio.audio_input", FALSE)),
        width = "100%"
      ),
      bs_select_input(
        inputId = ns("language"),
        label = t_txt("Language"),
        choices = supported_language_choices(),
        selected = normalize_language_code(translator$get_translation_language()),
        width = "100%"
      )
    ),
    bslib::accordion_panel(
      title = t_txt("Active system prompt"),
      value = "Active system prompt",
      icon = bsicons::bs_icon("code-square"),
      shiny::uiOutput(ns("prompt_preview"))
    )
  )
}

mod_settings_server <- function(id,
                                translator = create_translator(),
                                mode = "local",
                                current_service = NULL,
                                current_model = NULL,
                                project_dir = NULL,
                                locked_system_prompt = NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    rv <- shiny::reactiveValues(
      task = getOption("gptstudio.task", "coding"),
      style = getOption("gptstudio.code_style", "no preference"),
      skill = getOption("gptstudio.skill", "beginner"),
      custom_prompt = getOption("gptstudio.custom_prompt", "") %||% "",
      audio_input = isTRUE(getOption("gptstudio.audio_input", FALSE)),
      language = normalize_language_code(translator$get_translation_language()),
      use_project_instructions = identical(mode, "local") &&
        isTRUE(getOption("gptstudio.use_project_instructions", TRUE)),
      prompt_updated = 0L,
      language_updated = 0L
    )

    init_state <- new.env(parent = emptyenv())
    init_state$done <- FALSE

    shiny::observe({
      prev_lang <- rv$language
      prev_task <- rv$task
      prev_style <- rv$style
      prev_skill <- rv$skill
      prev_custom <- rv$custom_prompt
      prev_use_proj <- rv$use_project_instructions

      rv$task <- input$task %||% rv$task
      rv$style <- input$style %||% rv$style
      rv$skill <- input$skill %||% rv$skill
      rv$custom_prompt <- input$custom_prompt %||% ""
      rv$audio_input <- isTRUE(input$audio_input)
      rv$language <- normalize_language_code(input$language %||% rv$language)
      if (identical(mode, "local") && !is.null(input$use_project_instructions)) {
        rv$use_project_instructions <- isTRUE(input$use_project_instructions)
      }

      if (!isTRUE(init_state$done)) {
        init_state$done <- TRUE
        return()
      }

      prompt_changed <- !identical(prev_task, rv$task) ||
        !identical(prev_style, rv$style) ||
        !identical(prev_skill, rv$skill) ||
        !identical(prev_custom, rv$custom_prompt) ||
        !identical(prev_use_proj, rv$use_project_instructions)
      if (prompt_changed) {
        rv$prompt_updated <- rv$prompt_updated + 1L
      }

      if (identical(mode, "local")) {
        save_user_config(
          code_style = rv$style,
          skill = rv$skill,
          task = rv$task,
          language = rv$language,
          service = if (is.function(current_service)) shiny::isolate(current_service()) else NULL,
          model = if (is.function(current_model)) shiny::isolate(current_model()) else NULL,
          custom_prompt = rv$custom_prompt,
          audio_input = rv$audio_input,
          use_project_instructions = rv$use_project_instructions
        )
      }

      if (!identical(prev_lang, rv$language)) {
        rv$language_updated <- rv$language_updated + 1L
        if (!inherits(session, "MockShinySession") && is.function(session$reload)) {
          shiny::updateQueryString(
            paste0("?lang=", rv$language),
            mode = "replace",
            session = session
          )
          session$reload()
        }
      }
    }) |>
      shiny::bindEvent(
        input$task,
        input$style,
        input$skill,
        input$custom_prompt,
        input$audio_input,
        input$language,
        input$use_project_instructions,
        ignoreInit = FALSE
      )

    output$prompt_preview <- shiny::renderUI({
      updated <- rv$prompt_updated
      txt <- if (!is.null(locked_system_prompt) && identical(updated, 0L)) {
        locked_system_prompt
      } else {
        chat_create_system_prompt(
          style = rv$style,
          skill = rv$skill,
          task = rv$task,
          custom_prompt = rv$custom_prompt,
          in_source = FALSE,
          project_dir = project_dir,
          include_project_instructions = identical(mode, "local") &&
            isTRUE(rv$use_project_instructions)
        )
      }
      htmltools::tags$pre(class = "gptstudio-prompt-preview", txt)
    })

    if (identical(mode, "local")) {
      shiny::observe({
        selected <- input$preset_select
        if (!is.null(selected) && nzchar(selected)) {
          prompts <- get_custom_prompts()
          if (selected %in% names(prompts)) {
            shiny::updateSelectInput(session, "task", selected = "custom")
            shiny::updateTextAreaInput(session, "custom_prompt", value = prompts[[selected]])
          }
        }
      }) |>
        shiny::bindEvent(input$preset_select, ignoreInit = TRUE)

      shiny::observe({
        nm <- trimws(input$preset_name %||% "")
        txt <- input$custom_prompt %||% ""
        if (!nzchar(nm) || !nzchar(trimws(txt))) {
          gptstudio_toast(
            safe_translate_text(translator, "Enter both a preset name and custom prompt text."),
            header = safe_translate_text(translator, "Saved prompt presets"),
            type = "warning",
            duration_s = 4,
            session = session
          )
          return()
        }
        prompts <- save_custom_prompt(nm, txt)
        choices <- c(
          stats::setNames("", safe_translate_text(translator, "(None)")),
          stats::setNames(names(prompts), names(prompts))
        )
        shiny::updateSelectInput(session, "preset_select", choices = choices, selected = nm)
        shiny::updateTextInput(session, "preset_name", value = "")
        gptstudio_toast(
          paste(safe_translate_text(translator, "Saved prompt preset:"), nm),
          type = "success",
          duration_s = 3,
          session = session
        )
      }) |>
        shiny::bindEvent(input$save_preset, ignoreInit = TRUE)

      shiny::observe({
        nm <- input$preset_select %||% ""
        if (!nzchar(nm)) {
          return()
        }
        prompts <- delete_custom_prompt(nm)
        choices <- c(
          stats::setNames("", safe_translate_text(translator, "(None)")),
          stats::setNames(names(prompts), names(prompts))
        )
        shiny::updateSelectInput(session, "preset_select", choices = choices, selected = "")
        gptstudio_toast(
          safe_translate_text(translator, "Deleted!"),
          type = "info",
          duration_s = 3,
          session = session
        )
      }) |>
        shiny::bindEvent(input$delete_preset, ignoreInit = TRUE)
    }

    rv
  })
}
