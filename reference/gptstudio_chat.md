# Run the gptstudio Chat App

Launches the `gptstudio` Shiny chat application in a non-blocking
background R process
([`callr::r_bg()`](https://callr.r-lib.org/reference/r_bg.html)) on an
available local port
([`httpuv::randomPort()`](https://rstudio.github.io/httpuv/reference/randomPort.html))
and opens it in the RStudio or Positron Viewer pane (or system browser
if running outside an IDE). Re-running `gptstudio_chat()` while the
background app is already running re-opens the existing session instead
of spawning duplicate processes.

## Usage

``` r
gptstudio_chat(
  host = getOption("shiny.host", "127.0.0.1"),
  port = NULL,
  background = TRUE,
  live_session = FALSE,
  ...
)
```

## Arguments

- host:

  Character string specifying the host interface. Defaults to
  `getOption("shiny.host", "127.0.0.1")`.

- port:

  Optional integer port. When `NULL` (default), selects a verified
  available port via
  [`httpuv::randomPort()`](https://rstudio.github.io/httpuv/reference/randomPort.html).

- background:

  Logical. If `TRUE` (default), launches in a background R process so
  your R console stays free in both RStudio and Positron. Set `FALSE` to
  run in the foreground R process.

- live_session:

  Logical. If `TRUE` (and `{mcptools}` is installed), starts an
  [`mcptools::mcp_session()`](https://posit-dev.github.io/mcptools/reference/server.html)
  in the current interactive R console before launching the background
  chat app so you can opt into **Live R Console Session** in the Tools &
  Context drawer to inspect live objects or execute R code in your
  interactive session. Defaults to `FALSE`.

- ...:

  Additional arguments passed to [`gptstudio_app()`](gptstudio_app.md).

## Value

Invisibly returns the app URL when `background = TRUE`, or runs the
Shiny app in the foreground when `background = FALSE`.

## See also

[`gptstudio_app()`](gptstudio_app.md),
[`gptstudio_stop_chat()`](gptstudio_stop_chat.md)

## Examples

``` r
if (FALSE) { # \dontrun{
gptstudio_chat()
gptstudio_chat(live_session = TRUE)
gptstudio_stop_chat()
} # }
```
