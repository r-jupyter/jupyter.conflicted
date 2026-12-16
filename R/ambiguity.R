# When a cell fails because a function is ambiguous, the frontend shows the
# choice in the cell's output, above the error: which package, and how to
# record the choice.
#
# Uncaught errors are observed through R's `error` option, which R calls
# before the stack unwinds. Global calling handlers would be the modern way,
# but the kernel has handlers on the stack while it runs cells and task
# callbacks, so they can't be registered. The option is set only if the
# user hasn't set it, and restored when the package stops.
#
# This is a stopgap: an API of the kernel to add handlers to its own global
# calling handler would give the condition itself (r-jupyter/roadmap#19).
#
# conflicted's error has no class or fields of its own, and its message is
# not for parsing. The error is recognised by where it comes from instead:
# conflicted makes each unresolved conflict an active binding of the
# `.conflicts` environment it attaches, which signals the error. A frame of
# the stack whose function is one of those bindings names the function, and
# conflict_scout() gives its packages.

# The MIME type of the choice, PROTOCOL.md.
ambiguity_mime <- "application/vnd.r-jupyter.conflicted.ambiguity+json"

ambiguity_start <- function() {
  if (!is.null(the$error_set) || !is.null(getOption("error"))) {
    return(invisible(FALSE))
  }
  options(error = ambiguity_handler)
  # R keeps a function as a call to it: remember what it kept.
  the$error_set <- getOption("error")
  invisible(TRUE)
}

ambiguity_stop <- function() {
  if (!is.null(the$error_set)) {
    if (identical(getOption("error"), the$error_set)) {
      options(error = NULL)
    }
    the$error_set <- NULL
  }
  invisible()
}

# The `error` option: called by R for each uncaught error, with the stack of
# the error. It never fails: it would hide the user's error.
ambiguity_handler <- function() {
  tryCatch(
    {
      frames <- lapply(seq_len(sys.nframe() - 1L), sys.function)
      ambiguity_show(ambiguity_name(frames))
    },
    error = function(cnd) NULL
  )
  invisible()
}

# The ambiguous function whose binding is one of `frames`, or NULL.
ambiguity_name <- function(frames, env = conflicts_env()) {
  if (is.null(env)) {
    return(NULL)
  }
  names <- ls(env, all.names = TRUE)
  names <- names[vapply(names, bindingIsActive, logical(1), env = env)]
  for (name in names) {
    binding <- activeBindingFunction(name, env)
    for (frame in frames) {
      if (identical(frame, binding)) {
        return(name)
      }
    }
  }
  NULL
}

conflicts_env <- function() {
  if (conflicted_active()) as.environment(".conflicts")
}

# Displays the choice for `name`, if it is an unresolved conflict and a
# frontend shows it.
ambiguity_show <- function(name) {
  if (is.null(name) || !conflicts_shown()) {
    return(invisible(FALSE))
  }
  packages <- conflicted_scout()[[name]]
  if (length(packages) < 2L) {
    return(invisible(FALSE))
  }
  hera::display_data(ambiguity_bundle(name, as.character(packages)))
  invisible(TRUE)
}

# The choice, as a MIME bundle: for the extension, and as text otherwise.
ambiguity_bundle <- function(name, packages) {
  per_package <- function(fun) {
    I(vapply(packages, fun, character(1), name = name, USE.NAMES = FALSE))
  }
  bundle <- list(
    "text/plain" = sprintf(
      "%s() is in %s: choose one with conflicts_prefer().",
      name,
      and(packages)
    )
  )
  bundle[[ambiguity_mime]] <- list(
    version = conflicts_protocol_version,
    name = name,
    packages = I(packages),
    titles = per_package(help_title),
    declarations = per_package(declaration)
  )
  bundle
}

# The title of the help page of `package`'s `name`, or "" when there is none.
help_title <- function(package, name) {
  tryCatch(
    {
      file <- utils::help((name), package = (package))
      if (length(file) == 0L) {
        return("")
      }
      rd <- tools::Rd_db(package)[[paste0(basename(file[[1]]), ".Rd")]]
      title <- Find(function(x) identical(attr(x, "Rd_tag"), "\\title"), rd)
      paste(trimws(unlist(title)), collapse = " ")
    },
    error = function(cnd) ""
  )
}
