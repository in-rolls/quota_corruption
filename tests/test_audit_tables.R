library(testthat)

source("scripts/audit_tables.R")

test_that("contrasts recover four-cell differences", {
  res <- compute_contrasts(current = 0.05, previous = 0.02, interaction = -0.10)
  expect_equal(unname(res["interaction"]), -0.10, tolerance = 1e-12)
  expect_equal(unname(res["both_vs_previous_only"]), -0.05, tolerance = 1e-12)
  expect_equal(unname(res["both_vs_current_only"]), -0.08, tolerance = 1e-12)
  expect_equal(unname(res["both_vs_neither"]), -0.03, tolerance = 1e-12)
})

test_that("repeated counts reconcile two independent margins", {
  rows <- data.frame(
    state = "Test", current = 10L, current_only = 7L,
    previous = 8L, previous_only = 5L, stringsAsFactors = FALSE
  )
  res <- compute_repeated_counts(rows)
  expect_equal(res$both, 3L)
})

test_that("impossible negative cell is rejected", {
  rows <- data.frame(
    state = "Bad", current = 2L, current_only = 5L,
    previous = 2L, previous_only = 5L, stringsAsFactors = FALSE
  )
  expect_error(compute_repeated_counts(rows), "Inconsistent reservation counts")
})
