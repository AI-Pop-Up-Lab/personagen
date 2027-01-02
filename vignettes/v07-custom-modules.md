07 · Adding a custom persona module
================

## Derive a field from existing inputs

Use `persona_module()` to add a result without changing the package. A
step receives the partially built persona and returns a JSON-compatible
value. Here the input gives a commute time in minutes for one direction.

``` r
library(personagen)
cell <- data.frame(one_way = 25)
commute <- persona_module("commute", function(p) {
  list(round_trip = 2 * p$cell$one_way, unit = "minutes")
})
```

## Request a text field from the same client

The second module needs a biography and the first result. Declaring both
in `requires` lets the generator detect an ordering error before it
calls the client. The commute calculation runs in R. Only the routine
step calls the offline client. Compare the incoming messages with the
assembled text after the example reply has been added.

``` r
routine <- persona_module("routine", function(p) {
  question <- sprintf("Describe your %d-minute daily commute.",
                      p$commute$round_trip)
  request_text(question, system = p$system_prompt)
}, requires = c("bio", "commute"), include = TRUE)
offline <- function(module, prompt, system, documents) {
  stopifnot(module == "routine", grepl("50-minute", prompt),
            grepl("bakery", system))
  cat("System message\n", system, "\n\nUser message\n", prompt, "\n", sep = "")
  "I listen to local radio on the bus."
}
steps <- list(bio("I work at a bakery."), commute, routine)
p <- generate_persona(cell, steps, "2025-03-15", client = offline)
```

    ## System message
    ## I work at a bakery.
    ##
    ## User message
    ## Describe your 50-minute daily commute.

``` r
cat("After the reply\n", as_system_prompt(p), sep = "")
```

    ## After the reply
    ## I work at a bakery.
    ##
    ## I listen to local radio on the bus.

`include = TRUE` adds text to the internal prompt. Keep structured
results like `commute` out of that prompt. Both custom fields are
exported together under `custom`.

``` r
path <- tempfile(fileext = ".jsonl")
write_personas(p, path)
record <- jsonlite::fromJSON(readLines(path))
record$custom
```

    ## $commute
    ## $commute$round_trip
    ## [1] 50
    ##
    ## $commute$unit
    ## [1] "minutes"
    ##
    ##
    ## $routine
    ## [1] "I listen to local radio on the bus."

``` r
stopifnot(record$custom$commute$round_trip == 50,
          identical(record$custom$routine, p$routine),
          !"system_prompt" %in% names(record))
```

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
