test_that("read_user_config_file() returns empty list on fresh install", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  expect_equal(read_user_config_file(), list())
})

test_that("save_user_config() preserves allowed_models and custom_prompts", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  set_allowed_models("openai", c("gpt-4.1-mini", "gpt-4o"), check_available = FALSE)
  save_custom_prompt("reviewer", "Review this R code carefully.")

  save_user_config(
    code_style = "tidyverse",
    skill = "advanced",
    task = "coding",
    language = "es",
    service = "google",
    model = "gemini-2.5-flash",
    custom_prompt = "",
    stream = TRUE,
    read_docs = FALSE,
    audio_input = FALSE
  )

  cfg <- read_user_config_file()
  expect_equal(cfg$code_style, "tidyverse")
  expect_equal(cfg$language, "es")
  expect_equal(cfg$service, "google_gemini")
  expect_equal(unlist(cfg$allowed_models$openai), c("gpt-4.1-mini", "gpt-4o"))
  expect_equal(cfg$custom_prompts$reviewer, "Review this R code carefully.")
})

test_that("save_user_config() partial updates preserve custom_prompt and tools", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  save_user_config(
    custom_prompt = "Always write tidyverse code.",
    tools = list(
      enable_positron_mcp = TRUE,
      positron_mcp_input = "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/test"
    )
  )

  # Partial update (e.g., switching model) must not wipe custom_prompt or tools
  save_user_config(service = "openai", model = "gpt-4.1")

  cfg <- read_user_config_file()
  expect_equal(cfg$custom_prompt, "Always write tidyverse code.")
  expect_true(isTRUE(cfg$tools$enable_positron_mcp))
  expect_equal(
    cfg$tools$positron_mcp_input,
    "export POSITRON_MCP_URL=http://127.0.0.1:65055/mcp/w/test"
  )
})

test_that("read_saved_tools_config() restores local config and stays off in hosted mode", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  fresh <- read_saved_tools_config(mode = "local")
  expect_false(fresh$enable_docs)
  expect_false(fresh$enable_positron_mcp)
  expect_equal(fresh$positron_mcp_input, "")

  save_user_config(
    tools = list(
      enable_docs = TRUE,
      enable_positron_mcp = TRUE,
      positron_mcp_input = "http://127.0.0.1:65055/mcp/w/test"
    )
  )

  local_cfg <- read_saved_tools_config(mode = "local")
  expect_true(local_cfg$enable_docs)
  expect_true(local_cfg$enable_positron_mcp)
  expect_equal(local_cfg$positron_mcp_input, "http://127.0.0.1:65055/mcp/w/test")
  expect_false(local_cfg$enable_run_r)

  hosted_cfg <- read_saved_tools_config(mode = "hosted")
  expect_false(hosted_cfg$enable_docs)
  expect_false(hosted_cfg$enable_positron_mcp)
  expect_equal(hosted_cfg$positron_mcp_input, "")
})
