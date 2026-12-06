# Run the gptstudio Chat App

Backwards-compatible wrapper around
[`gptstudio_app()`](gptstudio_app.md) that returns the `gptstudio` Shiny
app object.

## Usage

``` r
gptstudio_run_chat_app(
  ide_colors = get_ide_theme_info(),
  code_theme_url = lifecycle::deprecated(),
  host = getOption("shiny.host", "127.0.0.1"),
  port = getOption("shiny.port"),
  ...
)
```

## Arguments

- ide_colors:

  List containing the colors of the IDE theme.

- code_theme_url:

  **\[deprecated\]** No longer used; `{shinychat}` handles offline
  syntax highlighting automatically.

- host:

  The IPv4 address that the application should listen on. Defaults to
  the `shiny.host` option, if set, or `"127.0.0.1"` if not. See Details.

- port:

  The TCP port that the application should listen on. If the `port` is
  not specified, and the `shiny.port` option is set (with
  `options(shiny.port = XX)`), then that port will be used. Otherwise,
  use a random port between 3000:8000, excluding ports that are blocked
  by Google Chrome for being considered unsafe: 3659, 4045, 5060, 5061,
  6000, 6566, 6665:6669 and 6697. Up to twenty random ports will be
  tried.

- ...:

  Additional arguments passed to [`gptstudio_app()`](gptstudio_app.md).

## Value

A `shiny.appobj` object.

## Examples

``` r
if (FALSE) { # \dontrun{
gptstudio_run_chat_app()
} # }
```
