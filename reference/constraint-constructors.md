# Constraint constructors

Constraint constructors

## Usage

``` r
LongOnly()

FullInvestment()

BoxConstraint(lower, upper)

GroupCap(groups, cap)

Ucits51040(single = 0.05, max = 0.1, aggregate = 0.4)
```

## Arguments

- lower, upper:

  Bounds for `BoxConstraint()`.

- groups:

  Group label per asset for `GroupCap()`.

- cap:

  Group cap for `GroupCap()`.

- single, max, aggregate:

  UCITS thresholds for `Ucits51040()`.

## Value

A
[Constraint](https://albertobergamo.github.io/ucitsfolio/reference/Constraint-class.md)
object.

## Examples

``` r
LongOnly()
#> An object of class "LongOnly"
#> <S4 Type Object>
FullInvestment()
#> An object of class "FullInvestment"
#> <S4 Type Object>
BoxConstraint(0, 0.5)
#> An object of class "BoxConstraint"
#> Slot "lower":
#> [1] 0
#> 
#> Slot "upper":
#> [1] 0.5
#> 
GroupCap(c("a", "a", "b"), 0.6)
#> An object of class "GroupCap"
#> Slot "groups":
#> [1] "a" "a" "b"
#> 
#> Slot "cap":
#> [1] 0.6
#> 
Ucits51040()
#> An object of class "Ucits51040"
#> Slot "single":
#> [1] 0.05
#> 
#> Slot "max":
#> [1] 0.1
#> 
#> Slot "aggregate":
#> [1] 0.4
#> 
```
