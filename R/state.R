# The state the frontend shows: whether conflicted is in use, and the
# conflicts it would report. Everything comes from conflicted's exported
# functions, or from the search path: conflicted decides what a conflict is.

# Whether conflicted is in use. Until library(conflicted), its conflicts
# don't error, and jupyter.conflicted shows none. conflicted attaches the
# environment `.conflicts` when it is attached; there is no exported
# function to ask it.
conflicted_active <- function() {
  ".conflicts" %in% search()
}

# The unresolved conflicts, as conflict_scout() reports them: a named list of
# the packages that export each function. conflicted 1.2.0 also reports those
# that a preference resolved, with the package chosen only.
conflicted_scout <- function() {
  conflicts <- unclass(conflicted::conflict_scout())
  conflicts[lengths(conflicts) > 1L]
}

# The conflicts that a preference resolved: a named list, in which the first
# package of each function is the one chosen, and the others also export it.
#
# conflicted has no exported function to list them. It binds the function it
# chose in `.conflicts`: the attached package that has that very function is
# the one chosen. conflicted's own versions of library(), require(), `?` and
# help(), bound there too, are those of no package.
conflicted_resolved <- function() {
  if (!conflicted_active()) {
    return(list())
  }
  env <- as.environment(".conflicts")
  names <- sort(ls(env, all.names = TRUE))
  names <- names[!vapply(names, bindingIsActive, logical(1), env = env)]
  attached <- grep("^package:", search(), value = TRUE)

  resolved <- lapply(names, function(name) {
    exports <- Filter(
      function(package) exists(name, package, inherits = FALSE),
      attached
    )
    chosen <- Filter(
      function(package) {
        identical(get(name, package, inherits = FALSE), env[[name]])
      },
      exports
    )
    if (length(chosen) > 0L) {
      sub("^package:", "", c(chosen[[1]], setdiff(exports, chosen[[1]])))
    }
  })
  names(resolved) <- names
  Filter(Negate(is.null), resolved)
}

# The state, as sent to the frontend (PROTOCOL.md): `active`; `attach`, the
# line that attaches conflicted; `conflicts`, a list of conflicts sorted by
# name, each with its `name`, its `packages`, and for each package the line
# that declares the preference in a notebook, in `declarations`; and
# `resolved`, the conflicts that a preference resolved, with the `package`
# chosen and the `others`.
#
# Before conflicted is attached, the conflicts are the same, but they don't
# error: R uses the function of the first package, which masks the others.
conflicts_state <- function() {
  conflicts <- conflicted_scout()
  conflicts <- conflicts[order(as.character(names(conflicts)))]
  list(
    active = conflicted_active(),
    attach = "library(conflicted)",
    conflicts = unname(Map(
      function(name, packages) {
        packages <- as.character(packages)
        list(
          name = name,
          packages = I(packages),
          declarations = I(vapply(
            packages,
            declaration,
            character(1),
            name = name,
            USE.NAMES = FALSE
          ))
        )
      },
      names(conflicts),
      conflicts
    )),
    resolved = resolved_state()
  )
}

resolved_state <- function() {
  resolved <- conflicted_resolved()
  unname(Map(
    function(name, packages) {
      list(
        name = name,
        package = packages[[1]],
        others = I(packages[-1])
      )
    },
    names(resolved),
    resolved
  ))
}

# The code that declares a preference, as written in a notebook:
# `conflicted::conflicts_prefer(dplyr::filter)`, with backticks where the
# name needs them, as for `%>%`.
declaration <- function(package, name) {
  call <- call(
    "::",
    as.symbol("conflicted"),
    as.symbol("conflicts_prefer")
  )
  fun <- call("::", as.symbol(package), as.symbol(name))
  paste(deparse(as.call(list(call, fun)), backtick = TRUE), collapse = "")
}

# What changes when the conflicts may change: the search path, which
# functions of `.conflicts` conflicted still disambiguates, and what it chose
# for the others. It binds each conflicting function there, as an active
# binding while the conflict is unresolved and as the chosen function once a
# preference resolves it. The preference can change for another package.
#
# Comparing it is much cheaper than conflict_scout(), which reads every
# attached package: it runs after each top-level expression.
conflicts_fingerprint <- function() {
  search <- search()
  if (!".conflicts" %in% search) {
    return(list(search = search))
  }
  env <- as.environment(".conflicts")
  names <- sort(ls(env, all.names = TRUE))
  active <- vapply(names, bindingIsActive, logical(1), env = env)
  list(
    search = search,
    unresolved = names[active],
    resolved = conflicted_resolved()
  )
}
