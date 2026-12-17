# the choice is a MIME bundle, with text for other frontends

    Code
      str(bundle)
    Output
      List of 2
       $ text/plain                                         : chr "filter() is in dplyr and stats: choose one with conflicts_prefer()."
       $ application/vnd.r-jupyter.conflicted.ambiguity+json:List of 5
        ..$ version     : int 1
        ..$ name        : chr "filter"
        ..$ packages    : 'AsIs' chr [1:2] "dplyr" "stats"
        ..$ titles      : 'AsIs' chr [1:2] "dplyr" "stats"
        ..$ declarations: 'AsIs' chr [1:2] "conflicted::conflicts_prefer(dplyr::filter)" "conflicted::conflicts_prefer(stats::filter)"

