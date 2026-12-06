# List supported models

Get a list of models available for the selected AI service provider via
`{ellmer}`.

## Usage

``` r
get_available_models(service, include_metadata = FALSE)
```

## Arguments

- service:

  The AI service provider name (see
  [`get_all_available_services()`](get_all_available_services.md)).
  Legacy aliases such as `"google"` are accepted.

- include_metadata:

  Logical. If `TRUE`, returns the full data frame returned by
  `ellmer::models_*()` when available (or a single-column data frame
  with `id` for fallback providers). Defaults to `FALSE`, returning a
  character vector of model IDs.

## Value

A character vector of model IDs (or a data frame when
`include_metadata = TRUE`).

## See also

[`get_all_available_services()`](get_all_available_services.md),
[`set_allowed_models()`](set_allowed_models.md)

## Examples

``` r
if (FALSE) { # \dontrun{
get_available_models("openai")
get_available_models("anthropic")
} # }
```
