#' Build synthetic survey personae
#'
#' Start with [generate_persona()] for one row or [generate_personas()]
#' for a sample. Choose steps with [jonaitis2026()] or [persona_module()].
#' Export personas and full stories as JSON Lines with [write_personas()].
#'
#' @section Temporary event selection:
#' **Replace random event assignment with a validated retrieval model before
#' using it to study recall.** The current sampler ignores personal relevance.
#' See `vignette("v04-event-selection", package = "personagen")`.
#'
#' @section Citation:
#' Use `citation("personagen")` for the installed software version. For the
#' methodology adapted in [jonaitis2026()], also cite Jonaitis et al. (2026),
#' *Polling Without People*, \doi{10.1017/S1049096526103084}.
#'
#' @keywords internal
"_PACKAGE"
