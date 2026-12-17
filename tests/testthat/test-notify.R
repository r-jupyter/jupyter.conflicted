conflict <- function(name, packages) list(name = name, packages = packages)

test_that("new conflicts are said by package", {
  previous <- list(
    active = TRUE,
    conflicts = list(conflict("lag", c("dplyr", "stats")))
  )
  state <- list(
    active = TRUE,
    conflicts = list(
      conflict("filter", c("dplyr", "stats")),
      conflict("lag", c("dplyr", "stats")),
      conflict("select", c("MASS", "dplyr")),
      conflict("union", c("dplyr", "lubridate", "base"))
    )
  )
  expect_snapshot({
    new_conflicts_text(previous, state)
    new_conflicts_text(list(), modifyList(state, list(active = FALSE)))
  })
  expect_null(new_conflicts_text(state, state))
})

test_that("new conflicts are notified, if jupyter.notifications is installed", {
  skip_if_not_installed("jupyter.notifications")
  conflicts <- local_conflicts(active = FALSE)
  kernel <- local_explorer()

  conflicts$set(list(filter = c("dplyr", "stats")))
  explorer_callback()
  sent <- kernel$sent(kernel$comms("r-jupyter.notifications")[[1]])
  expect_identical(sent[[1]]$data$message, "dplyr masks filter() from stats.")
  expect_identical(sent[[1]]$data$type, "info")
})
