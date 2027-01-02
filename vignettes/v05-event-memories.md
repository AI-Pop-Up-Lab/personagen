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
recall <- function(module, prompt, system, documents) {
  stopifnot(module == "salient_events", grepl("2025-03-15", prompt),
            grepl("commute", system), length(documents) > 0)
  paste0("I remember hearing about ", documents[[1]]$text, ".")
}
people <- generate_personas(data.frame(state = rep("Oregon", 8)),
                            steps, day, client = recall, seed = 12)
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
