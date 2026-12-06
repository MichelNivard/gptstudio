#' Get the gptstudio Cache Directory
#'
#' Returns the user-specific directory used by `gptstudio` for caching data.
#'
#' @return A character scalar path to the `gptstudio` user directory.
#'
#' @examples
#' gptstudio_cache_directory()
#'
#' @export
gptstudio_cache_directory <- function() {
  tools::R_user_dir(package = "gptstudio")
}
