# Read a `.npz` file

Read a `.npz` file

## Usage

``` r
read_npz(file, arrays = NULL, check_crc = FALSE)
```

## Arguments

- file:

  Path to the `.npz` file

- arrays:

  Optional character vector of array names or numeric vector of indices
  to read from the `.npz` file. If `NULL` (the default), all arrays are
  read. An empty vector returns an empty named list.

- check_crc:

  If `TRUE`, validate the CRC-32 checksum of each selected member. This
  extracts members to temporary files and is slower than the default
  streaming behavior. Defaults to `FALSE`.

## Value

A named list of arrays containing the data from the `.npz` file

## Details

Only members whose names end in `.npy` are read; other members are
ignored. Duplicate array names return an error. If `check_crc = TRUE`,
members with invalid CRC-32 checksums also return an error.

## Examples

``` r
read_npz(
  system.file("extdata", "test.npz", package = "grumpy")
)
#> $x
#> [1] 1 2 3
#> 
#> $y
#> [1] 4 5 6
#> 

read_npz(
  system.file("extdata", "test.npz", package = "grumpy"),
  arrays = "x"
)
#> $x
#> [1] 1 2 3
#> 
```
