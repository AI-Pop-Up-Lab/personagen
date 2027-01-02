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

## Run the sequence

The client below returns predictable strings. In a configured
deployment, `azure_client()` routes ordinary chat and grounded event
requests to their respective endpoints. Model replies can vary even with
a fixed seed.

``` r
offline <- function(module, prompt, system, documents) {
  switch(module,
    bio = "I travel by train and follow local news.",
    media_diet = as.character(jsonlite::toJSON(sources)),
    salient_events = paste0("I recall ", documents[[1]]$text, "."),
    stop("Unexpected request")
  )
}
people <- generate_personas(cells, steps, day, client = offline, seed = 12)
people[[1]]
```

    ## Persona 1 on 2025-03-15
    ##  profile, bio, media_diet, salient_events, news

Use `workers` to process rows concurrently. A dedicated `checkpoint`
directory and a fixed seed let you resume completed rows. Start a fresh
directory whenever data, prompts, modules or model settings change.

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

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
