.onLoad <- function(libname, pkgname) {
  explorer_start()
}

.onUnload <- function(libpath) {
  explorer_stop()
}
