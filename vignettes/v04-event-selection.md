04 · Temporary random event selection
================

**Replace this sampler and vignette when a validated retrieval model is
available.** Random assignment is a placeholder for testing the
pipeline. It cannot estimate what a person knows or how much they
remember.

## From a shared catalogue to individual evidence

Pass the NewsDragger collection, its `events` table or its JSON Lines
file to `salient_events()` or `jonaitis2026()`. Keep the original
catalogue so you can look up source revisions, attribution and licensing
by event ID.

1.  Filter to the study country and deduplicate NewsDragger IDs. Keep
    dated days and complete ranges starting after the cutoff and ending
    on or before the simulation day. Later edits can still leak future
    information.
2.  Keep national entries and entries for the person’s region. Call the
    number of eligible entries N.
3.  Draw one integer uniformly from 0 through N for each person. Sample
    that many entries without replacement. With two eligible events, the
    chances of selecting zero, one or both are each one third.
4.  Send only the selected evidence to the model generating event
    memories with the profile and biography. The model may recall fewer
    events. A zero draw, including when N is zero, skips the request and
    leaves the event memories field blank. An empty event memories field
    alone cannot tell you whether the catalogue had coverage.

## Inspect the draw offline

This small invented catalogue uses the NewsDragger columns needed by the
sampler. The mock client echoes event descriptions so you can check the
assignment. The future entry must never appear.

``` r
library(personagen)
catalogue <- data.frame(
  event_id = c("market", "park", "future"),
  country = "US", region = c(NA, "US-OR", NA),
  date = as.Date(c("2025-03-01", "2025-03-02", "2025-04-01")),
  precision = "day",
  text = c("The market opened.", "The park closed.", "A festival began.")
)
catalogue$end_date <- catalogue$date
steps <- list(stratification_cell(), bio("I walk to work."),
              salient_events(catalogue))
echo <- function(module, prompt, system, documents) {
  paste(vapply(documents, function(doc) doc$text, ""), collapse = " ")
}
people <- generate_personas(data.frame(state = rep("Oregon", 8)),
                            steps, "2025-03-15", client = echo, seed = 12)
path <- tempfile(fileext = ".jsonl")
write_personas(people, path)
records <- lapply(readLines(path), jsonlite::fromJSON, simplifyVector = FALSE)
ids <- lapply(records, function(p) p$event_memories$event_ids)
lengths(ids)
```

    ## [1] 2 1 1 0 0 2 2 2

``` r
stopifnot(!"future" %in% unlist(ids))
```

In JSON Lines, `event_memories.event_ids` lists the assigned evidence
and `event_memories.text` holds the person’s account. A zero draw gives
`[]`. Supplying text through `salient_events(value = ...)` bypasses
sampling and gives `null` IDs. Use a fresh checkpoint directory when the
catalogue or selection method changes.

## What should replace the sampler?

The expected draw is half the eligible catalogue. Large catalogues can
exceed model context limits. The draw ignores interests, attention and
prominence. Before research use, replace `select_events()` with a tested
selection method such as retrieval-augmented generation (RAG). Evaluate
relevance, missed events, historical leakage and cost. No ranking method
has been chosen.
