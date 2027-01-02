03 · Media diet and publisher choice
================

## Choose the outlets a person might read

The full workflow collects a media diet for every person. The diet
describes possible sources. The weekly reading sample determines which
stories they actually encounter.

## Inspect the media diet request

The offline client prints the profile and supplied biography as the
system message. The user message contains the instructions and the six
candidate domains. The short biography was supplied directly, so only
the diet step makes a request.

``` r
library(personagen)
day <- as.Date("2025-03-15")
cell <- data.frame(occupation = "Baker")
outlets <- paste0(c("city", "coast", "daily", "food", "sport", "world"),
                  ".example")
choose <- function(module, prompt, system, documents) {
  stopifnot(module == "media_diet", grepl("bakery", system),
            all(vapply(outlets, grepl, logical(1), x = prompt, fixed = TRUE)))
  stopifnot(is.null(documents))
  cat("System message\n", system, "\n\nUser message\n", sep = "")
  for (line in strsplit(prompt, "\n")[[1]]) {
    cat(paste(strwrap(line, 72), collapse = "\n"), "\n", sep = "")
  }
  as.character(jsonlite::toJSON(outlets[1:5]))
}
steps <- list(stratification_cell(), bio("I work at a bakery."),
              media_diet(publishers = outlets))
p <- generate_persona(cell, steps, day, client = choose)
```

    ## System message
    ## You are a synthetic survey participant. You live in the United States.
    ##
    ## occupation: Baker
    ##
    ## I work at a bakery.
    ##
    ## User message
    ## Choose five distinct news sources you would be most likely to read
    ## given your biography. Return only a JSON array of five domain names
    ## exactly as listed.
    ##
    ## - city.example
    ## - coast.example
    ## - daily.example
    ## - food.example
    ## - sport.example
    ## - world.example

``` r
p$media_diet
```

    ## [1] "city.example"  "coast.example" "daily.example" "food.example"
    ## [5] "sport.example"

``` r
stopifnot(identical(p$media_diet, outlets[1:5]))
```

The local client returns five domains for demonstration. Generated diets
require five distinct entries from the candidate list. Match domain
names exactly to the inventory’s `publisher` values.

## Supply a known diet

A survey may record just one outlet. Supply that vector directly and the
module skips generation. The export keeps even a single domain in an
array.

``` r
known <- generate_persona(cell, list(media_diet("city.example")), day)
path <- tempfile(fileext = ".jsonl")
write_personas(known, path)
record <- jsonlite::fromJSON(readLines(path), simplifyVector = FALSE)
str(record$media_diet)
```

    ## List of 1
    ##  $ : chr "city.example"

``` r
stopifnot(identical(record$media_diet, list("city.example")))
```

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
