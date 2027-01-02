#' Write one persona per JSON Lines record
#'
#' JSON Lines schema 1.0 keeps demographics, profile, biography, event memories,
#' media diet, news exposure and settings separate. Omitted modules have no
#' field. Custom results live under `custom`. The assembled prompt stays in R.
#' The array `event_memories.event_ids` identifies assigned evidence, which
#' may differ from recalled events. Supplied memories have null IDs.
#'
#' @param x One persona or the result of [generate_personas()].
#' @param file Destination path for UTF-8 JSON Lines. Use a .jsonl suffix.
#' @return The file path, invisibly.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' p <- generate_persona(data.frame(id = 4), list(bio("I teach maths.")))
#' path <- tempfile(fileext = ".jsonl")
#' write_personas(p, path)
#' jsonlite::fromJSON(readLines(path)[1])$biography
#' @export
write_personas <- function(x, file) {
  if (endsWith(tolower(file), ".csv")) {
    stop("PersonaGen writes JSON Lines only. Use a .jsonl filename.")
  }
  if (inherits(x, "persona")) x <- list(x)
  stopifnot(length(x) > 0L, all(vapply(x, inherits, logical(1), "persona")))
  missing <- vapply(x, function(p) any(needs_text(p[["news"]]$articles)), logical(1))
  if (any(missing)) {
    stop("Missing article text for row ", which(missing)[1], ". Run fetch_news() before export.")
  }
  out <- file(file, "wt", encoding = "UTF-8")
  on.exit(close(out))
  for (p in x) {
    line <- jsonlite::toJSON(persona_record(p), auto_unbox = TRUE, na = "null",
                             null = "null", digits = NA, rownames = FALSE)
    writeLines(line, out)
  }
  invisible(file)
}

# Translate the internal R names at the export boundary. Keep singleton
# collections as arrays so readers can use the same schema for every person.
persona_record <- function(p) {
  record <- list(schema_version = "1.0", id = p$id, date = as.character(p$date),
                 demographics = as.list(p$cell))
  modules <- unname(p$settings$modules)
  if ("profile" %in% modules) record$profile <- p$profile
  if ("bio" %in% modules) record$biography <- p$bio
  if ("salient_events" %in% modules) {
    ids <- p[["event_ids"]]
    record$event_memories <- list(event_ids = if (!is.null(ids)) I(ids),
                                  text = p$salient_events)
  }
  if ("media_diet" %in% modules) record$media_diet <- I(unname(p$media_diet))
  if ("news" %in% modules) {
    news <- p$news
    record$news_exposure <- list(daily_minutes = news$minutes, status = news$status,
                                 eligible = news$eligible, articles = news$articles)
  }
  custom <- setdiff(modules, c("profile", "bio", "salient_events", "media_diet", "news"))
  if (length(custom)) record$custom <- p[custom]
  record$settings <- p$settings
  record$settings$modules <- I(modules)
  record
}
