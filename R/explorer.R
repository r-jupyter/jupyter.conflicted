# The explorer's comm: R sends the state of conflicts, and the frontend asks
# for preferences (PROTOCOL.md).
#
# There is one comm per kernel. It opens when the package loads, so that the
# frontend learns whether conflicted is in use, and it is opened again for
# frontends that connect later, when they announce the protocol.

# The comm target and the version of the protocol, PROTOCOL.md.
conflicts_target <- "r-jupyter.conflicted"
conflicts_protocol_version <- 1L

the <- new.env(parent = emptyenv())

# Starts the explorer: opens its comm, refreshes after each top-level
# expression, and sends the state again to frontends that connect later.
# Outside a kernel with comms, it does nothing.
explorer_start <- function() {
  explorer_stop()
  if (!hera::xeusr_has_capability("comm")) {
    return(invisible(FALSE))
  }
  explorer_open()
  the$callback <- addTaskCallback(explorer_callback, name = conflicts_target)
  the$stop_replay <- hera::frontend_on_announce(explorer_replay)
  policy_start()
  ambiguity_start()
  invisible(TRUE)
}

explorer_stop <- function() {
  policy_stop()
  ambiguity_stop()
  if (!is.null(the$callback)) {
    removeTaskCallback(conflicts_target)
    the$callback <- NULL
  }
  if (!is.null(the$stop_replay)) {
    the$stop_replay()
    the$stop_replay <- NULL
  }
  explorer_close()
  invisible()
}

# Opens a new comm with the state, and closes the previous one: a frontend
# replaces a kernel's state when a new comm arrives.
explorer_open <- function() {
  previous <- the$comm
  the$fingerprint <- conflicts_fingerprint()
  the$state <- conflicts_state()

  comm <- hera::comm_new(conflicts_target, description = "conflicts")
  comm$on_message(explorer_on_message)
  comm$open(
    data = c(list(version = conflicts_protocol_version), the$state)
  )
  the$comm <- comm

  if (!is.null(previous)) {
    previous$close()
  }
  invisible(comm)
}

explorer_close <- function() {
  if (!is.null(the$comm)) {
    the$comm$close()
    the$comm <- NULL
  }
  invisible()
}

# Sends the state when it has changed. With `force`, computes it even if the
# fingerprint is the same.
explorer_refresh <- function(force = FALSE) {
  if (is.null(the$comm)) {
    return(invisible(FALSE))
  }
  fingerprint <- conflicts_fingerprint()
  if (!force && identical(fingerprint, the$fingerprint)) {
    return(invisible(FALSE))
  }
  the$fingerprint <- fingerprint

  state <- conflicts_state()
  if (identical(state, the$state)) {
    return(invisible(FALSE))
  }
  previous <- the$state
  the$state <- state
  explorer_send(c(list(method = "update"), state))
  notify_new_conflicts(previous, state)
  invisible(TRUE)
}

# A frontend that closed the comm, as one without the extension does, doesn't
# stop R from sending to the others (PROTOCOL.md). If the kernel refuses,
# there is nobody left to tell.
explorer_send <- function(data) {
  if (is.null(the$comm)) {
    return(invisible())
  }
  tryCatch(
    the$comm$send(data = data),
    xeusr_comm_closed = function(cnd) NULL
  )
  invisible()
}

# The task callback: TRUE keeps it. It never fails, so that it never stops
# the user's code or removes itself.
explorer_callback <- function(expr, value, ok, visible) {
  tryCatch(explorer_refresh(), error = function(cnd) NULL)
  TRUE
}

# Called with what a frontend announces, each time it does.
explorer_replay <- function(capabilities, connection) {
  capability <- capabilities[[conflicts_target]]
  if (!conflicts_protocol_version %in% unlist(capability$protocols)) {
    return(invisible())
  }
  explorer_open()
  # The frontend shows conflicts: library() no longer needs to report them.
  policy_start()
  invisible()
}

# Messages from the frontend, handled between cells.
explorer_on_message <- function(message) {
  data <- message$content$data
  if (identical(data$method, "prefer")) {
    explorer_prefer(data$name, data$package)
  }
  invisible()
}

# Prefers `package`'s `name`, as conflicts_prefer(package::name) does. Only a
# conflict that R reports, and one of its packages, can be chosen: the
# frontend can't make R run anything else.
explorer_prefer <- function(name, package) {
  result <- tryCatch(
    {
      conflicts_prefer_checked(name, package)
      list(method = "preferred", name = name, package = package)
    },
    error = function(cnd) {
      list(
        method = "error",
        name = if (rlang::is_string(name)) name,
        package = if (rlang::is_string(package)) package,
        # Plain text: in a kernel, cli's messages have ANSI styles.
        message = cli::ansi_strip(conditionMessage(cnd))
      )
    }
  )
  explorer_refresh(force = TRUE)
  explorer_send(result)
  invisible(result)
}

conflicts_prefer_checked <- function(name, package) {
  if (!rlang::is_string(name) || !rlang::is_string(package)) {
    cli::cli_abort("{.arg name} and {.arg package} must be strings.")
  }
  if (!conflicted_active()) {
    cli::cli_abort("conflicted is not attached.")
  }
  conflicts <- conflicted_scout()
  if (!name %in% names(conflicts)) {
    cli::cli_abort("{.fn {name}} is not an unresolved conflict.")
  }
  if (!package %in% conflicts[[name]]) {
    cli::cli_abort(
      "{.pkg {package}} is not one of the packages of {.fn {name}}."
    )
  }
  call <- call("::", as.symbol(package), as.symbol(name))
  rlang::inject(conflicted::conflicts_prefer(!!call, .quiet = TRUE))
  invisible()
}
