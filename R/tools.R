#' Build opt-in ellmer tool list from btw and mcptools
#'
#' Privacy-first tool loader: returns an empty list unless `allow_tools = TRUE`
#' and individual capability groups are explicitly enabled by the user.
#'
#' @noRd
build_capability_tools <- function(enable_docs = FALSE,
                                   enable_files = FALSE,
                                   enable_sessioninfo = FALSE,
                                   enable_mcp = FALSE,
                                   mcp_config = NULL,
                                   allow_tools = TRUE) {
  if (!isTRUE(allow_tools)) {
    return(list())
  }

  tools <- list()

  btw_groups <- c(
    if (isTRUE(enable_docs)) "docs",
    if (isTRUE(enable_files)) "files",
    if (isTRUE(enable_sessioninfo)) "sessioninfo"
  )

  if (length(btw_groups) > 0L) {
    if (!rlang::is_installed("btw")) {
      cli::cli_warn(paste(
        "Install {.pkg btw} ({.code install.packages(\"btw\")})",
        "to enable R documentation, file, and session tools."
      ))
    } else {
      btw_loaded <- rlang::try_fetch(
        fetch_btw_tools(btw_groups),
        error = function(cnd) {
          cli::cli_warn("Could not load {.pkg btw} tools: {conditionMessage(cnd)}")
          list()
        }
      )
      tools <- c(tools, btw_loaded)
    }
  }

  if (isTRUE(enable_mcp)) {
    if (!rlang::is_installed("mcptools")) {
      cli::cli_warn(paste(
        "Install {.pkg mcptools} ({.code install.packages(\"mcptools\")})",
        "to connect MCP servers or Positron/RStudio sessions."
      ))
    } else {
      cfg_arg <- if (rlang::is_scalar_character(mcp_config) && nzchar(trimws(mcp_config))) {
        trimws(mcp_config)
      } else {
        NULL
      }
      mcp_loaded <- rlang::try_fetch(
        fetch_mcp_tools(config = cfg_arg),
        error = function(cnd) {
          cli::cli_warn("Could not connect MCP tools: {conditionMessage(cnd)}")
          list()
        }
      )
      tools <- c(tools, mcp_loaded)
    }
  }

  tools
}

fetch_btw_tools <- function(groups) {
  do.call(btw::btw_tools, as.list(groups))
}

fetch_mcp_tools <- function(config = NULL) {
  mcptools::mcp_tools(config = config)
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

active_capability_labels <- function(enable_docs = FALSE,
                                     enable_files = FALSE,
                                     enable_sessioninfo = FALSE,
                                     enable_mcp = FALSE,
                                     allow_tools = TRUE) {
  if (!isTRUE(allow_tools)) {
    return(character())
  }
  c(
    character(),
    if (isTRUE(enable_docs)) "R Docs",
    if (isTRUE(enable_files)) "Files",
    if (isTRUE(enable_sessioninfo)) "Session",
    if (isTRUE(enable_mcp)) "MCP"
  )
}
