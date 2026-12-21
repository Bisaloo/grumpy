# Design principles

## Scope

**Reading** `.npy` and `.npz` files in R.

Writing is out of scope. When working across multiple languages, one
should prefer high-performance interoperable formats
([parquet](https://parquet.apache.org/),
[Zarr](https://zarr-specs.readthedocs.io/en/latest/v3/core/), etc.).

## Dependencies

Because [grumpy](https://hugogruson.fr/grumpy/) is a intended to be used
deep in the dependency graph of other packages, we want to minimize the
number of dependencies. There is currently no dependency, and no new
dependency should be added unless it provides a significant performance
improvement.

## Function signatures

### Inputs

- The first argument of
  [`read_npy()`](https://hugogruson.fr/grumpy/reference/read_npy.md) and
  [`read_npz()`](https://hugogruson.fr/grumpy/reference/read_npz.md) is
  named `file` and is a connection or the path to the file to read. This
  is consistent with base R functions such as
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html),
  [`readRDS()`](https://rdrr.io/r/base/readRDS.html), etc.

### Outputs

- The output of
  [`read_npy()`](https://hugogruson.fr/grumpy/reference/read_npy.md) is
  an array (i.e., [`is.array()`](https://rdrr.io/r/base/array.html) is
  `TRUE`), even for structured datatypes, or a scalar. This is to keep
  the output consistent and as conceptually close as possible to the
  original NumPy array.
- The output of
  [`read_npz()`](https://hugogruson.fr/grumpy/reference/read_npz.md) is
  always a named list of arrays, even if the `.npz` file contains only
  one array. A stable output type is important for downstream analysis.

## FAQ

### Why not use `reticulate`?

- When reading `.npy` files with
  [reticulate](https://rstudio.github.io/reticulate/), at some point in
  time, two (one in Python and one in R) or three copies of the data are
  held in memory. This can be problematic for large files. With
  [grumpy](https://hugogruson.fr/grumpy/), one (for types matching R
  native types; i.e., `int32`, `float64`/`double`) or two copies of the
  data are held in memory.

  ``` r

  f <- tempfile(fileext = ".npy")
  np <- reticulate::import("numpy")
  x <- np$random$rand(1000L, 1000L)
  np$save(f, x)

  bench::mark(
    reticulate = {
      x <- np$load(f)
    },
    grumpy = {
      x <- grumpy::read_npy(f)
    },
    iterations = 1e3
  )
  ```

      # A tibble: 2 × 6
        expression      min   median `itr/sec` mem_alloc `gc/sec`
        <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
      1 reticulate 803.63µs 981.72µs      823.    7.63MB     202.
      2 grumpy       2.08ms   2.55ms      243.   15.51MB     194.

  ``` r

  ## On platform that support it, lazy reading offers even better performance for large files
  if (Sys.info()[["sysname"]] %in% c("Linux", "Darwin")) {
    bench::mark(
      reticulate = {
        x <- np$load(f)
      },
      grumpy = {
        x <- grumpy::read_npy(f, lazy = TRUE)
      },
      iterations = 1e3
    )
  }
  ```

      # A tibble: 2 × 6
        expression      min   median `itr/sec` mem_alloc `gc/sec`
        <bch:expr> <bch:tm> <bch:tm>     <dbl> <bch:byt>    <dbl>
      1 reticulate    774µs   1.07ms      842.    7.63MB     181.
      2 grumpy        375µs 476.45µs     1597.    7.64MB     341.

- Reading data with [reticulate](https://rstudio.github.io/reticulate/)
  requires a Python installation and additional python packages, which
  users in restricted environments may not have access to.
  [grumpy](https://hugogruson.fr/grumpy/) is a pure R package with no
  external dependencies. This is especially important as we expect
  [grumpy](https://hugogruson.fr/grumpy/) to be used deep in the
  dependency graph of other packages, and we want to minimize the number
  of dependencies.

- A dedicated R package gives us more flexibility in how edge cases such
  as 64-bit integers are handled.
  [reticulate](https://rstudio.github.io/reticulate/) automatically and
  silently converts 64-bit integers to double, which is a sensible
  default for many use cases. But we may want to have more control over
  this behavior, and [grumpy](https://hugogruson.fr/grumpy/) will allow
  us to do that in the future. Another good example are structured data
  types (record arrays), which are returned as `data.frame`s, not
  `array`s, with [reticulate](https://rstudio.github.io/reticulate/).

``` r

sessionInfo()
```

    R version 4.6.2 (2026-10-29)
    Platform: x86_64-pc-linux-gnu
    Running under: Ubuntu 26.04.1 LTS

    Matrix products: default
    BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3
    LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0

    locale:
     [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8
     [4] LC_COLLATE=C.UTF-8     LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8
     [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C
    [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C

    time zone: UTC
    tzcode source: system (glibc)

    attached base packages:
    [1] stats     graphics  grDevices utils     datasets  methods   base

    loaded via a namespace (and not attached):
     [1] vctrs_0.7.4       cli_3.6.6         knitr_1.52        rlang_1.3.0
     [5] xfun_0.64         otel_0.3.0        bench_1.1.4       png_0.1-9
     [9] jsonlite_2.0.0    glue_1.8.1        grumpy_1.0.0.9000 rprojroot_2.1.2
    [13] htmltools_0.5.9   rmarkdown_2.32    rappdirs_0.3.4    grid_4.6.2
    [17] tibble_3.3.1      evaluate_1.0.5    fastmap_1.2.0     profmem_0.7.0
    [21] yaml_2.3.12       lifecycle_1.0.5   compiler_4.6.2    pkgconfig_2.0.3
    [25] Rcpp_1.1.2        here_1.0.2        lattice_0.23-1    digest_0.6.39
    [29] utf8_1.2.6        reticulate_1.48.0 pillar_1.11.1     magrittr_2.0.5
    [33] Matrix_1.7-6      tools_4.6.2       withr_3.0.3      
