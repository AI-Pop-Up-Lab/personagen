Assign construction or retrieval
================

Assign the pathway once per person and reuse it across questions.
Constructors receive a draw of news stories. Retrievers rely on their
existing memories. Both retain their biography, event memory and media
diet. Assignment is an R draw with no model prompt. The pathway is a
separate CSV column and is never appended to the constitution.

``` r
library(personagen)
cells <- data.frame(id = 1:8)
people <- generate_personas(cells, list(pathway()), seed = 25)
table(vapply(people, function(p) p$pathway, character(1)))
```

    ##
    ## constructor   retriever
    ##           3           5

The default gives each person a 0.5 probability of construction. The
realised groups can differ in size. Set `pathway(probability = 0.75)`
for a different probability or `pathway(value = "retriever")` for a
fixed condition. In the complete sequence, use
`jonaitis2026(..., probability = 0.75)`.

## Reuse a previous assignment

``` r
cells$assigned <- rep(c("constructor", "retriever"), 4)
reuse <- persona_module("pathway", function(p) {
  role <- p$cell$assigned
  stopifnot(role %in% c("constructor", "retriever"))
  role
})
people <- generate_personas(cells, list(reuse))
people[[1]]$pathway
```

    ## [1] "constructor"

Place the assignment before `news_exposure()`. Without an assignment
step, that module draws for everyone. A constructor without an eligible
article triggers a `no_match` error and stops the run.
