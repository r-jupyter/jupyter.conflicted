test_that("the ambiguous function is found among the frames of the error", {
  # As conflicted's: a closure for each name, with an environment of its own.
  binding <- function(name) function(value) stop(name, " is ambiguous")
  env <- new.env()
  makeActiveBinding("filter", binding("filter"), env)
  makeActiveBinding("lag", binding("lag"), env)
  assign("select", function() NULL, envir = env)
  lag <- activeBindingFunction("lag", env)

  expect_identical(ambiguity_name(list(print, lag), env = env), "lag")
  expect_null(ambiguity_name(list(print), env = env))
  expect_null(ambiguity_name(list(lag), env = NULL))
})

test_that("the choice is a MIME bundle, with text for other frontends", {
  local_mocked_bindings(help_title = function(package, name) package)
  bundle <- ambiguity_bundle("filter", c("dplyr", "stats"))
  expect_snapshot(str(bundle))
})

test_that("the titles come from the help pages", {
  skip_if_not_installed("dplyr")
  expect_match(help_title("dplyr", "filter"), "rows that match a condition")
  expect_identical(help_title("dplyr", "no_such_function"), "")
})

test_that("the choice shows only in a frontend that shows conflicts", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  local_mocked_bindings(help_title = function(package, name) "")
  kernel <- local_explorer()
  expect_false(ambiguity_show("filter"))
  expect_length(kernel$outputs(), 0L)

  kernel$frontend_announce(list("r-jupyter.conflicted" = list(protocols = 1)))
  expect_false(ambiguity_show("system"))
  expect_true(ambiguity_show("filter"))
  output <- kernel$outputs()[[1]]
  expect_identical(output$data[[ambiguity_mime]]$name, "filter")
})

test_that("an uncaught ambiguity shows the choice, from the stack", {
  # As conflicted's: an active binding that signals the error.
  env <- new.env()
  makeActiveBinding("filter", function(value) stop("ambiguous"), env)
  local_mocked_bindings(conflicts_env = function() env)
  local_conflicts(list(filter = c("dplyr", "stats")))
  local_mocked_bindings(help_title = function(package, name) "")
  kernel <- local_explorer()
  kernel$frontend_announce(list("r-jupyter.conflicted" = list(protocols = 1)))

  try(
    withCallingHandlers(
      get("filter", envir = env),
      error = kernel$uncaught_error
    ),
    silent = TRUE
  )
  outputs <- kernel$outputs()
  expect_length(outputs, 1L)
  expect_identical(outputs[[1]]$data[[ambiguity_mime]]$name, "filter")

  # Other errors show nothing.
  try(
    withCallingHandlers(stop("other"), error = kernel$uncaught_error),
    silent = TRUE
  )
  expect_length(kernel$outputs(), 1L)
})

test_that("the handler stops with the explorer, and leaves the error option", {
  withr::local_options(error = NULL)
  local_conflicts()
  kernel <- local_explorer()
  shown <- 0L
  local_mocked_bindings(ambiguity_show = function(name) shown <<- shown + 1L)

  kernel$uncaught_error(simpleError("x"))
  explorer_stop()
  kernel$uncaught_error(simpleError("x"))

  expect_identical(shown, 1L)
  expect_null(getOption("error"))
})

test_that("the handler never fails", {
  local_mocked_bindings(ambiguity_show = function(name) stop("oops"))
  expect_no_error(ambiguity_handler(simpleError("x")))
})
