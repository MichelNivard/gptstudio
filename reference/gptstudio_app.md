# Create the gptstudio Shiny Chat Application

Builds a modern Shiny chat application powered by `{shinychat}`
(`page_chat()` and `chat_server()`) and stateful `{ellmer}` chat
clients. Works seamlessly in local IDE sessions (RStudio and Positron)
as well as multi-user hosted environments (Posit Connect and Shiny
Server).

## Usage

``` r
gptstudio_app(
  client = NULL,
  mode = c("auto", "local", "hosted"),
  store = NULL,
  allowed_models = NULL,
  allow_tools = NULL,
  on_turn = NULL,
  ide_colors = NULL,
  project_dir = NULL,
  host = getOption("shiny.host", "127.0.0.1"),
  port = getOption("shiny.port")
)
```

## Arguments

- client:

  Optional pre-configured
  [`ellmer::Chat`](https://ellmer.tidyverse.org/reference/Chat.html)
  object. When supplied, the app locks the provider/model to `client`
  (cloning it per Shiny session so multi-user hosted sessions remain
  isolated). When `NULL` (default), users pick from configured
  `{ellmer}` providers and models in the drawer.

- mode:

  Deployment mode: `"auto"` (default, detects Posit Connect / Shiny
  Server via environment variables), `"local"` (persists config and
  history in `tools::R_user_dir("gptstudio")` and enables opt-in local
  tools), or `"hosted"` (isolates per-user sessions, disables local disk
  config writes and host tools by default).

- store:

  Optional
  [`shinychat::ConversationStore`](https://posit-dev.github.io/shinychat/r/reference/ConversationStore.html)
  (such as `shinychat::FileConversationStore$new(...)`) for conversation
  history. In `"local"` mode, defaults to a `FileConversationStore` in
  `tools::R_user_dir("gptstudio", "data")`. In `"hosted"` mode, defaults
  to `NULL` (per-session ephemeral history unless an admin passes a
  store, which is then scoped per `session$user`).

- allowed_models:

  Optional named list restricting allowed providers and models (e.g.,
  `list(openai = c("gpt-6-luna", "gpt-6.2-sol"))`). Overrides
  `GPTSTUDIO_ALLOWED_MODELS`, `getOption("gptstudio.allowed_models")`,
  and `config.yml`.

- allow_tools:

  Logical or `NULL`. Controls whether the opt-in Tools & Context drawer
  (`{btw}` / `{mcptools}`) is available. Defaults to `TRUE` in `"local"`
  mode and `FALSE` in `"hosted"` mode.

- on_turn:

  Optional callback function `function(turn, client, session)` invoked
  after each assistant turn completes—useful for enterprise auditing or
  usage logging on Posit Connect.

- ide_colors:

  Optional list returned by
  [`get_ide_theme_info()`](get_ide_theme_info.md) to sync initial
  light/dark mode with the IDE.

- project_dir:

  Optional project directory used in `"local"` mode to auto-discover
  `btw.md` or `AGENTS.md` project instructions. Defaults to
  [`getwd()`](https://rdrr.io/r/base/getwd.html) in local mode and
  `NULL` in hosted mode.

- host:

  The IPv4 address that the application should listen on. Defaults to
  the `shiny.host` option, if set, or `"127.0.0.1"` if not. See Details.

- port:

  The TCP port that the application should listen on. If the `port` is
  not specified, and the `shiny.port` option is set (with
  `options(shiny.port = XX)`), then that port will be used. Otherwise,
  use a random port between 3000:8000, excluding ports that are blocked
  by Google Chrome for being considered unsafe: 3659, 4045, 5060, 5061,
  6000, 6566, 6665:6669 and 6697. Up to twenty random ports will be
  tried.

## Value

A `shiny.appobj` object.

## Examples

``` r
if (FALSE) { # \dontrun{
# Local IDE usage
gptstudio_app()

# Hosted Posit Connect deployment with admin-curated models
gptstudio_app(
  mode = "hosted",
  allowed_models = list(
    openai = c("gpt-6-luna", "gpt-6.2-sol"),
    anthropic = c("claude-sonnet-5-5")
  )
)

# Locked pre-configured ellmer client
gptstudio_app(client = ellmer::chat_anthropic(model = "claude-sonnet-5-5"))
} # }
```
