#' Write one persona per JSON Lines record or CSV row
#'
#' JSON Lines schema 1.0 keeps demographics, profile, biography, event memories,
#' media diet, news exposure and settings separate. Omitted modules have no
#' field. Custom results live under `custom`. The assembled prompt stays in R.
#' The array `event_memories.event_ids` identifies assigned evidence, which
#' may differ from recalled events. Supplied memories have null IDs.
#'
#' CSV prefixes input columns with `cell_` and keeps module names. Outlets
#' and articles are numbered in draw order. Shorter rows have blank trailing
#' fields. Settings, event IDs and structured custom values use JSON.
#'
#' @param x One persona or the result of [generate_personas()].
#' @param file Destination path. A .csv suffix selects CSV by default.
#' @param format Either "jsonl" (default for all other paths) or "csv".
#' @return The file path, invisibly.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' p <- generate_persona(data.frame(id = 4), list(bio("I teach maths.")))
#' path <- tempfile(fileext = ".jsonl")
#' write_personas(p, path)
#' jsonlite::fromJSON(readLines(path)[1])$biography
#' write_personas(p, tempfile(fileext = ".csv"))
#' @export
write_personas <- function(x, file, format = NULL) {
  if (is.null(format)) format <- if (endsWith(tolower(file), ".csv")) "csv" else "jsonl"
  format <- match.arg(format, c("jsonl", "csv"))
  if (inherits(x, "persona")) x <- list(x)
  stopifnot(length(x) > 0L, all(vapply(x, inherits, logical(1), "persona")))
  missing <- vapply(x, function(p) any(needs_text(p[["news"]]$articles)), logical(1))
  if (any(missing)) {
    stop("Missing article text for row ", which(missing)[1], ". Run fetch_news() before export.")
  }
  if (format == "jsonl") {
    out <- file(file, "wt", encoding = "UTF-8")
    on.exit(close(out))
    for (p in x) {
      line <- jsonlite::toJSON(persona_record(p), auto_unbox = TRUE, na = "null",
                               null = "null", digits = NA, rownames = FALSE)
      writeLines(line, out)
    }
    return(invisible(file))
  }
  fields <- names(x[[1]])
  if (!all(vapply(x, function(p) identical(names(p), fields), logical(1)))) {
    stop("Export personae with the same fields together.")
  }
  # Find the union before opening the file, then stream one row at a time.
  columns <- unique(unlist(lapply(x, function(p) names(persona_fields(p))), use.names = FALSE))
  out <- file(file, "wt", encoding = "UTF-8")
  on.exit(close(out))
  for (i in seq_along(x)) {
    row <- as.data.frame(x[[i]])
    for (field in setdiff(columns, names(row))) row[[field]] <- NA
    utils::write.table(row[columns], out, sep = ",", qmethod = "double", na = "",
                       col.names = i == 1L, row.names = FALSE)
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

persona_fields <- function(p) {
  cell <- as.list(p$cell)
  names(cell) <- paste0("cell_", names(cell))
  fields <- c(list(id = p$id, date = as.character(p$date)), cell)
  if (!is.null(p[["event_ids"]])) {
    fields$event_count <- length(p$event_ids)
    fields$event_ids <- as.character(jsonlite::toJSON(p$event_ids))
  }
  for (name in p$settings$modules) {
    value <- p[[name]]
    if (name == "media_diet") {
      outlets <- as.list(value)
      names(outlets) <- paste0("media_diet_", seq_along(value))
      fields <- c(fields, outlets)
    } else if (name == "news") {
      articles <- value$articles
      fields <- c(fields, list(news_status = value$status, news_minutes = value$minutes,
                              news_eligible = value$eligible, news_count = nrow(articles)))
      for (i in seq_len(nrow(articles))) {
        story <- as.list(articles[i, , drop = FALSE])
        names(story) <- paste0("article_", i, "_", names(story))
        fields <- c(fields, story)
      }
    } else {
      fields <- c(fields, p[name])
    }
  }
  fields <- c(fields, p["settings"])
  if (anyDuplicated(names(fields))) stop("A module name conflicts with a CSV column.")
  fields
}

#' @export
as.data.frame.persona <- function(x, row.names = NULL, optional = FALSE, ...) {
  fields <- lapply(persona_fields(x), function(value) {
    if (is.atomic(value) && length(value) == 1L && is.null(dim(value))) return(unname(value))
    as.character(jsonlite::toJSON(value, auto_unbox = TRUE, na = "null", digits = NA))
  })
  as.data.frame(fields, stringsAsFactors = FALSE, check.names = FALSE, row.names = row.names)
}
