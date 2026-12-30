Turn a sampled cell into a profile
================

Start with one row per sampled person. A cell describes the
characteristics shared by everyone in that group. Two draws of the same
cell should yield the same profile. Individual variation enters later
through the biography.

``` r
library(personagen)
cell <- data.frame(
  age = "45–54", gender = "Man", race = "Black", state = "Ohio",
  education_level = "College graduate", past_vote = "Democratic"
)
day <- as.Date("2026-08-31")
profile <- generate_persona(cell, list(stratification_cell()), day)
```

## Complete profile text

This module makes no model request. The following text opens the
biography prompt and becomes the first part of the final system message.

*Long lines in the display wrap at word boundaries.*

``` text
You are a synthetic persona in a synthetic survey panel. You live in the
United States. You have the following demographic characteristics:

Age: 45–54
Race: Black
Gender: Man
State: Ohio
Education Level: College graduate
2024 House of Representatives vote: Democratic
```

Age bands and education categories appear as supplied. Convert survey
codes to readable labels first. Use the same state spelling in the event
table. In particular, “OH” and “Ohio” will select different documents.
Keep the original cell identifier for linking results back to the
sample.

## Use a different profile

``` r
alternate <- stratification_cell(value = "I live in Columbus, Ohio.")
p <- generate_persona(cell, list(alternate), day)
as_system_prompt(p)
```

    ## [1] "I live in Columbus, Ohio."

A custom profile replaces the entire text above. The standard biography
step still reads `past_vote` from the row to describe the 2024 election.
Use a custom biography for studies outside this setting.
