test_that("rgb_str_to_hex() converts RGB and RGBA strings accurately", {
  expect_equal(rgb_str_to_hex("rgb(147, 161, 161)"), "#93A1A1")
  expect_equal(rgb_str_to_hex("rgb(0, 43, 54)"), "#002B36")
  expect_equal(rgb_str_to_hex("rgba(0, 0, 0, 255)"), "#000000")
})

test_that("create_translator() supports all 9 languages and zh alias cleanly", {
  langs <- unname(supported_language_choices())
  expect_equal(langs, c("en", "es", "fr", "de", "pt", "it", "ja", "ko", "cn"))

  for (lang in langs) {
    tr <- create_translator(lang)
    expect_true(nzchar(safe_translate_text(tr, "Settings")))
    expect_true(nzchar(safe_translate_text(tr, "Tools & Context")))
    expect_true(nzchar(safe_translate_text(tr, "Model & Provider")))
  }

  tr_es <- create_translator("es")
  expect_equal(safe_translate_text(tr_es, "Task"), "Tarea")
  expect_equal(
    safe_translate_text(tr_es, "Untranslated new UI string"),
    "Untranslated new UI string"
  )

  expect_equal(normalize_language_code("zh-CN"), "cn")
  expect_no_error(create_translator("zh"))
  expect_error(create_translator("latin"), "not supported")
})

test_that("get_ide_theme_info() returns expected structure", {
  info <- get_ide_theme_info()
  expect_type(info, "list")
  expect_named(info, c("is_dark", "bg", "fg"))
})

test_that("build_welcome_greeting() returns a shinychat greeting across languages", {
  for (lang in c("en", "fr", "ja", "ko", "pt", "it")) {
    g <- build_welcome_greeting(create_translator(lang))
    expect_false(is.null(g))
  }
})
