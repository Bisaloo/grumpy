test_that("different types work", {
  system.file("extdata", "test_int32.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(1L:12L, dim = 12L))

  system.file("extdata", "test_int8.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(-128L, -100L, -64L, -32L, -16L, -8L, -4L, -2L, -1L, 0L, 64L, 127L),
      dim = 12L
    ))

  system.file("extdata", "test_int16.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        -32768L,
        -16384L,
        -8192L,
        -4096L,
        -2048L,
        -1024L,
        -512L,
        -256L,
        -128L,
        0L,
        16383L,
        32767L
      ),
      dim = 12L
    ))

  system.file("extdata", "test_int64.npy", package = "grumpy") |>
    read_npy() |>
    expect_identical(array(-5L:6L, dim = 12L))

  system.file("extdata", "test_uint8.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(0L, 10L, 20L, 50L, 100L, 128L, 150L, 175L, 200L, 210L, 240L, 255L),
      dim = 12L
    ))

  system.file("extdata", "test_uint16.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        0L,
        100L,
        1000L,
        5000L,
        10000L,
        20000L,
        32767L,
        40000L,
        50000L,
        55000L,
        60000L,
        65535L
      ),
      dim = 12L
    ))

  system.file("extdata", "test_uint32_overflowing.npy", package = "grumpy") |>
    read_npy() |>
    expect_identical(array(
      c(
        0,
        1,
        10,
        100,
        1000,
        10000,
        100000,
        1000000,
        2^16,
        2^24,
        2^31,
        2^32 - 1
      ),
      dim = 12L
    ))

  system.file("extdata", "test_uint64_overflowing.npy", package = "grumpy") |>
    read_npy() |>
    expect_identical(array(
      c(
        0,
        1,
        10,
        100,
        1000,
        10000,
        100000,
        2^16,
        2^32,
        2^48,
        2^63,
        2^64 - 1
      ),
      dim = 12L
    )) |>
    expect_warning("2 values exceed 2^53", fixed = TRUE)

  system.file("extdata", "test_float16.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_equal(
      array(
        c(
          1.5,
          -2.5,
          3.14,
          0.0,
          -1.0,
          100.0,
          -100.0,
          0.001,
          1000.0,
          -1000.0,
          1.2345,
          -9.8765
        ),
        dim = 12L
      ),
      tolerance = 1e-3
    )

  system.file("extdata", "test_float32.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_equal(
      array(
        c(
          1.5,
          -2.5,
          3.14,
          0.0,
          -1.0,
          100.0,
          -100.0,
          0.001,
          1000000.0,
          -1000000.0,
          1.23456,
          -9.87654
        ),
        dim = 12L
      ),
      tolerance = 1e-6
    )

  system.file("extdata", "test_float64.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        1.5,
        -2.5,
        3.14,
        0.0,
        -1.0,
        100.0,
        -100.0,
        0.001,
        1000000.0,
        -1000000.0,
        1.23456789,
        -9.87654321
      ),
      dim = 12L
    ))

  system.file("extdata", "test_bool.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        TRUE,
        FALSE,
        TRUE,
        TRUE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        TRUE,
        TRUE,
        FALSE,
        TRUE
      ),
      dim = 12L
    ))

  system.file("extdata", "test_str_unicode.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        "¡Hola mundo!",
        "Hej Världen!",
        "Servus Woid!",
        "Hei maailma!",
        "Xin chào thế giới",
        "Njatjeta Botë!",
        "Γεια σου κόσμε!",
        "こんにちは世界",
        "世界，你好！",
        "Helló, világ!",
        "Zdravo svete!",
        "เฮลโลเวิลด์"
      ),
      dim = 12L
    ))

  system.file("extdata", "test_str_bytes.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(
      c(
        "foo",
        "bar",
        "baz",
        "qux",
        "hello",
        "world",
        "alpha",
        "beta",
        "gamma",
        "delta",
        "eps",
        "zeta"
      ),
      dim = 12L
    ))
})

test_that("big endian files work", {
  system.file("extdata", "test_bigendian.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(as.double(1L:12L), dim = 12L))
})

test_that("nested structured arrays work", {
  system.file("extdata", "test_nested_structured.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(
      array(
        list(
          list(id = 1L, coords = list(x = 0.0, y = 1.0), label = "A"),
          list(id = 2L, coords = list(x = 1.5, y = -1.5), label = "B"),
          list(id = 3L, coords = list(x = -2.0, y = 3.0), label = "C")
        ),
        dim = 3L
      )
    )
})

test_that("structured arrays work", {
  system.file("extdata", "test_structured.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(
      matrix(
        list(
          list(id = 1L, value = 3.14, name = "Alice"),
          list(id = 2L, value = 2.71, name = "Bob"),
          list(id = 3L, value = 1.62, name = "Charlie"),
          list(id = 4L, value = 0.0, name = "Dave"),
          list(id = 5L, value = -1.0, name = "Eve"),
          list(id = 6L, value = 2.0, name = "Frank"),
          list(id = 7L, value = 33.12, name = "Grace"),
          list(id = 8L, value = 13.9, name = "Hugo")
        ),
        nrow = 2L,
        ncol = 4L,
        byrow = TRUE
      )
    )
})

test_that("subarray fields give a clear error", {
  # https://github.com/Bisaloo/grumpy/issues/37
  f <- system.file("extdata", "test_subarray.npy", package = "grumpy")
  expect_snapshot(error = TRUE, read_npy(f))
})

test_that("single-field structured arrays work", {
  # https://github.com/Bisaloo/grumpy/issues/37
  system.file("extdata", "test_str_singlefield.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(
      array(
        list(
          list(a = 1L),
          list(a = 2L)
        ),
        dim = 2L
      )
    )
})

test_that("higher-dimension arrays work", {
  system.file("extdata", "test_2d.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(matrix(0L:11L, nrow = 3L, ncol = 4L, byrow = TRUE))

  system.file("extdata", "test_3d.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(
      aperm(
        array(0:24, dim = rev(2:4))
      )
    )
})

test_that("fortran order arrays work", {
  system.file("extdata", "test_fortran.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(matrix(0L:11L, nrow = 3L, ncol = 4L, byrow = TRUE))
})

test_that("single element, scalar or empty arrays work", {
  system.file("extdata", "test_single.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(array(42.0))

  system.file("extdata", "test_scalar.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_identical(5.59)

  system.file("extdata", "test_empty.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition() |>
    expect_length(0L)
})

test_that("large headers are read correctly", {
  # See https://github.com/Bisaloo/grumpy/issues/36
  x <- system.file("extdata", "test_large_header.npy", package = "grumpy") |>
    read_npy() |>
    expect_no_condition()

  expect_length(x, 2L)
  expect_identical(
    x[[1]],
    setNames(as.list(integer(2500)), paste0("f", sprintf("%05d", 0:2499)))
  )
})

test_that("embedded NUL in byte strings are handled correctly", {
  # See https://github.com/Bisaloo/grumpy/issues/34
  f <- system.file(
    "extdata",
    "test_str_bytes_embedded_nul.npy",
    package = "grumpy"
  )

  expect_warning(x <- read_npy(f), "embedded NUL bytes")

  # The string is truncated at the first NUL
  expect_identical(x, array("ab"))
})

test_that("lazy raw reading gives identical results", {
  skip_on_os("windows")
  skip_on_os("emscripten")

  f <- system.file("extdata", "test.npy", package = "grumpy")

  expect_identical(
    read_npy(f, lazy = TRUE),
    read_npy(f, lazy = FALSE)
  )
})

test_that("zero-length string dtypes return empty strings", {
  # (Now) invalid string lengths are handled gracefully with a warning and
  # empty strings.
  # See https://github.com/Bisaloo/grumpy/issues/35
  for (f in c("test_str_bytes_zero_len.npy", "test_str_unicode_zero_len.npy")) {
    path <- system.file("extdata", f, package = "grumpy")

    expect_warning(
      x <- read_npy(path),
      "String length is zero. Returning empty strings instead.",
      fixed = TRUE
    )
    expect_identical(x, array("", dim = 1L))
  }

  skip_on_os("windows")
  skip_on_os("emscripten")

  # The zero-length payload must not reach mmap() with a zero length.
  for (f in c("test_str_bytes_zero_len.npy", "test_str_unicode_zero_len.npy")) {
    path <- system.file("extdata", f, package = "grumpy")

    expect_warning(
      x <- read_npy(path, lazy = TRUE),
      "String length is zero. Returning empty strings instead.",
      fixed = TRUE
    )
    expect_identical(x, array("", dim = 1L))
  }
})

test_that("truncated / corrupted files give an error", {
  # See https://github.com/Bisaloo/grumpy/issues/35
  f <- system.file("extdata", "test_truncated.npy", package = "grumpy")
  expect_error(read_npy(f), "Failed to read the expected number of bytes")

  skip_on_os("windows")
  skip_on_os("emscripten")

  expect_error(
    read_npy(f, lazy = TRUE),
    "Failed to read the expected number of bytes"
  )
})

test_that("malicious payload from header is ignored and has no effect", {
  # See https://github.com/Bisaloo/grumpy/issues/33
  f <- system.file("extdata", "test_malicious_header.npy", package = "grumpy")
  expect_no_condition(x <- read_npy(f))
  expect_identical(x, array(1.0))
  expect_false(exists("pwned"))
})
