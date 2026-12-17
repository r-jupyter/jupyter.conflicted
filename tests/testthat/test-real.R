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
    list(
      before = vapply(before$conflicts, `[[`, "", "name"),
      changed = !identical(fingerprint, ns$conflicts_fingerprint()),
      after = vapply(ns$conflicts_state()$conflicts, `[[`, "", "name"),
      works = nrow(filter(mtcars, cyl == 4)),
      ambiguous = ambiguous
    )
  })
  expect_true("filter" %in% result$before)
  expect_true(result$changed)
  expect_false("filter" %in% result$after)
  expect_identical(result$works, 11L)
  expect_identical(result$ambiguous, "filter")
})
