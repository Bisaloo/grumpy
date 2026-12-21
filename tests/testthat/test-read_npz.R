test_that("read_npz() works", {
  res <- system.file("extdata", "test.npz", package = "grumpy") |>
    read_npz() |>
    expect_no_condition()

  expect_type(res, "list")
  expect_length(res, 2L)

  # Mixed types are preserved
  expect_identical(res[[1L]], array(c(1L, 2L, 3L), dim = 3L))
  expect_identical(res[[2L]], array(c(4.0, 5.0, 6.0), dim = 3L))
})

test_that("read_npz() works with arrays argument", {
  full_read <- system.file("extdata", "test.npz", package = "grumpy") |>
    read_npz()

  partial_character <- system.file("extdata", "test.npz", package = "grumpy") |>
    read_npz(arrays = "y") |>
    expect_no_condition()

  expect_identical(partial_character[[1L]], full_read[["y"]])

  partial_numeric <- system.file("extdata", "test.npz", package = "grumpy") |>
    read_npz(arrays = 2L) |>
    expect_no_condition()

  expect_identical(partial_numeric[[1L]], full_read[["y"]])
})

npz_file <- function(name) {
  system.file("extdata", paste0("test_npz_", name, ".npz"), package = "grumpy")
}

test_that("read_npz() handles empty archives and selections", {
  f <- system.file("extdata", "test.npz", package = "grumpy")
  for (arrays in list(character(0L), integer(0L), numeric(0L), 0, 0L)) {
    expect_identical(
      read_npz(f, arrays = arrays),
      setNames(list(), character(0L))
    )
    skip_if_not_installed("zip")
    expect_identical(
      read_npz(f, arrays = arrays, check_crc = TRUE),
      setNames(list(), character(0L))
    )
  }
})

test_that("read_npz() ignores non-array members", {
  f <- npz_file("extra")
  expect_identical(read_npz(f), list(x = array(0L:2L, dim = 3L)))
})

test_that("read_npz() validates complete members when requested", {
  skip_if_not_installed("zip")
  for (name in c("corrupt", "trailing_corrupt")) {
    f <- npz_file(name)
    expect_no_error(read_npz(f))
    expect_error(
      read_npz(f, check_crc = TRUE),
      "archive is corrupted",
      fixed = TRUE
    )
  }
})

test_that("read_npz() rejects duplicate array names", {
  f <- npz_file("duplicate")
  expect_error(read_npz(f), "Duplicate array names.*x")
})

test_that("read_npz() only reads selected members", {
  f <- npz_file("invalid")
  expect_error(read_npz(f), "notes.npy", fixed = TRUE)
  expect_identical(
    read_npz(f, arrays = "x"),
    list(x = array(0L:2L, dim = 3L))
  )
})
