# Generate text using Azure OpenAI's API

**\[deprecated\]**

`create_completion_azure_openai()` was deprecated in gptstudio 0.5.0.
Use
[`ellmer::chat_azure_openai()`](https://ellmer.tidyverse.org/reference/chat_azure_openai.html)
directly instead.

## Usage

``` r
create_completion_azure_openai(
  prompt,
  task = Sys.getenv("AZURE_OPENAI_TASK"),
  base_url = Sys.getenv("AZURE_OPENAI_ENDPOINT"),
  deployment_name = Sys.getenv("AZURE_OPENAI_DEPLOYMENT_NAME"),
  api_key = Sys.getenv("AZURE_OPENAI_API_KEY"),
  api_version = Sys.getenv("AZURE_OPENAI_API_VERSION")
)
```

## Arguments

- prompt:

  A character string prompt.

- task:

  Unused; kept for backwards compatibility.

- base_url:

  Azure OpenAI endpoint URL.

- deployment_name:

  Azure OpenAI deployment/model name.

- api_key:

  Azure OpenAI API key.

- api_version:

  Azure OpenAI API version.

## Value

A list matching the decoded Azure OpenAI completion response (including
`choices` and `usage`).
