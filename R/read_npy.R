#' Read a `.npy` file
#'
#' @param file Path to the `.npy` file
#' @param lazy If `TRUE`, and `file` is a path (not a connection), the data
#'   payload is memory-mapped rather than read into memory upfront via
#'   [readBin()]. This limits the number of copies in memory when reading (see
#'   details). Requires a POSIX platform. Ignored (with a warning) otherwise.
#'   Defaults to `FALSE`.
#' @param ... Ignored. Reserved for future use.
#'
#' @details
#' When `lazy = TRUE`:
#' - if the `.npy` file contains types native to R (i.e., `int32`, `float64`),
#'   no extra copy is needed and the payload is directly read as an R vector,
#'   meaning that peak memory matches approximately the final object size.
#' - if the `.npy` file contains types without a native representation in R, a
#'   conversion to a native type is still transiently required in the C code,
#'   and peak memory is still higher than the final object size, but lower than
#'   with `lazy = FALSE`.
#'
#'
#' @returns An array or scalar containing the data from the `.npy` file
#'
#' @export
#'
#' @examples
#' # Array of integers. NumPy "<i4" dtype
#' read_npy(
#'   system.file("extdata", "test_int32.npy", package = "grumpy")
#' )
#'
#' # Array of logicals. NumPy "|b1" dtype
#' read_npy(
#'   system.file("extdata", "test_bool.npy", package = "grumpy")
#' )
#'
#' # Array of numerics. NumPy "<f8" dtype
#' read_npy(
#'   system.file("extdata", "test_float64.npy", package = "grumpy")
#' )
#'
#' # Array of strings. NumPy "<U" dtype
#' read_npy(
#'   system.file("extdata", "test_str_unicode.npy", package = "grumpy")
#' )
#'
#' # "Array" of lists. Numpy structured dtype
#' read_npy(
#'   system.file("extdata", "test_structured.npy", package = "grumpy")
#' )
read_npy <- function(file, lazy = FALSE, ...) {
  chkDots(...)
  read_npy_impl(file, lazy = lazy)
}

read_npy_impl <- function(file, lazy = FALSE, name = file) {
  if (is.character(file)) {
    if (!file.exists(file)) {
      stop("File does not exist: ", file, call. = FALSE)
    }
    con <- file(file, "rb")
    on.exit(close(con))
  } else if (inherits(file, "connection")) {
    if (lazy) {
      warning(
        "`lazy = TRUE` is only supported when `file` is a path; ",
        "ignoring it for connections.",
        call. = FALSE
      )
      lazy <- FALSE
    }
    con <- file
  } else {
    stop(
      "Invalid bytes: file must be a character string or a connection.",
      call. = FALSE
    )
  }

  # Read the header
  magic_string <- readBin(con, "raw", n = 6L)
  if (!identical(magic_string, charToRaw("\x93NUMPY"))) {
    stop("Not a valid .npy file: ", name, call. = FALSE)
  }

  format_version <- readBin(
    con,
    "integer",
    n = 2L,
    size = 1L,
    endian = "little"
  )

  header_len <- if (format_version[1L] == 1L) {
    # uint16 (little-endian)
    readBin(
      con,
      "integer",
      n = 1L,
      size = 2L,
      endian = "little",
      signed = FALSE
    )
  } else if (format_version[1L] %in% c(2L, 3L)) {
    # uint32 (little-endian)
    readBin(con, "integer", n = 1L, size = 4L, endian = "little") |>
      int32_to_uint32()
  } else {
    stop("Unsupported .npy version: ", format_version[1L], call. = FALSE)
  }
  header <- parse_npy_descr(readBin(con, "raw", n = header_len))

  if (any(unlist(header$base_type) == "py_object")) {
    stop(
      "This file contains a Python object array. ",
      "Reading .npy files with Python object arrays is not supported. ",
      "A common reason for this is when the file is saved with ",
      "`np.save(..., allow_pickle=True)`. ",
      call. = FALSE
    )
  }

  # Read the data
  num_elements <- prod(header$shape)
  n_bytes <- num_elements * sum(unlist(header$nbytes))

  if (lazy) {
    # Offset of the payload is wherever the connection currently sits:
    # 6 (magic) + 2 (version) + header_len_field_size (2 or 4) + header_len
    payload_offset <- seek(con, origin = "current")
    # When lazy = TRUE, we know `file` is a path, not a connection, so we can
    # mmap it directly.
    bytes <- mmap_raw(file, offset = payload_offset, length = n_bytes)
  } else {
    bytes <- readBin(con, "raw", n = n_bytes)
  }

  if (length(bytes) != n_bytes) {
    # This should normally not happen unless the file is truncated or corrupted.
    # See https://github.com/Bisaloo/grumpy/issues/35
    stop(
      "Failed to read the expected number of bytes from the .npy file: ",
      name,
      call. = FALSE
    )
  }

  convert_bytes_to_array(
    bytes,
    what = header$base_type,
    shape = header$shape,
    size = header$nbytes,
    endian = header$endian,
    order = if (header$fortran_order) "F" else "C"
  )
}

#' Create an ALTREP raw vector backed by a memory-mapped file slice
#'
#' Internal helper used by [read_npy()] when `lazy = TRUE`. The returned
#' object behaves like an ordinary raw vector (as produced by [readBin()]),
#' but its bytes are only paged in from disk on first access, and no R-level
#' allocation happens for the full payload upfront. It can be passed to
#' [convert_bytes_to_array()] exactly like a materialized raw vector.
#'
#' @param path Path to the file to map.
#' @param offset Byte offset of the start of the desired slice.
#' @param length Number of bytes to expose.
#'
#' @returns An ALTREP raw vector of length `length`.
#'
#' @noRd
mmap_raw <- function(path, offset, length) {
  .Call(
    C_grumpy_make_mmap_raw,
    path.expand(path),
    as.double(offset),
    as.double(length),
    PACKAGE = "grumpy"
  )
}

parse_npy_descr <- function(bytes) {
  # TODO: If I understand correctly, fortranarray in python are still displayed
  # the same way as regular arrays, but with a different order in memory.
  # It is not related to the way the data is stored in the file, nor the way
  # it appears to the user.
  # We just ignore it, at least for now.
  header_str <- bytes |>
    rawToChar()

  header <- py_dict_to_r_list(header_str)

  descr <- if (startsWith(header$descr, "[")) {
    py_list_to_r_list(header$descr)
  } else {
    remove_surround(header$descr, "'", "'")
  }
  parsed_descr <- parse_npy_datatype(descr)

  return(list(
    endian = parsed_descr$endian,
    base_type = parsed_descr$base_type,
    nbytes = parsed_descr$nbytes,
    fortran_order = header$fortran_order == "True",
    shape = py_tuple_to_r_c(header$shape, type = "numeric")
  ))
}

#' Parse a NumPy Array-protocol type string
#'
#' @param descr A NumPy dtype description string, or a list of field
#'   descriptions for structured dtypes
#'
#' @returns A list containing the parsed data type information, including the
#'   base type, the number of bytes, and the endianness
#'
#' @details
#' If a `list` is passed to `descr`, each element must contain a field name and
#' its dtype. Nested structured dtypes are supported. Subarray fields, specified
#' with a third element giving the field shape, are not supported.
#'
#' @export
#'
#' @examples
#' parse_npy_datatype(">i8")
#' parse_npy_datatype("|b1")
#' # A structured datatype where each element has 3 components, all integers,
#' # named "r", "g" and "b".
#' parse_npy_datatype(list(c("r", "<i8"), c("g", "<i8"), c("b", "<i8")))
#'
parse_npy_datatype <- function(descr) {
  if (is.list(descr)) {
    # structured data type
    types <- lapply(descr, function(field) {
      if (length(field) > 2L) {
        stop(
          "Subarray fields in structured data types are not supported.",
          call. = FALSE
        )
      }
      parse_npy_datatype(field[[2L]])
    })
    nms <- vapply(
      descr,
      function(field) {
        field[[1L]]
      },
      character(1L)
    )
    return(
      list(
        base_type = setNames(
          lapply(types, function(x) x$base_type),
          nms
        ),
        nbytes = lapply(types, function(x) x$nbytes),
        endian = lapply(types, function(x) x$endian)
      )
    )
  }
  if (startsWith(descr, "|S")) {
    return(
      list(
        base_type = "string",
        nbytes = as.integer(substring(descr, 3L)),
        endian = NA_character_
      )
    )
  }
  if (startsWith(descr, "<U") || startsWith(descr, ">U")) {
    charlen <- as.integer(substring(descr, 3L))
    return(
      list(
        base_type = "unicode",
        nbytes = charlen * 4L,
        endian = if (startsWith(descr, "<")) "little" else "big"
      )
    )
  }

  entry <- supported_types[[descr]]
  if (is.null(entry)) {
    stop("Unsupported data type: ", descr, call. = FALSE)
  }

  return(list(
    base_type = entry$base_type,
    nbytes = entry$nbytes,
    endian = entry$endian
  ))
}

#' Convert raw bytes to an R array based on the specified data type information
#'
#' This is a replacement for [readBin()] that can handle the various data types
#' and endianness specified in the .npy file header.
#'
#' @param bytes A raw vector containing the bytes to convert
#' @param what A character specifying the base type to convert to (e.g.,
#'   `"float"`, `"int"`, `"string"`, etc.)
#' @param shape A numeric vector with desired shape of the output array
#' @param size An integer value with the number of bytes per element for the
#'   specified type
#' @param endian The endianness of the data (`"little"`, `"big"`, or `NA` for
#'   single-byte types)
#' @param order The memory layout order of the array (`"C"` for row-major,
#'   `"F"` for column-major)
#'
#' @returns An R array containing the converted data, with the specified shape
#'    and data type.
#'
#' @export
#'
#' @examples
#' x <- matrix(c(3L, 6L, 2L, 1L, 12L, 0L), nrow = 2, ncol = 3)
#' x
#'
#' y <- writeBin(c(x), raw()) |>
#'   convert_bytes_to_array(
#'      "int",
#'      shape = c(2L, 3L),
#'      size = 4L,
#'      endian = "little"
#'   )
#' y
#' dim(y)
#' is.array(y)
#' storage.mode(y)
#'
convert_bytes_to_array <- function(
  bytes,
  what,
  shape,
  size,
  endian,
  # default order = "F" doesn't matter for grumpy since we'll always pass a value
  # but it allows backwards compatibility in Rarr.
  order = "F"
) {
  # FIXME: is.list() is sufficient. The second condition is for backwards
  # compatibility with older code that might pass a vector instead of a list.
  if (is.list(what) || length(what) > 1L) {
    # structured datatype
    record_size <- sum(unlist(size))
    n_records <- prod(shape)

    # Byte offset of each field within one record
    field_size <- vapply(size, function(x) sum(unlist(x)), integer(1L))
    field_start <- c(0L, cumsum(field_size[-length(field_size)]))

    # Convert each field via strided index extraction
    res_fields <- vector("list", length(what)) |> setNames(names(what))
    for (i in seq_along(what)) {
      starts <- seq.int(
        field_start[[i]] + 1L,
        by = record_size,
        length.out = n_records
      )
      idx <- rep(starts, each = field_size[[i]]) +
        # Better than seq_len() - 1L because we get (and keep) a compact ALTREP
        # sequence.
        seq.int(from = 0L, by = 1L, length.out = field_size[[i]])
      field_shape <- if (is.list(what[[i]])) n_records else NULL
      res_fields[[i]] <- convert_bytes_to_array(
        bytes[idx],
        what = what[[i]],
        shape = field_shape,
        size = size[[i]],
        endian = endian[[i]],
        order = "F"
      )
      if (is.list(what[[i]])) {
        dim(res_fields[[i]]) <- NULL
      }
    }

    # Final list-transpose
    res <- vector("list", n_records)
    for (j in seq_len(n_records)) {
      res[[j]] <- lapply(res_fields, `[[`, j)
    }
    if (order == "C") {
      dim(res) <- rev(shape)
      res <- aperm(res)
    } else {
      dim(res) <- shape
    }
    return(res)
  }

  if (what %in% c("string", "unicode") && size == 0L) {
    # This should not happen in recent versions of NumPy but some older files
    # might still be around.
    # See https://github.com/Bisaloo/grumpy/issues/35
    warning(
      "String length is zero. Returning empty strings instead.",
      call. = FALSE
    )
    return(array("", dim = shape))
  }

  if (order == "C") {
    shape <- rev(shape)
  }
  res <- .Call(
    C_type_convert,
    bytes,
    what,
    size,
    shape,
    endian,
    PACKAGE = "grumpy"
  )
  if (is.array(res) && order == "C") {
    res <- aperm(res)
  }

  return(res)
}
