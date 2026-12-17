# With conflicted itself, in a separate R process: attaching conflicted would
# change library() and help() for the other tests.
test_that("conflicted's own conflicts are reported and resolved", {
  skip_if_not_installed("callr")
  skip_if_not_installed("dplyr")
  result <- callr::r(function() {
    library(conflicted)
    library(dplyr, warn.conflicts = FALSE)
    ns <- asNamespace("jupyter.conflicted")
    # The frames of conflicted's error name the ambiguous function.
    frames <- NULL
    try(
      withCallingHandlers(
        filter(mtcars, cyl == 4),
        error = function(cnd) {
          frames <<- lapply(seq_len(sys.nframe() - 1L), sys.function)
        }
      ),
      silent = TRUE
    )
    ambiguous <- ns$ambiguity_name(frames)
    before <- ns$conflicts_state()
    fingerprint <- ns$conflicts_fingerprint()
    ns$conflicts_prefer_checked("filter", "dplyr")
    resolved <- ns$conflicts_state()$resolved
    works <- nrow(filter(mtcars, cyl == 4))
    # Changing the preference changes what is sent.
    chosen <- ns$conflicts_fingerprint()
    conflicts_prefer(stats::filter, .quiet = TRUE)
    list(
      unresolved = before$resolved,
      resolved = resolved,
      rechanged = !identical(chosen, ns$conflicts_fingerprint()),
      switched = ns$conflicts_state()$resolved[[1]]$package,
      before = vapply(before$conflicts, `[[`, "", "name"),
      changed = !identical(fingerprint, ns$conflicts_fingerprint()),
      after = vapply(ns$conflicts_state()$conflicts, `[[`, "", "name"),
      works = works,
      ambiguous = ambiguous
    )
  })
  expect_true("filter" %in% result$before)
  expect_true(result$changed)
  expect_false("filter" %in% result$after)
  expect_identical(result$works, 11L)
  # library() and help(), which conflicted replaces, aren't among them.
  expect_identical(result$unresolved, list())
  expect_identical(
    result$resolved,
    list(list(name = "filter", package = "dplyr", others = I("stats")))
  )
  expect_true(result$rechanged)
  expect_identical(result$switched, "stats")
  expect_identical(result$ambiguous, "filter")
})
