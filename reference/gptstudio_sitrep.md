# Current Configuration and Diagnostics for gptstudio

Prints an instant, zero-cost diagnostic report covering your IDE
environment (RStudio / Positron), configuration paths, current settings,
active `allowed_models` policies, detected project instructions
(`btw.md` / `AGENTS.md`), configured `{ellmer}` providers, and optional
ecosystem packages (`{btw}`, `{mcptools}`, `{ragnar}`).

## Usage

``` r
gptstudio_sitrep(verbose = TRUE, test_connections = FALSE)
```

## Arguments

- verbose:

  Logical. If `TRUE` (default), displays detected provider credentials
  and optional ecosystem package readiness. No billable LLM API calls
  are made unless `test_connections = TRUE`.

- test_connections:

  Logical. If `TRUE`, runs live minimal test requests against configured
  providers (may incur tiny API charges). Defaults to `FALSE`.

## Value

Invisibly returns a list summarizing the diagnostic findings.

## Examples

``` r
if (FALSE) { # \dontrun{
gptstudio_sitrep()
gptstudio_sitrep(test_connections = TRUE)
} # }
```
