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
  # The profile starts the biography request and later system messages.
  profile_message <- if (module == "bio") prompt else system
  stopifnot(startsWith(profile_message, "You are a respondent from a survey panel recruited via random-digit dialing (RDD)."),
            grepl("You have the following socio-demographic characteristics:",
                  profile_message, fixed = TRUE),
            !any(grepl("synthetic|for internal use only|Reflect your socio-demographic",
                       c(prompt, system), ignore.case = TRUE)),
            !grepl("**", prompt, fixed = TRUE))
  switch(module,
    bio = {
      stopifnot(!grepl("invent|Be realistic|mechanical restatement|determined separately",
                       prompt, ignore.case = TRUE),
                grepl("Describe yourself in your own words.", prompt, fixed = TRUE),
                grepl("How much do you trust institutions?", prompt, fixed = TRUE),
                grepl("This is a reflection of your internal thoughts, and will not be shown to anyone.",
                      prompt, fixed = TRUE),
                grepl("House of Representatives vote on November 5th 2024: Democratic", prompt),
                grepl("You voted Democratic in the House of Representatives election on November 5th 2024", prompt), is.null(system))
      "I work in a library."
    },
    salient_events = {
      stopifnot(length(documents) %in% 1:2,
                grepl("2026-08-31", prompt))
      paste(vapply(documents, function(d) d$text, ""), collapse = " ")
    },
    media_diet = "['cnn.com', 'aol.com', 'forbes.com', 'yahoo.com', 'nypost.com']"
  )
}
rule <- function(m, n) min(round(m / 4), n)
steps <- jonaitis2026(events, pool, rule)
steps[[5]] <- news_exposure(pool, rule, 15)
a <- generate_personas(cells, steps, day, offline, seed = 12)
b <- generate_personas(cells, steps, day, offline, workers = 2, seed = 12)
stopifnot(identical(a, b), !grepl("East", a[[1]]$salient_events),
          !grepl("West", a[[2]]$salient_events), a[[1]]$news$eligible == 1,
          !grepl("quote", as_system_prompt(a[[1]])))
# Read JSON without simplification to distinguish arrays from scalar strings.
records <- function(x) {
  file <- tempfile()
  write_personas(x, file)
  lines <- readLines(file, encoding = "UTF-8")
  lapply(lines, jsonlite::fromJSON, simplifyVector = FALSE)
}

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
  stopifnot(grepl(paste(anchor, "in the House of Representatives election on November 5th 2024."), p$bio,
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
rows <- records(a)
for (i in seq_along(rows)) {
  row <- rows[[i]]
  stopifnot(row$demographics$state == cells$state[i], row$biography == "I work in a library.",
            row$media_diet[[5]] == "nypost.com", row$news_exposure$daily_minutes == 15,
            row$event_memories$text == a[[i]]$salient_events, row$profile == a[[i]]$profile,
            grepl(row$profile, as_system_prompt(a[[i]]), fixed = TRUE))
}
mixed <- generate_personas(cells, list(media_diet("cnn.com"),
  news_exposure(week, minutes = 15)), day)
mixed[[1]]$news$articles <- mixed[[1]]$news$articles[1, ]
stories <- lapply(records(mixed), function(p) p$news_exposure$articles)
stopifnot(identical(lengths(stories), c(1L, 4L)), stories[[2]][[4]]$text == "Story")

# A different survey can choose its own labels, geography and sources.
survey <- data.frame(id = 18, language = "Dutch", area = "NL-ZH", past_vote = "private")
wiki <- data.frame(country = c("NL", "NL", "NL", "US", "NL", "NL", "NL"),
                   region = c(NA, "NL-ZH", "NL-UT", NA, NA, NA, NA),
                   event_id = letters[c(1:6, 1)], text = LETTERS[1:7],
                   date = day - 1, end_date = day + c(-1, 0, 0, 0, 1, -1, -1),
                   precision = c(rep("day", 4), "range", "month", "day"))
domains <- paste0(letters[1:5], ".example")
client <- function(module, prompt, system, documents) {
  stopifnot(!grepl("private|House of Representatives vote on November 5th 2024|House of Representatives|United States", paste(prompt, system)))
  if (module == "bio") stopifnot(grepl("Language: Dutch", prompt))
  if (module == "media_diet") return(as.character(jsonlite::toJSON(domains)))
  if (module == "salient_events") {
    stopifnot(all(vapply(documents, function(d) d$id, "") %in% c("a", "b")))
  }
  "Offline response"
}
run <- function(events) {
  articles <- transform(pool, publisher = domains[1])
  steps <- list(stratification_cell(country = "Netherlands", fields = c(Language = "language")),
                bio(), media_diet(publishers = domains),
                salient_events(events, country_code = "NL", region_field = "area"),
                news_exposure(articles))
  generate_persona(survey, steps, day, client, seed = 42)
}
stopifnot(fails(jonaitis2026(wiki, pool, country = "Netherlands")),
          fails(jonaitis2026(wiki, pool, country_code = "NL")))
person <- run(list(events = wiki))
stopifnot(identical(person$media_diet, domains), records(person)[[1]]$demographics$id == 18)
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

# Exercise both endpoints and the intermediate draw without any network calls.
steps <- list(stratification_cell(), bio("I work locally."), salient_events(events))
sample_cells <- cells[rep(1, 40), ]
draws <- generate_personas(sample_cells, steps, day, offline, seed = 17)
sizes <- vapply(draws, function(p) length(p$event_ids), integer(1))
stopifnot(setequal(sizes, 0:2))
for (i in seq_along(draws)) {
  p <- draws[[i]]
  ids <- p$event_ids
  stopifnot(!anyDuplicated(ids), all(ids %in% c("1", "2")),
            identical(p$salient_events, paste(events$text[as.integer(ids)], collapse = " ")))
  if (!length(ids)) stopifnot(p$system_prompt == paste(p$profile, p$bio, sep = "\n\n"))
}
steps[[3]] <- salient_events(events[4, ])
no_events <- generate_persona(cells[1, ], steps, day, function(...) stop("Unexpected call"))
stopifnot(identical(no_events$event_ids, character()), no_events$salient_events == "")
steps[[3]] <- salient_events(value = "Provided memory")
fixed <- generate_persona(cells[1, ], steps, day)
stopifnot(is.null(fixed$event_ids), fixed$salient_events == "Provided memory",
          fixed$settings$event_selection == "supplied",
          no_events$settings$event_selection == "temporary_random_v1")

first <- rows[[1]]
stopifnot(length(rows) == 2, first$schema_version == "1.0",
          identical(first$date, as.character(day)), first$demographics$age == 42,
          first$profile == a[[1]]$profile, first$biography == a[[1]]$bio,
          first$event_memories$text == a[[1]]$salient_events,
          first$news_exposure$articles[[1]]$text == pool$text[1],
          first$news_exposure$articles[[1]]$url == pool$url[1],
          first$news_exposure$daily_minutes == 15, length(first$media_diet) == 5,
          !"system_prompt" %in% names(first))
assigned <- records(draws)
for (i in seq_along(draws)) {
  stopifnot(identical(assigned[[i]]$event_memories$event_ids, as.list(draws[[i]]$event_ids)))
}
supplied <- records(fixed)[[1]]$event_memories
stopifnot("event_ids" %in% names(supplied), is.null(supplied$event_ids))
extra <- persona_module("biography", function(p) list(language = "café", score = 2))
minimal <- generate_persona(data.frame(key = "001"), list(media_diet("cnn.com"),
  news_exposure(pool, count = function(m, n) 0), extra), day)
pair <- records(list(minimal, fixed))
stopifnot(identical(pair[[1]]$media_diet, list("cnn.com")),
          identical(pair[[1]]$news_exposure$articles, list()),
          pair[[1]]$demographics$key == "001", pair[[1]]$custom$biography$language == "café",
          !"biography" %in% names(pair[[1]]), !"media_diet" %in% names(pair[[2]]))

# Reject legacy paths before opening or truncating an existing file.
legacy <- tempfile(fileext = ".CSV")
writeLines("keep", legacy)
stopifnot(fails(write_personas(a, legacy)), readLines(legacy) == "keep",
          fails(write_personas(a, tempfile(), format = "csv")))
