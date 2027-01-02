#' Build synthetic survey personae
#'
#' Start with [generate_persona()] for one row or [generate_personas()]
#' for a sample. Choose steps with [jonaitis2026()] or [persona_module()].
#' Export personas and full stories as JSON Lines or CSV with [write_personas()].
#'
#' @section Temporary event selection:
#' **Replace random event assignment with a validated retrieval model before
#' using it to study recall.** The current sampler ignores personal relevance.
#' See `vignette("event-selection", package = "personagen")`.
#'
#' @keywords internal
"_PACKAGE"
