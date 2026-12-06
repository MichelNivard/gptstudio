#' Get IDE Theme Information
#'
#' Retrieves the current RStudio or Positron IDE theme information including
#' whether it is a dark theme and the background and foreground colors in
#' hexadecimal format.
#'
#' @return A list with components `is_dark`, `bg`, and `fg`. If IDE theme
#'   metadata is unavailable, returns fallback dark-mode defaults.
#'
#' @examples
#' theme_info <- get_ide_theme_info()
#' print(theme_info)
#'
#' @export
get_ide_theme_info <- function() {
  if (rstudioapi::isAvailable()) {
    rlang::try_fetch(
      {
        rstudio_theme_info <- rstudioapi::getThemeInfo()
        list(
          is_dark = isTRUE(rstudio_theme_info$dark),
          bg = rgb_str_to_hex(rstudio_theme_info$background),
          fg = rgb_str_to_hex(rstudio_theme_info$foreground)
        )
      },
      error = function(cnd) {
        fallback_theme()
      }
    )
  } else {
    fallback_theme()
  }
}

fallback_theme <- function() {
  list(
    is_dark = TRUE,
    bg = "#181818",
    fg = "#C1C1C1"
  )
}

rgb_str_to_hex <- function(rgb_string) {
  rlang::check_installed("grDevices")
  rgb_vec <- unlist(strsplit(gsub("[rgba() ]", "", rgb_string), ","))
  grDevices::rgb(
    red = as.numeric(rgb_vec[1]),
    green = as.numeric(rgb_vec[2]),
    blue = as.numeric(rgb_vec[3]),
    names = FALSE,
    maxColorValue = 255
  ) |>
    unname()
}

bs_select_input <- function(inputId, # nolint: object_name_linter
                            label,
                            choices,
                            selected = NULL,
                            width = "100%") {
  shiny::selectizeInput(
    inputId = inputId,
    label = label,
    choices = choices,
    selected = selected,
    width = width,
    options = list(dropdownParent = "body")
  )
}

create_chat_app_theme <- function(ide_colors = NULL) {
  theme <- shinychat::page_chat_theme()
  bslib::bs_add_rules(
    theme,
    "
    /* Compact, crisp Bootstrap 5 selectize inputs inside drawers */
    .selectize-control.single .selectize-input,
    .selectize-control.single .selectize-input.input-active {
      min-height: 31px;
      padding: 0.25rem 2rem 0.25rem 0.5rem;
      font-size: 0.875rem;
      line-height: 1.5;
      background-color: var(--bs-body-bg);
      color: var(--bs-body-color);
      border-color: var(--bs-border-color);
      border-radius: var(--bs-border-radius-sm);
      box-shadow: none;
    }
    .selectize-control.single .selectize-input > input {
      font-size: 0.875rem;
      color: var(--bs-body-color);
    }
    .selectize-dropdown {
      z-index: 1060 !important;
      font-size: 0.875rem;
      background-color: var(--bs-body-bg);
      color: var(--bs-body-color);
      border-color: var(--bs-border-color);
      box-shadow: 0 0.5rem 1rem rgba(0, 0, 0, 0.18);
    }
    .selectize-dropdown .optgroup-header {
      font-size: 0.75rem;
      font-weight: 600;
      text-transform: uppercase;
      letter-spacing: 0.03em;
      color: var(--bs-secondary-color);
      background-color: var(--bs-tertiary-bg);
      padding: 0.25rem 0.5rem;
    }
    .selectize-dropdown .option {
      padding: 0.3rem 0.6rem;
      color: var(--bs-body-color);
    }
    .selectize-dropdown .option.active,
    .selectize-dropdown .option:hover {
      background-color: var(--bs-tertiary-bg);
      color: var(--bs-emphasis-color);
    }
    .selectize-dropdown .option.selected {
      background-color: var(--bs-primary);
      color: #fff;
    }
    /* Keep 3-tab drawer navigation on a single clean horizontal line */
    #drawer_tabs.nav-underline {
      flex-wrap: nowrap;
      gap: 0.75rem;
      font-size: 0.875rem;
    }
    #drawer_tabs.nav-underline .nav-link {
      white-space: nowrap;
      padding-left: 0.15rem;
      padding-right: 0.15rem;
    }
    /* Hide duplicate floating drawer trigger on desktop where header toolbar is visible */
    @media (min-width: 768px) {
      shiny-chat-container .shiny-chat-drawer-trigger {
        display: none;
      }
    }
    /* Keep collapsed mobile sidebar toolbar neat on one horizontal row */
    .shiny-chat-page-controls-mount-mobile {
      padding: 0.5rem 3.25rem 0.5rem 0.75rem;
      border-bottom: 1px solid var(--bs-border-color);
    }
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-controls,
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-toolbar,
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-toolbar-scoped,
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-toolbar-global {
      flex-direction: row !important;
      align-items: center !important;
      justify-content: flex-start !important;
      gap: 0.35rem;
    }
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-toolbar-content > *,
    .shiny-chat-page-controls-mount-mobile .shiny-chat-page-toolbar-global > * {
      width: auto !important;
    }
    /* Position compact voice mic button directly inside the chat input box beside Send */
    .shiny-chat-composer:has(audio-clipper[data-compact='true']) .shiny-chat-input .tiptap {
      padding-right: 68px !important;
    }
    .shiny-chat-composer:has(audio-clipper[data-voice-state='recording'])
      .shiny-chat-input .tiptap {
      padding-right: 152px !important;
    }
    .shiny-chat-composer:has(audio-clipper[data-voice-state='transcribing'])
      .shiny-chat-input .tiptap {
      padding-right: 148px !important;
    }
    .shiny-chat-composer:has(audio-clipper[data-compact='true']) .shiny-chat-input-toolbar {
      height: 0;
      min-height: 0;
      padding: 0 !important;
      margin: 0 !important;
      overflow: visible;
      position: relative;
    }
    .shiny-chat-composer:has(audio-clipper[data-compact='true'])
      audio-clipper[data-compact='true'] {
      position: absolute;
      right: 38px;
      bottom: 6px;
      z-index: 3;
    }
    .gptstudio-voice-inline {
      display: inline-flex;
      align-items: center;
    }
    .gptstudio-voice-mic-btn {
      width: 24px;
      height: 24px;
      padding: 0;
      border: 0;
      border-radius: 50%;
      background: transparent;
      color: var(--bs-secondary-color);
      display: inline-flex;
      align-items: center;
      justify-content: center;
      cursor: pointer;
      transition: background-color 0.15s ease, color 0.15s ease;
    }
    .gptstudio-voice-mic-btn:hover,
    .gptstudio-voice-mic-btn:focus-visible {
      background-color: var(--bs-tertiary-bg);
      color: var(--bs-body-color);
    }
    .voice-recording-bar,
    .voice-transcribing-bar {
      display: inline-flex;
      align-items: center;
      gap: 0.35rem;
      height: 24px;
      padding: 0 0.25rem 0 0.5rem;
      border-radius: 50rem;
      font-size: 0.72rem;
      line-height: 1;
      background-color: var(--bs-tertiary-bg);
      border: 1px solid var(--bs-border-color);
      color: var(--bs-body-color);
    }
    .voice-recording-bar {
      border-color: rgba(220, 53, 69, 0.55);
    }
    .gptstudio-voice-dot {
      width: 7px;
      height: 7px;
      border-radius: 50%;
      background-color: var(--bs-danger, #dc3545);
      animation: gptstudio-pulse 1.1s ease-in-out infinite;
    }
    @keyframes gptstudio-pulse {
      0%, 100% { opacity: 1; transform: scale(1); }
      50% { opacity: 0.4; transform: scale(0.8); }
    }
    .voice-timer {
      font-variant-numeric: tabular-nums;
      min-width: 2.1rem;
    }
    .gptstudio-voice-cancel-btn,
    .gptstudio-voice-stop-btn {
      width: 20px;
      height: 20px;
      padding: 0;
      border: 0;
      border-radius: 50%;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      cursor: pointer;
    }
    .gptstudio-voice-cancel-btn {
      background: transparent;
      color: var(--bs-secondary-color);
    }
    .gptstudio-voice-cancel-btn:hover {
      background-color: var(--bs-secondary-bg);
      color: var(--bs-body-color);
    }
    .gptstudio-voice-stop-btn {
      background-color: var(--bs-danger, #dc3545);
      color: #fff;
    }
    .gptstudio-voice-stop-btn:hover {
      filter: brightness(1.1);
    }
    .voice-transcribing-bar {
      padding-right: 0.5rem;
    }
    /* High-contrast adaptive secondary buttons in both light and dark modes */
    .gptstudio-btn-subtle {
      color: var(--bs-body-color);
      background-color: var(--bs-tertiary-bg);
      border: 1px solid var(--bs-border-color);
    }
    .gptstudio-btn-subtle:hover,
    .gptstudio-btn-subtle:focus-visible {
      color: var(--bs-emphasis-color);
      background-color: var(--bs-secondary-bg);
      border-color: var(--bs-border-color);
    }
    /* Improve dark-mode suggestion card arrow legibility */
    [data-bs-theme='dark'] .suggestion::after,
    [data-bs-theme='dark'] shiny-chat-messages .suggestion-card svg,
    [data-bs-theme='dark'] shiny-chat-messages a.suggestion {
      color: var(--bs-link-color);
    }
    /* Accessible focusable info button next to switch labels */
    .gptstudio-info-btn {
      line-height: 1;
      vertical-align: baseline;
      text-decoration: none;
      color: var(--bs-secondary-color);
    }
    .gptstudio-info-btn:hover,
    .gptstudio-info-btn:focus-visible {
      color: var(--bs-body-color);
    }
    /* Monospace system prompt preview */
    .gptstudio-prompt-preview {
      font-family: var(--bs-font-monospace);
      font-size: 0.75rem;
      max-height: 220px;
      overflow-y: auto;
      white-space: pre-wrap;
      word-break: break-word;
      background: var(--bs-tertiary-bg);
      color: var(--bs-body-color);
      border: 1px solid var(--bs-border-color);
      border-radius: var(--bs-border-radius-sm);
      padding: 0.6rem;
      margin: 0;
    }
    /* Persistent compact interactive status & usage footer */
    .gptstudio-footer-bar {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: center;
      gap: 0.4rem;
      font-size: 0.75rem;
      color: var(--bs-secondary-color);
      padding: 0.35rem 0.5rem 0;
    }
    .gptstudio-footer-pill,
    button.gptstudio-footer-btn {
      display: inline-flex;
      align-items: center;
      gap: 0.3rem;
      padding: 0.18rem 0.55rem;
      border-radius: var(--bs-border-radius-pill, 50rem);
      background: var(--bs-tertiary-bg);
      border: 1px solid var(--bs-border-color);
      color: var(--bs-body-color);
      font-size: 0.75rem;
      line-height: 1.3;
      text-decoration: none;
    }
    button.gptstudio-footer-btn {
      cursor: pointer;
      transition: background-color 0.15s ease, border-color 0.15s ease, color 0.15s ease;
    }
    button.gptstudio-footer-btn:hover,
    button.gptstudio-footer-btn:focus-visible {
      background: var(--bs-secondary-bg);
      border-color: var(--bs-primary);
      color: var(--bs-emphasis-color);
    }
    .gptstudio-footer-chevron {
      opacity: 0.65;
    }
    /* Compact preset input group */
    .gptstudio-preset-row .shiny-input-container {
      margin-bottom: 0;
      flex: 1 1 auto;
    }
    .gptstudio-preset-row .form-control {
      height: 31px;
      font-size: 0.875rem;
      padding: 0.25rem 0.5rem;
    }
    .gptstudio-preset-row .btn {
      height: 31px;
      display: inline-flex;
      align-items: center;
      justify-content: center;
    }
    "
  )
}

supported_language_choices <- function() {
  c(
    "English" = "en",
    "Espa\u00f1ol" = "es",
    "Fran\u00e7ais" = "fr",
    "Deutsch" = "de",
    "Portugu\u00eas" = "pt",
    "Italiano" = "it",
    "\u65e5\u672c\u8a9e" = "ja",
    "\ud55c\uad6d\uc5b4" = "ko",
    "\u4e2d\u6587" = "cn"
  )
}

normalize_language_code <- function(language) {
  if (is.null(language) || !rlang::is_scalar_character(language) || !nzchar(language)) {
    return("en")
  }
  code <- tolower(trimws(language))
  if (code %in% c("zh", "zh-cn", "zh_cn", "zh-hans")) {
    return("cn")
  }
  code
}

create_translator <- function(language = getOption("gptstudio.language", "en")) {
  path <- system.file("translations/translation.json", package = "gptstudio")
  translator <- shiny.i18n::Translator$new(translation_json_path = path)
  supported_languages <- translator$get_languages()
  lang_code <- normalize_language_code(language)

  if (!lang_code %in% supported_languages) {
    cli::cli_abort(
      "Language {.val {language}} is not supported. Must be one of {.val {supported_languages}}."
    )
  }

  translator$set_translation_language(lang_code)
  translator
}

safe_translate <- function(translator, key) {
  if (is.null(translator)) {
    return(key)
  }
  rlang::try_fetch(
    {
      res <- suppressWarnings(translator$t(key))
      val <- as.character(res)
      if (is.null(val) || length(val) == 0L || !nzchar(val[[1L]])) key else val[[1L]]
    },
    error = function(cnd) key
  )
}

safe_translate_text <- function(translator, key) {
  safe_translate(translator, key)
}

build_welcome_greeting <- function(translator = create_translator()) {
  welcome_lines <- c(
    paste(
      "Welcome to the R programming language!",
      "I'm here to assist you in your journey, no matter your skill level."
    ),
    "Hello there! Whether you're a beginner or a seasoned R user, I'm here to help.",
    paste(
      "Hi! I'm your virtual assistant for R.",
      "Don't be afraid to ask me anything, I'm here to make your R experience smoother."
    ),
    paste(
      "Greetings! As an R virtual assistant,",
      "I'm here to help you achieve your coding goals, big or small."
    )
  )

  lead <- safe_translate_text(translator, sample(welcome_lines, 1L))
  cta <- safe_translate_text(translator, "Type anything to start our conversation.")

  # 3 balanced starter cards form a clean single row on desktop and stack on narrow panes
  suggestions <- c(
    safe_translate_text(translator, "Explain an R error message or unexpected output"),
    safe_translate_text(translator, "Help me wrangle a data frame with dplyr and tidyr"),
    safe_translate_text(translator, "Write a ggplot2 chart with clean labels and theme")
  )

  suggestion_md <- paste0("- <span class=\"suggestion\">", suggestions, "</span>", collapse = "\n")
  content <- paste0(lead, "\n\n", cta, "\n\n", suggestion_md)

  shinychat::chat_greeting(content)
}

gptstudio_toast <- function(message,
                            header = NULL,
                            type = "info",
                            duration_s = 4,
                            id = NULL,
                            session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    return(invisible(NULL))
  }

  toast_obj <- bslib::toast(
    message,
    header = header,
    type = type,
    duration_s = duration_s,
    id = id
  )

  bslib::show_toast(toast_obj, session = session)
}
