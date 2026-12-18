# Parse a NumPy Array-protocol type string

Parse a NumPy Array-protocol type string

## Usage

``` r
parse_npy_datatype(descr)
```

## Arguments

- descr:

  A NumPy dtype description string, or a list of field descriptions for
  structured dtypes

## Value

A list containing the parsed data type information, including the base
type, the number of bytes, and the endianness

## Details

If a `list` is passed to `descr`, each element must contain a field name
and its dtype. Nested structured dtypes are supported. Subarray fields,
specified with a third element giving the field shape, are not
supported.

## Examples

``` r
parse_npy_datatype(">i8")
#> $base_type
#> [1] "int"
#> 
#> $nbytes
#> [1] 8
#> 
#> $endian
#> [1] "big"
#> 
parse_npy_datatype("|b1")
#> $base_type
#> [1] "bool"
#> 
#> $nbytes
#> [1] 1
#> 
#> $endian
#> [1] NA
#> 
# A structured datatype where each element has 3 components, all integers,
# named "r", "g" and "b".
parse_npy_datatype(list(c("r", "<i8"), c("g", "<i8"), c("b", "<i8")))
#> $base_type
#> $base_type$r
#> [1] "int"
#> 
#> $base_type$g
#> [1] "int"
#> 
#> $base_type$b
#> [1] "int"
#> 
#> 
#> $nbytes
#> $nbytes[[1]]
#> [1] 8
#> 
#> $nbytes[[2]]
#> [1] 8
#> 
#> $nbytes[[3]]
#> [1] 8
#> 
#> 
#> $endian
#> $endian[[1]]
#> [1] "little"
#> 
#> $endian[[2]]
#> [1] "little"
#> 
#> $endian[[3]]
#> [1] "little"
#> 
#> 
```
