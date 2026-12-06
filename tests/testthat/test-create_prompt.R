test_that("chat_create_system_prompt() builds expected presets", {
  expect_equal(
    chat_create_system_prompt(task = "general"),
    "You are a helpful chat assistant."
  )
  expect_equal(
    chat_create_system_prompt(task = "advanced developer"),
    "Write code only. Fewer instructions and comments."
  )
  expect_equal(
    chat_create_system_prompt(task = "custom", custom_prompt = "Speak like a pirate."),
    "Speak like a pirate."
  )

  p <- chat_create_system_prompt(style = "tidyverse", skill = "intermediate", task = "coding")
  expect_match(p, "intermediate R programmer")
  expect_match(p, "tidyverse")
})

test_that("find_project_instructions() walks up to project root and prefers btw.md", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, ".git"))
  nested <- file.path(root, "R", "sub")
  dir.create(nested, recursive = TRUE)

  expect_null(find_project_instructions(nested))

  writeLines(c("# Agent rules", "Always use base pipe."), file.path(root, "AGENTS.md"))
  expect_equal(
    normalizePath(find_project_instructions(nested), winslash = "/"),
    normalizePath(file.path(root, "AGENTS.md"), winslash = "/")
  )

  # btw.md takes precedence over AGENTS.md and strips YAML frontmatter
  writeLines(
    c("---", "client: anthropic/claude-sonnet-4-5", "---", "", "Use testthat 3."),
    file.path(root, "btw.md")
  )
  found <- read_project_instructions(nested)
  expect_equal(found$filename, "btw.md")
  expect_equal(found$content, "Use testthat 3.")

  prompt_with_proj <- chat_create_system_prompt(
    task = "general",
    project_dir = nested,
    include_project_instructions = TRUE
  )
  expect_match(prompt_with_proj, "<project_instructions source=\"btw.md\">")
  expect_match(prompt_with_proj, "Use testthat 3.")

  # Disabled in hosted mode
  prompt_without_proj <- chat_create_system_prompt(
    task = "general",
    project_dir = nested,
    include_project_instructions = FALSE
  )
  expect_false(grepl("Use testthat 3.", prompt_without_proj, fixed = TRUE))
})

test_that("named custom prompts can be saved, listed, and deleted", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  expect_equal(get_custom_prompts(), list())
  save_custom_prompt("tidy-coach", "Coach me on tidyverse idioms.")
  expect_equal(get_custom_prompts()[["tidy-coach"]], "Coach me on tidyverse idioms.")

  delete_custom_prompt("tidy-coach")
  expect_equal(get_custom_prompts(), list())
})
