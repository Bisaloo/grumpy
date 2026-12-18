#' Read a `.npz` file
#'
#' @param file Path to the `.npz` file
#' @param arrays Optional character vector of array names or numeric vector of
#'   indices to read from the `.npz` file. If `NULL` (the default), all arrays
#'   are read. An empty vector returns an empty named list.
#'
#' @return A named list of arrays containing the data from the `.npz` file
#'
#' @details Only members whose names end in `.npy` are read; other members are
#'   ignored. Duplicate array names and members with invalid CRC-32 checksums
#'   return an error.
#'
#' @importFrom stats setNames
#'
#' @export
#'
#' @examples
#' read_npz(
#'   system.file("extdata", "test.npz", package = "grumpy")
#' )
#'
#' read_npz(
#'   system.file("extdata", "test.npz", package = "grumpy"),
#'   arrays = "x"
#' )
#'
read_npz <- function(file, arrays = NULL) {
  if (!requireNamespace("zip", quietly = TRUE)) {
    stop("The 'zip' package is required to read .npz files", call. = FALSE)
  }
  if (!file.exists(file)) {
    stop("File does not exist: ", file, call. = FALSE)
  }

  files <- grep("\\.npy$", zip::zip_list(file)$filename, value = TRUE)
  all_arrays <- sub("\\.npy$", "", files)

  to_extract <- arrays %||% all_arrays
  if (is.numeric(to_extract)) {
    to_extract <- all_arrays[to_extract]
  }
  if (anyDuplicated(all_arrays)) {
    stop(
      "Duplicate array names in the .npz file: ",
      paste(unique(all_arrays[duplicated(all_arrays)]), collapse = ", "),
      call. = FALSE
    )
  }

  if (!all(to_extract %in% all_arrays)) {
    stop(
      "The following arrays are not present in the .npz file: ",
      paste(setdiff(to_extract, all_arrays), collapse = ", "),
      call. = FALSE
    )
  }

  exdir <- tempfile("grumpy-")
  on.exit(unlink(exdir, recursive = TRUE))

  paths <- zip::unzip(
    file,
    files = paste0(to_extract, ".npy", recycle0 = TRUE),
    exdir = exdir
  )$path
  lapply(paths, read_npy) |>
    setNames(to_extract)
}
