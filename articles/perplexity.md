# Perplexity

## Creating a Perplexity API Key

1.  Go to the [Perplexity website](https://www.perplexity.ai/) and sign
    in or create an account.
2.  Follow the [Perplexity API
    documentation](https://docs.perplexity.ai/) to generate an API key.

## Setting the Perplexity API Key in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add `PERPLEXITY_API_KEY`, replacing `"<APIKEY>"` with your actual key:

``` bash
PERPLEXITY_API_KEY="<APIKEY>"
```

Save `.Renviron`, restart your R session, and verify your setup:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Ensure `.Renviron` is never committed to version control.
