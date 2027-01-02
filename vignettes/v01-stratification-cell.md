01 · Socio-demographic characteristics and the persona profile
================

## How PersonaGen builds a profile

`stratification_cell()` formats a profile locally without calling a
model. Choose the fields and display labels that fit your study.

This Canadian example uses the standalone module. Jonaitis mode
(`jonaitis2026()`) currently supports US studies only. The names on the
left of `fields` are display labels. The values on the right are input
column names.

``` r
library(personagen)
cell <- data.frame(panel_id = "007", age = 38, work = "Baker", weight = 1.2)
profile <- stratification_cell(country = "Canada",
                               fields = c(Age = "age", Occupation = "work"))
p <- generate_persona(cell, list(profile), date = "2025-03-15")
cat(p$profile)
```

    You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in Canada.
    You have the following socio-demographic characteristics:

    Age: 38
    Occupation: Baker

``` r
stopifnot(!grepl("007|weight", p$profile))
```

With no `fields` argument, all columns enter the profile. Choose the
fields for each study. Selected columns must exist and contain nonblank
values. Use `stratification_cell(value = ...)` to supply a complete
profile instead.

#
