test_that("migrate_legacy_history() converts 0.4 JSON into FileConversationStore", {
  tmp_dir <- withr::local_tempdir()
  legacy_path <- file.path(tmp_dir, "conversation_history.json")
  store_dir <- file.path(tmp_dir, "history")

  legacy_data <- list(
    list(
      id = "conv-123",
      title = "Help with ggplot2",
      last_modified = "2025-05-01 12:00:00",
      messages = list(
        list(role = "system", content = "You are an R assistant"),
        list(role = "user", content = "How do I add a title?", name = "user_message"),
        list(role = "assistant", content = "Use `labs(title = ...)`.", name = "assistant")
      )
    )
  )
  jsonlite::write_json(legacy_data, legacy_path, auto_unbox = TRUE)

  migrated <- suppressMessages(
    migrate_legacy_history(
      legacy_file = legacy_path,
      store_dir = store_dir,
      chat_id = "chat",
      scope = "local"
    )
  )

  expect_equal(migrated, 1L)
  expect_false(file.exists(legacy_path))
  expect_true(file.exists(paste0(legacy_path, ".bak")))

  # Verify shinychat FileConversationStore reads the migrated record cleanly
  store <- shinychat::FileConversationStore$new(dir = store_dir)
  partition <- structure(
    list(chat_id = "chat", scope = "local"),
    class = "shinychat_conversation_partition"
  )

  listed <- store$list(partition)
  expect_length(listed, 1L)
  expect_equal(listed[[1L]]$id, "conv-123")
  expect_equal(listed[[1L]]$title, "Help with ggplot2")

  rec <- store$get(partition, "conv-123")
  expect_equal(rec$schema_version, 1L)
  expect_equal(rec$response_count, 1L)
  expect_length(rec$nodes, 2L)
  expect_equal(rec$current_leaf, "n_0002")
})

test_that("migrate_legacy_config() upgrades legacy google and keeps allowed_models", {
  tmp_dir <- withr::local_tempdir()
  withr::local_options(gptstudio.config_dir = tmp_dir)

  yaml::write_yaml(
    list(
      service = "google",
      model = "gemini-2.5-flash",
      allowed_models = list(openai = c("gpt-4.1-mini"))
    ),
    file.path(tmp_dir, "config.yml")
  )

  changed <- migrate_legacy_config()
  expect_true(changed)

  cfg <- read_user_config_file()
  expect_equal(cfg$service, "google_gemini")
  expect_true(isTRUE(cfg$use_project_instructions))
  expect_equal(unlist(cfg$allowed_models$openai), "gpt-4.1-mini")
})
