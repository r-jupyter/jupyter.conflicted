# New conflicts are announced with a notification, through
# jupyter.notifications when it is installed: after library(MASS), that
# select() is in MASS and dplyr. The explorer lists them all; the
# notification says what just changed.

# Notifies the conflicts of `state` that `previous` didn't have.
notify_new_conflicts <- function(previous, state) {
  text <- new_conflicts_text(previous, state)
  if (is.null(text) || !rlang::is_installed("jupyter.notifications")) {
    return(invisible(NULL))
  }
  type <- if (isTRUE(state$active)) "warning" else "info"
  jupyter.notifications::notify(text, type = type)
  invisible(text)
}

# The text of the notification, or NULL when no conflict is new. Conflicts
# with the same packages are said together.
new_conflicts_text <- function(previous, state) {
  names <- function(s) vapply(s$conflicts, `[[`, "", "name")
  new <- Filter(
    function(conflict) !conflict$name %in% names(previous),
    state$conflicts
  )
  if (length(new) == 0L) {
    return(NULL)
  }

  packages <- vapply(
    new,
    function(conflict) paste(conflict$packages, collapse = " "),
    ""
  )
  lines <- vapply(
    unique(packages),
    function(key) {
      group <- new[packages == key]
      pkgs <- group[[1]]$packages
      funs <- paste0(vapply(group, `[[`, "", "name"), "()")
      if (isTRUE(state$active)) {
        sprintf("%s: in %s.", and(funs), and(pkgs))
      } else {
        sprintf("%s masks %s from %s.", pkgs[[1]], and(funs), and(pkgs[-1]))
      }
    },
    ""
  )
  paste(lines, collapse = " ")
}

and <- function(x) {
  if (length(x) <= 1L) {
    return(x)
  }
  paste(paste(x[-length(x)], collapse = ", "), "and", x[[length(x)]])
}
