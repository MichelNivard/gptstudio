# Chat

The `gptstudio` Chat app is an interactive Shiny application built on
[`{ellmer}`](https://ellmer.tidyverse.org/) and
[`{shinychat}`](https://posit-dev.github.io/shinychat/). It runs in
**Positron**, **RStudio**, plain browser sessions, or hosted **Posit
Connect / Shiny Server** deployments—and keeps your R console free by
running in a non-blocking background R process.

> **Tip for IDE users:** If you want native inline completions (Next
> Edit Suggestions), Plan Mode, and zero-setup workspace integration
> inside Positron or RStudio, we encourage you to also check out
> **[Posit Assistant](https://assistant.posit.co/)**. `gptstudio` shines
> when you want a publishable Shiny app on Posit Connect, a one-line UI
> wrapper for a custom
> [`ellmer::Chat`](https://ellmer.tidyverse.org/reference/Chat.html)
> object, a 9-language localized interface, voice input, or
> beginner-oriented R teaching presets.

![The gptstudio chat app. A conversation list is on the left; the main
pane shows a request for a ggplot2 scatter plot of mtcars and the reply,
with an R code block and an explanation.](figures/chat-app.png)

Chat App from gptstudio

## Launching the Chat App

You can launch the Chat app from the **Addins** menu (**Addins \>
gptstudio \> Chat**) or directly from the R console in Positron,
RStudio, or terminal R:

``` r

gptstudio::gptstudio_chat()

# Stop the background app anytime:
gptstudio::gptstudio_stop_chat()
```

Re-running [`gptstudio_chat()`](../../reference/gptstudio_chat.md) while
the background server is active simply reopens your existing session
rather than spawning duplicate processes. Conversation history is
managed natively by
[shinychat](https://posit-dev.github.io/shinychat/r/)
(`FileConversationStore`) in the left sidebar—you can search past chats,
start new ones, and switch conversations seamlessly.

![Asking the chat app about the difference between the base R and
magrittr pipes. The reply streams in with a bulleted comparison and a
code example.](figures/chat-demo.gif)

Asking the chat app about the difference between the base R and magrittr
pipes. The reply streams in with a bulleted comparison and a code
example.

Unlike [`Chat in Source`](chat-in-source.md), which edits highlighted
code directly in your active editor, the Chat app gives you a
persistent, multi-turn workspace with streaming responses, collapsible
reasoning panels, file/image/PDF attachments, and opt-in tools.

## Switching Providers & Models Mid-Conversation

`gptstudio` auto-detects configured
[ellmer](https://ellmer.tidyverse.org) providers—including OpenAI,
Anthropic (Claude), Google Gemini, Azure OpenAI, AWS Bedrock,
Databricks, Ollama, GitHub Models, Groq, Mistral, OpenRouter,
Perplexity, Hugging Face, Snowflake, Cohere, and OpenAI-compatible
gateways.

Click the active model pill in the footer (for example
`OpenAI · gpt-4.1-mini`) to open the **Model** tab in the right drawer.
Pick any provider and model using the searchable dropdowns—changes
hot-swap the active [ellmer](https://ellmer.tidyverse.org) client
cleanly without clearing your conversation history.

![Clicking the model name in the footer opens the Model & Provider
drawer. Choosing gpt-4.1 from the Chat Model list updates the footer to
OpenAI · gpt-4.1.](figures/chat-model.gif)

Clicking the model name in the footer opens the Model & Provider drawer.
Choosing gpt-4.1 from the Chat Model list updates the footer to OpenAI ·
gpt-4.1.

## Settings, Personas, Language & Voice Input

Click the gear icon in the top-right toolbar to open the **Settings**
tab. All changes auto-save to your user config file in local mode:

- **Assistant behavior:** Choose a task (`Coding`, `General`,
  `Advanced developer`, or `Custom`), preferred R style (`Tidyverse`,
  `Base R`, or `No preference`), and skill level (`Beginner` through
  `Genius`), or save reusable custom prompt presets.
- **Project instructions:** In local mode, `gptstudio` automatically
  detects `btw.md` or `AGENTS.md` in your project directory (shown as a
  clickable footer pill) and lets you toggle it on or off.
- **Active system prompt:** Expand the **Active system prompt**
  accordion to inspect the exact system instructions sent to the model.
- **UI & Input:** Switch the UI language live across 9 languages
  (English, Español, Français, Deutsch, Português, Italiano, 日本語,
  한국어, 中文), or toggle **Audio as Input** to add an inline
  microphone icon right inside the chat composer for voice dictation.

![The Settings drawer, with the Assistant behavior section open: task,
programming style, programming skill and the auto-load project
instructions switch.](figures/chat-settings.png)

The Settings drawer, with the Assistant behavior section open: task,
programming style, programming skill and the auto-load project
instructions switch.

## Opt-In Tools, File Editing, Code Execution & MCP

Click the tools icon in the top-right toolbar to open the **Tools** tab.
**Every tool starts off by default for privacy**—only what you
explicitly enable is registered on the active chat:

- **Read-only [btw](https://github.com/posit-dev/btw) tools**
  ([`{btw}`](https://posit-dev.github.io/btw/)): R Documentation &
  Vignettes, Read Project Files (strictly list & read), and R Session &
  Installed Packages.
- **Write & Execute [btw](https://github.com/posit-dev/btw) tools:**
  Explicit opt-in switches for **Edit & Write Project Files** (`edit`,
  `replace`, `patch`, `write`) and **Run R Code (Background R)**
  (executes R code and renders plots inline inside `gptstudio`’s
  background R session).
- **Live IDE Console & MCP**
  ([`{mcptools}`](https://posit-dev.github.io/mcptools/)):
  - **Live R Console Session:** Launch with
    `gptstudio::gptstudio_chat(live_session = TRUE)` (or run
    [`mcptools::mcp_session()`](https://posit-dev.github.io/mcptools/reference/server.html)
    in RStudio/Positron) to bridge directly into your interactive R
    console—inspect live objects, read the active editor, and run R code
    in place.
  - **Positron MCP:** Paste the `export POSITRON_MCP_URL=...` /
    `export POSITRON_MCP_TOKEN=...` details directly from Positron’s
    Command Palette
    (`Positron MCP: Show Connected Agents -> Copy Connection Details`)—or
    enable the switch when `POSITRON_MCP_URL` is already detected in
    your environment—to run R or Python code and inspect plots in your
    active Positron consoles.
  - **External MCP Servers:** Connect to any MCP servers configured in
    `~/.config/mcptools/config.json` or a custom JSON file.

![The Tools & Context drawer. Switches for read-only Local R Tools,
Write & Execute tools (Edit & Write Project Files and Run R Code), and
Live IDE Console & MCP (Positron MCP, Live R Console Session, and
External MCP Servers) all start off.](figures/chat-tools.png)

The Tools & Context drawer. Switches for read-only Local R Tools, Write
& Execute tools (Edit & Write Project Files and Run R Code), and Live
IDE Console & MCP (Positron MCP, Live R Console Session, and External
MCP Servers) all start off.

## Hosting on Posit Connect or Shiny Server

Use [`gptstudio_app()`](../../reference/gptstudio_app.md) to deploy a
multi-user chat application on Posit Connect or Shiny Server. In
`"hosted"` mode (detected automatically on Connect/Shiny Server),
per-user settings stay isolated in memory, host tools are disabled by
default, and admins can govern models or wrap a custom
[`ellmer::Chat`](https://ellmer.tidyverse.org/reference/Chat.html)
client:

``` r

# Governed multi-user deployment with curated models
gptstudio::gptstudio_app(
  mode = "hosted",
  allowed_models = list(
    openai = c("gpt-4.1-mini", "gpt-4.1"),
    anthropic = c("claude-sonnet-4-5")
  )
)

# Turnkey UI wrapped around a pre-configured ellmer::Chat client
gptstudio::gptstudio_app(
  client = ellmer::chat_anthropic(model = "claude-sonnet-4-5")
)
```

## In-Source Editing Addins

Alongside the Chat app, `gptstudio` includes three quick in-source
addins for `.R`, `.Rmd`, and `.qmd` files (all powered by
[ellmer](https://ellmer.tidyverse.org) using your active provider and
model):

- **Chat in Source:** Apply custom edits to highlighted code or text in
  place.
- **Spelling and Grammar:** Proofread and refine selected prose.
- **Comment Your Code:** Add concise explanatory comments to selected R
  code.
