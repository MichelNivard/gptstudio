---
output: github_document
---

<!-- README.md is generated from README.Rmd. Please edit that file -->



# gptstudio <a href="https://michelnivard.github.io/gptstudio/"><img src="man/figures/logo.png" align="right" height="150"/></a>

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![CRAN status](https://www.r-pkg.org/badges/version/gptstudio)](https://CRAN.R-project.org/package=gptstudio)
[![R-CMD-check](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/MichelNivard/gptstudio/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

`gptstudio` is the **zero-code IDE Chat App for R**—a friendly GUI front-door to the Posit AI and `{ellmer}` ecosystem built on **`{ellmer}`** and **`{shinychat}`**. It works seamlessly across **Positron**, **RStudio**, local **Ollama** setups, enterprise gateways, and hosted **Posit Connect / Shiny Server** deployments.

## Highlights

- **Built on `{ellmer}` & `{shinychat}` (`>= 0.5.0`):** Stateful conversations, non-blocking async streaming with stop/cancel, collapsible reasoning panels, offline syntax highlighting with copy buttons, and built-in image/PDF/text attachments.
- **Wonderful in Positron & RStudio:** `gptstudio_chat()` launches in a non-blocking background R process (`callr::r_bg()` + `httpuv::randomPort()`) so your R console stays completely free, opens directly in the Viewer pane, and stops cleanly with `gptstudio_stop_chat()`.
- **Multi-Provider & Hot-Swappable:** Auto-detects configured `{ellmer}` providers (OpenAI, Anthropic/Claude, Google Gemini, Azure OpenAI, AWS Bedrock, Databricks, Ollama, GitHub Models, Groq, Mistral, OpenRouter, Perplexity, Hugging Face, Snowflake, Cohere, and OpenAI-compatible gateways), discovers models dynamically via `ellmer::models_*()`, and switches models mid-conversation without losing turns.
- **Privacy-First Capabilities (`{btw}` & `{mcptools}`):** All tools start **off** by default. Opt in via the **Tools & Context** drawer for read-only R documentation, project file reading, and session info (`{btw}`), explicit opt-in project file editing and R code execution (`{btw}`), a **Live R Console Session** bridge (`gptstudio_chat(live_session = TRUE)` / `mcptools::mcp_session()`), **Positron MCP** quick-connect, or external MCP servers. Automatically detects project-level `btw.md` or `AGENTS.md` instructions in local IDE mode.
- **Ready for Teams & Posit Connect:** `gptstudio_app()` detects hosted deployments automatically, isolates per-user sessions, locks down host tools by default, supports admin-enforced `allowed_models` (`GPTSTUDIO_ALLOWED_MODELS` or function arguments), pre-built `ellmer::Chat` passthrough, and `on_turn` audit hooks.

## Installation


``` r
install.packages("gptstudio")

# Or install the development version:
# pak::pak("MichelNivard/gptstudio")
```

Optional capabilities:


``` r
install.packages(c("btw", "mcptools"))
```

## Quick Start

1. Set an API key in `~/.Renviron` (for example `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, or `GOOGLE_API_KEY`) or run local models with [Ollama](https://ollama.com/).
2. Run a zero-cost diagnostic check:


``` r
gptstudio::gptstudio_sitrep()
```

3. Launch the chat app (in Positron, RStudio, or terminal R):


``` r
gptstudio::gptstudio_chat()
```

4. For hosted deployments (Posit Connect / Shiny Server) or custom `ellmer` clients:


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

When you send a prompt, highlight text in an in-source addin, or attach a file, that content is sent to your selected AI provider according to that provider's terms and privacy policy. **No R environment objects, files, or MCP tools are shared unless you explicitly opt in** through the Tools & Context drawer (or run locally with a project `btw.md` / `AGENTS.md` file).

## Code of Conduct

Please note that `gptstudio` is released with a [Contributor Code of Conduct](https://github.com/MichelNivard/gptstudio/blob/main/.github/CODE_OF_CONDUCT.md). By contributing to this project, you agree to abide by its terms.
