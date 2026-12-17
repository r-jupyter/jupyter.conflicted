test_that("the state lists conflicts by name, with their declarations", {
  local_conflicts(list(
    select = c("MASS", "dplyr"),
    filter = c("dplyr", "stats")
  ))
  state <- conflicts_state()
  expect_true(state$active)
  expect_identical(
    vapply(state$conflicts, `[[`, "", "name"),
    c("filter", "select")
  )
  expect_identical(
    as.character(state$conflicts[[1]]$declarations),
    c(
      "conflicted::conflicts_prefer(dplyr::filter)",
      "conflicted::conflicts_prefer(stats::filter)"
    )
  )
})

test_that("before conflicted is attached, conflicts are listed as inactive", {
  local_conflicts(list(filter = c("dplyr", "stats")), active = FALSE)
  state <- conflicts_state()
  expect_false(state$active)
  expect_identical(state$attach, "library(conflicted)")
  expect_identical(state$conflicts[[1]]$name, "filter")
})

test_that("the state lists what preferences resolved", {
  conflicts <- local_conflicts(
    list(lag = c("dplyr", "stats")),
    resolved = list(filter = c("dplyr", "stats"))
  )
  kernel <- local_explorer()
  comm <- explorer_comm(kernel)
  expect_identical(
    kernel$sent(comm)[[1]]$data$resolved,
    list(list(name = "filter", package = "dplyr", others = list("stats")))
  )

  # Another package is preferred: the conflicts are the same, the choice not.
  conflicts$set(resolved = list(filter = c("stats", "dplyr")))
  explorer_callback()
  sent <- kernel$sent(comm)
  expect_length(sent, 2L)
  expect_identical(sent[[2]]$data$resolved[[1]]$package, "stats")
})

test_that("declarations quote names that need it", {
  expect_identical(
    declaration("magrittr", "%>%"),
    "conflicted::conflicts_prefer(magrittr::`%>%`)"
  )
})

test_that("loading opens a comm with the state", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  kernel <- local_explorer()

  sent <- kernel$sent(explorer_comm(kernel))
  expect_length(sent, 1L)
  expect_identical(sent[[1]]$type, "open")
  expect_snapshot(str(sent[[1]]$data))
})

test_that("an empty state is sent as an empty array", {
  local_conflicts(active = FALSE)
  kernel <- local_explorer()
  data <- kernel$sent(explorer_comm(kernel))[[1]]$data
  expect_identical(data$conflicts, list())
  expect_identical(data$resolved, list())
  expect_false(data$active)
})

test_that("outside a kernel, nothing starts", {
  local_conflicts()
  expect_false(explorer_start())
  expect_null(the$comm)
})

test_that("the state is sent again only when it changes", {
  conflicts <- local_conflicts(active = FALSE)
  kernel <- local_explorer()
  comm <- explorer_comm(kernel)

  # Nothing changed.
  explorer_callback()
  expect_length(kernel$sent(comm), 1L)

  # library(dplyr), then library(conflicted)
  conflicts$set(list(filter = c("dplyr", "stats")), active = TRUE)
  expect_true(explorer_callback())
  sent <- kernel$sent(comm)
  expect_length(sent, 2L)
  expect_identical(sent[[2]]$data$method, "update")
  expect_true(sent[[2]]$data$active)
  expect_identical(sent[[2]]$data$conflicts[[1]]$name, "filter")

  # The fingerprint changes, but not the conflicts.
  conflicts$set()
  explorer_callback()
  expect_length(kernel$sent(comm), 2L)
})

test_that("the task callback survives errors", {
  conflicts <- local_conflicts()
  kernel <- local_explorer()
  local_mocked_bindings(conflicts_state = function() stop("oops"))
  conflicts$set()
  expect_true(explorer_callback())
})

test_that("the frontend prefers a function", {
  conflicts <- local_conflicts(list(filter = c("dplyr", "stats")))
  local_mocked_bindings(
    conflicts_prefer_checked = function(name, package) {
      conflicts$set(list())
    }
  )
  kernel <- local_explorer()
  comm <- explorer_comm(kernel)

  kernel$frontend_send(
    comm,
    list(method = "prefer", name = "filter", package = "dplyr")
  )
  sent <- kernel$sent(comm)
  expect_identical(sent[[2]]$data$method, "update")
  expect_identical(sent[[2]]$data$conflicts, list())
  expect_identical(
    sent[[3]]$data,
    list(method = "preferred", name = "filter", package = "dplyr")
  )
})

test_that("only a reported conflict, and one of its packages, can be chosen", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  expect_snapshot(error = TRUE, {
    conflicts_prefer_checked("filter", "MASS")
    conflicts_prefer_checked("system", "base")
    conflicts_prefer_checked(1, "dplyr")
  })
})

test_that("a preference that fails is reported to the frontend", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  kernel <- local_explorer()
  comm <- explorer_comm(kernel)

  kernel$frontend_send(
    comm,
    list(method = "prefer", name = "filter", package = "MASS")
  )
  sent <- kernel$sent(comm)
  reply <- sent[[length(sent)]]$data
  expect_identical(reply$method, "error")
  expect_identical(reply$name, "filter")
  expect_match(reply$message, "not one of the packages")
})

test_that("error messages are sent as plain text", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  local_mocked_bindings(
    conflicts_prefer_checked = function(name, package) {
      stop("\033[1mbold\033[22m")
    }
  )
  expect_identical(explorer_prefer("filter", "dplyr")$message, "bold")
})

test_that("a frontend that announces the protocol gets the state again", {
  local_conflicts(list(filter = c("dplyr", "stats")))
  kernel <- local_explorer()
  first <- explorer_comm(kernel)

  kernel$frontend_announce(list("r-jupyter.other" = list(protocols = 1)))
  expect_identical(explorer_comm(kernel)$id, first$id)

  kernel$frontend_announce(list(
    "r-jupyter.conflicted" = list(protocols = 1)
  ))
  second <- explorer_comm(kernel)
  expect_false(identical(second$id, first$id))
  expect_identical(kernel$sent(second)[[1]]$type, "open")
  expect_identical(kernel$sent(first)[[1]]$type, "open")
  expect_identical(
    kernel$sent(first)[[length(kernel$sent(first))]]$type,
    "close"
  )
})

test_that("stopping closes the comm and removes the callback", {
  local_conflicts()
  kernel <- local_explorer()
  comm <- explorer_comm(kernel)
  explorer_stop()
  expect_true(comm$closed)
  expect_false(conflicts_target %in% getTaskCallbackNames())
})

test_that("the feature declared in DESCRIPTION is the one the code speaks", {
  desc <- utils::packageDescription("jupyter.conflicted")
  expect_identical(desc[["Config/jupyter/feature"]], "Conflicts")
  expect_identical(desc[["Config/jupyter/capability"]], conflicts_target)
  protocols <- trimws(strsplit(desc[["Config/jupyter/protocols"]], ",")[[1]])
  expect_true(as.character(conflicts_protocol_version) %in% protocols)
  expect_match(desc[["Config/jupyter/extension"]], "^jupyterlab-r-")
})
