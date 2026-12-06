gptstudio_history_dir <- function() {
  getOption(
    "gptstudio.history_dir",
    default = file.path(tools::R_user_dir("gptstudio", which = "data"), "history")
  )
}

legacy_history_file <- function() {
  getOption(
    "gptstudio.legacy_history_file",
    default = file.path(
      tools::R_user_dir("gptstudio", which = "data"),
      "conversation_history.json"
    )
  )
}

migrate_legacy_config <- function() {
  path <- user_config_file()
  if (!file.exists(path)) {
    return(invisible(FALSE))
  }

  cfg <- read_user_config_file()
  if (length(cfg) == 0L) {
    return(invisible(FALSE))
  }

  changed <- FALSE

  if (rlang::is_scalar_character(cfg$service) && nzchar(cfg$service)) {
    canonical <- normalize_service_name(cfg$service)
    if (!identical(canonical, cfg$service)) {
      cfg$service <- canonical
      changed <- TRUE
    }
  }

  if (is.null(cfg$use_project_instructions)) {
    cfg$use_project_instructions <- TRUE
    changed <- TRUE
  }

  if (changed) {
    write_user_config_file(cfg)
    set_user_options(cfg)
  }

  invisible(changed)
}

migrate_legacy_history <- function(legacy_file = legacy_history_file(),
                                   store_dir = gptstudio_history_dir(),
                                   chat_id = "chat",
                                   scope = "local") {
  if (!file.exists(legacy_file)) {
    return(invisible(0L))
  }

  raw <- rlang::try_fetch(
    jsonlite::read_json(legacy_file, simplifyVector = FALSE),
    error = function(cnd) {
      cli::cli_warn(paste(
        "Could not read legacy conversation history at {.file {legacy_file}}:",
        "{conditionMessage(cnd)}"
      ))
      NULL
    }
  )

  if (is.null(raw) || !is.list(raw) || length(raw) == 0L) {
    backup_legacy_file(legacy_file)
    return(invisible(0L))
  }

  dir.create(store_dir, recursive = TRUE, showWarnings = FALSE)
  store <- shinychat::FileConversationStore$new(dir = store_dir)
  partition <- structure(
    list(chat_id = as.character(chat_id)[[1L]], scope = as.character(scope)[[1L]]),
    class = "shinychat_conversation_partition"
  )

  migrated <- 0L

  for (conv in raw) {
    record <- legacy_conversation_to_record(conv)
    if (is.null(record)) {
      next
    }
    rlang::try_fetch(
      {
        store$put(partition, record)
        migrated <- migrated + 1L
      },
      error = function(cnd) {
        conv_id <- conv$id %||% "unknown" # nolint: object_usage_linter
        cli::cli_warn(
          "Skipped migrating legacy conversation {.val {conv_id}}: {conditionMessage(cnd)}"
        )
      }
    )
  }

  backup_path <- backup_legacy_file(legacy_file) # nolint: object_usage_linter
  if (migrated > 0L) {
    cli::cli_inform(c(
      "v" = "Migrated {migrated} legacy conversation{?s} to gptstudio 0.5 history store.",
      "i" = "Backup preserved at {.file {backup_path}}."
    ))
  }

  invisible(migrated)
}

backup_legacy_file <- function(path) {
  bak <- paste0(path, ".bak")
  if (file.exists(bak)) {
    stamp <- format(Sys.time(), "%Y%m%d%H%M%S", tz = "UTC")
    bak <- paste0(path, ".", stamp, ".bak")
  }
  file.rename(path, bak)
  bak
}

legacy_conversation_to_record <- function(conv) {
  if (!is.list(conv) || is.null(conv$messages) || length(conv$messages) == 0L) {
    return(NULL)
  }

  msgs <- purrr::keep(conv$messages, function(m) {
    is.list(m) && isTRUE(m$role %in% c("user", "assistant")) &&
      !is.null(m$content) && nzchar(as.character(m$content))
  })

  if (length(msgs) == 0L) {
    return(NULL)
  }

  conv_id <- sanitize_legacy_id(conv$id)
  title <- as.character(conv$title %||% "Migrated conversation")[[1L]]
  if (!nzchar(trimws(title))) {
    title <- "Migrated conversation"
  }

  ts <- format_legacy_timestamp(conv$last_modified)

  nodes <- list()
  prev_id <- NULL
  response_count <- 0L

  for (i in seq_along(msgs)) {
    msg <- msgs[[i]]
    role <- as.character(msg$role)[[1L]]
    text <- as.character(msg$content)[[1L]]

    turn_obj <- if (identical(role, "assistant")) {
      response_count <- response_count + 1L
      ellmer::AssistantTurn(contents = list(ellmer::ContentText(text)))
    } else {
      ellmer::UserTurn(contents = list(ellmer::ContentText(text)))
    }

    node_id <- sprintf("n_%04d", i)
    nodes[[node_id]] <- list(
      parent = prev_id,
      children = list(),
      turns = list(ellmer::contents_record(turn_obj)),
      ui = list(
        list(
          version = 1L,
          role = role,
          segments = list(list(content = text, content_type = "markdown"))
        )
      )
    )

    if (!is.null(prev_id)) {
      nodes[[prev_id]]$children <- c(nodes[[prev_id]]$children, list(node_id))
    }
    prev_id <- node_id
  }

  list(
    schema_version = 1L,
    id = conv_id,
    title = title,
    title_source = "user",
    response_count = response_count,
    created_at = ts,
    updated_at = ts,
    client_info = list(migrated_from = "gptstudio_0.4"),
    nodes = nodes,
    current_leaf = prev_id,
    values = list(),
    bookmark_state_id = NULL
  )
}

sanitize_legacy_id <- function(id) {
  raw_id <- as.character(id %||% "")[[1L]]
  clean <- gsub("[^A-Za-z0-9_-]", "", raw_id)
  if (!nzchar(clean)) {
    clean <- paste0("legacy_", format(Sys.time(), "%Y%m%d%H%M%S"), "_", sample.int(99999L, 1L))
  }
  clean
}

format_legacy_timestamp <- function(ts) {
  parsed <- rlang::try_fetch(
    as.POSIXct(ts, tz = "UTC"),
    error = function(cnd) NULL
  )
  if (is.null(parsed) || is.na(parsed)) {
    parsed <- Sys.time()
  }
  format(parsed, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
}
