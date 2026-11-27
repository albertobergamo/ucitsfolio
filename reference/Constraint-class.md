# Constraint classes

Virtual base class of all portfolio constraints, and its subclasses:
`LongOnly`, `FullInvestment`, `BoxConstraint`, `GroupCap`, `Ucits51040`.

## Slots

- `lower,upper`:

  Numeric bounds, length 1 or one per asset.

- `groups`:

  Character vector, group label for each asset (by position).

- `cap`:

  Maximum total weight of each group.

- `single`:

  Threshold above which a position counts as large (5%).

- `max`:

  Maximum weight of any single issuer (10%).

- `aggregate`:

  Maximum summed weight of issuers above `single` (40%).

## Examples

``` r
LongOnly()
#> An object of class "LongOnly"
#> <S4 Type Object>
```
