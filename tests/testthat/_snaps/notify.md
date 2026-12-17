# new conflicts are said by package

    Code
      new_conflicts_text(previous, state)
    Output
      [1] "filter(): in dplyr and stats. select(): in MASS and dplyr. union(): in dplyr, lubridate and base."
    Code
      new_conflicts_text(list(), modifyList(state, list(active = FALSE)))
    Output
      [1] "dplyr masks filter() and lag() from stats. MASS masks select() from dplyr. dplyr masks union() from lubridate and base."

