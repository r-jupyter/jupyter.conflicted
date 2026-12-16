# jupyter.conflicted

An R package that brings [conflicted](https://conflicted.r-lib.org/) to
notebooks of the [xeus-r](https://github.com/jupyter-xeus/xeus-r) kernel.
Conflicts, such as `filter()` with both dplyr and stats attached, are listed
in a sidebar before you run into them, and resolved with a click.

> [!NOTE]
> This repository holds the anticipated design. There is no code yet. The
> design and its open questions are in
> [r-jupyter/roadmap#19](https://github.com/r-jupyter/roadmap/issues/19).

You need both:

- **jupyter.conflicted**, this R package, where the kernel runs;
- [**jupyterlab-r-conflicted**](https://github.com/r-jupyter/jupyterlab-r-conflicted),
  the JupyterLab extension that shows the conflicts.

## Anticipated design

conflicted decides what a conflict is. jupyter.conflicted only reports it
and sends choices back, through conflicted's exported functions:

- **Reports the unresolved conflicts** from `conflict_scout()`, over a comm
  through [hera](https://github.com/r-jupyter/hera).
- **Refreshes after each cell,** when the search path or the conflicts have
  changed, as packages are attached and preferences declared.
- **Resolves a conflict** the user chooses in the frontend with
  `conflicts_prefer()`, the same call one would write in the notebook.
- **Leaves conflicted's behaviour alone.** It imports conflicted, but never
  attaches it: until you call `library(conflicted)`, there are no conflicts
  to show.
- **Declares itself** as a feature of
  [`jupyter`](https://github.com/r-jupyter/jupyter), with the
  `Config/jupyter/*` fields.

Neither xeus-r nor hera knows about conflicted. What they are missing, and
what conflicted could expose, such as a class for its ambiguity error, is
listed in [r-jupyter/roadmap#19](https://github.com/r-jupyter/roadmap/issues/19).

## License

MIT, see [LICENSE.md](LICENSE.md).
