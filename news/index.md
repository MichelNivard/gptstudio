# Changelog

## gptstudio (development version)

- New chats default to `gpt-6-luna` on OpenAI, `claude-sonnet-5-5` on
  Anthropic, and `gemini-4-hydrogen` on Google Gemini. The model picker
  also has updated choices for other providers. Saved preferences and
  `allowed_models` still take precedence
  ([\#266](https://github.com/MichelNivard/gptstudio/issues/266)).
- The model picker no longer offers GitHub Models, which GitHub retired.
- [`transcribe_audio()`](../reference/transcribe_audio.md) and voice
  input now use `gpt-transcribe` by default.

## gptstudio 0.5.0

This release rebuilds `gptstudio` on top of
[`{ellmer}`](https://ellmer.tidyverse.org/) and
[`{shinychat}`](https://posit-dev.github.io/shinychat/), adding
multi-provider hot-swapping, opt-in IDE tools and MCP integration,
hosted multi-user deployment support, and first-class Positron and
RStudio compatibility
([\#264](https://github.com/MichelNivard/gptstudio/issues/264)).

### Architecture & Chat Application

- Rebuilt the interactive chat application
  ([`gptstudio_app()`](../reference/gptstudio_app.md)) on top of
  **[shinychat](https://posit-dev.github.io/shinychat/r/) (\>= 0.5.0)**
  (`page_chat()`, `chat_sidebar()`, `chat_drawer()`, `chat_server()`)
  and stateful **[ellmer](https://ellmer.tidyverse.org) (\>= 0.4.0)**
  `Chat` clients, removing custom `htmlwidgets`, jQuery streaming hacks,
  and external CDN dependencies (syntax highlighting now works fully
  offline).
- Added native non-blocking async streaming with stop/cancel support,
  collapsible reasoning panels, tool-call disclosure cards, and built-in
  file/image/PDF attachments via
  [shinychat](https://posit-dev.github.io/shinychat/r/) and
  [ellmer](https://ellmer.tidyverse.org).
- Added explicit **Local IDE vs. Hosted Multi-User** (`Posit Connect` /
  `Shiny Server`) deployment support in
  [`gptstudio_app()`](../reference/gptstudio_app.md) with
  auto-detection, pluggable
  [`shinychat::ConversationStore`](https://posit-dev.github.io/shinychat/r/reference/ConversationStore.html)
  scoping by `session$user`, safe read-only session settings, and host
  tools disabled by default in hosted deployments.
- Added non-destructive mid-conversation model/provider hot-swapping via
  a unified 3-tab `chat_drawer()` (`Model`, `Tools`, `Settings`) with
  searchable `selectizeInput` pickers and interactive footer status
  pills backed by `chat$set_client(..., sync = TRUE)`, plus Bootstrap 5
  toast notifications
  ([`bslib::show_toast()`](https://rstudio.github.io/bslib/reference/show_toast.html)),
  progressive disclosure + live active system-prompt preview in
  Settings, and in-place prompt updates without wiping conversation
  history.
- Expanded UI internationalization (`shiny.i18n`) from 4 to 9 languages
  (`en`, `es`, `fr`, `de`, `pt`, `it`, `ja`, `ko`, `cn`) with complete
  translations for all Settings, Capabilities, greeting, and voice
  strings plus live in-session language switching.
- Added optional pre-configured `client` passthrough
  (`gptstudio_app(client = ellmer::chat_*(...))`) and enterprise
  `on_turn` logging hooks alongside subtle session token/cost
  visibility.
- Added automatic, non-destructive migration of legacy `0.4`
  `conversation_history.json` into
  [shinychat](https://posit-dev.github.io/shinychat/r/)’s
  `FileConversationStore` (preserving a `.bak` backup) and safe
  `config.yml` upgrades that preserve `allowed_models`.

### Providers, Context, Tools & IDE Support

- Expanded provider support to all major
  [ellmer](https://ellmer.tidyverse.org) backends with automatic
  credential detection, dynamic `ellmer::models_*()` discovery, and
  hierarchical `allowed_models` governance (`allowed_models` arg \>
  `GPTSTUDIO_ALLOWED_MODELS` env var \> `gptstudio.allowed_models`
  option \> `config.yml`), plus full compatibility with
  [ellmer](https://ellmer.tidyverse.org) 0.5.x
  ([\#262](https://github.com/MichelNivard/gptstudio/issues/262), thanks
  to [@M-Colley](https://github.com/M-Colley) for reporting and
  isolating the compatibility fix).
- Replaced brittle regex help-page scraping (`read_docs.R` / `rvest`)
  with a privacy-first opt-in **Tools & Context** drawer
  (`chat_drawer()`) powered by [btw](https://github.com/posit-dev/btw)
  (separate read-only R Docs, Read Project Files, and R Session toggles
  plus explicit opt-in Edit & Write Project Files and Run R Code
  toggles) and [mcptools](https://github.com/posit-dev/mcptools)
  (1-click **Live R Console Session** bridge via
  `gptstudio_chat(live_session = TRUE)` /
  [`mcptools::mcp_session()`](https://posit-dev.github.io/mcptools/reference/server.html),
  **Positron MCP** HTTP quick-connect, and external MCP servers).
- Added automatic detection and loading of project-level `btw.md` or
  `AGENTS.md` instruction files in Local IDE mode (with a clear UI badge
  and toggle), plus reusable named custom prompt presets.
- Replaced RStudio-only
  [`rstudioapi::jobRunScript()`](https://rstudio.github.io/rstudioapi/reference/jobRunScript.html)
  launching with
  [`callr::r_bg()`](https://callr.r-lib.org/reference/r_bg.html) +
  [`httpuv::randomPort()`](https://rstudio.github.io/httpuv/reference/randomPort.html)
  in [`gptstudio_chat()`](../reference/gptstudio_chat.md) so background
  launching works seamlessly in both **Positron** and **RStudio**; added
  [`gptstudio_stop_chat()`](../reference/gptstudio_stop_chat.md) and
  process reuse to prevent orphan background processes.
- Modernized [`transcribe_audio()`](../reference/transcribe_audio.md)
  and voice input to upload browser `.webm` audio directly without
  requiring `ffmpeg`, respect `OPENAI_API_URL`, default to
  `gpt-4o-mini-transcribe`, clean up temporary files reliably, run
  asynchronously inside the Shiny app, and render an inline composer
  microphone control with lazy permissions, live recording timer/cancel,
  and editable transcript insertion.
- Redesigned [`gptstudio_sitrep()`](../reference/gptstudio_sitrep.md) to
  be instant and zero-cost by default (no live billable API calls unless
  `test_connections = TRUE`).
- Lifecycle-deprecated legacy
  [`ellmer_chat()`](../reference/ellmer_chat.md) and
  [`create_completion_azure_openai()`](../reference/create_completion_azure_openai.md)
  in favor of [ellmer](https://ellmer.tidyverse.org) directly, and
  deprecated `gptstudio_run_chat_app(code_theme_url = )`.

### Additional Improvements & Bug Fixes

- Fixed a bug in Azure OpenAI service that prevented the chat app from
  working. [\#260](https://github.com/MichelNivard/gptstudio/issues/260)
- Added Chinese translation for all the text elements of the UI.
- Fixed a bug in read_docs.R that wasn’t correctly referencing the help
  docs of packages that contain a period (“.”) in their name. The code
  now deals with all valid R package names as defined by
  [CRAN](https://cran.r-project.org/doc/manuals/R-exts.html#The-DESCRIPTION-file)
- Fixed a bug that showed the message “ChatGPT responded” even when
  other service was being used in “Chat in source” related addins.
  [\#213](https://github.com/MichelNivard/gptstudio/issues/213)
- Added claude-3.5-sonnet model from Anthropic.
- Set gpt-4o-mini as default model for OpenAI.
  [\#219](https://github.com/MichelNivard/gptstudio/issues/219)
- Fixed bugs with Azure OpenAI service.
  [\#223](https://github.com/MichelNivard/gptstudio/issues/223)
- Add audio input option for chat app.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- Fix bug with chat app not loading on linux.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- Allow chat app to run in Positron (not yet as background job)
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- API calls now run async with ExtendedTask.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- New styling of chat app.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- Add code syntax highlighting to chat app.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- Replace curl calls with httr2.
  [\#224](https://github.com/MichelNivard/gptstudio/issues/224)
- Remove magrittr pipe in favor of base pipe, require R \>= 4.1
  [\#226](https://github.com/MichelNivard/gptstudio/issues/226)
- Tweak app sidebar and set min version of bsicons and httr2
  [\#228](https://github.com/MichelNivard/gptstudio/issues/228)
- Added info tooltips to the API service settings to inform users to
  save after modifying this section
  [\#230](https://github.com/MichelNivard/gptstudio/issues/230)
- Fixed a bug in
  [`gptstudio_sitrep()`](../reference/gptstudio_sitrep.md) that
  prevented it to correctly report an active `ANTHROPIC_API_KEY`
- Fixed a bug that prevented the internal `read_docs()` function from
  picking up documentation for R versions greater than 4.4.
  [\#243](https://github.com/MichelNivard/gptstudio/issues/243)
- Users can now set `OPENAI_API_URL` to use OPENAI compatible services
  such as Deepseek. `OPENAI_API_KEY` should be updated accordingly.
  [\#237](https://github.com/MichelNivard/gptstudio/issues/237)
- Settings are now automatically saved as permanent after a change.
  [\#236](https://github.com/MichelNivard/gptstudio/issues/236)
- Migrated the logic for performing API requests to use
  [`{ellmer}`](https://ellmer.tidyverse.org/) as backend.
  [\#247](https://github.com/MichelNivard/gptstudio/issues/247)
- Added streaming support for all the currently supported providers
  (previously only available for OpenAI and Ollama).
  [\#221](https://github.com/MichelNivard/gptstudio/issues/221)
- The “Read docs” functionality now works for every Provider.
  [\#242](https://github.com/MichelNivard/gptstudio/issues/242)
- Added translation support for all the text elements of the UI.
  [\#194](https://github.com/MichelNivard/gptstudio/issues/194)
- Fixed broken Spanish translations
- New exported function
  [`set_allowed_models()`](../reference/set_allowed_models.md), to
  specify a subset of models to be shown in the model selector dropdown.
- New exported function
  [`get_all_available_services()`](../reference/get_all_available_services.md),
  which lists all the supported services/providers.
- Removed several internal generics and methods that are no longer
  necessary since the introduction of ellmer.
  [\#253](https://github.com/MichelNivard/gptstudio/pull/253)
- The SSEparser package is no longer imported.
  [\#253](https://github.com/MichelNivard/gptstudio/pull/253)

### gptstudio 0.4.0

This release introduces several exciting enhancements. The chat app now
features a sidebar for conversation history, new chats, and settings,
along with helpful tooltips. Additionally, local models are now
supported using ollama, and the Perplexity Service offers various models
like llama-3-sonar and mixtral-8x7b. Cohere Service, with models such as
command and command-light, is also available. Internally, there are
improvements, bug fixes, and quality-of-life enhancements.

#### UI updates

- The chat app has now a sidebar where users can see their conversation
  history, start new chats and change the settings. Because of this, the
  chat interface has more room for showing messages.
- All chats are saved and automatically updated after every assistant’s
  message. They are created with a placeholder title built using the
  first user message in the conversation. Titles are editable and users
  are able to delete any conversation (or all of them at once).
- We have a shorter welcome message, but we have added lots of tooltips
  to help with navigation.

#### Local models

We are happy to announce that we now support local models with
[ollama](https://github.com/ollama/ollama). By default we look for the
ollama host in `http://localhost:11434` but this can be customized by
setting up the `OLLAMA_HOST` environmental variable. Be aware that you
are in charge of maintaining your own ollama installation and models.

#### Perplexity Service

Perplexity AI now offers a wide range of models as part of their
service. The current version includes the following models:
llama-3-sonar-small-32k-chat, llama-3-sonar-small-32k-online,
llama-3-sonar-large-32k-chat, llama-3-sonar-large-32k-online,
llama-3-8b-instruct, llama-3-70b-instruct, mixtral-8x7b-instruc”. See
Perplexity API documentation for more information on these models.

#### Cohere Service

Cohere is now available as another service. The current version includes
the following models: command, command-light, command-nightly, and
command-light-nightly. See [Cohere’s docs](https://docs.cohere.com/) for
more on these models and capabilities.

#### Internal

- Reverted back to use an R6 class for OpenAI streaming (which now
  inherits from `SSEparser::SSEparser`). This doesn’t affect how the
  users interact with the addins, but avoids a wider range of server
  errors.
- We now make heavy use of [lintr](https://lintr.r-lib.org) for keeping
  code consistency.
- Fixed a bug in retrieval of OpenAI models
- Fixed a bug in Azure OpenAI request formation.
- Fixed a bug in “in source” calls for addins.
- Fixed a bug that showed a “Connection refused” message in the viewer
  in unix platforms. Fix
  [\#179](https://github.com/MichelNivard/gptstudio/issues/179)
- The chat addin no longer closes itself when an OpenAI api key is not
  detected.
- Converted from PALM to Google for Google AI Studio models.
- Updated Anthropic models with with their claude-3 update.
- More bug fixes with Azure OpenAI with request body structure and using
  token + api key.
- Any scrollbar now has 5px for width and height. This allows for more
  room when using the viewer panel.
- [gptstudio](https://github.com/MichelNivard/gptstudio) now requires
  [bslib](https://rstudio.github.io/bslib/) v0.6.0 or greater, to take
  advantage of the sidebar styling.
- Updated anthropic API calls to use new messages endpoint.
- Fixed a bug in Anthropic chats to now include history.
- OpenAI stream no longer hangs with error “Argument has length 0”.
  [\#199](https://github.com/MichelNivard/gptstudio/issues/199)
- In source calls no longer attempt to evaluate R code.
  [\#203](https://github.com/MichelNivard/gptstudio/issues/203)

#### Quality of Life Improvements and Documentation

- Chat in source now respects the model selection that you set using the
  Chat addin.
- A new function `gpstudio_sitrep()` has been added to help with
  debugging and setup.
- API checking is now done for each available service, including local
  models.
- New vignettes were added to setup each service.

### gptstudio 0.3.1

- Better API checking to direct users to .Renviron to set API key to be
  persistent across sessions

### gptstudio 0.3.0

#### Persistent Config File

We’ve introduced a configuration file that persists across sessions.
Now, your preferred app settings will be loaded each time you launch the
app, making it even more user-friendly.

#### Custom Prompt Selection

Further enhancing customization, we’ve added a “task” option that lets
you choose the system prompt from options such as “coding”, “general”,
“advanced developer”, and “custom”. The “custom” option allows you to
replace the system prompt instructions entirely.

#### Expanded API Services

We’re excited to announce that our service now includes models from
HuggingFace’s inference API, Anthropic’s claude models, and Google’s
MakerSuite, and Azure OpenAI service broadening the range of AI
solutions you can use.

#### S3 Class for API Services

In an effort to make future API additions easier, API calls now use S3
classes.

#### Real-time Streaming Updates

Inspired by Edgar Ruiz’s work on
[chattr](https://github.com/mlverse/chattr), we’ve implemented real-time
streaming without relying on R6, but this will receive more attention in
the 0.4.0 release.

#### Model Selection Feature

The ChatGPT add-in now comes with an integrated model selection feature,
enabling you to choose any chat completion model that matches either
gpt-3.5 or gpt-4 in the model name.

#### Upgraded Add-ins

The add-ins for code commenting and spelling & grammar checking have
been upgraded to use the chat/completions endpoint and now default to
the gpt-3.5-turbo model. You can modify this default setting as needed.

#### Custom OpenAI Base Url

You now have the option to specify a different base url for the OpenAI
API. A much-requested feature by our users, this addition helps in
tailoring the API access to suit your needs.

#### Bug Fixes

We’ve addressed several issues in this update. Now, the “Spelling and
Grammar” and “Comment your code” add-ins can successfully insert text in
source. Also, installation issues related to the {stringr} package and
compatibility with earlier versions of R have been resolved.

#### Improved Compatibility Checks

To ensure optimal user experience, we’re now using GitHub Actions to
check compatibility with a wider range of R versions on Ubuntu.

We hope you enjoy the enhanced features and improved performance in this
latest version. As always, your feedback is invaluable to us, so please
keep it coming!

#### Translations

The ChatGPT addin can now speak German! Thanks to [Mark
Colley](https://github.com/M-Colley)
[\#107](https://github.com/MichelNivard/gptstudio/issues/107)

### gptstudio 0.2.0

#### Translations

The ChatGPT addin can now receive translations. If anyone wants to
contribute with a new translation only needs to edit the translation
file (“inst/translations/translation.json”). Currently supported
languages are English and Spanish.

#### `{httr2}`

The requests are now handled with httr2 functions. This provides a more
intuitive way to extend the functionality of the package, meaning that
new request parameters to any endpoint are one pipe away from being
implemented.

#### Stream chat completions

Instead of waiting for the full response to be received before showing
it to the user, the chat app now streams the response generation in real
time. This makes for shorter wait times and removes the need to use
[waiter](https://waiter.john-coene.com/).

#### Bug fixes

- The welcome message is no longer consumed by the chat history.
- Errors in requests now point to the OpenAI documentation.
- In the chat app, removed unnecessary whitespace in the first line of
  code chunks.
- In the chat app, the Enter key can now be used to send the user
  instruction as an alternative to clicking the “Send” button.
- In the chat app, the copy button is now added via JS instead of a
  previous fragile R implementation. (by
  [@idavydov](https://github.com/idavydov))

#### New look of the message history

Each individual message is now rounded and has an icon indicating
whether it comes from the user or from the assistant. Each role has a
different horizontal alignment and a slightly different background
color.

![image](https://user-images.githubusercontent.com/19418298/233134945-06311099-92c0-4f4f-b728-66eb37f67836.png)

image

#### Simplified user inputs

The prompt and buttons have been simplified to give the chat more room
to expand.

![image](https://user-images.githubusercontent.com/19418298/233137057-7d0991d8-ab56-4b7f-ae93-e88cba41e600.png)

image

Now the app has a settings button where the user can still choose its
skill level and preferred style.

![image](https://user-images.githubusercontent.com/19418298/233137374-4593410a-3132-4c1a-a886-5fd4966cb7e5.png)

image

#### Welcome message with instructions

When the app starts (or history is cleared) the assistant greets the
user with a random welcome message and instructions on how to use the
app.

![image](https://user-images.githubusercontent.com/19418298/233138306-675e8693-e44a-4266-a293-070460e39e36.png)

image

#### The chat can be adjusted vertically, horizontally and is scrollable

Limited to 800px width. The prompt input is always fixed to the bottom
of the app.

<https://user-images.githubusercontent.com/19418298/233140923-5787ee5e-1042-4e84-8a42-6f1a55a47801.mp4>

#### The chat inherits the current rstudio theme

This makes it look more integrated with the IDE, giving the feel of what
an extension does in [VScode](https://code.visualstudio.com/).

<https://user-images.githubusercontent.com/19418298/233145316-5efe0e77-2192-48e6-97a1-02d87bd37255.mp4>

#### Copy to clipboard button in code chunks

Every code chunk now has on top a bar indicating the language of the
code displayed and a “Copy” button. When the user clicks the button
writes the code in the clipboard and shows a short “Copied” feedback in
the button.

#### Custom scrollbar

The app uses now a narrower grey scroll bar.

### gptstudio 0.1.0

- Added a `NEWS.md` file to track changes to the package.
