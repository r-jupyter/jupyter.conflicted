# While a frontend shows conflicts, library() doesn't report what a package
# masks: the explorer shows it, from conflict_scout(). library() reports
# masking as text on stderr, which notebooks show as an error; its
# messages have no class or fields of their own to pick them out.
#
# R's own option does it: conflicts.policy = list(warn = FALSE) turns the
# report off, and library(warn.conflicts = TRUE) still turns it on. The
# option is set only if the user hasn't set it, and restored when the
# package stops.

policy_start <- function() {
  if (!is.null(the$policy_set) || !conflicts_shown()) {
    return(invisible(FALSE))
  }
  if (!is.null(getOption("conflicts.policy"))) {
    return(invisible(FALSE))
  }
  options(conflicts.policy = policy_quiet)
  the$policy_set <- TRUE
  invisible(TRUE)
}

policy_stop <- function() {
  if (isTRUE(the$policy_set)) {
    # Only the value we set: the user may have changed it since.
    if (identical(getOption("conflicts.policy"), policy_quiet)) {
      options(conflicts.policy = NULL)
    }
    the$policy_set <- NULL
  }
  invisible()
}

policy_quiet <- list(warn = FALSE)

# Whether a frontend says it shows conflicts, through
# jupyterlab-frontend-capabilities. Without that, R can't tell, and keeps
# R's own behaviour.
conflicts_shown <- function() {
  hera::frontend_has(conflicts_target, protocol = conflicts_protocol_version)
}
