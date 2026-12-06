# Cohere

## Creating a Cohere API Key

1.  Go to the [Cohere website](https://cohere.com/) and sign in or
    create an account.
2.  Follow [Cohere’s API documentation](https://docs.cohere.com/) to
    create an API key.

## Setting the Cohere API Key in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add `COHERE_API_KEY`, replacing `"<APIKEY>"` with your actual key:

``` bash
COHERE_API_KEY="<APIKEY>"
```

Save `.Renviron`, restart your R session, and verify your setup:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Ensure `.Renviron` is never committed to version control.
