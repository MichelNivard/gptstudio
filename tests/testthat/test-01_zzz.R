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
  expect_true(is.character(getOption("gptstudio.model")))
  expect_true(isTRUE(getOption("gptstudio.use_project_instructions")))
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
