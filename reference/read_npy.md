# Read a `.npy` file

Read a `.npy` file

## Usage

``` r
read_npy(file, lazy = FALSE, ...)
```

## Arguments

- file:

  Path to the `.npy` file

- lazy:

  If `TRUE`, and `file` is a path (not a connection), the data payload
  is memory-mapped rather than read into memory upfront via
  [`readBin()`](https://rdrr.io/r/base/readBin.html). This limits the
  number of copies in memory when reading (see details). Requires a
  POSIX platform. Ignored (with a warning) otherwise. Defaults to
  `FALSE`.

- ...:

  Ignored. Reserved for future use.

## Value

An array or scalar containing the data from the `.npy` file

## Details

When `lazy = TRUE`:

- if the `.npy` file contains types native to R (i.e., `int32`,
  `float64`), no extra copy is needed and the payload is directly read
  as an R vector, meaning that peak memory matches approximately the
  final object size.

- if the `.npy` file contains types without a native representation in
  R, a conversion to a native type is still transiently required in the
  C code, and peak memory is still higher than the final object size,
  but lower than with `lazy = FALSE`.

## Examples

``` r
# Array of integers. NumPy "<i4" dtype
read_npy(
  system.file("extdata", "test_int32.npy", package = "grumpy")
)
#>  [1]  1  2  3  4  5  6  7  8  9 10 11 12

# Array of logicals. NumPy "|b1" dtype
read_npy(
  system.file("extdata", "test_bool.npy", package = "grumpy")
)
#>  [1]  TRUE FALSE  TRUE  TRUE FALSE FALSE  TRUE FALSE  TRUE  TRUE FALSE  TRUE

# Array of numerics. NumPy "<f8" dtype
read_npy(
  system.file("extdata", "test_float64.npy", package = "grumpy")
)
#>  [1]  1.500000e+00 -2.500000e+00  3.140000e+00  0.000000e+00 -1.000000e+00
#>  [6]  1.000000e+02 -1.000000e+02  1.000000e-03  1.000000e+06 -1.000000e+06
#> [11]  1.234568e+00 -9.876543e+00

# Array of strings. NumPy "<U" dtype
read_npy(
  system.file("extdata", "test_str_unicode.npy", package = "grumpy")
)
#>  [1] "¡Hola mundo!"      "Hej Världen!"      "Servus Woid!"     
#>  [4] "Hei maailma!"      "Xin chào thế giới" "Njatjeta Botë!"   
#>  [7] "Γεια σου κόσμε!"   "こんにちは世界"    "世界，你好！"     
#> [10] "Helló, világ!"     "Zdravo svete!"     "เฮลโลเวิลด์"        

# "Array" of lists. Numpy structured dtype
read_npy(
  system.file("extdata", "test_structured.npy", package = "grumpy")
)
#>      [,1]   [,2]   [,3]   [,4]  
#> [1,] list,3 list,3 list,3 list,3
#> [2,] list,3 list,3 list,3 list,3
```
