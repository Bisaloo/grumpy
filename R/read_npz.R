#' Read a `.npz` file
#'
#' @param file Path to the `.npz` file
#' @param arrays Optional character vector of array names or numeric vector of
#'   indices to read from the `.npz` file. If `NULL` (the default), all arrays
#'   are read. An empty vector returns an empty named list.
#' @param check_crc If `TRUE`, validate the CRC-32 checksum of each selected
#'   member. This extracts members to temporary files and is slower than the
#'   default streaming behavior. Defaults to `FALSE`.
#'
#' @return A named list of arrays containing the data from the `.npz` file
#'
#' @details Only members whose names end in `.npy` are read; other members are
#'   ignored. Duplicate array names return an error. If `check_crc = TRUE`,
#'   members with invalid CRC-32 checksums also return an error.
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
read_npz <- function(file, arrays = NULL, check_crc = FALSE) {
  if (!file.exists(file)) {
    stop("File does not exist: ", file, call. = FALSE)
  }

  all_files <- utils::unzip(file, list = TRUE)$Name
  all_arrays <- all_files[endsWith(all_files, ".npy")]
  # Drop extension, faster than sub() call
  all_arrays <- substr(all_arrays, 1, nchar(all_arrays) - 4)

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

  members <- paste0(to_extract, ".npy", recycle0 = TRUE)
  if (check_crc) {
    if (!requireNamespace("zip", quietly = TRUE)) {
      stop(
        "The 'zip' package is required to check CRC-32 checksums.\n",
        "Please install it with `install.packages('zip')`.",
        call. = FALSE
      )
    }
    exdir <- tempfile("grumpy-")
    on.exit(unlink(exdir, recursive = TRUE))
    paths <- zip::unzip(file, files = members, exdir = exdir)$path
    result <- lapply(paths, read_npy)
  } else {
    result <- lapply(members, function(name) {
      con <- unz(file, name, "rb")
      on.exit(close(con))
      read_npy_impl(con, name = name)
    })
  }

  setNames(result, to_extract)
}
