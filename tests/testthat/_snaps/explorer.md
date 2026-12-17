# loading opens a comm with the state

    Code
      str(sent[[1]]$data)
    Output
      List of 5
       $ version  : int 1
       $ active   : logi TRUE
       $ attach   : chr "library(conflicted)"
       $ conflicts:List of 1
        ..$ :List of 3
        .. ..$ name        : chr "filter"
        .. ..$ packages    :List of 2
        .. .. ..$ : chr "dplyr"
        .. .. ..$ : chr "stats"
        .. ..$ declarations:List of 2
        .. .. ..$ : chr "conflicted::conflicts_prefer(dplyr::filter)"
        .. .. ..$ : chr "conflicted::conflicts_prefer(stats::filter)"
       $ resolved : list()

# only a reported conflict, and one of its packages, can be chosen

    Code
      conflicts_prefer_checked("filter", "MASS")
    Condition
      Error in `conflicts_prefer_checked()`:
      ! MASS is not one of the packages of `filter()`.
    Code
      conflicts_prefer_checked("system", "base")
    Condition
      Error in `conflicts_prefer_checked()`:
      ! `system()` is not an unresolved conflict.
    Code
      conflicts_prefer_checked(1, "dplyr")
    Condition
      Error in `conflicts_prefer_checked()`:
      ! `name` and `package` must be strings.

