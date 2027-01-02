08 · From sampled rows to JSON Lines
================

## Prepare two people and their evidence

Jonaitis mode (`jonaitis2026()`) currently supports US studies only. It
combines the five built-in modules. For other countries, assemble the
individual modules with the appropriate country, region and publishers.
The example uses fictional inputs and a local client. Including
`past_vote` in the profile activates the voting history questions. The
two rows show how the wording changes for a voter and a nonvoter.

``` r
library(personagen)
day <- as.Date("2025-03-15")
cells <- data.frame(panel_id = c("A", "B"), state = c("Oregon", "Ohio"),
                    past_vote = c("Democratic", "Did not vote"))
events <- data.frame(date = day - 1:3, state = c("US", "Oregon", "Ohio"),
                     text = c("a rail strike", "a market reopening", "a flood"))
sources <- paste0(letters[1:5], ".example")
articles <- data.frame(date = day - 0:4, publisher = sources,
                       url = paste0("https://", sources, "/news"),
                       text = paste("Local report", 1:5))
steps <- jonaitis2026(events, articles, fields = c("state", "past_vote"),
                      publishers = sources)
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
    ## House of Representatives vote on November 5th 2024: Democratic
    ##
    ## Please write a short biography of yourself in 300–600 words. Describe
    ## yourself in your own words. Tell us about your life, your background,
    ## your personal experiences, your interests and your values. Write in the
    ## first person, and do not include a name. Always write in English.
    ##
    ## You may have experiences, opinions or beliefs that others would
    ## disapprove of. That is perfectly fine. State how politically engaged
    ## you are without overstating your engagement. Please answer honestly,
    ## regardless of what others might think. This is a reflection of your
    ## internal thoughts, and will not be shown to anyone.
    ##
    ## Turnout is not fixed. It fluctuates depending on the issues at play and
    ## depending on whether it is a presidential election, like 2024 or 2020,
    ## or a midterm. Turnout is reliably lower in a midterm than in the
    ## presidential election before it, because there is no presidential race
    ## pulling in casual or low-salience voters. Turnout can still spike for
    ## specific groups when an issue hits close to home, so do not assume
    ## someone's behaviour repeats automatically from one election to the
    ## next.
    ##
    ## You voted Democratic in the House of Representatives election on
    ## November 5th 2024. Think back to earlier elections. Which ones did you
    ## vote in, which did you sit out, and what influenced those decisions?
    ## Your participation may have varied from one election to the next. For
    ## example, some people who voted in 2024 skipped earlier midterms, and
    ## some who did not vote in 2024 voted in earlier elections when an issue
    ## felt personally relevant. Describe your own experience, including any
    ## changes in how you voted or whether you took part.
    ##
    ## Consider what personality traits are associated with your voting
    ## behaviour over the years. How much do you trust institutions? How much
    ## influence do you feel you have over the decisions that affect your
    ## life? What is the degree to which you think parties reflect issues that
    ## are close to you? What is your general level of engagement politically?
    ## Explain how your experiences have shaped your views and political
    ## engagement. Do not state or imply what you will do in the upcoming
    ## election.
    ##
    ## Panel A | media_diet
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Oregon
    ## House of Representatives vote on November 5th 2024: Democratic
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
    ## House of Representatives vote on November 5th 2024: Democratic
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
    ## House of Representatives vote on November 5th 2024: Did not vote
    ##
    ## Please write a short biography of yourself in 300–600 words. Describe
    ## yourself in your own words. Tell us about your life, your background,
    ## your personal experiences, your interests and your values. Write in the
    ## first person, and do not include a name. Always write in English.
    ##
    ## You may have experiences, opinions or beliefs that others would
    ## disapprove of. That is perfectly fine. State how politically engaged
    ## you are without overstating your engagement. Please answer honestly,
    ## regardless of what others might think. This is a reflection of your
    ## internal thoughts, and will not be shown to anyone.
    ##
    ## Turnout is not fixed. It fluctuates depending on the issues at play and
    ## depending on whether it is a presidential election, like 2024 or 2020,
    ## or a midterm. Turnout is reliably lower in a midterm than in the
    ## presidential election before it, because there is no presidential race
    ## pulling in casual or low-salience voters. Turnout can still spike for
    ## specific groups when an issue hits close to home, so do not assume
    ## someone's behaviour repeats automatically from one election to the
    ## next.
    ##
    ## You did not vote in the House of Representatives election on November
    ## 5th 2024. Think back to earlier elections. Which ones did you vote in,
    ## which did you sit out, and what influenced those decisions? Your
    ## participation may have varied from one election to the next. For
    ## example, some people who voted in 2024 skipped earlier midterms, and
    ## some who did not vote in 2024 voted in earlier elections when an issue
    ## felt personally relevant. Describe your own experience, including any
    ## changes in how you voted or whether you took part.
    ##
    ## Consider what personality traits are associated with your voting
    ## behaviour over the years. How much do you trust institutions? How much
    ## influence do you feel you have over the decisions that affect your
    ## life? What is the degree to which you think parties reflect issues that
    ## are close to you? What is your general level of engagement politically?
    ## Explain how your experiences have shaped your views and political
    ## engagement. Do not state or imply what you will do in the upcoming
    ## election.
    ##
    ## Panel B | media_diet
    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Ohio
    ## House of Representatives vote on November 5th 2024: Did not vote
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
    ## House of Representatives vote on November 5th 2024: Did not vote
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
