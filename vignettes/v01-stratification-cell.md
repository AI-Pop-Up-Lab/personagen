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
