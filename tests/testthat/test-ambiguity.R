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

test_that("the error option is set unless the user set it, and restored", {
  withr::local_options(error = NULL)
  local_conflicts()
  kernel <- local_explorer()
  expect_true(is.call(getOption("error")))
  expect_identical(eval(getOption("error")[[1]]), ambiguity_handler)
  explorer_stop()
  expect_null(getOption("error"))

  # withr::local_options() doesn't keep a call as the option's value.
  mine <- quote(traceback())
  old <- options(error = mine)
  withr::defer(options(old))
  local_explorer()
  expect_identical(getOption("error"), mine)
})

test_that("the handler never fails", {
  local_mocked_bindings(ambiguity_show = function(name) stop("oops"))
  expect_no_error(ambiguity_handler())
})
