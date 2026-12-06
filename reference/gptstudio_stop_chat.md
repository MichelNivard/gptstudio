# Stop the Background gptstudio Chat App

Terminates the background Shiny process started by
[`gptstudio_chat()`](gptstudio_chat.md).

## Usage

``` r
gptstudio_stop_chat()
```

## Value

Invisibly returns `TRUE` if a running background process was stopped, or
`FALSE` if none was running.

## Examples

``` r
if (FALSE) { # \dontrun{
gptstudio_stop_chat()
} # }
```
