#' Build opt-in ellmer tool list from btw and mcptools
#'
#' Privacy-first tool loader: returns an empty list unless `allow_tools = TRUE`
#' and individual capability groups are explicitly enabled by the user.
#'
#' @noRd
build_capability_tools <- function(
  enable_docs = FALSE,
  enable_files = FALSE,
  enable_files_write = FALSE,
  enable_run_r = FALSE,
  enable_sessioninfo = FALSE,
  enable_live_session = FALSE,
  enable_positron_mcp = FALSE,
  positron_mcp_input = NULL,
  positron_mcp_token = NULL,
  enable_mcp = FALSE,
  mcp_config = NULL,
  allow_tools = TRUE
) {
  if (!isTRUE(allow_tools)) {
    return(list())
  }

  tools <- list()
  btw_names <- collect_btw_tool_names(
    enable_docs = enable_docs,
    enable_files = enable_files,
    enable_files_write = enable_files_write,
    enable_run_r = enable_run_r,
    enable_sessioninfo = enable_sessioninfo
  )

  if (length(btw_names) > 0L) {
    if (!rlang::is_installed("btw")) {
      cli::cli_warn(paste(
        "Install {.pkg btw} ({.code install.packages(\"btw\")})",
        "to enable local R documentation, file, execution, and session tools."
      ))
    } else {
      btw_loaded <- rlang::try_fetch(
        fetch_btw_tools_safe(
          btw_names,
          allow_file_writes = isTRUE(enable_files_write)
        ),
        error = function(cnd) {
          cli::cli_warn("Could not load {.pkg btw} tools: {conditionMessage(cnd)}")
          list()
        }
      )
      tools <- c(tools, btw_loaded)
    }
  }

  if (isTRUE(enable_live_session)) {
    tools <- c(tools, load_live_session_mcp_tools())
  }

  if (isTRUE(enable_positron_mcp)) {
    tools <- c(
      tools,
      load_positron_mcp_tools(
        connection_input = positron_mcp_input,
        token = positron_mcp_token
      )
    )
  }

  if (isTRUE(enable_mcp)) {
    tools <- c(tools, load_external_mcp_tools(mcp_config = mcp_config))
  }

  tools
}

collect_btw_tool_names <- function(
  enable_docs = FALSE,
  enable_files = FALSE,
  enable_files_write = FALSE,
  enable_run_r = FALSE,
  enable_sessioninfo = FALSE
) {
  c(
    if (isTRUE(enable_docs)) "docs",
    if (isTRUE(enable_files)) c("files_list", "files_read"),
    if (isTRUE(enable_files_write)) {
      c("files_edit", "files_replace", "files_patch", "files_write")
    },
    if (isTRUE(enable_run_r)) "run",
    if (isTRUE(enable_sessioninfo)) "sessioninfo"
  )
}

fetch_btw_tools_safe <- function(names, allow_file_writes = FALSE) {
  tools <- fetch_btw_tools(names)
  if (!isTRUE(allow_file_writes)) {
    tools <- filter_out_file_write_tools(tools)
  }
  tools
}

filter_out_file_write_tools <- function(tools) {
  write_names <- c(
    "btw_tool_files_edit",
    "btw_tool_files_replace",
    "btw_tool_files_patch",
    "btw_tool_files_write",
    "btw_tool_files_write_text_file"
  )
  keep <- vapply(
    tools,
    function(tool) {
      nm <- rlang::try_fetch(tool@name, error = function(cnd) "")
      !identical(nm, "") && !(nm %in% write_names) || identical(nm, "")
    },
    logical(1)
  )
  tools[keep]
}

fetch_btw_tools <- function(groups) {
  do.call(btw::btw_tools, as.list(groups))
}

fetch_mcp_tools <- function(config = NULL) {
  mcptools::mcp_tools(config = config)
}

load_external_mcp_tools <- function(mcp_config = NULL) {
  if (!rlang::is_installed("mcptools")) {
    cli::cli_warn(paste(
      "Install {.pkg mcptools} ({.code install.packages(\"mcptools\")})",
      "to connect MCP servers or live IDE sessions."
    ))
    return(list())
  }

  cfg_arg <- if (rlang::is_scalar_character(mcp_config) && nzchar(trimws(mcp_config))) {
    trimws(mcp_config)
  } else {
    NULL
  }

  rlang::try_fetch(
    fetch_mcp_tools(config = cfg_arg),
    error = function(cnd) {
      cli::cli_warn("Could not connect MCP tools: {conditionMessage(cnd)}")
      list()
    }
  )
}

build_live_session_mcp_config <- function(has_btw = rlang::is_installed("btw")) {
  rscript <- file.path(R.home("bin"), "Rscript")
  expr <- if (isTRUE(has_btw)) {
    "mcptools::mcp_server(tools = btw::btw_tools('env', 'ide', 'run'))"
  } else {
    "mcptools::mcp_server()"
  }

  list(
    mcpServers = list(
      live_r_session = list(
        command = rscript,
        args = c("-e", expr)
      )
    )
  )
}

load_live_session_mcp_tools <- function() {
  if (!rlang::is_installed("mcptools")) {
    cli::cli_warn(paste(
      "Install {.pkg mcptools} ({.code install.packages(\"mcptools\")})",
      "to connect to a live RStudio or Positron R console session."
    ))
    return(list())
  }

  cfg <- build_live_session_mcp_config()
  cfg_path <- write_temp_mcp_config(cfg, prefix = "gptstudio_live_r_")
  on.exit(unlink(cfg_path), add = TRUE)

  rlang::try_fetch(
    fetch_mcp_tools(config = cfg_path),
    error = function(cnd) {
      cli::cli_warn("Could not connect to live R session: {conditionMessage(cnd)}")
      list()
    }
  )
}

detect_positron_mcp_env <- function() {
  url <- trimws(Sys.getenv("POSITRON_MCP_URL", unset = ""))
  if (!nzchar(url)) {
    return(NULL)
  }
  token <- trimws(Sys.getenv("POSITRON_MCP_TOKEN", unset = ""))
  list(url = url, token = token)
}

extract_env_var_value <- function(text, var_name) {
  pattern <- paste0(
    "(?:^|[\\r\\n; \\t])",
    "(?:export[ \\t]+|set[ \\t]+(?:-[a-zA-Z]+[ \\t]+)*|\\$env:)?",
    var_name,
    "(?:[ \\t]*=[ \\t]*|[ \\t]+)",
    "(?:\"([^\"\\r\\n]*)\"|'([^'\\r\\n]*)'|([^\\s;\\r\\n]+))"
  )
  m <- regexec(pattern, text, perl = TRUE, ignore.case = TRUE)
  parts <- regmatches(text, m)[[1L]]
  if (length(parts) < 4L) {
    return("")
  }
  vals <- parts[2:4]
  non_empty <- vals[nzchar(vals)]
  if (length(non_empty) == 0L) {
    return("")
  }
  trimws(non_empty[[1L]])
}

parse_positron_mcp_env_block <- function(raw) {
  if (!grepl("\\bPOSITRON_MCP_(?:URL|TOKEN)\\b", raw, perl = TRUE, ignore.case = TRUE)) {
    return(NULL)
  }
  lines <- unlist(strsplit(raw, "\\r?\\n", perl = TRUE), use.names = FALSE)
  lines <- lines[!grepl("^\\s*#", lines, perl = TRUE)]
  clean <- paste(lines, collapse = "\n")
  list(
    url = extract_env_var_value(clean, "POSITRON_MCP_URL"),
    token = extract_env_var_value(clean, "POSITRON_MCP_TOKEN")
  )
}

is_complete_positron_mcp_paste <- function(connection_input) {
  raw <- trimws(as.character(connection_input %||% ""))
  if (!nzchar(raw)) {
    return(FALSE)
  }
  if (startsWith(raw, "{") && endsWith(raw, "}")) {
    parsed <- rlang::try_fetch(
      parse_positron_mcp_config(raw),
      error = function(cnd) NULL
    )
    return(!is.null(parsed))
  }
  env_block <- parse_positron_mcp_env_block(raw)
  !is.null(env_block) &&
    nzchar(env_block$url) &&
    grepl("^https?://", env_block$url, ignore.case = TRUE) &&
    nzchar(env_block$token)
}

extract_positron_mcp_display_url <- function(cfg) {
  servers <- cfg$mcpServers
  if (!is.list(servers) || length(servers) == 0L) {
    return(NULL)
  }
  url <- servers[[1L]]$url
  if (!rlang::is_scalar_character(url) || !nzchar(trimws(url))) {
    return(NULL)
  }
  sub("\\?.*$", "", trimws(url))
}

parse_positron_mcp_config <- function(connection_input, token = NULL) {
  raw <- trimws(as.character(connection_input %||% ""))
  if (!nzchar(raw)) {
    cli::cli_abort(paste(
      "Paste Positron MCP connection details (export POSITRON_MCP_URL=...),",
      "a Positron MCP URL, or JSON."
    ))
  }

  tok <- trimws(as.character(token %||% ""))

  if (startsWith(raw, "{")) {
    parsed <- rlang::try_fetch(
      jsonlite::fromJSON(raw, simplifyVector = FALSE),
      error = function(cnd) {
        cli::cli_abort(
          "Positron MCP connection JSON is invalid: {conditionMessage(cnd)}"
        )
      }
    )

    if (!is.list(parsed) || length(parsed) == 0L) {
      cli::cli_abort("Positron MCP connection JSON must be a non-empty JSON object.")
    }

    if ("mcpServers" %in% names(parsed) && is.list(parsed$mcpServers)) {
      servers <- parsed$mcpServers
      if (nzchar(tok) && length(servers) == 1L) {
        servers[[1L]] <- attach_bearer_header(servers[[1L]], tok)
      }
      return(list(mcpServers = servers))
    }

    if (!is.null(parsed$url) || !is.null(parsed$command)) {
      server_cfg <- if (nzchar(tok)) attach_bearer_header(parsed, tok) else parsed
      return(list(mcpServers = list(positron = server_cfg)))
    }

    cli::cli_abort(paste(
      "Positron MCP JSON must contain either {.field mcpServers},",
      "{.field url}, or {.field command}."
    ))
  }

  env_block <- parse_positron_mcp_env_block(raw)
  if (!is.null(env_block)) {
    if (!nzchar(env_block$url)) {
      cli::cli_abort(
        "Positron MCP connection details must include {.envvar POSITRON_MCP_URL}."
      )
    }
    if (!grepl("^https?://", env_block$url, ignore.case = TRUE)) {
      cli::cli_abort(
        "{.envvar POSITRON_MCP_URL} must be an {.code http(s)://} URL."
      )
    }
    eff_tok <- if (nzchar(tok)) tok else env_block$token
    server_cfg <- list(url = env_block$url)
    if (nzchar(eff_tok)) {
      server_cfg <- attach_bearer_header(server_cfg, eff_tok)
    }
    return(list(mcpServers = list(positron = server_cfg)))
  }

  if (!grepl("^https?://", raw, ignore.case = TRUE)) {
    cli::cli_abort(paste(
      "Positron MCP connection must be pasted {.code export POSITRON_MCP_URL=...}",
      "details, an {.code http(s)://} URL, or a JSON object."
    ))
  }

  server_cfg <- list(url = raw)
  if (nzchar(tok)) {
    server_cfg <- attach_bearer_header(server_cfg, tok)
  }

  list(mcpServers = list(positron = server_cfg))
}

attach_bearer_header <- function(server_cfg, token) {
  if (!is.list(server_cfg) || is.null(server_cfg$url)) {
    return(server_cfg)
  }
  auth_val <- if (grepl("^Bearer\\s+", token, ignore.case = TRUE)) {
    token
  } else {
    paste("Bearer", token)
  }
  headers <- server_cfg$headers %||% list()
  headers[["Authorization"]] <- auth_val
  server_cfg$headers <- headers
  server_cfg
}

write_temp_mcp_config <- function(config, prefix = "gptstudio_mcp_") {
  path <- tempfile(prefix, fileext = ".json")
  json_txt <- jsonlite::toJSON(config, auto_unbox = TRUE, pretty = TRUE)
  writeLines(json_txt, con = path, useBytes = TRUE)
  rlang::try_fetch(Sys.chmod(path, mode = "0600"), error = function(cnd) NULL)
  path
}

load_positron_mcp_tools <- function(connection_input = NULL, token = NULL) {
  raw <- trimws(as.character(connection_input %||% ""))
  if (!nzchar(raw)) {
    env_cfg <- detect_positron_mcp_env()
    if (is.null(env_cfg)) {
      return(list())
    }
    raw <- env_cfg$url
    if (!nzchar(trimws(as.character(token %||% "")))) {
      token <- env_cfg$token
    }
  }

  cfg <- rlang::try_fetch(
    parse_positron_mcp_config(raw, token = token),
    error = function(cnd) {
      cli::cli_warn("Invalid Positron MCP configuration: {conditionMessage(cnd)}")
      NULL
    }
  )

  if (is.null(cfg)) {
    return(list())
  }

  servers <- cfg$mcpServers %||% list()
  is_http <- vapply(servers, function(srv) !is.null(srv$url), logical(1))
  http_servers <- servers[is_http]
  stdio_servers <- servers[!is_http]

  tools <- list()

  for (srv in http_servers) {
    loaded <- rlang::try_fetch(
      fetch_http_mcp_tools(
        url = srv$url,
        headers = srv$headers %||% list()
      ),
      error = function(cnd) {
        cli::cli_warn("Could not connect to Positron MCP: {conditionMessage(cnd)}")
        list()
      }
    )
    tools <- c(tools, loaded)
  }

  if (length(stdio_servers) > 0L) {
    if (!rlang::is_installed("mcptools")) {
      cli::cli_warn(paste(
        "Install {.pkg mcptools} ({.code install.packages(\"mcptools\")})",
        "to connect to Positron MCP."
      ))
      return(tools)
    }
    cfg_path <- write_temp_mcp_config(
      list(mcpServers = stdio_servers),
      prefix = "gptstudio_positron_mcp_"
    )
    on.exit(unlink(cfg_path), add = TRUE)

    loaded_stdio <- rlang::try_fetch(
      fetch_mcp_tools(config = cfg_path),
      error = function(cnd) {
        cli::cli_warn("Could not connect to Positron MCP: {conditionMessage(cnd)}")
        list()
      }
    )
    tools <- c(tools, loaded_stdio)
  }

  tools
}

apply_tools_to_client <- function(client, tools) {
  if (is.null(client)) {
    return(invisible(0L))
  }
  rlang::try_fetch(
    {
      client$set_tools(tools %||% list())
      invisible(length(tools %||% list()))
    },
    error = function(cnd) {
      cli::cli_warn("Could not register tools on active client: {conditionMessage(cnd)}")
      invisible(0L)
    }
  )
}

active_capability_labels <- function(
  enable_docs = FALSE,
  enable_files = FALSE,
  enable_files_write = FALSE,
  enable_run_r = FALSE,
  enable_sessioninfo = FALSE,
  enable_live_session = FALSE,
  enable_positron_mcp = FALSE,
  enable_mcp = FALSE,
  allow_tools = TRUE
) {
  if (!isTRUE(allow_tools)) {
    return(character())
  }
  c(
    character(),
    if (isTRUE(enable_docs)) "R Docs",
    if (isTRUE(enable_files)) "Read Files",
    if (isTRUE(enable_files_write)) "Edit Files",
    if (isTRUE(enable_run_r)) "Run R",
    if (isTRUE(enable_sessioninfo)) "Session",
    if (isTRUE(enable_live_session)) "Live R",
    if (isTRUE(enable_positron_mcp)) "Positron MCP",
    if (isTRUE(enable_mcp)) "MCP"
  )
}
