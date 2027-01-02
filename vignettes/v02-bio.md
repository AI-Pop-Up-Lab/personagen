02 · Biography generation
================

## Inspect the biography request offline

The `bio()` step uses the earlier profile and the biography
instructions. This local client checks the request and returns a short
example. It never contacts a model. The real instructions request
300–600 words in the first person, without a name.

``` r
library(personagen)
cell <- data.frame(age = 38, occupation = "Baker", past_vote = "Did not vote")
day <- as.Date("2025-03-15")
inspect <- function(module, prompt, system, documents) {
  stopifnot(module == "bio", is.null(system), is.null(documents))
  cat(strsplit(prompt, "\n\n", fixed = TRUE)[[1]][2], "\n")
  cat("Includes US voting history instructions?",
      grepl("You did not vote in the 2024 House", prompt), "\n")
  "I open the bakery before dawn and spend afternoons tending my garden."
}
p <- generate_persona(cell, list(stratification_cell(), bio()), day, inspect)
```

    ## age: 38
    ## occupation: Baker
    ## 2024 House of Representatives vote: Did not vote
    ## Includes US voting history instructions? TRUE

``` r
p$bio
```

    ## [1] "I open the bakery before dawn and spend afternoons tending my garden."

A generated United States profile that includes `past_vote` triggers the
2024 House election supplement. Leave that field out of the profile for
a study that does not use it.

``` r
profile <- stratification_cell(fields = c("age", "occupation"))
other <- generate_persona(cell, list(profile, bio()), day, inspect)
```

    ## age: 38
    ## occupation: Baker
    ## Includes US voting history instructions? FALSE

## Reuse a biography

A supplied biography works without a profile or client. In R it lives in
`p$bio`. In the JSON Lines record the field is `biography`.

``` r
fixed <- generate_persona(cell, list(bio(p$bio)), day)
stopifnot(identical(fixed$bio, p$bio))
cat(as_system_prompt(fixed))
```

    ## I open the bakery before dawn and spend afternoons tending my garden.

The assembled text is available during generation. Each component stays
separate in the export.

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
