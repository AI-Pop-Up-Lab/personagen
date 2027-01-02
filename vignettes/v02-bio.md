02 · Biography generation
================

## Inspect the biography request offline

Jonaitis mode (`jonaitis2026()`) currently supports US studies only.
This guide runs its profile and biography steps separately to show how
`past_vote` changes the instructions. The offline client prints the
actual prompt and returns a fixed, hand-written sentence about a baker.
That sentence lets us check where the reply is stored without calling a
model. The real instructions request 300–600 words in the first person,
without a name. Both runs print the full user message, wrapped for
readability. Biography generation sends no separate system message or
event documents.

``` r
library(personagen)
cell <- data.frame(age = 38, occupation = "Baker", past_vote = "Did not vote")
day <- as.Date("2025-03-15")
example_reply <- "I open the bakery before dawn and spend afternoons tending my garden."
inspect <- function(module, prompt, system, documents) {
  stopifnot(module == "bio", is.null(system), is.null(documents))
  cat("User message\n")
  for (line in strsplit(prompt, "\n")[[1]]) {
    cat(paste(strwrap(line, 72), collapse = "\n"), "\n", sep = "")
  }
  return(example_reply)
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
    ## Please write a short biography of yourself in 300–600 words. Describe
    ## yourself in your own words. Tell us about your life, your background,
    ## your personal experiences, your interests and your values. Write in the
    ## first person, and do not include a name. Always write in English.
    ##
    ## You may have experiences, opinions or beliefs that others would
    ## disapprove of. That is perfectly fine. State how politically engaged
    ## you are without overstating your engagement. Please answer honestly,
    ## regardless of what others might think. This is a reflection of your
    ## internal thoughts, and will not be shown to anyone.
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
    ## 5th 2024. Think back to earlier elections. Which ones did you vote in,
    ## which did you sit out, and what influenced those decisions? Your
    ## participation may have varied from one election to the next. For
    ## example, some people who voted in 2024 skipped earlier midterms, and
    ## some who did not vote in 2024 voted in earlier elections when an issue
    ## felt personally relevant. Describe your own experience, including any
    ## changes in how you voted or whether you took part.
    ##
    ## Consider what personality traits are associated with your voting
    ## behaviour over the years. How much do you trust institutions? How much
    ## influence do you feel you have over the decisions that affect your
    ## life? What is the degree to which you think parties reflect issues that
    ## are close to you? What is your general level of engagement politically?
    ## Explain how your experiences have shaped your views and political
    ## engagement. Do not state or imply what you will do in the upcoming
    ## election.

``` r
stopifnot(identical(p$bio, example_reply))
```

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
    ## Please write a short biography of yourself in 300–600 words. Describe
    ## yourself in your own words. Tell us about your life, your background,
    ## your personal experiences, your interests and your values. Write in the
    ## first person, and do not include a name. Always write in English.
    ##
    ## You may have experiences, opinions or beliefs that others would
    ## disapprove of. That is perfectly fine. State how politically engaged
    ## you are without overstating your engagement. Please answer honestly,
    ## regardless of what others might think. This is a reflection of your
    ## internal thoughts, and will not be shown to anyone.

## Reuse a biography

A supplied biography skips the request entirely. In R it lives in
`p$bio`. In the JSON Lines record the field is `biography`.

``` r
fixed <- generate_persona(cell, list(bio(p$bio)), day)
stopifnot(identical(fixed$bio, p$bio))
cat("Hand-written example reply stored in fixed$bio\n", fixed$bio, sep = "")
```

    ## Hand-written example reply stored in fixed$bio
    ## I open the bakery before dawn and spend afternoons tending my garden.

With a live client, the biography field would contain the model’s full
reply.
