library(personagen)

cells <- data.frame(age = c(42, 62), race = "White", gender = "Woman",
                    state = c("Oregon", "Ohio"), education_level = "College",
                    past_vote = "Democratic")
day <- as.Date("2026-08-31")
events <- data.frame(date = day + c(-1, -3, -2, 1),
                     state = c("US", "Oregon", "Ohio", "US"),
                     text = c("National", "West", "East", "Future"))
pool <- data.frame(date = day + c(-1, 1, -2, -1, -2),
                   publisher = c(rep("cnn.com", 4), "other.org"),
                   url = c("a", "b", "c", "a", "d"),
                   text = c('A "quote"\nand a second line', "Late", NA, "Copy", "Other"))

offline <- function(module, prompt, system, documents) {
  switch(module,
    bio = {
      stopifnot(grepl("2024 House of Representatives vote: Democratic", prompt),
                grepl("You voted Democratic in the 2024", prompt), is.null(system))
      "I work in a library."
    },
    salient_events = {
      stopifnot(length(documents) == 2, documents[[1]]$text == "National",
                grepl("2026-08-31", prompt))
      documents[[2]]$text
    },
    media_diet = "['cnn.com', 'aol.com', 'forbes.com', 'yahoo.com', 'nypost.com']"
  )
}
rule <- function(m, n) min(round(m / 4), n)
steps <- jonaitis2026(events, pool, rule)
steps[[5]] <- news_exposure(pool, rule, 15)
a <- generate_personas(cells, steps, day, offline, seed = 12)
b <- generate_personas(cells, steps, day, offline, workers = 2, seed = 12)
stopifnot(identical(a, b), a[[1]]$salient_events == "West",
          a[[2]]$salient_events == "East", a[[1]]$news$eligible == 1,
          !grepl("quote", as_system_prompt(a[[1]])))
path <- tempfile()
write_personas(a, path)
rows <- read.csv(path)
stopifnot(nrow(rows) == 2, rows$system_prompt[1] == as_system_prompt(a[[1]]),
          rows$article_1_text[1] == pool$text[1])

empty <- list(media_diet("absent.org"), news_exposure(pool, rule, 0))
failure <- tryCatch(generate_persona(cells[1, ], empty, day), error = conditionMessage)
stopifnot(grepl("Row 1, news: no_match", failure), grepl("absent.org", failure),
          grepl("2026-08-25 through 2026-08-31", failure))
cache <- tempfile()
first <- generate_personas(cells, steps, day, offline, seed = 1, checkpoint = cache)
again <- generate_personas(cells, steps, day, function(...) stop("called"),
                           seed = 1, checkpoint = cache)
stopifnot(identical(first, again))
fails <- function(expr) inherits(try(expr, silent = TRUE), "try-error")
stopifnot(fails(generate_personas(cells, list(bio()))),
          fails(generate_personas(cells, list(bio("x"), bio("y")))),
          fails(generate_personas(cells, steps, day, function(...) "bad output")),
          fails(generate_personas(cells, steps, day + 1, offline, seed = 1, checkpoint = cache)))

if (requireNamespace("newsdragger", quietly = TRUE)) {
  example <- newsdragger::news_example
  stories <- example$inventory$articles
  pages <- example$sample$pages
  stories$date <- example$inventory$day
  stories$text <- pages$text[match(stories$url, pages$url)]
  sources <- unique(stories$publisher)
  steps <- list(media_diet(sources), news_exposure(stories, rule, 120))
  p <- generate_persona(cells[1, ], steps, day)
  stopifnot(setequal(p$news$articles$text, pages$text))
}

inventory <- pool[1, c("date", "publisher", "url")]
steps <- list(media_diet("cnn.com"), news_exposure(inventory, rule, 10))
readers <- generate_personas(cells, steps, day)
stopifnot(fails(write_personas(readers, tempfile())))
readers <- fetch_news(readers, function(urls) {
  stopifnot(identical(urls, "a"))
  "One shared story"
})
stopifnot(readers[[2]]$news$articles$text == "One shared story")
write_personas(readers, tempfile())

week <- data.frame(date = day + (-7:1), publisher = "cnn.com",
                   url = letters[1:9], text = "Story")
exposure <- function(minutes, publisher = "cnn.com") {
  steps <- list(media_diet(publisher),
                news_exposure(week, minutes = minutes))
  generate_persona(cells[1, ], steps, day)$news
}
stopifnot(setequal(exposure(120)$articles$url, letters[2:8]),
          nrow(exposure(0)$articles) == 1L,
          nrow(exposure(10)$articles) == 2L,
          nrow(exposure(15)$articles) == 4L)

for (vote in c("Democratic", "Republican", "Did not vote")) {
  row <- cells[1, ]
  row$past_vote <- vote
  p <- generate_persona(row, list(stratification_cell(), bio()), day,
                        client = function(module, prompt, ...) prompt)
  anchor <- if (vote == "Did not vote") "You did not vote" else paste("You voted", vote)
  stopifnot(grepl(paste(anchor, "in the 2024 House of Representatives election."), p$bio,
                  fixed = TRUE), !grepl("You voted Did", p$bio))
}
reason <- function(data) {
  steps <- list(media_diet("cnn.com"), news_exposure(data))
  error <- tryCatch(generate_persona(cells[1, ], steps, day), error = conditionMessage)
  sub(".*no_match [(]([a-z_]+)[)].*", "\\1", error)
}
stopifnot(reason(pool[0, ]) == "empty_inventory",
          reason(pool[5, ]) == "no_publisher",
          reason(pool[2, ]) == "outside_window",
          reason(pool[3, ]) == "missing_text")

# A failed batch must not start any subsequent rows.
cache <- tempfile()
diet <- persona_module("media_diet", function(p) if (p$id == 1) "absent.org" else "cnn.com")
bad <- list(diet, news_exposure(pool))
stopifnot(fails(generate_personas(cells[c(1, 2, 1), ], bad, day, workers = 2,
                                  checkpoint = cache, seed = 12)),
          !file.exists(file.path(cache, "3.rds")))

# Joining text for a model must leave every component accessible downstream.
stopifnot(identical(rows$cell_state, cells$state), all(rows$bio == "I work in a library."),
          all(rows$media_diet_5 == "nypost.com"), all(rows$news_minutes == 15),
          identical(rows$salient_events, c("West", "East")),
          all(grepl(rows$profile[1], rows$system_prompt[1], fixed = TRUE)))
mixed <- generate_personas(cells, list(media_diet("cnn.com"),
  news_exposure(week, minutes = 15)), day)
mixed[[1]]$news$articles <- mixed[[1]]$news$articles[1, ]
write_personas(mixed, path)
wide <- read.csv(path, na.strings = "")
stopifnot(identical(wide$news_count, c(1L, 4L)), is.na(wide$article_4_text[1]),
          wide$article_4_text[2] == "Story")

# A different survey can choose its own labels, geography and sources.
survey <- data.frame(id = 18, language = "Dutch", area = "NL-ZH", past_vote = "private")
wiki <- data.frame(country = c("NL", "NL", "NL", "US", "NL", "NL", "NL"),
                   region = c(NA, "NL-ZH", "NL-UT", NA, NA, NA, NA),
                   event_id = letters[c(1:6, 1)], text = LETTERS[1:7],
                   date = day - 1, end_date = day + c(-1, 0, 0, 0, 1, -1, -1),
                   precision = c(rep("day", 4), "range", "month", "day"))
domains <- paste0(letters[1:5], ".example")
client <- function(module, prompt, system, documents) {
  stopifnot(!grepl("private|House of Representatives|United States", paste(prompt, system)))
  if (module == "bio") stopifnot(grepl("Language: Dutch", prompt))
  if (module == "media_diet") return(as.character(jsonlite::toJSON(domains)))
  if (module == "salient_events") {
    stopifnot(identical(vapply(documents, function(d) d$id, ""), c("a", "b")))
  }
  "Offline response"
}
run <- function(events) {
  articles <- transform(pool, publisher = domains[1])
  steps <- jonaitis2026(events, articles, country = "Netherlands", country_code = "NL",
                       fields = c(Language = "language"), region_field = "area",
                       publishers = domains)
  generate_persona(survey, steps, day, client, seed = 42)
}
person <- run(list(events = wiki))
stopifnot(identical(person$media_diet, domains), as.data.frame(person)$cell_id == 18)
if (requireNamespace("newsdragger", quietly = TRUE)) {
  path <- tempfile(fileext = ".jsonl")
  newsdragger::write_wiki_events(wiki, path)
  stopifnot(identical(person, run(path)), identical(person, run(list(events = path))))
  snapshot <- readRDS(system.file("wiki", "events-2025.rds", package = "newsdragger"))
  steps <- list(stratification_cell(), bio("I live here."), salient_events(snapshot))
  check_snapshot <- function(module, prompt, system, documents) {
    stopifnot(all(vapply(documents, function(d) d$id %in%
      snapshot$event_id[snapshot$region %in% "US-SC"], logical(1))))
    "A local event."
  }
  generate_persona(data.frame(state = "South Carolina"), steps, day, check_snapshot)
}
