fetch_http_mcp_tools <- function(url, headers = list(), timeout = 60) {
  client <- rlang::env(
    url = url,
    headers = normalize_http_mcp_headers(headers),
    session_id = NULL,
    protocol_version = NULL,
    next_id = 1L,
    timeout = timeout
  )

  http_mcp_initialize(client)
  tool_defs <- http_mcp_list_tools(client)
  lapply(tool_defs, mcp_tool_to_ellmer, client = client)
}

normalize_http_mcp_headers <- function(headers) {
  if (length(headers) == 0L) {
    return(character())
  }
  vals <- unlist(headers, use.names = TRUE)
  nms <- names(vals)
  if (is.null(nms)) {
    return(character())
  }
  keep <- nzchar(nms) & !is.na(vals) & nzchar(as.character(vals))
  reserved <- c("accept", "content-type", "mcp-session-id", "mcp-protocol-version")
  keep <- keep & !(tolower(nms) %in% reserved)
  if (!any(keep)) {
    return(character())
  }
  out <- as.character(vals[keep])
  names(out) <- nms[keep]
  out
}

http_mcp_next_id <- function(client) {
  id <- client$next_id
  client$next_id <- id + 1L
  id
}

http_mcp_initialize <- function(client) {
  version <- rlang::try_fetch(
    as.character(utils::packageVersion("gptstudio")),
    error = function(cnd) "0.0.0"
  )
  msg <- list(
    jsonrpc = "2.0",
    id = http_mcp_next_id(client),
    method = "initialize",
    params = list(
      protocolVersion = "2025-11-25",
      capabilities = stats::setNames(list(), character()),
      clientInfo = list(name = "gptstudio", version = version)
    )
  )
  resp <- http_mcp_send(client, msg, expect_response = TRUE, session_retry = FALSE)
  client$protocol_version <- resp$result$protocolVersion %||% "2025-03-26"

  notif <- list(jsonrpc = "2.0", method = "notifications/initialized")
  http_mcp_send(client, notif, expect_response = FALSE, session_retry = FALSE)
  invisible(client)
}

http_mcp_send <- function(client, message, expect_response = TRUE, session_retry = TRUE) {
  req <- httr2::request(client$url) |>
    httr2::req_method("POST") |>
    httr2::req_body_json(message, auto_unbox = TRUE) |>
    httr2::req_headers(Accept = "application/json, text/event-stream") |>
    httr2::req_error(is_error = function(resp) FALSE) |>
    httr2::req_timeout(client$timeout)

  hdrs <- client$headers
  if (!is.null(client$session_id)) {
    hdrs[["MCP-Session-Id"]] <- client$session_id
  }
  if (!is.null(client$protocol_version)) {
    hdrs[["MCP-Protocol-Version"]] <- client$protocol_version
  }
  if (length(hdrs) > 0L) {
    req <- do.call(httr2::req_headers, c(list(.req = req), as.list(hdrs)))
  }

  resp <- httr2::req_perform(req)

  if (identical(message$method %||% NULL, "initialize")) {
    sid <- httr2::resp_header(resp, "mcp-session-id")
    if (rlang::is_scalar_character(sid) && nzchar(sid)) {
      client$session_id <- sid
    }
  }

  status <- httr2::resp_status(resp)
  if (
    status == 404L &&
      !is.null(client$session_id) &&
      isTRUE(session_retry) &&
      !identical(message$method %||% NULL, "initialize")
  ) {
    client$session_id <- NULL
    client$protocol_version <- NULL
    http_mcp_initialize(client)
    return(http_mcp_send(
      client,
      message,
      expect_response = expect_response,
      session_retry = FALSE
    ))
  }

  if (status %in% c(401L, 403L)) {
    cli::cli_abort(
      "Authorization failed (HTTP {status}). Copy fresh connection details from Positron."
    )
  }

  if (status >= 400L) {
    body <- rlang::try_fetch(
      trimws(httr2::resp_body_string(resp)),
      error = function(cnd) ""
    )
    suffix <- if (nzchar(body)) { # nolint: object_usage_linter
      paste0(": ", substr(body, 1L, 200L))
    } else {
      ""
    }
    cli::cli_abort("HTTP {status}{suffix}")
  }

  if (!isTRUE(expect_response) || status == 202L) {
    return(invisible(NULL))
  }

  body_text <- httr2::resp_body_string(resp)
  if (!nzchar(trimws(body_text))) {
    cli::cli_abort("MCP server returned an empty response body.")
  }

  content_type <- tolower(httr2::resp_content_type(resp) %||% "")
  parsed <- if (grepl("text/event-stream", content_type, fixed = TRUE)) {
    parse_mcp_sse_response(body_text, request_id = message$id)
  } else {
    rlang::try_fetch(
      jsonlite::fromJSON(body_text, simplifyVector = FALSE),
      error = function(cnd) {
        cli::cli_abort("MCP response was not valid JSON: {conditionMessage(cnd)}")
      }
    )
  }

  if (!is.null(parsed$error)) {
    err_msg <- parsed$error$message %||% "Unknown MCP JSON-RPC error" # nolint: object_usage_linter
    cli::cli_abort("MCP error: {err_msg}")
  }

  parsed
}

parse_mcp_sse_response <- function(body_text, request_id) {
  chunks <- unlist(strsplit(body_text, "\\r?\\n\\r?\\n", perl = TRUE), use.names = FALSE)
  chunks <- chunks[nzchar(trimws(chunks))]

  for (chunk in chunks) {
    lines <- unlist(strsplit(chunk, "\\r?\\n", perl = TRUE), use.names = FALSE)
    lines <- lines[nzchar(lines) & !startsWith(lines, ":")]
    data_lines <- lines[grepl("^data:", lines, perl = TRUE)]
    if (length(data_lines) == 0L) {
      next
    }
    data_str <- paste(
      sub("^data:[ \\t]?", "", data_lines, perl = TRUE),
      collapse = "\n"
    )
    if (!nzchar(trimws(data_str))) {
      next
    }
    parsed <- rlang::try_fetch(
      jsonlite::fromJSON(data_str, simplifyVector = FALSE),
      error = function(cnd) NULL
    )
    if (
      is.list(parsed) &&
        !is.null(parsed$id) &&
        identical(as.character(parsed$id), as.character(request_id)) &&
        (!is.null(parsed$result) || !is.null(parsed$error))
    ) {
      return(parsed)
    }
  }

  cli::cli_abort("MCP SSE stream did not contain a JSON-RPC response.")
}

http_mcp_list_tools <- function(client, max_pages = 50L) {
  tools <- list()
  cursor <- NULL

  for (page in seq_len(max_pages)) {
    msg <- list(
      jsonrpc = "2.0",
      id = http_mcp_next_id(client),
      method = "tools/list"
    )
    if (!is.null(cursor)) {
      msg$params <- list(cursor = cursor)
    }
    resp <- http_mcp_send(client, msg, expect_response = TRUE)
    tools <- c(tools, resp$result$tools %||% list())

    cursor <- resp$result$nextCursor
    if (is.null(cursor) || !rlang::is_scalar_character(cursor) || !nzchar(cursor)) {
      break
    }
  }

  tools
}

mcp_tool_to_ellmer <- function(tool_def, client) {
  tool_name <- as.character(tool_def$name %||% "")
  if (length(tool_name) != 1L || is.na(tool_name)) {
    tool_name <- ""
  }
  desc <- as.character(tool_def$description %||% "")
  if (length(desc) != 1L || is.na(desc)) {
    desc <- ""
  }
  ellmer_name <- if (grepl("^[a-zA-Z0-9_-]+$", tool_name)) {
    tool_name
  } else {
    gsub("[^a-zA-Z0-9_-]", "_", tool_name)
  }

  tool_arguments <- mcp_input_schema_to_ellmer_args(tool_def$inputSchema)

  fn_env <- rlang::env(
    asNamespace("gptstudio"),
    .gptstudio_mcp_client = client,
    .gptstudio_mcp_tool = tool_name
  )

  fun <- function() {}
  if (length(tool_arguments) > 0L) {
    formals(fun) <- stats::setNames(
      rep(list(quote(expr = )), length(tool_arguments)),
      names(tool_arguments)
    )
  }
  body(fun) <- quote({
    .gptstudio_call_env <- environment()
    .gptstudio_args <- list()
    for (.gptstudio_nm in names(formals())) {
      .gptstudio_is_missing <- eval(
        call("missing", as.name(.gptstudio_nm)),
        envir = .gptstudio_call_env
      )
      if (!isTRUE(.gptstudio_is_missing)) {
        .gptstudio_args[[.gptstudio_nm]] <- get(
          .gptstudio_nm,
          envir = .gptstudio_call_env,
          inherits = FALSE
        )
      }
    }
    http_mcp_call_tool(
      client = .gptstudio_mcp_client,
      tool_name = .gptstudio_mcp_tool,
      arguments = .gptstudio_args
    )
  })
  environment(fun) <- fn_env

  ellmer::tool(
    fun = fun,
    description = desc,
    arguments = tool_arguments,
    name = ellmer_name
  )
}

mcp_input_schema_to_ellmer_args <- function(input_schema) {
  if (!is.list(input_schema)) {
    return(list())
  }
  properties <- input_schema$properties
  if (!is.list(properties) || length(properties) == 0L) {
    return(list())
  }
  required_fields <- unlist(input_schema$required %||% character(), use.names = FALSE)
  result <- list()
  for (prop_name in names(properties)) {
    if (!nzchar(prop_name)) {
      next
    }
    prop_def <- properties[[prop_name]]
    is_required <- prop_name %in% required_fields
    result[[prop_name]] <- mcp_schema_prop_to_ellmer(prop_def, is_required)
  }
  result
}

normalize_mcp_schema_prop <- function(prop_def) {
  if (!is.list(prop_def)) {
    return(list(prop = list(), nullable = FALSE))
  }

  nullable <- FALSE
  prop <- prop_def

  for (key in c("anyOf", "oneOf")) {
    branches <- prop[[key]]
    if (is.list(branches) && length(branches) > 0L) {
      is_null_branch <- vapply(
        branches,
        function(b) is.list(b) && identical(b$type, "null"),
        logical(1)
      )
      if (any(is_null_branch)) {
        nullable <- TRUE
        non_null <- branches[!is_null_branch]
        if (length(non_null) == 1L && is.list(non_null[[1L]])) {
          inner <- non_null[[1L]]
          if (is.null(inner$description) && !is.null(prop$description)) {
            inner$description <- prop$description
          }
          prop <- inner
        } else if (length(non_null) > 1L) {
          prop[[key]] <- non_null
        }
      }
    }
  }

  raw_types <- unlist(prop$type, use.names = FALSE)
  if (is.character(raw_types) && "null" %in% raw_types) {
    nullable <- TRUE
    non_null_types <- unique(setdiff(raw_types, "null"))
    if (length(non_null_types) == 1L) {
      prop$type <- non_null_types[[1L]]
    } else if (length(non_null_types) > 1L) {
      prop$type <- as.list(non_null_types)
    } else {
      prop$type <- NULL
    }
  }

  list(prop = prop, nullable = nullable)
}

mcp_schema_prop_to_ellmer <- function(prop_def, is_required = FALSE) {
  norm <- normalize_mcp_schema_prop(prop_def)
  prop <- norm$prop
  eff_required <- isTRUE(is_required) && !isTRUE(norm$nullable)

  desc <- prop$description
  if (!rlang::is_scalar_character(desc) || is.na(desc)) {
    desc <- NULL
  }

  if (!is.list(prop) || length(prop) == 0L) {
    return(ellmer::type_string(description = desc, required = eff_required))
  }

  if (!is.null(prop$enum)) {
    enum_vals <- unlist(prop$enum, use.names = FALSE)
    enum_vals <- enum_vals[!is.na(enum_vals)]
    if (is.character(enum_vals) && length(enum_vals) > 0L) {
      return(ellmer::type_enum(
        values = enum_vals,
        description = desc,
        required = eff_required
      ))
    }
  }

  prop_type <- prop$type
  if (!rlang::is_scalar_character(prop_type)) {
    prop_type <- if (is.list(prop$properties) && length(prop$properties) > 0L) {
      "object"
    } else if (is.list(prop$items)) {
      "array"
    } else {
      "string"
    }
  }

  switch(
    prop_type,
    string = ellmer::type_string(description = desc, required = eff_required),
    number = ellmer::type_number(description = desc, required = eff_required),
    integer = ellmer::type_integer(description = desc, required = eff_required),
    boolean = ellmer::type_boolean(description = desc, required = eff_required),
    array = {
      items_type <- if (is.list(prop$items) && length(prop$items) > 0L) {
        mcp_schema_prop_to_ellmer(prop$items, is_required = FALSE)
      } else {
        ellmer::type_string()
      }
      ellmer::type_array(
        description = desc,
        items = items_type,
        required = eff_required
      )
    },
    object = {
      if (is.list(prop$properties) && length(prop$properties) > 0L) {
        req_sub <- unlist(prop$required %||% character(), use.names = FALSE)
        obj_args <- list(.description = desc, .required = eff_required)
        for (nm in names(prop$properties)) {
          if (!nzchar(nm)) {
            next
          }
          obj_args[[nm]] <- mcp_schema_prop_to_ellmer(
            prop$properties[[nm]],
            is_required = nm %in% req_sub
          )
        }
        do.call(ellmer::type_object, obj_args)
      } else {
        ellmer::type_object(.description = desc, .required = eff_required)
      }
    },
    ellmer::type_string(description = desc, required = eff_required)
  )
}

http_mcp_call_tool <- function(client, tool_name, arguments = list()) {
  msg <- list(
    jsonrpc = "2.0",
    id = http_mcp_next_id(client),
    method = "tools/call",
    params = list(
      name = tool_name,
      arguments = if (length(arguments) == 0L) {
        stats::setNames(list(), character())
      } else {
        arguments
      }
    )
  )
  resp <- http_mcp_send(client, msg, expect_response = TRUE)
  mcp_result_to_ellmer(resp)
}

as_mcp_json_string <- function(x) {
  if (is.null(x)) {
    return("")
  }
  if (is.character(x)) {
    return(paste(x, collapse = "\n"))
  }
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null"))
}

mcp_result_to_ellmer <- function(response) {
  result <- response$result
  if (is.null(result$content) && is.null(result$structuredContent)) {
    return(as_mcp_json_string(result))
  }
  if (isTRUE(result$isError)) {
    err_txt <- mcp_blocks_to_text(result$content)
    if (!nzchar(err_txt) && !is.null(result$structuredContent)) {
      err_txt <- as_mcp_json_string(result$structuredContent)
    }
    return(ellmer::ContentToolResult(
      error = if (nzchar(err_txt)) err_txt else "MCP tool call failed."
    ))
  }

  raw_content <- result$content %||% list()
  blocks <- lapply(raw_content, mcp_block_to_ellmer)
  if (!is.null(result$structuredContent)) {
    structured_json <- as_mcp_json_string(result$structuredContent)
    is_image <- vapply(
      raw_content,
      function(b) identical(b$type, "image"),
      logical(1)
    )
    if (any(is_image)) {
      return(c(list(ellmer::ContentText(text = structured_json)), blocks[is_image]))
    }
    return(structured_json)
  }

  if (
    length(raw_content) > 0L &&
      all(vapply(raw_content, function(b) identical(b$type, "text"), logical(1)))
  ) {
    return(mcp_blocks_to_text(raw_content))
  }

  if (length(blocks) == 0L) {
    return("")
  }
  if (length(blocks) == 1L) {
    return(blocks[[1L]])
  }
  blocks
}

mcp_block_to_ellmer <- function(block) {
  btype <- block$type %||% ""
  if (identical(btype, "text")) {
    return(ellmer::ContentText(text = block$text %||% ""))
  }
  if (identical(btype, "image")) {
    return(ellmer::ContentImageInline(
      type = block$mimeType %||% "image/png",
      data = block$data
    ))
  }
  ellmer::ContentText(
    text = as.character(jsonlite::toJSON(block, auto_unbox = TRUE))
  )
}

mcp_blocks_to_text <- function(content) {
  if (length(content) == 0L) {
    return("")
  }
  parts <- vapply(
    content,
    function(block) {
      if (identical(block$type, "text")) {
        return(block$text %||% "")
      }
      as.character(jsonlite::toJSON(block, auto_unbox = TRUE))
    },
    character(1)
  )
  paste(parts, collapse = "\n")
}
