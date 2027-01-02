02 · Biography generation
================

## Inspect the biography request offline

The `bio()` step uses the earlier profile and the biography
instructions. This local client checks the request and returns a short
example. It never contacts a model. The real instructions request
300–600 words in the first person, without a name. Both runs print the
full user message, wrapped for readability. Biography generation sends
no separate system message or event documents.

``` r
library(personagen)
cell <- data.frame(age = 38, occupation = "Baker", past_vote = "Did not vote")
day <- as.Date("2025-03-15")
inspect <- function(module, prompt, system, documents) {
  stopifnot(module == "bio", is.null(system), is.null(documents))
  cat("User message\n")
  for (line in strsplit(prompt, "\n")[[1]]) {
    cat(paste(strwrap(line, 72), collapse = "\n"), "\n", sep = "")
  }
  "I open the bakery before dawn and spend afternoons tending my garden."
}
p <- generate_persona(cell, list(stratification_cell(), bio()), day, inspect)
```

    ## User message
    ## You are a respondent from a survey panel recruited via random-digit
    ## dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## age: 38
    ## occupation: Baker
    ## House of Representatives vote on November 5th 2024: Did not vote
    ##
    ## Please write a short biography of yourself in 300–600 words. The
    ## biography should be consistent with the socio-demographic
    ## characteristics provided, and should provide some additional context
    ## about your life, interests, and values. The biography should be written
    ## in a way that is engaging and informative, and should provide a sense
    ## of who you are as a person. Please do not include any information that
    ## is not consistent with the socio-demographic characteristics provided.
    ## Write in the first person, and do not include a name. Always write in
    ## English. Some people might find your biography socially unacceptable.
    ## That is perfectly fine. Reflect your socio-demographic characteristics
    ## accurately. State how politically engaged you are without overstating
    ## your engagement. Be realistic. Do not try to make yourself appear more
    ## socially acceptable than you actually are. This is for internal use
    ## only and will not be shown to anyone.
    ##
    ## Turnout is not fixed. It fluctuates depending on the issues at play and
    ## depending on whether it is a presidential election, like 2024 or 2020,
    ## or a midterm. Turnout is reliably lower in a midterm than in the
    ## presidential election before it, because there is no presidential race
    ## pulling in casual or low-salience voters. Turnout can still spike for
    ## specific groups when an issue hits close to home, so do not assume
    ## someone's behaviour repeats automatically from one election to the
    ## next.
    ##
    ## You did not vote in the House of Representatives election on November
    ## 5th 2024. Using this as your anchor, invent a plausible voting history
    ## for yourself across past elections, with some noise. Real people are
    ## not perfectly consistent: some who voted in 2024 skipped past midterms,
    ## and some who did not vote in 2024 have voted before when something felt
    ## personally relevant to them. Invent this history yourself, and let it
    ## feel like something a specific real person would have, not a clean
    ## repeating pattern.
    ##
    ## Consider what personality traits are associated with your voting
    ## behaviour and your invented history. What is your likely trust in
    ## institutions and your power to change things? What is the degree to
    ## which you think parties reflect issues that are close to you? What is
    ## your general level of engagement politically? This should all be
    ## reflected in your biography, as a genuine personal trait, not a
    ## mechanical restatement of your voting record. Do not state or imply
    ## what you will do in the upcoming election. That will be determined
    ## separately.

``` r
p$bio
```

    ## [1] "I open the bakery before dawn and spend afternoons tending my garden."

A generated United States profile that includes `past_vote` triggers the
2024 House of Representatives election supplement. Leave that field out
of the profile for a study that does not use it.

``` r
profile <- stratification_cell(fields = c("age", "occupation"))
other <- generate_persona(cell, list(profile, bio()), day, inspect)
```

    ## User message
    ## You are a respondent from a survey panel recruited via random-digit
    ## dialing (RDD). You live in the United States.
    ## You have the following socio-demographic characteristics:
    ##
    ## age: 38
    ## occupation: Baker
    ##
    ## Please write a short biography of yourself in 300–600 words. The
    ## biography should be consistent with the socio-demographic
    ## characteristics provided, and should provide some additional context
    ## about your life, interests, and values. The biography should be written
    ## in a way that is engaging and informative, and should provide a sense
    ## of who you are as a person. Please do not include any information that
    ## is not consistent with the socio-demographic characteristics provided.
    ## Write in the first person, and do not include a name. Always write in
    ## English. Some people might find your biography socially unacceptable.
    ## That is perfectly fine. Reflect your socio-demographic characteristics
    ## accurately. State how politically engaged you are without overstating
    ## your engagement. Be realistic. Do not try to make yourself appear more
    ## socially acceptable than you actually are. This is for internal use
    ## only and will not be shown to anyone.

## Reuse a biography

A supplied biography skips the request entirely. In R it lives in
`p$bio`. In the JSON Lines record the field is `biography`.

``` r
fixed <- generate_persona(cell, list(bio(p$bio)), day)
stopifnot(identical(fixed$bio, p$bio))
cat(as_system_prompt(fixed))
```

    ## I open the bakery before dawn and spend afternoons tending my garden.

The assembled text is available during generation. Each component stays
separate in the export.
