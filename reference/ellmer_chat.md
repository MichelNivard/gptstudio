# Create Chat Client for Different API Providers

**\[deprecated\]**

`ellmer_chat()` was deprecated in gptstudio 0.5.0 because `gptstudio`
now uses stateful `{ellmer}` chat clients directly. Use
[`ellmer::chat()`](https://ellmer.tidyverse.org/reference/chat-any.html)
or a provider constructor such as
[`ellmer::chat_openai()`](https://ellmer.tidyverse.org/reference/chat_openai.html)
directly instead.

## Usage

``` r
ellmer_chat(skeleton, all_turns = NULL)
```

## Arguments

- skeleton:

  A legacy `gptstudio_request_skeleton` list containing `model`,
  optional `api_key` or `credentials`, and optional `class` metadata.

- all_turns:

  Optional list of `ellmer` turns to apply via `$set_turns()`.

## Value

An [`ellmer::Chat`](https://ellmer.tidyverse.org/reference/Chat.html)
client object.
