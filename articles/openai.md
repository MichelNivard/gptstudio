# OpenAI API Service

## Creating an OpenAI API Key

1.  Visit [OpenAI’s website](https://openai.com/) and sign in or create
    an account.
2.  Create an API key in the [OpenAI API documentation &
    dashboard](https://platform.openai.com/docs/).

## Setting the OpenAI API Key in `.Renviron`

Open your `.Renviron` file:

``` r

usethis::edit_r_environ()
```

Add your API key (replacing `"<APIKEY>"` with your actual key):

``` bash
OPENAI_API_KEY="<APIKEY>"
```

If you use an OpenAI-compatible gateway (such as LiteLLM, DeepSeek, or
an internal enterprise proxy), you can also set `OPENAI_API_URL`:

``` bash
OPENAI_API_URL="https://your-gateway.example.com/v1"
```

Save `.Renviron`, restart your R session, and verify your setup without
spending API credits:

``` r

gptstudio::gptstudio_sitrep()
```

**Caution:** Never commit `.Renviron` to version control.
