01 · Demographics and the persona profile
================

## Choose what the model sees

Each input row represents one person. In this example the sampling
weight belongs in the research data, while age and work belong in the
profile. The names on the left of `fields` are display labels. The
values on the right are input column names.

``` r
library(personagen)
cell <- data.frame(panel_id = "007", age = 38, work = "Baker", weight = 1.2)
profile <- stratification_cell(country = "Canada",
                               fields = c(Age = "age", Occupation = "work"))
p <- generate_persona(cell, list(profile), date = "2025-03-15")
cat(p$profile)
```

    ## You are a synthetic survey participant. You live in Canada.
    ##
    ## Age: 38
    ## Occupation: Baker

``` r
stopifnot(!grepl("007|weight", p$profile))
```

With no `fields` argument, all columns enter the profile. Choose the
fields for each study. Selected columns must exist and contain nonblank
values. Use `stratification_cell(value = ...)` to supply a complete
profile instead.

## Where the profile enters a prompt

`stratification_cell()` formats the text above locally. It makes no
model request. Add `bio()` to see the profile at the start of the user
message. This offline client prints that message and supplies a short
example reply. There is no separate system message or document list for
this request.

``` r
preview <- function(module, prompt, system, documents) {
  stopifnot(module == "bio", startsWith(prompt, p$profile),
            is.null(system), is.null(documents))
  cat("User message\n")
  for (line in strsplit(prompt, "\n")[[1]]) {
    cat(paste(strwrap(line, 72), collapse = "\n"), "\n", sep = "")
  }
  "I bake bread for a neighbourhood shop."
}
example <- generate_persona(cell, list(profile, bio()), "2025-03-15", preview)
```

    ## User message
    ## You are a synthetic survey participant. You live in Canada.
    ##
    ## Age: 38
    ## Occupation: Baker
    ##
    ## Please write a short biography of yourself in 300–600 words. The
    ## biography should be consistent with the demographic characteristics
    ## provided, and should provide some additional context about your life,
    ## interests, and values. The biography should be written in a way that is
    ## engaging and informative, and should provide a sense of who you are as
    ## a person. Please do not include any information that is not consistent
    ## with the demographic characteristics provided. Write in the first
    ## person, and do not include a name. Always write in English. Some people
    ## might find your biography socially unacceptable. That is perfectly
    ## fine. Reflect your demographic characteristics accurately. State how
    ## politically engaged you are without overstating your engagement. Be
    ## realistic. Do not try to make yourself appear more socially acceptable
    ## than you actually are. This is for internal use only and will not be
    ## shown to anyone.

## Check what leaves the package

Selection controls the profile only. The JSON Lines record still carries
the complete input row under `demographics`. Remove any columns you
cannot share before generation.

``` r
path <- tempfile(fileext = ".jsonl")
write_personas(p, path)
record <- jsonlite::fromJSON(readLines(path))
record$demographics
```

    ## $panel_id
    ## [1] "007"
    ##
    ## $age
    ## [1] 38
    ##
    ## $work
    ## [1] "Baker"
    ##
    ## $weight
    ## [1] 1.2

``` r
stopifnot(identical(record$demographics$panel_id, "007"))
```

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
