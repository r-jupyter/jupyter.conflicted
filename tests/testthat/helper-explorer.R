# conflicted's state is mocked: attaching conflicted in the test session
# would change library() and help() for the tests that follow.
local_conflicts <- function(
  conflicts = list(),
  active = TRUE,
  resolved = list(),
  .env = parent.frame()
) {
  state <- new.env(parent = emptyenv())
  state$conflicts <- conflicts
  state$active <- active
  state$resolved <- resolved
  # A counter stands for the search path and `.conflicts`: each change of
  # the state changes the fingerprint, as theirs would.
  state$version <- 0L
  local_mocked_bindings(
    conflicted_active = function() state$active,
    conflicted_scout = function() state$conflicts,
    conflicted_resolved = function() state$resolved,
    conflicts_fingerprint = function() state$version,
    .env = .env
  )
  state$set <- function(
    conflicts = state$conflicts,
    active = state$active,
    resolved = state$resolved
  ) {
    state$conflicts <- conflicts
    state$resolved <- resolved
    state$active <- active
    state$version <- state$version + 1L
  }
  state
}

local_explorer <- function(.env = parent.frame()) {
  kernel <- hera::local_mock_kernel(.local_envir = .env)
  explorer_start()
  withr::defer(explorer_stop(), envir = .env)
  kernel
}

explorer_comm <- function(kernel) {
  comms <- kernel$comms(conflicts_target)
  comms[[length(comms)]]
}
