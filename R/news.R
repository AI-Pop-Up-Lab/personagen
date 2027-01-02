#' Download a common pool of news stories
#'
#' Fetch each distinct eligible URL once. Review failures in the error
#' column. GDELT dates measure observation time in UTC. Live pages can
#' contain later revisions, so use archived text for strict historical work.
#'
#' @param days Dates of GDELT inventories, including the simulation date.
#' @param publishers Domains to keep. Defaults to the domains in the media diet prompt.
#' @param cache Directory for newsdragger GDELT archives.
#' @param backend Choose a newsdragger extractor or supply a function taking
#'   a URL vector and returning one article string per URL in order.
#'   With NULL, defer downloads until [fetch_news()].
#' @param country GDELT location filter passed to newsdragger.
#' @return Data frame with date, publisher, url, headline and optional text and retrieval
#'   metadata. Save this once and reuse across a sample.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' \dontrun{
#' pool <- news_pool(as.Date("2026-08-26"), backend = "xml2")
#' }
#' @export
news_pool <- function(days, publishers = NULL, cache = tempdir(),
                      backend = NULL, country = NULL) {
  if (!requireNamespace("newsdragger", quietly = TRUE)) {
    stop("Install AI-Pop-Up-Lab/newsdragger to download news.")
  }
  if (is.null(publishers)) {
    publishers <- default_publishers()
  }
  days <- sort(unique(as.Date(days)))
  stopifnot(length(days) > 0L)
  pool <- do.call(rbind, lapply(seq_along(days), function(i) {
    rows <- newsdragger::build_inventory(days[i], country, cache)$articles
    rows[rows$publisher %in% publishers, , drop = FALSE]
  }))
  pool <- pool[!duplicated(pool$url), , drop = FALSE]
  pool$date <- as.Date(substr(pool$archive_id, 1, 8), "%Y%m%d")
  if (is.null(backend)) return(pool)
  download_pool(pool, backend)
}

download_pool <- function(pool, backend) {
  if (is.function(backend)) {
    content <- backend(pool$url)
    stopifnot(is.character(content), length(content) == nrow(pool))
    pool$text <- content
    pool$error <- ifelse(is.na(content), "Extraction failed", NA_character_)
  } else {
    pages <- newsdragger::fetch_articles(pool, backend = backend)$pages
    index <- match(pool$url, pages$url)
    pool$text <- pages$text[index]
    pool$error <- pages$error[index]
  }
  pool
}

#' Retrieve selected stories once across all readers
#'
#' Use after drawing from an inventory without text. Existing text is
#' preserved. Retry failures by running the function again on its result.
#' Check each reader's news$articles$error before exporting.
#'
#' @inheritParams write_personas
#' @param backend A newsdragger backend or a function accepting a vector
#'   of URLs and returning text in that order.
#' @return The input personae with retrieved text and errors attached.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' inventory <- data.frame(date = "2026-08-25", publisher = "cnn.com",
#'                         url = "https://example.org/a")
#' steps <- list(media_diet("cnn.com"),
#'               news_exposure(inventory, function(m, n) n))
#' p <- generate_persona(data.frame(id = 1), steps, "2026-08-31")
#' fetch_news(p, function(urls) rep("Story", length(urls)))$news
#' @export
fetch_news <- function(x, backend = "trafilatura") {
  single <- inherits(x, "persona")
  people <- if (single) list(x) else x
  pending <- lapply(people, function(p) {
    a <- p$news$articles
    a$url[needs_text(a)]
  })
  urls <- unique(unlist(pending, use.names = FALSE))
  if (!length(urls)) return(x)
  pages <- download_pool(data.frame(url = urls), backend)
  for (i in which(lengths(pending) > 0L)) {
    a <- people[[i]]$news$articles
    rows <- needs_text(a)
    if (is.null(a$text)) a$text <- NA_character_
    if (is.null(a$error)) a$error <- NA_character_
    index <- match(a$url[rows], pages$url)
    a$text[rows] <- pages$text[index]
    a$error[rows] <- pages$error[index]
    people[[i]]$news$articles <- a
  }
  if (single) people[[1]] else people
}

needs_text <- function(a) {
  if (is.null(a)) return(logical())
  if (is.null(a$text)) return(rep(TRUE, nrow(a)))
  is.na(a$text) | !nzchar(trimws(a$text))
}

#' Draw a weekly reading budget and sample eligible articles
#'
#' Draw daily minutes once, uniformly from the integers 0 through 120.
#' Five reading days at 20 minutes per story give minutes / 4 weekly
#' articles. The default rounds ties to even, enforces a minimum of one
#' and caps at the number available. An empty eligible pool stops generation for review.
#' The window spans the survey date and six preceding calendar days.
#' Each distinct eligible URL has equal probability without replacement.
#'
#' @param articles Pool with date, publisher, url and optional text. When supplied,
#'   rows with missing or blank text are excluded.
#' @param count Function of daily minutes and available story count.
#' @param minutes Optional fixed daily minutes for a controlled comparison.
#' @return A module storing minutes, eligible count and selected article rows.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' pool <- data.frame(date = "2026-08-25", publisher = "cnn.com",
#'                    url = "https://example.org/a", text = "Local report.")
#' steps <- list(media_diet("cnn.com"),
#'               news_exposure(pool, function(m, n) min(m %/% 4, n), minutes = 20))
#' generate_persona(data.frame(id = 1), steps, "2026-08-31")$news
#' @export
news_exposure <- function(articles, count = weekly_count, minutes = NULL) {
  check_columns(articles, c("date", "publisher", "url"))
  stopifnot(is.data.frame(articles), is.function(count))
  if (!is.null(minutes)) check_count(minutes, 120)
  articles$date <- as.Date(as.character(articles$date))
  pool <- articles
  pool$url <- as.character(pool$url)
  if (!is.null(pool$text)) {
    pool$text <- as.character(pool$text)
  }
  missing_text <- if (is.null(pool$text)) rep(FALSE, nrow(pool)) else needs_text(pool)
  by_source <- split(seq_len(nrow(pool)), pool$publisher)
  persona_module("news", function(p) {
    daily <- if (is.null(minutes)) sample.int(121L, 1L) - 1L else minutes
    ids <- unlist(by_source[unique(p$media_diet)], use.names = FALSE)
    source_count <- length(ids)
    age <- as.integer(p$date - pool$date[ids])
    ids <- ids[age >= 0 & age < 7]
    week_count <- length(ids)
    ids <- ids[!missing_text[ids]]
    ids <- ids[!duplicated(pool$url[ids])]
    if (!length(ids)) {
      reason <- if (!nrow(pool)) {
        "empty_inventory"
      } else if (!source_count) {
        "no_publisher"
      } else if (!week_count) {
        "outside_window"
      } else {
        "missing_text"
      }
      stop("no_match (", reason, "). No eligible articles from ", p$date - 6,
           " through ", p$date, " for outlets [", paste(p$media_diet, collapse = ", "),
           "]. Review the inventory and media diet before resuming.")
    }
    size <- count(daily, length(ids))
    check_count(size, min(30, length(ids)))
    chosen <- ids[sample.int(length(ids), size)]
    status <- if (!size) "zero_budget" else "selected"
    list(status = status, minutes = daily, eligible = length(ids),
         articles = pool[chosen, , drop = FALSE])
  }, "media_diet")
}

weekly_count <- function(minutes, available) {
  min(available, max(1L, round(minutes * 5 / 20)))
}

check_count <- function(x, upper) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) ||
      x < 0 || x > upper || x != floor(x)) {
    stop("Expected an integer between 0 and ", upper, ".")
  }
}
