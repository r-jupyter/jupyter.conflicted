#' jupyter.conflicted: conflicted's conflicts, in Jupyter
#'
#' Loaded in a xeus-r kernel, jupyter.conflicted sends the conflicts that
#' [conflicted](https://conflicted.r-lib.org/) would report to the Jupyter
#' frontend, after each top-level expression, and resolves those the user
#' chooses there with [conflicted::conflicts_prefer()]. In JupyterLab, the
#' [jupyterlab-r-conflicted](https://github.com/r-jupyter/jupyterlab-r-conflicted)
#' extension shows them in a sidebar.
#'
#' Conflicts are shown once conflicted is attached, with
#' `library(conflicted)`: before, they don't error. jupyter.conflicted never
#' attaches conflicted itself.
#'
#' Outside a kernel with comms, loading the package does nothing.
#'
#' @keywords internal
"_PACKAGE"
