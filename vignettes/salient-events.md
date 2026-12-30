Select memories from dated events
================

Figure A.2 asks Command R+ to select memories relevant to a person. The
current module sends every eligible entry in a supplied table. The
example uses invented entries to show which documents reach the model.
The Wikipedia retrieval design is under review.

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
events <- data.frame(
  date = day + c(-100, -30, -5, 1),
  state = c("US", "Ohio", "Oregon", "Ohio"),
  text = c("Congress funded college grants.", "Ohio expanded tuition aid.",
           "Oregon funded a rail line.", "Ohio announced a new grant.")
)
steps <- list(stratification_cell(), bio("I teach at a community college."),
              salient_events(events))
capture <- new.env()
inspect <- function(module, prompt, system, documents) {
  capture$user <- prompt
  capture$system <- system
  capture$documents <- documents
  "I remember the expansion of tuition aid in Ohio."
}
reader <- generate_persona(cell, steps, day, client = inspect)
```

## Complete system message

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

I teach at a community college.
```

## Complete user message

``` text
Based on your biography, you will be presented with a list of events up to
this date. This is what has happened in the US and your state in the past few
years. Given your biography, demographics, and political activity, write a
number of events that would be salient to you in answering questions about
politics. Ensure they are consistent with your biography and demographic
characteristics, even if it would not be socially acceptable, that is
ABSOLUTELY FINE. Your response should be no longer than 200 words and be a
list of the most salient events for you.

Today's date is 2026-08-31. Ignore any events that have happened after this
date.
```

## Complete evidence for this example

The event client sends the title and text of each retained entry as
structured evidence. Inspect those fields separately from the messages.

``` r
for (doc in capture$documents) cat(doc$title, doc$text, sep = "\n")
```

    ## 2026-05-23 US
    ## Congress funded college grants.
    ## 2026-08-01 Ohio
    ## Ohio expanded tuition aid.

``` r
stopifnot(length(capture$documents) == 2)
```

National entries use `US`. Ohio is matched from the cell. The Oregon
entry and tomorrow’s announcement are excluded. The current lower bound
is 1 July 2024, immediately after the assumed June 2024 training cutoff.
A row without eligible evidence stops before the event request.

## Review a memory

``` r
reader$salient_events
```

    ## [1] "I remember the expansion of tuition aid in Ohio."

Check whether the memory is supported by a supplied entry and whether it
respects the 200-word instruction. For historical work, archive dated
Wikipedia revisions and remove information learned after the simulation
date. An event date alone cannot identify retrospective edits. Supply
`salient_events(value = "I remember the tuition debate.")` to hold
memory fixed while testing another module.
