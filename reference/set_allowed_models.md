# Set allowed models by provider

**\[experimental\]**

Restricts the models shown in the chat app selector for a given AI
service. Values are stored in the user's `config.yml` and are preserved
when other app settings change. For Posit Connect or enterprise
deployments, you can also set the `GPTSTUDIO_ALLOWED_MODELS` environment
variable or pass `allowed_models` directly to
[`gptstudio_run_chat_app()`](gptstudio_run_chat_app.md).

## Usage

``` r
set_allowed_models(service, models = NULL, check_available = TRUE)
```

## Arguments

- service:

  The AI service provider name.

- models:

  A character vector of allowed model IDs for `service`. If `NULL`
  (default), removes any restriction for `service`.

- check_available:

  Logical. If `TRUE` (default), validates `models` against
  [`get_available_models()`](get_available_models.md). Set `FALSE` to
  configure restrictions offline.

## Value

Invisibly returns `NULL`.

## Examples

``` r
if (FALSE) { # \dontrun{
set_allowed_models("openai", c("gpt-6-luna", "gpt-6.2-sol"))
set_allowed_models("openai", NULL)
} # }
```
