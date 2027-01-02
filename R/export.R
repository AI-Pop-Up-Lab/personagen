#' Write one CSV row per persona
#'
#' Input columns have a `cell_` prefix. Text modules keep their own names,
#' even when included in `system_prompt`. Outlets and article rows are
#' numbered in draw order. Shorter rows have blank trailing fields.
#' Settings and structured custom module results use JSON.
#'
#' @param x One persona or the result of [generate_personas()].
#' @param file Destination CSV path.
#' @return The file path, invisibly.
#' @examples
#' p <- generate_persona(data.frame(id = 4), list(bio("I teach maths.")))
#' path <- tempfile(fileext = ".csv")
#' write_personas(p, path)
#' read.csv(path)$bio
#' @export
write_personas <- function(x, file) {
  if (inherits(x, "persona")) x <- list(x)
  stopifnot(length(x) > 0L, all(vapply(x, inherits, logical(1), "persona")))
  fields <- names(x[[1]])
  if (!all(vapply(x, function(p) identical(names(p), fields), logical(1)))) {
    stop("Export personae with the same fields together.")
  }
  missing <- vapply(x, function(p) any(needs_text(p[["news"]]$articles)), logical(1))
  if (any(missing)) {
    stop("Missing article text for row ", which(missing)[1], ". Run fetch_news() before export.")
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

persona_fields <- function(p) {
  cell <- as.list(p$cell)
  names(cell) <- paste0("cell_", names(cell))
  fields <- c(list(id = p$id, date = as.character(p$date)), cell)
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
  fields <- c(fields, p[c("system_prompt", "settings")])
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
