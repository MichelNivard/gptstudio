# Google AI Studio (Gemini)

## Creating a Google Gemini API Key

1.  Visit [Google AI Studio](https://aistudio.google.com/) and sign in
    with your Google account.
2.  Create an API key following [Google’s Gemini API
    documentation](https://aistudio.google.com/docs).

## Setting the API Key in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add `GOOGLE_API_KEY` (or `GEMINI_API_KEY`) to `.Renviron`, replacing
`"<APIKEY>"` with your actual key:

``` bash
GOOGLE_API_KEY="<APIKEY>"
```

Save `.Renviron`, restart your R session, and confirm `gptstudio`
detects Google Gemini cleanly:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Keep `.Renviron` out of public repositories and version
control to protect your API key.
