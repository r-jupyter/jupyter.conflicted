# jupyter.conflicted <img src="man/figures/logo.png" align="right" height="139" alt="" />

An R package that brings [conflicted](https://conflicted.r-lib.org/) to
notebooks of the [xeus-r](https://github.com/jupyter-xeus/xeus-r) kernel.
Conflicts, such as `filter()` with both dplyr and stats attached, show in a
sidebar before you run into them, and you resolve them with a click.

> **An experiment**, not released, for xeus-r 1.0.0. Its design and open
> questions are in
> [r-jupyter/roadmap#19](https://github.com/r-jupyter/roadmap/issues/19).

You need both:

- **jupyter.conflicted**, this R package, where the kernel runs;
- [**jupyterlab-r-conflicted**](https://github.com/r-jupyter/jupyterlab-r-conflicted),
  the JupyterLab extension that shows the conflicts.

## Usage

```r
library(jupyter.conflicted)
library(dplyr)
library(conflicted)
```

The explorer, in JupyterLab's left area, lists `filter()` and `lag()`, each
with its packages. For each, choose:

- **Declare**: writes `conflicted::conflicts_prefer(dplyr::filter)` in the
  notebook, after `library(conflicted)`, and runs that cell only. The
  notebook keeps the choice, and runs again from the top.
- **Session**: prefers it in the kernel only, until it restarts.

The explorer then lists it as resolved, with the package chosen.

Until `library(conflicted)`, conflicts don't error: R uses the first
package, which masks the others. The explorer then shows what masks what,
in place of the text `library()` prints, and offers to attach conflicted.
jupyter.conflicted never attaches it for you.

When a cell fails because a function is ambiguous, the choice shows in the
cell's output, in place of the error, with the title of each package's help
page: **Use dplyr** declares it in the notebook, above the cell, and **Session
only** prefers it in the kernel. Then a button runs the cell again.

New conflicts and masks are also announced with a notification, through
[jupyter.notifications](https://github.com/r-jupyter/jupyter.notifications)
when it is installed.

[Conflicts in JupyterLab](https://r-jupyter.github.io/jupyter.conflicted/articles/conflicts.html)
shows all of this, with screenshots, and how to try it.

## How it works

conflicted decides what a conflict is. jupyter.conflicted only reports it,
and sends choices back, through conflicted's exported functions:

- **The conflicts** are those of `conflict_scout()`, sent over a comm through
  [hera](https://github.com/r-jupyter/hera), as described in
  [PROTOCOL.md](PROTOCOL.md).
- **After each top-level expression**, a task callback compares the search
  path and the functions that conflicted still disambiguates with what it
  last saw. Only when they changed does it call `conflict_scout()`, and send
  the state if it changed.
- **A choice from the frontend** runs `conflicts_prefer()`, only for a
  conflict that `conflict_scout()` reports and one of its packages: the
  frontend can't make R run anything else.
- **library()'s masking report** is turned off with R's own option,
  `options(conflicts.policy = list(warn = FALSE))`, while a frontend shows
  conflicts: `library(warn.conflicts = TRUE)` still reports them. The option
  is set only if you haven't set it, and restored when the package unloads.
- **The choice in place of the error** comes from a handler of uncaught
  errors, registered with `hera::on_uncaught_error()`: the kernel calls it
  before the stack unwinds, and before it reports the error. A frame of the
  stack whose function is one of the active bindings conflicted attaches in
  `.conflicts` names the ambiguous function: nothing parses the error's
  message. Kernels without that capability show the error alone.
- **Frontends that connect later**, and say they speak the protocol through
  [jupyterlab-frontend-capabilities](https://github.com/r-jupyter/jupyterlab-frontend-capabilities),
  get the state again.

Neither xeus-r nor hera knows about conflicted.

## Limitations

- **Whether conflicted is in use** is read from the search path: conflicted
  attaches an environment named `.conflicts`, and has no exported function
  to ask. The fingerprint reads that environment's bindings too.
- **The error is recognised by its stack**, as conflicted's error has no
  class or fields of its own. A class with the function and its packages
  would make that direct.
- **The choice in place of the error needs a recent xeus-r**, with the
  `uncaught_error` capability
  ([jupyter-xeus/xeus-r#359](https://github.com/jupyter-xeus/xeus-r/pull/359)).

These are for upstream issues, listed in
[r-jupyter/roadmap#19](https://github.com/r-jupyter/roadmap/issues/19).

## License

MIT, see [LICENSE.md](LICENSE.md).
