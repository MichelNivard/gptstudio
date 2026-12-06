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
