# AGENTS.md

Instructions for coding agents and contributors.

## What this is

The R package `jupyter.conflicted`: the conflicts of
[conflicted](https://conflicted.r-lib.org/), sent to Jupyter frontends and
resolved from them, through the
[xeus-r](https://github.com/jupyter-xeus/xeus-r) kernel. The JupyterLab
extension
[jupyterlab-r-conflicted](https://github.com/r-jupyter/jupyterlab-r-conflicted)
shows them.

- `R/state.R`: the state, from conflicted's exported functions, and the
  fingerprint that tells when it may have changed.
- `R/explorer.R`: the comm, the task callback that refreshes it, and the
  frontend's requests.
- `R/policy.R`: turns off library()'s masking report while a frontend
  shows conflicts.
- `R/notify.R`: new conflicts, as notifications, with jupyter.notifications.
- `R/ambiguity.R`: the choice in the cell's output, from a handler of
  uncaught errors (`hera::on_uncaught_error()`).
- `PROTOCOL.md`: the protocol between R and frontends.
- `_pkgdown.yml` and `vignettes/articles/`: the website, with the look of
  [jupyter.pkgdown](https://github.com/r-jupyter/jupyter.pkgdown). The
  screenshots are copies of those in jupyterlab-r-conflicted's `docs/`, where
  `pixi run media` takes them: copy them again when they change.

## Build and check

```r
devtools::document()
devtools::test()
devtools::check()
```

Format with [Air](https://posit-dev.github.io/air/) (`air format .`); CI
checks it.

## Invariants

- conflicted decides what a conflict is, and how it is resolved: use its
  exported functions, never its internals, and don't parse its messages.
  What we need from it and it doesn't export is for upstream issues
  (r-jupyter/roadmap#19).
- Never attach conflicted: attaching it changes `library()`, `require()`,
  `?` and `help()`. Until the user attaches it, there are no conflicts to
  show.
- A frontend request runs only `conflicts_prefer()`, with a function and a
  package that `conflict_scout()` reports: never code from the frontend.
- The task callback never fails and never prints: it runs after every
  top-level expression of the user. Keep it cheap: compare the fingerprint
  before calling `conflict_scout()`.
- `PROTOCOL.md` is the contract with frontend extensions, released
  separately. A change that an older side would misunderstand gets a new
  version (`conflicts_protocol_version`), and PROTOCOL.md changes first.
- The package uses the kernel only through
  [hera](https://github.com/r-jupyter/hera)'s exported functions. Tests use
  `hera::local_mock_kernel()`, and mock conflicted's state; tests with
  conflicted itself run in another process (callr).
- Options are R's and the user's: set `conflicts.policy` only when the user
  hasn't, and restore it when the package unloads. Never set `error`.
- It must load and work outside a kernel.
- `R (>= 4.6.0)` in DESCRIPTION and the oldest R in
  `.github/workflows/R-CMD-check.yaml` change together.
