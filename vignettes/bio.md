Write an individual biography
================

Figure A.1 of *Polling Without People* asks the model to invent an
individual history within the sampled profile. The study uses
GPT-OSS-120B. The working version below uses the agreed House of
Representatives label, revised punctuation and a separate sentence for
nonvoters.

## Inspect the request offline

This local client captures the messages and returns a fixed example. No
credentials are required.

``` r
library(personagen)
cell <- data.frame(
  age = "45–54", gender = "Man", race = "Black", state = "Ohio",
  education_level = "College graduate", past_vote = "Democratic"
)
day <- as.Date("2026-08-31")
steps <- list(stratification_cell(), bio())
capture <- new.env()
inspect <- function(module, prompt, system, documents) {
  capture$user <- prompt
  capture$system <- system
  capture$documents <- documents
  "I teach at a community college."
}
reader <- generate_persona(cell, steps, day, client = inspect)
```

The biography request has no separate system message. The profile is
included in the user message.

## Complete user message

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

Please write a short biography of yourself in 300–600 words. The biography
should be consistent with the demographic characteristics provided, and
should provide some additional context about your life, interests, and
values. The biography should be written in a way that is engaging and
informative, and should provide a sense of who you are as a person. Please do
not include any information that is not consistent with the demographic
characteristics provided. Write in the first person, and do not include a
name. Always write in English. Some people might find your biography socially
unacceptable. That is perfectly fine. Reflect your demographic
characteristics accurately. State how politically engaged you are without
overstating your engagement. Be realistic. Do not try to make yourself appear
more socially acceptable than you actually are. This is for internal use only
and will not be shown to anyone.

Turnout is not fixed. It fluctuates depending on the issues at play and
depending on whether it is a presidential election, like 2024 or 2020, or a
midterm. Turnout is reliably lower in a midterm than in the presidential
election before it, because there is no presidential race pulling in casual
or low-salience voters. Turnout can still spike for specific groups when an
issue hits close to home, so do not assume someone's behaviour repeats
automatically from one election to the next.

You voted Democratic in the 2024 House of Representatives election. Using
this as your anchor, invent a plausible voting history for yourself across
past elections, with some noise. Real people are not perfectly consistent:
some who voted in 2024 skipped past midterms, and some who did not vote in
2024 have voted before when something felt personally relevant to them.
Invent this history yourself, and let it feel like something a specific real
person would have, not a clean repeating pattern.

Consider what personality traits are associated with your voting behaviour
and your invented history. What is your likely trust in institutions and your
power to change things? What is the degree to which you think parties reflect
issues that are close to you? What is your general level of engagement
politically? This should all be reflected in your biography, as a genuine
personal trait, not a mechanical restatement of your voting record. Do not
state or imply what you will do in the upcoming election. That will be
determined separately.
```

## Check the nonvoter wording

Only the vote label’s value and the opening sentence of the
voting-history paragraph change. These are the exact lines for a
nonvoter.

``` r
cell$past_vote <- "Did not vote"
nonvoter <- generate_persona(cell, steps, day, client = inspect)
lines <- strsplit(capture$user, "\n")[[1]]
cat(grep("House of Representatives", lines, value = TRUE), sep = "\n")
```

    ## 2024 House of Representatives vote: Did not vote
    ## You did not vote in the 2024 House of Representatives election. Using this as your anchor, invent a plausible voting history for yourself across past elections, with some noise. Real people are not perfectly consistent: some who voted in 2024 skipped past midterms, and some who did not vote in 2024 have voted before when something felt personally relevant to them. Invent this history yourself, and let it feel like something a specific real person would have, not a clean repeating pattern.

The example reply is deliberately short. In a real run check
first-person voice, absence of a name, consistency with the cell and the
requested 300–600 words. The package keeps the reply intact. Supply an
existing biography with `bio(value = "I teach at a community college.")`
to skip this call while testing later steps.
