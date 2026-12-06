# Hugging Face API Service

## Creating a Hugging Face Access Token

1.  Visit [Hugging Face](https://huggingface.co/) and sign in or create
    an account.
2.  Open your account settings and generate an access token with
    inference permissions.

## Setting the Token in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add `HF_API_KEY` (or `HUGGINGFACE_API_KEY`), replacing `"<APIKEY>"` with
your token:

``` bash
HF_API_KEY="<APIKEY>"
```

Save `.Renviron`, restart your R session, and confirm `gptstudio`
detects Hugging Face cleanly:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Keep `.Renviron` in your `.gitignore` file so your token is
never committed to version control.
