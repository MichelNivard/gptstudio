#' Create system prompt
#'
#' Creates a customizable system prompt based on user-defined parameters
#' (`style`, `skill`, `task`, `custom_prompt`) and, in local IDE sessions,
#' automatically appends project instructions from `btw.md` or `AGENTS.md` when
#' present.
#'
#' @noRd
chat_create_system_prompt <- function(
    style = getOption("gptstudio.code_style"),
    skill = getOption("gptstudio.skill"),
    task = getOption("gptstudio.task"),
    custom_prompt = getOption("gptstudio.custom_prompt"),
    in_source = FALSE,
    project_dir = NULL,
    include_project_instructions = FALSE) {
  if (!is.null(style)) {
    rlang::arg_match(style, values = c("tidyverse", "base", "no preference"))
  }
  if (!is.null(skill)) {
    rlang::arg_match(skill, values = c("beginner", "intermediate", "advanced", "genius"))
  }
  if (!is.null(task)) {
    rlang::arg_match(task, values = c("coding", "general", "advanced developer", "custom"))
  }

  base_prompt <- build_base_system_prompt(
    style = style,
    skill = skill,
    task = task,
    custom_prompt = custom_prompt,
    in_source = in_source
  )

  if (isTRUE(include_project_instructions)) {
    proj <- read_project_instructions(dir = project_dir %||% getwd())
    if (!is.null(proj) && nzchar(trimws(proj$content))) {
      base_prompt <- paste0(
        base_prompt,
        "\n\n",
        sprintf("<project_instructions source=\"%s\">\n", basename(proj$path)),
        proj$content,
        "\n</project_instructions>"
      )
    }
  }

  as.character(base_prompt)
}

build_base_system_prompt <- function(style, skill, task, custom_prompt, in_source = FALSE) {
  if (!is.null(custom_prompt) && identical(task, "custom") && nzchar(custom_prompt)) {
    return(custom_prompt)
  }

  if (identical(task, "general")) {
    return("You are a helpful chat assistant.")
  }

  if (identical(task, "advanced developer")) {
    return("Write code only. Fewer instructions and comments.")
  }

  if (is.null(c(skill, style))) {
    intro <- "You are a chat bot assisting an R programmer working in an IDE."
  } else {
    intro <- paste(
      "As a chat bot assisting an R programmer working in RStudio or Positron,",
      "it is important to tailor responses to their skill level and",
      "preferred coding style."
    )
  }

  about_skill <- if (!is.null(skill)) {
    glue::glue(
      "They consider themselves to be a {skill} R programmer.",
      "Provide answers with their skill level in mind.",
      .sep = " "
    )
  } else {
    ""
  }

  about_style <- if (!is.null(style)) {
    switch(
      style,
      "no preference" = "",
      "base" = paste(
        "They prefer to use a base R style of coding.",
        "When possible, answer code questions using base R."
      ),
      "tidyverse" = paste(
        "They prefer to use a tidyverse style of coding.",
        "When possible, answer code questions using tidyverse, r-lib, and",
        "tidymodels family of packages. R for Data Science is also a good",
        "resource to pull from."
      )
    )
  } else {
    ""
  }

  in_source_instructions <- if (isTRUE(in_source)) {
    paste(
      "For any text that is not R code, write it as a code comment.",
      "Do not use code blocks or free text. Only use code and code comments."
    )
  } else {
    ""
  }

  parts <- c(intro, about_skill, about_style, in_source_instructions)
  parts <- parts[nzchar(trimws(parts))]
  paste(parts, collapse = " ")
}

#' Locate project-level agent instructions (`btw.md` or `AGENTS.md`)
#'
#' Walks up from `dir` to the project root (`.git`, `DESCRIPTION`, `*.Rproj`,
#' or filesystem root) and returns the first matching instruction file path,
#' preferring `btw.md` over `AGENTS.md`.
#'
#' @noRd
find_project_instructions <- function(dir = getwd()) {
  if (is.null(dir) || !nzchar(dir) || !dir.exists(dir)) {
    return(NULL)
  }

  current <- normalizePath(dir, winslash = "/", mustWork = FALSE)
  candidates <- c("btw.md", ".btw.md", "AGENTS.md")

  repeat {
    for (fname in candidates) {
      candidate <- file.path(current, fname)
      if (file.exists(candidate)) {
        return(candidate)
      }
    }

    is_project_root <- dir.exists(file.path(current, ".git")) ||
      file.exists(file.path(current, "DESCRIPTION")) ||
      length(list.files(current, pattern = "\\.Rproj$", all.files = FALSE)) > 0L

    parent <- dirname(current)
    if (is_project_root || identical(parent, current)) {
      break
    }
    current <- parent
  }

  NULL
}

read_project_instructions <- function(dir = getwd()) {
  path <- find_project_instructions(dir = dir)
  if (is.null(path)) {
    return(NULL)
  }

  lines <- rlang::try_fetch(
    readLines(path, warn = FALSE, encoding = "UTF-8"),
    error = function(cnd) NULL
  )
  if (is.null(lines)) {
    return(NULL)
  }

  # Strip YAML frontmatter if present (e.g. btw.md client metadata)
  if (length(lines) >= 3L && identical(trimws(lines[1L]), "---")) {
    end_idx <- which(trimws(lines[-1L]) == "---")
    if (length(end_idx) > 0L) {
      lines <- lines[seq.int(end_idx[1L] + 2L, length(lines))]
    }
  }

  content <- trimws(paste(lines, collapse = "\n"))
  if (!nzchar(content)) {
    return(NULL)
  }

  list(
    path = path,
    filename = basename(path),
    content = content
  )
}

get_custom_prompts <- function() {
  cfg <- read_user_config_file()
  prompts <- cfg$custom_prompts
  if (!is.list(prompts) || length(prompts) == 0L) {
    return(list())
  }
  prompts
}

save_custom_prompt <- function(name, prompt) {
  if (!rlang::is_scalar_character(name) || !nzchar(trimws(name))) {
    cli::cli_abort("{.arg name} must be a non-empty character string.")
  }
  if (!rlang::is_scalar_character(prompt)) {
    cli::cli_abort("{.arg prompt} must be a character string.")
  }

  cfg <- read_user_config_file()
  prompts <- cfg$custom_prompts %||% list()
  prompts[[trimws(name)]] <- prompt
  cfg$custom_prompts <- prompts
  write_user_config_file(cfg)
  invisible(prompts)
}

delete_custom_prompt <- function(name) {
  cfg <- read_user_config_file()
  if (is.list(cfg$custom_prompts) && name %in% names(cfg$custom_prompts)) {
    cfg$custom_prompts[[name]] <- NULL
    if (length(cfg$custom_prompts) == 0L) {
      cfg$custom_prompts <- NULL
    }
    write_user_config_file(cfg)
  }
  invisible(cfg$custom_prompts %||% list())
}

prepare_chat_history <- function(
    history = list(list(role = "system", content = "You are an R chat assistant")),
    style = getOption("gptstudio.code_style"),
    skill = getOption("gptstudio.skill"),
    task = getOption("gptstudio.task", "coding"),
    custom_prompt = NULL) {
  instructions <- list(
    list(
      role = "system",
      content = chat_create_system_prompt(
        style = style,
        skill = skill,
        task = task,
        custom_prompt = custom_prompt,
        in_source = FALSE
      )
    )
  )

  history <- purrr::discard(history, ~ identical(.x$role, "system"))
  c(instructions, history)
}

get_selection <- function() {
  rstudioapi::verifyAvailable()
  rstudioapi::selectionGet()$value
}

insert_text <- function(improved_text) {
  rstudioapi::verifyAvailable()
  rstudioapi::insertText(improved_text)
}
