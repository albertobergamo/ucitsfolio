# Check whether issuers can hold a fully invested UCITS portfolio

Checks whether `n_issuers` issuers can hold a fully invested portfolio
under the UCITS 5/10/40 rule with these limits. At the legal limits
0.05/0.10/0.40 it needs 16 issuers.

## Usage

``` r
check_ucits_feasible(n_issuers, single, max, aggregate)
```

## Arguments

- n_issuers:

  Number of issuers.

- single:

  Threshold above which an issuer counts as large. Same meaning as
  `single` in
  [`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md).

- max:

  Maximum weight of any single issuer. Same meaning as `max` in
  [`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md).

- aggregate:

  Maximum summed weight of issuers above `single`. Same meaning as
  `aggregate` in
  [`Ucits51040()`](https://albertobergamo.github.io/ucitsfolio/reference/constraint-constructors.md).

## Value

`TRUE`, invisibly. Otherwise an error naming the number of issuers
required.

## Examples

``` r
check_ucits_feasible(16, 0.05, 0.10, 0.40)
try(check_ucits_feasible(10, 0.05, 0.10, 0.40))
#> Error : the UCITS 5/10/40 rule with these limits needs at least 16 issuers, but the universe has 10; add issuers or use rule = "box"
```
