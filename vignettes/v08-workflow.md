08 · From sampled rows to JSON Lines
================

## Prepare two people and their evidence

`jonaitis2026()` combines the five built-in modules. The example uses
fictional inputs, a fixed simulation day and a local client. It
exercises the complete sequence without sending data to a service.

``` r
library(personagen)
day <- as.Date("2025-03-15")
cells <- data.frame(panel_id = c("A", "B"), state = c("Oregon", "Ohio"))
events <- data.frame(date = day - 1:3, state = c("US", "Oregon", "Ohio"),
                     text = c("a rail strike", "a market reopening", "a flood"))
sources <- paste0(letters[1:5], ".example")
articles <- data.frame(date = day - 0:4, publisher = sources,
                       url = paste0("https://", sources, "/news"),
                       text = paste("Local report", 1:5))
steps <- jonaitis2026(events, articles, fields = "state", publishers = sources)
vapply(steps, function(step) step$name, "")
```

    ## [1] "profile"        "bio"            "media_diet"     "salient_events"
    ## [5] "news"

## Follow the requests in execution order

The client below returns predictable strings. In a configured
deployment, `azure_client()` routes ordinary chat and grounded event
requests to their respective endpoints. Model replies can vary even with
a fixed seed.

Each biography request starts a new person. The client prints each
message in full, wrapping long lines for readability. Event documents
follow the messages as a separate list. Profile construction, random
event selection, news sampling and JSON Lines export run without
prompts.

``` r
panel <- 0L
offline <- function(module, prompt, system, documents) {
  if (module == "bio") panel <<- panel + 1L
  cat("\nPanel", cells$panel_id[panel], "|", module, "\n")
  if (!is.null(system)) cat("System message\n", system, "\n\n", sep = "")
  cat("User message\n")
  for (line in strsplit(prompt, "\n")[[1]]) {
    cat(paste(strwrap(line, 72), collapse = "\n"), "\n", sep = "")
  }
  if (length(documents)) {
    cat("Event documents\n")
    for (doc in documents) cat(" ", doc$id, "|", doc$title, "|", doc$text, "\n")
  }
  switch(module,
    bio = "I travel by train and follow local news.",
    media_diet = as.character(jsonlite::toJSON(sources)),
    salient_events = paste0("I recall ", documents[[1]]$text, "."),
    stop("Unexpected request")
  )
}
people <- generate_personas(cells, steps, day, client = offline, seed = 12)
```

    ##
    ## Panel A | bio
    ## User message
    ## You are a respondent from a survey panel recruited via random-digit
    ## dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Oregon
    ##
    ## Please write a short biography of yourself in 300–600 words. The
    ## biography should be consistent with the socio-demographic
    ## characteristics provided, and should provide some additional context
    ## about your life, interests, and values. The biography should be written
    ## in a way that is engaging and informative, and should provide a sense
    ## of who you are as a person. Please do not include any information that
    ## is not consistent with the socio-demographic characteristics provided.
    ## Write in the first person, and do not include a name. Always write in
    ## English. Some people might find your biography socially unacceptable.
    ## That is perfectly fine. Reflect your socio-demographic characteristics
    ## accurately. State how politically engaged you are without overstating
    ## your engagement. Be realistic. Do not try to make yourself appear more
    ## socially acceptable than you actually are. This is for internal use
    ## only and will not be shown to anyone.
    ##
    ## Panel A | media_diet
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Oregon
    ##
    ## I travel by train and follow local news.
    ##
    ## User message
    ## Choose five distinct news sources you would be most likely to read
    ## given your biography. Return only a JSON array of five domain names
    ## exactly as listed.
    ##
    ## - a.example
    ## - b.example
    ## - c.example
    ## - d.example
    ## - e.example
    ##
    ## Panel A | salient_events
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Oregon
    ##
    ## I travel by train and follow local news.
    ##
    ## User message
    ## Today is 2025-03-15. Using only the supplied events, describe in the
    ## first person what you remember. Let your biography, interests and
    ## attention to news guide what you recall. Do not invent details or
    ## assume familiarity with every event. If nothing comes to mind, say so.
    ## Use at most 200 words.
    ## Event documents
    ##   1 | 2025-03-14 US | a rail strike
    ##   2 | 2025-03-13 Oregon | a market reopening
    ##
    ## Panel B | bio
    ## User message
    ## You are a respondent from a survey panel recruited via random-digit
    ## dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Ohio
    ##
    ## Please write a short biography of yourself in 300–600 words. The
    ## biography should be consistent with the socio-demographic
    ## characteristics provided, and should provide some additional context
    ## about your life, interests, and values. The biography should be written
    ## in a way that is engaging and informative, and should provide a sense
    ## of who you are as a person. Please do not include any information that
    ## is not consistent with the socio-demographic characteristics provided.
    ## Write in the first person, and do not include a name. Always write in
    ## English. Some people might find your biography socially unacceptable.
    ## That is perfectly fine. Reflect your socio-demographic characteristics
    ## accurately. State how politically engaged you are without overstating
    ## your engagement. Be realistic. Do not try to make yourself appear more
    ## socially acceptable than you actually are. This is for internal use
    ## only and will not be shown to anyone.
    ##
    ## Panel B | media_diet
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Ohio
    ##
    ## I travel by train and follow local news.
    ##
    ## User message
    ## Choose five distinct news sources you would be most likely to read
    ## given your biography. Return only a JSON array of five domain names
    ## exactly as listed.
    ##
    ## - a.example
    ## - b.example
    ## - c.example
    ## - d.example
    ## - e.example
    ##
    ## Panel B | salient_events
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Ohio
    ##
    ## I travel by train and follow local news.
    ##
    ## User message
    ## Today is 2025-03-15. Using only the supplied events, describe in the
    ## first person what you remember. Let your biography, interests and
    ## attention to news guide what you recall. Do not invent details or
    ## assume familiarity with every event. If nothing comes to mind, say so.
    ## Use at most 200 words.
    ## Event documents
    ##   3 | 2025-03-12 Ohio | a flood

``` r
people[[1]]
```

    ## Persona 1 on 2025-03-15
    ##  profile, bio, media_diet, salient_events, news

This trace assumes the default single worker so requests stay in order.
For ordinary generation use `workers` to process rows concurrently. A
dedicated `checkpoint` directory and a fixed seed let you resume
completed rows. Start a fresh directory whenever data, prompts, modules
or model settings change.

## Verify the handoff

The JSON Lines writer keeps each person on one line. The downstream
cognition package can choose which fields to use. It handles judgment
assignment and survey responses separately.

``` r
path <- tempfile(fileext = ".jsonl")
write_personas(people, path)
records <- lapply(readLines(path), jsonlite::fromJSON, simplifyVector = FALSE)
names(records[[1]])
```

    ##  [1] "schema_version" "id"             "date"           "demographics"
    ##  [5] "profile"        "biography"      "event_memories" "media_diet"
    ##  [9] "news_exposure"  "settings"

``` r
data.frame(panel_id = vapply(records, function(x) x$demographics$panel_id, ""),
           outlets = vapply(records, function(x) length(x$media_diet), integer(1)),
           stories = vapply(records, function(x) length(x$news_exposure$articles),
                            integer(1)))
```

    ##   panel_id outlets stories
    ## 1        A       5       5
    ## 2        B       5       5

``` r
stopifnot(length(records) == nrow(cells),
          all(vapply(records, function(x) x$schema_version == "1.0" &&
                       !"system_prompt" %in% names(x), logical(1))))
```

For large files, read one line at a time. Preserve the catalogue with
the export so that assigned event IDs can be traced back to the source.
