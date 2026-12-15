test_that(".onLoad sets default options cleanly when no user config exists", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.service = NULL,
    gptstudio.model = NULL,
    gptstudio.use_project_instructions = NULL
  )

  .onLoad()

  expect_equal(getOption("gptstudio.service"), "openai")
  expect_identical(getOption("gptstudio.model"), "gpt-6-luna")
  expect_identical(default_user_config()$model, get_provider_spec("openai")$default_model)
  expect_true(isTRUE(getOption("gptstudio.use_project_instructions")))
})

test_that(".onLoad pairs a service-only setting with its own model", {
  tmp_dir <- withr::local_tempdir()
  yaml::write_yaml(list(service = "google"), file.path(tmp_dir, "config.yml"))
  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.service = NULL,
    gptstudio.model = NULL
  )

  .onLoad()
  expect_identical(getOption("gptstudio.model"), "gemini-4-hydrogen")

  options(gptstudio.service = "anthropic", gptstudio.model = NULL)
  .onLoad()
  expect_identical(getOption("gptstudio.model"), "claude-sonnet-5-5")

  options(gptstudio.model = "my-model")
  .onLoad()
  expect_identical(getOption("gptstudio.model"), "my-model")
})

test_that(".onLoad normalizes legacy google service from user config", {
  tmp_dir <- withr::local_tempdir()
  yaml::write_yaml(
    list(service = "google", model = "gemini-2.5-flash"),
    file.path(tmp_dir, "config.yml")
  )

  withr::local_options(
    gptstudio.config_dir = tmp_dir,
    gptstudio.service = NULL,
    gptstudio.model = NULL
  )

  .onLoad()

  expect_equal(getOption("gptstudio.service"), "google_gemini")
  expect_equal(getOption("gptstudio.model"), "gemini-2.5-flash")
})
