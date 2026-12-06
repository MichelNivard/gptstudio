# Anthropic API Service

## Creating an Anthropic API Key

1.  Visit the [Anthropic website](https://www.anthropic.com/) and sign
    up or log in.
2.  Navigate to the API keys section of your Anthropic account and
    generate a new API key.

## Setting the Anthropic API Key in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add your API key (replacing `"<APIKEY>"` with your actual key):

``` bash
ANTHROPIC_API_KEY="<APIKEY>"
```

Save `.Renviron`, restart your R session, and confirm `gptstudio`
detects Anthropic cleanly:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Ensure `.Renviron` is never committed to version control.
