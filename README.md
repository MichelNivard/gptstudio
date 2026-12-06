
<!-- README.md is generated from README.Rmd. Please edit that file -->

# gptstudio <a href="https://michelnivard.github.io/gptstudio/"><img src="man/figures/logo.png" align="right" height="150"/></a>

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN
status](https://www.r-pkg.org/badges/version/gptstudio)](https://CRAN.R-project.org/package=gptstudio)
[![R-CMD-check](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

`gptstudio` brings a friendly AI chat app into your R workflow. Built on
[`{ellmer}`](https://ellmer.tidyverse.org/) and
[`{shinychat}`](https://posit-dev.github.io/shinychat/), it runs in
RStudio, Positron, a plain browser, or deployed as a Shiny app for a
team or classroom.

<figure>
<img src="man/figures/readme-chat-demo.gif"
alt="Asking gptstudio about the difference between the base R and magrittr pipes. The reply streams into the main chat pane with a short comparison and an R code example." />
<figcaption aria-hidden="true">Asking gptstudio about the difference
between the base R and magrittr pipes. The reply streams into the main
chat pane with a short comparison and an R code example.</figcaption>
</figure>

> **Looking for an everyday AI assistant in RStudio or Positron?** Check
> out **[Posit Assistant](https://assistant.posit.co/)** first. It lives
> directly inside Positron and RStudio with inline code suggestions,
> live workspace context, and broad provider support—for day-to-day solo
> coding in your IDE, it is usually the smoothest place to start.

## Where `gptstudio` fits best

Because `gptstudio` is a regular R and Shiny package, it shines in a few
places an IDE-only assistant does not cover:

- **Share a chat app with your team or class.** Deploy
  `gptstudio_app(mode = "hosted")` to Posit Connect or Shiny Server so
  colleagues or students can chat in a browser—with per-user history, an
  allowlist of approved models, and an optional `on_turn` hook for usage
  logging.
- **Put a UI on any `{ellmer}` client.** Already have a custom
  `ellmer::Chat` with your own tools, prompts, or `{ragnar}` knowledge
  store? Pass it to `gptstudio_app(client = my_chat)` to get a full chat
  interface in one line.
- **Teach and learn R in 9 languages.** Switch the interface live across
  English, Spanish, French, German, Portuguese, Italian, Japanese,
  Korean, and Chinese, pick beginner-friendly R style and skill presets,
  and inspect the exact system prompt sent to the model.
- **Keep working anywhere R runs.** Use it in older RStudio installs,
  Positron, or a standalone browser, dictate prompts with the inline
  microphone button, or run quick in-source editing addins (*Chat in
  Source*, *Comment Your Code*, *Spelling and Grammar*).

## What the chat app can do

### Switch providers and models mid-conversation

`gptstudio` spots API keys you already have in `.Renviron` (across 17
`{ellmer}` providers, including OpenAI, Anthropic, Google Gemini, Azure
OpenAI, AWS Bedrock, Databricks, and local
[Ollama](https://ollama.com/)) and lists available models automatically.
Click the model pill in the footer to change providers or models without
losing your conversation.

<figure>
<img src="man/figures/readme-chat-model.gif"
alt="Clicking the model pill in the footer opens the Model drawer. Choosing gpt-4.1 switches the active model and updates the footer pill without clearing the chat." />
<figcaption aria-hidden="true">Clicking the model pill in the footer
opens the Model drawer. Choosing gpt-4.1 switches the active model and
updates the footer pill without clearing the chat.</figcaption>
</figure>

### Turn on R tools, file editing, code execution, and MCP only when you want them

Every tool starts off for privacy. When you want the model to see more
of your project, open the **Tools** drawer to opt in:

- **Read-only `{btw}` tools** for R help pages, project files, and
  session info.
- **Write and execution `{btw}` tools** to edit project files or run R
  code (with inline plots) in `gptstudio`’s background R session.
- **Live console and MCP (`{mcptools}`)** to bridge into your
  interactive RStudio or Positron R console
  (`gptstudio_chat(live_session = TRUE)`), connect to Positron’s
  built-in MCP server, or attach external MCP servers.

In local mode, `gptstudio` also picks up project instructions from
`btw.md` or `AGENTS.md` automatically.

<figure>
<img src="man/figures/readme-chat-tools.png"
alt="The Tools &amp; Context drawer in gptstudio. Switches for read-only Local R Tools, Write &amp; Execute tools, and Live IDE Console &amp; MCP (Positron MCP, Live R Console Session, and External MCP Servers) all start off." />
<figcaption aria-hidden="true">The Tools &amp; Context drawer in
gptstudio. Switches for read-only Local R Tools, Write &amp; Execute
tools, and Live IDE Console &amp; MCP (Positron MCP, Live R Console
Session, and External MCP Servers) all start off.</figcaption>
</figure>

## Getting started

Install `gptstudio` from CRAN (or the development version from GitHub):

``` r
install.packages("gptstudio")

# Development version:
# pak::pak("MichelNivard/gptstudio")
```

If you plan to use local R tools, live console bridging, or MCP servers,
install `{btw}` and `{mcptools}` as well:

``` r
install.packages(c("btw", "mcptools"))
```

Add an API key to `~/.Renviron` (such as `OPENAI_API_KEY`,
`ANTHROPIC_API_KEY`, or `GOOGLE_API_KEY`), or start
[Ollama](https://ollama.com/) locally. Then check your setup and launch
the chat app:

``` r
gptstudio::gptstudio_sitrep()
gptstudio::gptstudio_chat()
```

`gptstudio_chat()` starts the app in a background R process so your
console stays free. Pass `live_session = TRUE` to bridge your
interactive R console, and call `gptstudio::gptstudio_stop_chat()`
whenever you want to shut the server down.

## Hosting for a team or wrapping a custom chat

To publish a governed chat app on Posit Connect or Shiny Server, or put
a chat UI on a custom `{ellmer}` client, pass your configuration
straight to `gptstudio_app()`:

``` r
# Hosted app with a curated model list
gptstudio::gptstudio_app(
  mode = "hosted",
  allowed_models = list(
    openai = c("gpt-4.1-mini", "gpt-4.1"),
    anthropic = c("claude-sonnet-4-5")
  )
)

# Turnkey UI around a pre-configured ellmer::Chat client
gptstudio::gptstudio_app(
  client = ellmer::chat_anthropic(model = "claude-sonnet-4-5")
)
```

## Privacy

Prompts, attached files, and text you highlight for in-source addins are
sent to whichever AI provider you choose under that provider’s terms.
`gptstudio` never shares your R objects, project files, code execution,
or MCP tools unless you turn them on in the Tools drawer (or keep a
`btw.md` / `AGENTS.md` file in your local project).

## Code of Conduct

Please note that `gptstudio` is released with a [Contributor Code of
Conduct](https://github.com/MichelNivard/gptstudio/blob/main/.github/CODE_OF_CONDUCT.md).
By contributing to this project, you agree to abide by its terms.
