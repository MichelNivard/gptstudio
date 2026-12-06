
<!-- README.md is generated from README.Rmd. Please edit that file -->

# gptstudio <a href="https://michelnivard.github.io/gptstudio/"><img src="man/figures/logo.png" align="right" height="150"/></a>

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN
status](https://www.r-pkg.org/badges/version/gptstudio)](https://CRAN.R-project.org/package=gptstudio)
[![R-CMD-check](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

`gptstudio` is an open-source, pure-R chat application and IDE addin
suite built on **`{ellmer}`** and **`{shinychat}`**. It runs in
**Positron**, **RStudio**, plain browser sessions, and hosted **Posit
Connect / Shiny Server** deployments.

> **Looking for an everyday AI assistant in RStudio or Positron?**
> Consider trying **[Posit Assistant](https://assistant.posit.co/)**
> first! Posit Assistant is built natively into Positron and RStudio
> with inline Next Edit Suggestions, Plan Mode, zero-setup live R and
> Python console/data/plot context, Zero Data Retention agreements, and
> broad provider support (including Posit AI Pass, BYOK cloud/enterprise
> providers, and local Ollama/LM Studio models).

## When `gptstudio` Shines

`gptstudio` remains a great fit—and complements Posit Assistant—when you
want capabilities specific to an R/Shiny package:

- **Deployable Multi-User Shiny App
  (`gptstudio_app(mode = "hosted")`):** Publish a governed internal chat
  app to **Posit Connect** or **Shiny Server** for teammates, analysts,
  or students who don’t live inside an IDE—with `session$user`-scoped
  history, admin-curated `allowed_models`, and `on_turn` audit/logging
  hooks.
- **One-Line UI for Custom `{ellmer}` Clients
  (`gptstudio_app(client = ...)`):** Pass any pre-configured
  `ellmer::Chat` object (custom R tools, `{ragnar}` RAG stores, domain
  system prompts, or internal auth) and immediately get a full chat
  interface.
- **9-Language Localized UI (`shiny.i18n`):** Switch the interface live
  across English, Spanish, French, German, Portuguese, Italian,
  Japanese, Korean, and Chinese—handy for international classrooms and
  workshops.
- **Built-In Voice Input:** Dictate prompts directly inside the chat
  composer microphone button with live recording controls and editable
  OpenAI transcription.
- **Teaching & Learning Presets:** Beginner-friendly *Task / Tidyverse
  vs. Base R / Skill* personas paired with a live **Active system
  prompt** inspector so learners and instructors can see the exact
  prompt sent to the model.
- **Zero IDE-Version or License Requirements:** A lean CRAN package
  (`R >= 4.1`) that works in older RStudio versions, RStudio Server Open
  Source, Positron, or a standalone browser, plus quick in-source
  editing addins (*Chat in Source*, *Comment Your Code*, *Spelling &
  Grammar*).

## Highlights

- **Built on `{ellmer}` & `{shinychat}` (`>= 0.5.0`):** Stateful
  conversations, native `{shinychat}` conversation history
  (`FileConversationStore`), non-blocking async streaming with
  stop/cancel, collapsible reasoning panels, offline syntax
  highlighting, and image/PDF/text attachments.
- **Non-Blocking IDE Launcher:** `gptstudio_chat()` launches in a
  background R process (`callr::r_bg()` + `httpuv::randomPort()`) so
  your R console stays free in both Positron and RStudio, and stops
  cleanly with `gptstudio_stop_chat()`.
- **Multi-Provider & Hot-Swappable:** Auto-detects 17 `{ellmer}`
  backends (OpenAI, Anthropic/Claude, Google Gemini, Azure OpenAI, AWS
  Bedrock, Databricks, Ollama, GitHub Models, Groq, Mistral, OpenRouter,
  Perplexity, Hugging Face, Snowflake, Cohere, and OpenAI-compatible
  gateways), discovers models dynamically via `ellmer::models_*()`, and
  switches models mid-conversation without losing turns.
- **Privacy-First Opt-In Tools (`{btw}` & `{mcptools}`):** All tools
  start **off** by default. Opt in via the **Tools & Context** drawer
  for read-only R docs, project file reading, and session info
  (`{btw}`), explicit opt-in file editing and background R execution
  (`{btw}`), a **Live R Console Session** bridge
  (`gptstudio_chat(live_session = TRUE)` / `mcptools::mcp_session()`),
  **Positron MCP** quick-connect, or external MCP servers. Automatically
  detects project `btw.md` or `AGENTS.md` instructions in local mode.

## Installation

``` r
install.packages("gptstudio")

# Or install the development version:
# pak::pak("MichelNivard/gptstudio")
```

Optional capabilities for local R tools, live console bridging, and MCP
servers:

``` r
install.packages(c("btw", "mcptools"))
```

## Quick Start

1.  Set an API key in `~/.Renviron` (for example `OPENAI_API_KEY`,
    `ANTHROPIC_API_KEY`, or `GOOGLE_API_KEY`) or run local models with
    [Ollama](https://ollama.com/).
2.  Run a zero-cost diagnostic check:

``` r
gptstudio::gptstudio_sitrep()
```

3.  Launch the chat app (in Positron, RStudio, or terminal R):

``` r
gptstudio::gptstudio_chat()

# Optional: also start a live R console bridge (requires {mcptools})
gptstudio::gptstudio_chat(live_session = TRUE)

# Stop the background server anytime:
gptstudio::gptstudio_stop_chat()
```

4.  Host a governed chat app on Posit Connect / Shiny Server or wrap a
    custom `{ellmer}` client:

``` r
# Curated enterprise deployment
gptstudio::gptstudio_app(
  mode = "hosted",
  allowed_models = list(
    openai = c("gpt-4.1-mini", "gpt-4.1"),
    anthropic = c("claude-sonnet-4-5")
  )
)

# Locked to a pre-configured ellmer::Chat object
gptstudio::gptstudio_app(
  client = ellmer::chat_anthropic(model = "claude-sonnet-4-5")
)
```

## Privacy Notice

When you send a prompt, highlight text in an in-source addin, or attach
a file, that content is sent to your selected AI provider according to
that provider’s terms and privacy policy. **No R environment objects,
files, code execution, or MCP tools are shared unless you explicitly opt
in** through the Tools & Context drawer (or run locally with a project
`btw.md` / `AGENTS.md` file).

## Code of Conduct

Please note that `gptstudio` is released with a [Contributor Code of
Conduct](https://github.com/MichelNivard/gptstudio/blob/main/.github/CODE_OF_CONDUCT.md).
By contributing to this project, you agree to abide by its terms.
