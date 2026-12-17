# When a cell fails because a function is ambiguous, the frontend shows the
# choice in the cell's output, above the error: which package, and how to
# record the choice.
#
# Uncaught errors are observed with hera::on_uncaught_error(): the kernel
# calls the handler for each error that terminates a cell, with the stack of
# the error, before it reports the error. In kernels without that
# capability, the choice doesn't show, and the error is as it was.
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
  if (is.null(the$stop_uncaught)) {
    the$stop_uncaught <- hera::on_uncaught_error(ambiguity_handler)
  }
  invisible()
}

ambiguity_stop <- function() {
  if (!is.null(the$stop_uncaught)) {
    the$stop_uncaught()
    the$stop_uncaught <- NULL
  }
  invisible()
}

# Called by the kernel for each uncaught error, with the stack of the error.
# It never fails: the kernel would log it.
ambiguity_handler <- function(condition) {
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
