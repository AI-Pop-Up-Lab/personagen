04 · Temporary random event selection
================

Replace this sampler and vignette when a validated retrieval model is
available. Random assignment is a placeholder for testing the pipeline.
It cannot estimate what a person knows or how much they remember.

## From a shared catalogue to individual evidence

Pass the NewsDragger collection, its `events` table or its JSON Lines
file to `salient_events()` or the US-only `jonaitis2026()` preset. Keep
the original catalogue so you can look up source revisions, attribution
and licensing by event ID.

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

This small example catalogue uses the NewsDragger columns needed by the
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
# The offline client records the evidence for each call.
requests <- list()
echo <- function(module, prompt, system, documents) {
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
  paste(vapply(documents, function(doc) doc$text, ""), collapse = " ")
}
people <- generate_personas(data.frame(state = rep("Oregon", 8)),
                            steps, "2025-03-15", client = echo, seed = 12)
```

    ## System message
    ## You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## state: Oregon
    ##
    ## I walk to work.
    ##
    ## User message
    ## Today is 2025-03-15. Using only the supplied events, describe in the
    ## first person what you remember. Let your biography, interests and
    ## attention to news guide what you recall. Do not invent details or
    ## assume familiarity with every event. If nothing comes to mind, say so.
    ## Use at most 200 words.

``` r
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
    ##   market | 2025-03-01 US | The market opened.
    ##   park | 2025-03-02 US-OR | The park closed.
    ## Person 2
    ##   park | 2025-03-02 US-OR | The park closed.
    ## Person 3
    ##   park | 2025-03-02 US-OR | The park closed.
    ## Person 6
    ##   market | 2025-03-01 US | The market opened.
    ##   park | 2025-03-02 US-OR | The park closed.
    ## Person 7
    ##   park | 2025-03-02 US-OR | The park closed.
    ##   market | 2025-03-01 US | The market opened.
    ## Person 8
    ##   park | 2025-03-02 US-OR | The park closed.
    ##   market | 2025-03-01 US | The market opened.

## What should replace the sampler?

The expected draw is half the eligible catalogue. Large catalogues can
exceed model context limits. The draw ignores interests, attention and
prominence. Before research use, replace `select_events()` with a tested
selection method such as retrieval-augmented generation (RAG). Evaluate
relevance, missed events, historical leakage and cost. No ranking method
has been chosen.
