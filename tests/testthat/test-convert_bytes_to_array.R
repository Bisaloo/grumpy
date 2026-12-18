test_that("convert_bytes_to_array() support endianness swapping", {
  endian <- if (.Platform$endian == "little") "big" else "little"
  cases <- list(
    list("int", 2L, c(-2L, 0L, 2L)),
    list("int", 4L, c(-2L, 0L, 2L)),
    list("uint", 2L, c(0L, 1L, 65535L)),
    list("float", 4L, c(-2, 0, 1.5)),
    list("float", 8L, c(-2, 0, pi)),
    list("bool", 1L, c(TRUE, FALSE, TRUE))
  )

  for (case in cases) {
    bytes <- writeBin(case[[3L]], raw(), size = case[[2L]], endian = endian)
    expect_identical(
      convert_bytes_to_array(
        bytes,
        what = case[[1L]],
        shape = NULL,
        size = case[[2L]],
        endian = endian
      ),
      case[[3L]]
    )
  }
})
