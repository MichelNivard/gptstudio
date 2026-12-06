# Chat in Source

## Quick Start

The **Chat in Source** addin lets you highlight code or prose in an
`.R`, `.Rmd`, or `.qmd` file, send it to your active
[ellmer](https://ellmer.tidyverse.org) provider, and insert the response
directly in your editor.

> **Tip:** For inline autocomplete and multi-file edits directly in
> Positron or RStudio, also consider **[Posit
> Assistant](https://assistant.posit.co/)**, which provides built-in
> Next Edit Suggestions and Plan Mode.

**Usage:**

1.  Select the code or text you want to edit or expand in your script, R
    Markdown, or Quarto document.
2.  Open **Addins \> gptstudio \> Chat in Source**.
3.  The model’s response is inserted into your document at the
    selection.

You can also use the companion **Comment Your Code** and **Spelling and
Grammar** addins from the same menu.

**Optional keyboard shortcut (RStudio):**

- Go to **Tools \> Modify Keyboard Shortcuts**.
- Search for **Chat in Source**.
- Assign a custom keyboard shortcut for fast access.

## Changing the Service & Model

**Chat in Source** uses the same [ellmer](https://ellmer.tidyverse.org)
provider and model configured in the [`Chat`](chat.md) app (defaulting
to OpenAI if configured, or your first detected provider).

To change providers or models, click the model pill in the footer of the
Chat app to open the **Model** drawer—your selection automatically saves
and applies to both the Chat app and all in-source addins.

![Clicking the model name in the footer of the Chat app opens the Model
& Provider drawer, where gpt-4.1 is chosen from the Chat Model
list.](figures/chat-model.gif)

Clicking the model name in the footer of the Chat app opens the Model &
Provider drawer, where gpt-4.1 is chosen from the Chat Model list.

## Examples and Use Cases

- **Documentation assistance:** Add comments explaining unfamiliar code,
  draft roxygen2 blocks, or summarize analytical steps.
- **Code improvement:** Spot edge cases, refactor repetitive code, or
  translate between base R and tidyverse idioms.
- **Code generation:** Turn a short comment outline into runnable R code
  or translate SQL/Python snippets into R.
- **Writing polish:** Run **Spelling and Grammar** on manuscript
  paragraphs, README sections, or Quarto prose.
