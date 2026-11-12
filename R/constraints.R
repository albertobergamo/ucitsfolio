#' Constraint classes
#'
#' Virtual base class of all portfolio constraints, and its subclasses:
#' `LongOnly`, `FullInvestment`, `BoxConstraint`, `GroupCap`, `Ucits51040`.
#' @examples
#' LongOnly()
#' @export
setClass("Constraint", representation("VIRTUAL"))

#' @rdname Constraint-class
#' @export
setClass("LongOnly", contains = "Constraint")

#' @rdname Constraint-class
#' @export
setClass("FullInvestment", contains = "Constraint")

#' @rdname Constraint-class
#' @slot lower,upper Numeric bounds, length 1 or one per asset.
#' @export
setClass("BoxConstraint", contains = "Constraint",
  representation(lower = "numeric", upper = "numeric"),
  validity = function(object) {
    if (length(object@lower) < 1 || length(object@upper) < 1 ||
        anyNA(object@lower) || anyNA(object@upper))
      return("lower and upper must be non-missing numerics")
    if (any(object@lower > object@upper))
      return("lower must not exceed upper")
    TRUE
  }
)

#' @rdname Constraint-class
#' @slot groups Character vector, group label for each asset (by position).
#' @slot cap Maximum total weight of each group.
#' @export
setClass("GroupCap", contains = "Constraint",
  representation(groups = "character", cap = "numeric"),
  validity = function(object) {
    if (length(object@cap) != 1 || is.na(object@cap))
      return("cap must be a single number")
    if (anyNA(object@groups)) return("groups must not contain NA")
    TRUE
  }
)

#' @rdname Constraint-class
#' @slot single Threshold above which a position counts as large (5%).
#' @slot max Maximum weight of any single issuer (10%).
#' @slot aggregate Maximum summed weight of issuers above `single` (40%).
#' @export
setClass("Ucits51040", contains = "Constraint",
  representation(single = "numeric", max = "numeric", aggregate = "numeric"),
  validity = function(object) {
    s <- c(object@single, object@max, object@aggregate)
    if (length(object@single) != 1 || length(object@max) != 1 ||
        length(object@aggregate) != 1 || anyNA(s))
      return("single, max and aggregate must be single numbers")
    if (object@single > object@max) return("single must not exceed max")
    TRUE
  }
)

#' Constraint constructors
#'
#' @param lower,upper Bounds for `BoxConstraint()`.
#' @param groups Group label per asset for `GroupCap()`.
#' @param cap Group cap for `GroupCap()`.
#' @param single,max,aggregate UCITS thresholds for `Ucits51040()`.
#' @return A [Constraint-class] object.
#' @examples
#' LongOnly()
#' FullInvestment()
#' BoxConstraint(0, 0.5)
#' GroupCap(c("a", "a", "b"), 0.6)
#' Ucits51040()
#' @name constraint-constructors
NULL

#' @rdname constraint-constructors
#' @export
LongOnly <- function() new("LongOnly")

#' @rdname constraint-constructors
#' @export
FullInvestment <- function() new("FullInvestment")

#' @rdname constraint-constructors
#' @export
BoxConstraint <- function(lower, upper)
  new("BoxConstraint", lower = as.numeric(lower), upper = as.numeric(upper))

#' @rdname constraint-constructors
#' @export
GroupCap <- function(groups, cap)
  new("GroupCap", groups = as.character(groups), cap = cap)

#' @rdname constraint-constructors
#' @export
Ucits51040 <- function(single = 0.05, max = 0.10, aggregate = 0.40)
  new("Ucits51040", single = single, max = max, aggregate = aggregate)

# Empty violations table.
new_violations <- function(rule = character(), asset = character(),
                           value = numeric(), limit = numeric()) {
  data.frame(rule = rule, asset = asset, value = value, limit = limit,
             stringsAsFactors = FALSE)
}

# Attach violations and return TRUE/FALSE.
as_result <- function(v) {
  ok <- nrow(v) == 0
  attr(ok, "violations") <- v
  ok
}

# Validate weights / assets and return asset labels.
check_inputs <- function(weights, assets) {
  if (!is.numeric(weights) || anyNA(weights) || !all(is.finite(weights)))
    stop("weights must be a finite numeric vector", call. = FALSE)
  if (!is.list(assets) || !all(vapply(assets, is, logical(1), "Asset")))
    stop("assets must be a list of Asset objects", call. = FALSE)
  if (length(assets) != length(weights))
    stop("weights and assets must have the same length", call. = FALSE)
  vapply(assets, function(a) a@ticker, character(1))
}

#' Check whether weights satisfy a constraint
#'
#' @param constraint A [Constraint-class] object.
#' @param weights Numeric weight vector, one per asset.
#' @param assets List of [Asset-class] objects, same order as `weights`.
#' @return `TRUE` or `FALSE`, with attribute `"violations"`: a data.frame with
#'   columns `rule`, `asset`, `value`, `limit` (zero rows if satisfied).
#' @examples
#' assets <- list(Asset("A"), Asset("B"))
#' is_satisfied(LongOnly(), c(0.5, 0.5), assets)
#' attr(is_satisfied(LongOnly(), c(1.2, -0.2), assets), "violations")
#' @export
setGeneric("is_satisfied", function(constraint, weights, assets)
  standardGeneric("is_satisfied"))

#' @rdname is_satisfied
#' @export
setMethod("is_satisfied", "LongOnly", function(constraint, weights, assets) {
  tk <- check_inputs(weights, assets)
  bad <- weights < -weight_tol
  as_result(new_violations(rep("long_only", sum(bad)), tk[bad], weights[bad],
                           rep(0, sum(bad))))
})

#' @rdname is_satisfied
#' @export
setMethod("is_satisfied", "FullInvestment", function(constraint, weights, assets) {
  check_inputs(weights, assets)
  s <- sum(weights)
  if (abs(s - 1) > weight_tol)
    as_result(new_violations("full_investment", "<all>", s, 1))
  else as_result(new_violations())
})

#' @rdname is_satisfied
#' @export
setMethod("is_satisfied", "BoxConstraint", function(constraint, weights, assets) {
  tk <- check_inputs(weights, assets)
  n <- length(weights)
  if (!length(constraint@lower) %in% c(1, n) ||
      !length(constraint@upper) %in% c(1, n))
    stop("lower and upper must have length 1 or one per asset", call. = FALSE)
  lo <- rep_len(constraint@lower, n)
  up <- rep_len(constraint@upper, n)
  b_lo <- weights < lo - weight_tol
  b_up <- weights > up + weight_tol
  as_result(new_violations(
    c(rep("box_lower", sum(b_lo)), rep("box_upper", sum(b_up))),
    c(tk[b_lo], tk[b_up]), c(weights[b_lo], weights[b_up]),
    c(lo[b_lo], up[b_up])))
})

#' @rdname is_satisfied
#' @export
setMethod("is_satisfied", "GroupCap", function(constraint, weights, assets) {
  check_inputs(weights, assets)
  if (length(constraint@groups) != length(weights))
    stop("groups must have one label per asset", call. = FALSE)
  tot <- tapply(weights, constraint@groups, sum)
  bad <- tot > constraint@cap + weight_tol
  as_result(new_violations(rep("group_cap", sum(bad)), names(tot)[bad],
                           as.numeric(tot[bad]),
                           rep(constraint@cap, sum(bad))))
})

#' @rdname is_satisfied
#' @export
setMethod("is_satisfied", "Ucits51040", function(constraint, weights, assets) {
  check_inputs(weights, assets)
  if (any(weights < 0))
    stop("Ucits51040 assumes long-only weights, but some weights are negative",
         call. = FALSE)
  issuer <- vapply(assets, function(a) a@issuer, character(1))
  exposure <- tapply(weights, issuer, sum)
  v <- new_violations()
  too_big <- exposure > constraint@max + weight_tol
  if (any(too_big))
    v <- rbind(v, new_violations("ucits_max", names(exposure)[too_big],
                                 as.numeric(exposure[too_big]),
                                 rep(constraint@max, sum(too_big))))
  large <- exposure > constraint@single + weight_tol
  agg <- sum(exposure[large])
  if (agg > constraint@aggregate + weight_tol)
    v <- rbind(v, new_violations("ucits_aggregate", "<large positions>",
                                 agg, constraint@aggregate))
  as_result(v)
})
