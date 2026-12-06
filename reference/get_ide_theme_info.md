# Get IDE Theme Information

Retrieves the current RStudio or Positron IDE theme information
including whether it is a dark theme and the background and foreground
colors in hexadecimal format.

## Usage

``` r
get_ide_theme_info()
```

## Value

A list with components `is_dark`, `bg`, and `fg`. If IDE theme metadata
is unavailable, returns fallback dark-mode defaults.

## Examples

``` r
theme_info <- get_ide_theme_info()
print(theme_info)
#> $is_dark
#> [1] TRUE
#> 
#> $bg
#> [1] "#181818"
#> 
#> $fg
#> [1] "#C1C1C1"
#> 
```
