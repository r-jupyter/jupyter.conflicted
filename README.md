# jupyter.conflicted

An R package that brings [conflicted](https://conflicted.r-lib.org/) to
notebooks of the [xeus-r](https://github.com/jupyter-xeus/xeus-r) kernel.
Conflicts, such as `filter()` with both dplyr and stats attached, show in a
sidebar before you run into them, and you resolve them with a click.

> [!NOTE]
> An experiment, not released, for xeus-r 1.0.0. Its design and open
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
  notebook, above the active cell, and runs that cell only. The notebook
  keeps the choice, and runs again from the top.
- **Session**: prefers it in the kernel only, until it restarts.

Until `library(conflicted)`, conflicts don't error, and the explorer says
that conflicted isn't attached. jupyter.conflicted never attaches it for
you.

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
- **Frontends that connect later**, and say they speak the protocol through
  [jupyterlab-frontend-capabilities](https://github.com/r-jupyter/jupyterlab-frontend-capabilities),
  get the state again.

Neither xeus-r nor hera knows about conflicted.

## Limitations

- **Whether conflicted is in use** is read from the search path: conflicted
  attaches an environment named `.conflicts`, and has no exported function
  to ask. The fingerprint reads that environment's bindings too.
- **Errors aren't actionable yet.** conflicted's ambiguity error has no class
  or fields of its own, so resolving a conflict from the error needs
  conflicted to expose them first.

Both are for upstream issues, listed in
[r-jupyter/roadmap#19](https://github.com/r-jupyter/roadmap/issues/19).

## License

MIT, see [LICENSE.md](LICENSE.md).
