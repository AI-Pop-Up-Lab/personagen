05 · Event memories from assigned evidence
================

## Compare evidence with the person’s account

`salient_events()` takes an event catalogue. The temporary sampler
assigns evidence to a person. The client then receives the selected
documents, the profile and biography, and instructions dated to the
simulation day. Run
`vignette("v04-event-selection", package = "personagen")` for the draw
rules.

This offline example uses a compact catalogue and a client that mentions
only the first assigned document, even if it receives several.

``` r
library(personagen)
day <- as.Date("2025-03-15")
events <- data.frame(date = day - 1:2, state = c("US", "Oregon"),
                     text = c("the rail strike", "the market reopening"))
steps <- list(stratification_cell(), bio("I commute by train."),
              salient_events(events))
# The offline client records the evidence for each call.
requests <- list()
recall <- function(module, prompt, system, documents) {
  # These people share a profile and date. Show the common messages once.
  if (length(requests) == 0L) {
    cat("System message\n", system, "\n\nUser message\n", sep = "")
    writeLines(strwrap(prompt, 72))
  } else {
    stopifnot(identical(system, requests[[1]]$system),
              identical(prompt, requests[[1]]$prompt))
  }
  requests[[length(requests) + 1L]] <<- list(system = system, prompt = prompt,
                                            documents = documents)
  stopifnot(module == "salient_events", grepl("2025-03-15", prompt),
            grepl("commute", system), length(documents) > 0)
  paste0("I remember hearing about ", documents[[1]]$text, ".")
}
people <- generate_personas(data.frame(state = rep("Oregon", 8)),
                            steps, day, client = recall, seed = 12)
```

    ## System message
    ## You are a synthetic survey participant. You live in the United States.
    ##
    ## state: Oregon
    ##
    ## I commute by train.
    ##
    ## User message
    ## Today is 2025-03-15. Using only the supplied events, describe in the
    ## first person what you remember. Let your biography, interests and
    ## attention to news guide what you recall. Do not invent details or
    ## assume familiarity with every event. If nothing comes to mind, say so.
    ## Use at most 200 words.

``` r
data.frame(assigned = vapply(people, function(p) length(p$event_ids), integer(1)),
           account = vapply(people, function(p) p$salient_events, ""))
```

    ##   assigned                                        account
    ## 1        2      I remember hearing about the rail strike.
    ## 2        1 I remember hearing about the market reopening.
    ## 3        1 I remember hearing about the market reopening.
    ## 4        0
    ## 5        0
    ## 6        2      I remember hearing about the rail strike.
    ## 7        2 I remember hearing about the market reopening.
    ## 8        2 I remember hearing about the market reopening.

An empty draw skips the request. The compact table uses row numbers as
IDs. Use NewsDragger’s stable IDs when combining records across
catalogues. In JSON Lines, `event_memories.event_ids` describes
evidence, and `event_memories.text` holds the account.

## Which documents accompany each request?

The random selection itself runs locally. Only a nonempty selection
triggers an event memories request. The client receives the documents
separately from the two messages printed above. Match requests to people
in generation order, skipping empty draws.

``` r
readers <- which(vapply(people, function(p) length(p$event_ids) > 0, logical(1)))
stopifnot(length(requests) == length(readers), length(readers) > 0)
for (i in seq_along(requests)) {
  docs <- requests[[i]]$documents
  person <- people[[readers[i]]]
  stopifnot(identical(vapply(docs, function(d) d$id, ""), person$event_ids))
  cat("Person", person$id, "\n")
  for (doc in docs) cat(" ", doc$id, "|", doc$title, "|", doc$text, "\n")
}
```

    ## Person 1
    ##   1 | 2025-03-14 US | the rail strike
    ##   2 | 2025-03-13 Oregon | the market reopening
    ## Person 2
    ##   2 | 2025-03-13 Oregon | the market reopening
    ## Person 3
    ##   2 | 2025-03-13 Oregon | the market reopening
    ## Person 6
    ##   1 | 2025-03-14 US | the rail strike
    ##   2 | 2025-03-13 Oregon | the market reopening
    ## Person 7
    ##   2 | 2025-03-13 Oregon | the market reopening
    ##   1 | 2025-03-14 US | the rail strike
    ## Person 8
    ##   2 | 2025-03-13 Oregon | the market reopening
    ##   1 | 2025-03-14 US | the rail strike

## Supply an account directly

``` r
fixed <- generate_persona(data.frame(state = "Oregon"),
                          list(salient_events(value = "I recall the strike.")), day)
fixed$salient_events
```

    ## [1] "I recall the strike."

``` r
stopifnot(is.null(fixed$event_ids))
```

Supplied text bypasses date and geographic filtering. Check the source
and timing yourself before using it in a historical simulation.

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
