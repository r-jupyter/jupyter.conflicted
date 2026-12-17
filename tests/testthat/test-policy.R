announce <- function(kernel) {
  kernel$frontend_announce(list("r-jupyter.conflicted" = list(protocols = 1)))
}

test_that("library() stops reporting masks once a frontend shows them", {
  withr::local_options(conflicts.policy = NULL)
  local_conflicts()
  kernel <- local_explorer()
  expect_null(getOption("conflicts.policy"))

  announce(kernel)
  expect_identical(getOption("conflicts.policy"), list(warn = FALSE))

  explorer_stop()
  expect_null(getOption("conflicts.policy"))
})

test_that("the user's own policy is kept", {
  withr::local_options(conflicts.policy = "strict")
  local_conflicts()
  kernel <- local_explorer()
  announce(kernel)
  expect_identical(getOption("conflicts.policy"), "strict")
  explorer_stop()
  expect_identical(getOption("conflicts.policy"), "strict")
})
