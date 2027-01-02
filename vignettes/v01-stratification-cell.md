01 · Socio-demographic characteristics and the persona profile
================

## The socio-demographic block in Figure A.1

[Jonaitis et al. (2026)](https://doi.org/10.1017/S1049096526103084) open
their prompt with the following template (appendix, Figure A.1, page
A–1). The country and six socio-demographic values are placeholders.

``` text
You are a synthetic persona in a synthetic survey panel. You live in
{country}. You have the following demographic characteristics:

Age: {row['age']}
Race: {row['race']}
Gender: {row['gender']}
State: {row['state']}
Education Level: {row['education_level']}
2024 congressional election vote: {row['past_vote']}
```

## How PersonaGen builds a profile

`stratification_cell()` formats a profile locally without calling a
model. PersonaGen opens with “You are a respondent from a survey panel.”
Each study can choose its own fields. For a US profile, the default
label for `past_vote` is “House of Representatives vote on November 5th
2024”.

The Canadian example below is illustrative. The country, age and
occupation come from this example. The names on the left of `fields` are
display labels. The values on the right are input column names.

``` r
library(personagen)
cell <- data.frame(panel_id = "007", age = 38, work = "Baker", weight = 1.2)
profile <- stratification_cell(country = "Canada",
                               fields = c(Age = "age", Occupation = "work"))
p <- generate_persona(cell, list(profile), date = "2025-03-15")
cat(p$profile)
```

    You are a respondent from a survey panel. You live in Canada.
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
