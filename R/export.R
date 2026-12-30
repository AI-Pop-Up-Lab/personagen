#' Export personae with the complete text of selected articles
#'
#' Text fields are ordinary CSV strings. Nested fields such as cell,
#' settings, media_diet and news use JSON. Read news with
#' `jsonlite::fromJSON(row$news)` and inspect its articles component.
#'
#' @param x One persona or the result of [generate_personas()].
#' @param file Destination CSV path.
#' @return The file path, invisibly.
#' @examples
#' p <- generate_persona(data.frame(id = 4), list(bio("I teach maths.")))
#' path <- tempfile(fileext = ".csv")
#' write_personas(p, path)
#' read.csv(path)$system_prompt
#' @export
write_personas <- function(x, file) {
  if (inherits(x, "persona")) x <- list(x)
  stopifnot(length(x) > 0L, all(vapply(x, inherits, logical(1), "persona")))
  fields <- names(x[[1]])
  if (!all(vapply(x, function(p) identical(names(p), fields), logical(1)))) {
    stop("Export personae with the same fields together.")
  }
  missing <- vapply(x, function(p) any(needs_text(p$news$articles)), logical(1))
  if (any(missing)) {
    stop("Missing article text for row ", which(missing)[1], ". Run fetch_news() before export.")
  }
  out <- file(file, "wt", encoding = "UTF-8")
  on.exit(close(out))
  for (i in seq_along(x)) {
    row <- as.data.frame(x[[i]])
    utils::write.table(row, out, sep = ",", qmethod = "double",
                       col.names = i == 1L, row.names = FALSE)
  }
  invisible(file)
}

#' @export
as.data.frame.persona <- function(x, row.names = NULL, optional = FALSE, ...) {
  fields <- lapply(names(x), function(name) {
    value <- x[[name]]
    if (name == "date") return(as.character(value))
    if (name == "id") return(value)
    if (is.character(value) && length(value) == 1L && name != "media_diet") return(value)
    if (name == "media_diet") value <- I(value)
    as.character(jsonlite::toJSON(value, auto_unbox = TRUE, na = "null", digits = NA))
  })
  names(fields) <- names(x)
  as.data.frame(fields, stringsAsFactors = FALSE, check.names = FALSE)
}
