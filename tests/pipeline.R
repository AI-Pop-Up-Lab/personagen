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
steps <- jonaitis2026(events, pool, rule, probability = 1)
steps[[6]] <- news_exposure(pool, rule, 15)
a <- generate_personas(cells, steps, day, offline, seed = 12)
b <- generate_personas(cells, steps, day, offline, workers = 2, seed = 12)
stopifnot(identical(a, b), a[[1]]$salient_events == "West",
          a[[2]]$salient_events == "East", a[[1]]$news$eligible == 1,
          !grepl("quote", as_system_prompt(a[[1]])))
path <- tempfile()
write_personas(a, path)
rows <- read.csv(path)
stopifnot(nrow(rows) == 2, rows$system_prompt[1] == as_system_prompt(a[[1]]),
          jsonlite::fromJSON(rows$news[1])$articles$text == pool$text[1])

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
exposure <- function(minutes, role = "constructor", publisher = "cnn.com") {
  steps <- list(media_diet(publisher), pathway(value = role),
                news_exposure(week, minutes = minutes))
  generate_persona(cells[1, ], steps, day)$news
}
stopifnot(setequal(exposure(120)$articles$url, letters[2:8]),
          nrow(exposure(0)$articles) == 1L,
          nrow(exposure(10)$articles) == 2L,
          nrow(exposure(15)$articles) == 4L,
          exposure(15, "retriever")$status == "retriever",
          is.na(exposure(15, "retriever")$minutes),
          exposure(15, "retriever", "absent.org")$status == "retriever")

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
