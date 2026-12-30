From a sampled cell to a survey file
================

Use this workflow for the US midterm setting in *Polling Without
People*. The date determines evidence eligibility. The prompts
themselves refer to the 2024 congressional election and a subsequent
midterm. Changing the date alone cannot adapt them to a different
election.

## Inspect what the model will see

``` r
library(personagen)
cell <- data.frame(
  age = "45–54", gender = "Man", race = "Black", state = "Ohio",
  education_level = "College graduate", past_vote = "Democratic"
)
day <- as.Date("2026-08-31")
profile <- generate_persona(cell, list(stratification_cell()), day)
cat(as_system_prompt(profile))
```

    ## You are a synthetic persona in a synthetic survey panel. You live in the United States. You have the following demographic characteristics:
    ##
    ## Age: 45–54
    ## Race: Black
    ## Gender: Man
    ## State: Ohio
    ## Education Level: College graduate
    ## 2024 House of Representatives vote: Democratic

Open the installed prompt files with
`system.file("prompts", package = "personagen")`. Figure A.1 asks for
300–600 words in the first person. Figure A.2 asks for at most 200 words
of memories. Figure A.3 requests five domains from a fixed list of ten.
The word limits are instructions to the models. Inspect responses for
compliance. A malformed diet stops the row.

## Assemble evidence before paying for requests

The study draws on annual Wikipedia event logs for the United States and
the respondent’s state. For historical work, archive the revisions you
used. Split entries by event date, remove later information, and keep
the source URLs with your input table. Use the same state labels as the
cells. These two entries and the article are invented for illustration.

``` r
events <- data.frame(
  date = as.Date(c("2025-01-21", "2026-05-04")),
  state = c("US", "Ohio"),
  text = c("A federal transit grant opened.", "The state announced new routes.")
)
inventory <- data.frame(
  date = day - 2, publisher = "cnn.com", url = "https://example.org/a",
  text = "The new timetable includes two evening routes."
)
```

## Build the six steps

``` r
steps <- jonaitis2026(events, inventory)
vapply(steps, function(step) step$name, character(1))
```

    ## [1] "profile"        "bio"            "media_diet"     "salient_events"
    ## [5] "pathway"        "news"

The sequence builds the profile, biography, diet and memories. It
assigns a pathway once and draws articles for constructors only. The
inventory already contains text, so this example needs no live
downloads.

## Dry run

This replacement client prints the order of the requests. It illustrates
the response format without sending data anywhere.

``` r
example_client <- function(module, prompt, system, documents) {
  message(module)
  switch(module,
    bio = "I teach at a community college and take the bus to work.",
    salient_events = "I remember the announcement about the routes.",
    media_diet = "['cnn.com', 'yahoo.com', 'aol.com', 'forbes.com', 'cbsnews.com']"
  )
}
reader <- generate_persona(cell, steps, day, example_client, seed = 42)
```

    ## bio

    ## media_diet

    ## salient_events

``` r
cat(as_system_prompt(reader))
```

    ## You are a synthetic persona in a synthetic survey panel. You live in the United States. You have the following demographic characteristics:
    ##
    ## Age: 45–54
    ## Race: Black
    ## Gender: Man
    ## State: Ohio
    ## Education Level: College graduate
    ## 2024 House of Representatives vote: Democratic
    ##
    ## I teach at a community college and take the bus to work.
    ##
    ## I remember the announcement about the routes.

``` r
reader$news
```

    ## $status
    ## [1] "selected"
    ##
    ## $minutes
    ## [1] 47
    ##
    ## $eligible
    ## [1] 1
    ##
    ## $articles
    ##         date publisher                   url
    ## 1 2026-08-29   cnn.com https://example.org/a
    ##                                             text
    ## 1 The new timetable includes two evening routes.

## Export a complete sample

``` r
cells <- cell[c(1, 1), ]
cells$respondent <- c("A", "B")
people <- generate_personas(cells, steps, day, example_client, seed = 25)
```

    ## bio

    ## media_diet

    ## salient_events

    ## bio

    ## media_diet

    ## salient_events

``` r
people <- fetch_news(people)
path <- tempfile(fileext = ".csv")
write_personas(people, path)
rows <- read.csv(path, colClasses = "character", fileEncoding = "UTF-8")
rows[c("id", "pathway")]
```

    ##   id     pathway
    ## 1  1   retriever
    ## 2  2 constructor

``` r
jsonlite::fromJSON(rows$news[1])
```

    ## $status
    ## [1] "retriever"
    ##
    ## $minutes
    ## NULL
    ##
    ## $eligible
    ## NULL
    ##
    ## $articles
    ## list()

The fixed replies above make the biographies identical. With a real
client, each row receives its own requests. Use the system prompt for a
conversation and pass news separately when the survey design calls for
it.

## Adapt the workflow

A stratification frame can describe many thousands of people in a single
row. Sample that frame before calling PersonaGen. If the same cell
occurs twice in your sample, keep both rows. Each gets its own request
and reading budget. A count column such as `N` is carried through
unchanged.

## Preserve the link to your sample

Keep a unique respondent identifier alongside the cell identifier.
PersonaGen assigns an additional `id` based on input order. This example
uses invented biographies so you can run it without an account.

``` r
library(personagen)
sampled <- data.frame(
  respondent = c("A", "B"), cell_id = 17, age = "35–44",
  race = "White", gender = "Woman", state = "Ohio",
  education_level = "Some college", past_vote = "Did not vote",
  description = c("I manage a bookshop.", "I repair bicycles.")
)

description <- persona_module(
  "bio", function(p) p$cell$description, include = TRUE
)
steps <- list(stratification_cell(), description, media_diet("cnn.com"))
people <- generate_personas(sampled, steps, "2026-08-31", seed = 25)
cat(as_system_prompt(people[[2]]))
```

    ## You are a synthetic persona in a synthetic survey panel. You live in the United States. You have the following demographic characteristics:
    ##
    ## Age: 35–44
    ## Race: White
    ## Gender: Woman
    ## State: Ohio
    ## Education Level: Some college
    ## 2024 House of Representatives vote: Did not vote
    ##
    ## I repair bicycles.

Only fields named in the published prompt reach the model through
`stratification_cell()`. Review category labels before using it. For
example, replace a survey code such as 97 with its meaning. The CSV
retains **all** input columns, so remove confidential fields before
generation.

## Extend the sequence

A module sees the results of earlier steps. Declare dependencies so
PersonaGen can identify an ordering error before the first request. Here
a custom field records the length of the biography for quality control.
It stays out of the system prompt.

``` r
length_check <- persona_module(
  "bio_words",
  function(p) length(strsplit(trimws(p$bio), "[[:space:]]+")[[1]]),
  requires = "bio"
)
steps <- c(steps, list(length_check))
people <- generate_personas(sampled, steps, "2026-08-31", seed = 25)
people[[1]]$bio_words
```

    ## [1] 4

For parallel work, keep helper functions and data inside the module’s
closure or use package-qualified functions. Socket workers start
separate R sessions and cannot see arbitrary objects in your global
environment.

## Resume a run

``` r
people <- generate_personas(
  sampled, steps, "2026-08-31", workers = 4, seed = 25,
  checkpoint = "wave-01"
)
```

Start with a few rows. A 10,000-person run with the three generated
modules can make 30,000 model requests before retries. Set workers
according to deployment quotas and memory. Each worker receives a copy
of the shared inputs. The results and their sampled stories must fit in
memory.

Repeat the same call after an interruption. Only complete individuals
are saved. A failed row repeats all its steps. Use a fresh directory
whenever you change code, supplied values or source data. The checks
compare the cell, date, seed, module names and recorded client settings.
They cannot detect every change to a closure or an external data set.
Keep the directory private and never share it between concurrent runs.

## Connect deployments

Set these variables outside your script, for example in your personal
`.Renviron`. Restart R after changing that file. Keep credentials out of
source control.

| Variable             | Expected value                                                  |
|----------------------|-----------------------------------------------------------------|
| AZURE_CHAT_URL       | Full HTTPS chat completions POST URL, including any API version |
| AZURE_OPENAI_API_KEY | Chat deployment key, with AZURE_CHAT_KEY as a fallback          |
| AZURE_EVENT_URL      | Full HTTPS URL accepting Cohere v2 chat messages and documents  |
| AZURE_EVENT_KEY      | Bearer key for the event deployment                             |

The chat deployment receives the biography and diet prompts. The event
deployment receives structured documents. Confirm your deployment
supports that interface. A generic chat endpoint may reject the
documents field. The client does not silently substitute models or
flatten evidence.

``` r
client <- azure_client(
  chat_model = "gpt-oss-120b", event_model = "command-r-plus-08-2024",
  chat_params = list(temperature = 0.7), event_params = list()
)
steps <- jonaitis2026(events, inventory)
reader <- generate_persona(cell, steps, day, client, seed = 42)
reader <- fetch_news(reader)
write_personas(reader, "reader.csv")
```

Replace model names with your deployment names when necessary. The
request settings are recorded in `reader$settings`. Keep your own record
of the model versions behind any aliases.
