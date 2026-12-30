# PersonaGen <img src="man/figures/logo.png" align="right" width="180" alt="PersonaGen robot logo">

Turn a sample of population cells into individual survey personae. Each
persona has a system prompt you can use in a conversation. Its reading
budget, media diet and selected articles travel alongside that prompt, so
you can decide when to show it the news.

[Reference manual](manual.pdf) · [Full workflow](vignettes/workflow.md) · [Replication decisions](REPLICATION.md) · [Side-by-side prompts](prompt-review.html)

**Research preview.** The `jonaitis2026()` sequence uses the appendix
prompts with the agreed biography edits. Several differences between the manuscript and Python draft still
need adjudication. Describe your settings when reporting results.

<br clear="right">

## How a persona is built

Follow one sampled row through `jonaitis2026()`. For a sample, PersonaGen
can run several rows in parallel. The arrows show which information each
step uses. Both the media diet and the event memories draw on the same
profile and biography.

```mermaid
flowchart TD
    cells["SynthFrame or another frame<br/>One sampled row per person"] --> profile["Stratification cell<br/>Demographic and voting profile"]
    profile --> bio["LLM · First-person biography"]
    bio --> context["Profile + biography"]
    profile --> context

    events["Supplied event log<br/>National and state entries<br/>through the simulation date"] --> memory
    context --> memory["LLM · Salient events<br/>and personal memories"]
    context --> diet["LLM · Media diet<br/>5 of 10 publishers"]
    context --> prompt["System prompt<br/>Profile + biography + memories"]
    memory --> prompt

    cells --> role{"Random pathway assignment<br/>50% construction by default"}
    role -->|Retriever| skip["Skip news exposure"]
    role -->|Constructor| budget["Draw daily reading time<br/>Convert to a weekly article count"]
    inventory["NewsDragger · GDELT<br/>Survey date and six prior days"] --> pool
    diet --> pool["Match publishers and dates<br/>for constructors"]
    pool --> draw["Sample distinct URLs uniformly"]
    budget --> draw
    draw --> fetch["Fetch full article text<br/>once per distinct URL"]

    prompt --> person["Persona object<br/>Cell, date, prompt, diet, pathway,<br/>news and generation settings"]
    diet --> person
    skip --> person
    fetch --> person
    person --> csv["CSV · one row per person"]
    csv -->|System prompt| chat["Conversation"]
    csv -->|Prompt, pathway and any stories| survey["Downstream survey cognition"]

    classDef source fill:#edf3fa,stroke:#456485,color:#18344c
    classDef result fill:#d9f3ea,stroke:#267660,color:#103e34
    classDef decision fill:#fff1d2,stroke:#ac741c,color:#563800
    class cells,events,inventory source
    class prompt,person,csv result
    class role decision
```

The **system prompt** contains the profile, biography and memories.
The **persona object** also keeps the media diet, pathway and news in
separate fields. Only constructors draw stories. If no eligible URL
matches a constructor's diet, generation stops for review.

## Vignettes

Each guide runs offline. The model examples show the full messages for
a sample cell. Long lines wrap for readability.

| Guide | Read on GitHub | R Markdown |
| --- | --- | --- |
| Stratification cell | [Read](vignettes/stratification-cell.md) | [Source](vignettes/stratification-cell.Rmd) |
| Biography | [Read](vignettes/bio.md) | [Source](vignettes/bio.Rmd) |
| Media diet | [Read](vignettes/media-diet.md) | [Source](vignettes/media-diet.Rmd) |
| Salient events | [Read](vignettes/salient-events.md) | [Source](vignettes/salient-events.Rmd) |
| Judgement pathway | [Read](vignettes/pathway.md) | [Source](vignettes/pathway.Rmd) |
| News exposure | [Read](vignettes/news-exposure.md) | [Source](vignettes/news-exposure.Rmd) |
| Complete workflow | [Read](vignettes/workflow.md) | [Source](vignettes/workflow.Rmd) |

## Install

```r
install.packages("remotes")
remotes::install_github("AI-Pop-Up-Lab/personagen", build_vignettes = TRUE)
```

For live news, also install
[NewsDragger](https://github.com/AI-Pop-Up-Lab/newsdragger) with
`remotes::install_github("AI-Pop-Up-Lab/newsdragger")`.
You can work entirely offline with an existing article collection.

## Try one reader

This example uses supplied text and makes no network requests.

```r
library(personagen)

cell <- data.frame(
  age = "35–44", race = "White", gender = "Woman", state = "Ohio",
  education_level = "Some college", past_vote = "Did not vote"
)
pool <- data.frame(
  date = "2026-08-27", publisher = "cnn.com",
  url = "https://example.org/transit",
  text = "The city will extend evening bus service in October."
)

steps <- list(
  stratification_cell(),
  bio("I work the late shift at a hotel. My sister drives me home."),
  media_diet("cnn.com"),
  salient_events(value = "I remember the council debate over evening buses."),
  pathway(value = "constructor"),
  news_exposure(pool, minutes = 15)
)
reader <- generate_persona(cell, steps, date = "2026-08-31")
cat(as_system_prompt(reader))
reader$news$articles$text
write_personas(reader, "reader.csv")
```

The example fixes reading time and assignment. The
[news vignette](vignettes/news-exposure.md) shows the stochastic
version and explains the choice.

## Generate a sample

Supply a data frame with one row per sampled person. If you have a
[SynthFrame](https://github.com/AI-Pop-Up-Lab/synthframe) population
table, draw your sample first. Preserve repeated rows. PersonaGen never
expands counts or draws cells.

With Azure configured, a dated event table and a NewsDragger inventory,
the workflow is:

```r
steps <- jonaitis2026(events, inventory)
people <- generate_personas(
  sampled_cells, steps, date = "2026-08-31",
  workers = 4, seed = 41, checkpoint = "wave-01"
)
people <- fetch_news(people)
write_personas(people, "wave-01.csv")
```

Each person is assigned to construction or retrieval once. Only constructors
draw news. The seven-day window ends on the survey date, inclusive.
The CSV contains a row per person with a separate `pathway` column. Decode `news` with
`jsonlite::fromJSON()` to retrieve full article text. PersonaGen stops
before interpreting those stories or answering survey questions.

## Cite and build

Use `citation("personagen")` for the installed version and BibTeX.
Cite Jonaitis et al., *Polling Without People*, separately when using
their method.

To rebuild the manual with R and LaTeX, run
`R_RD4PDF=times,hyper R CMD Rd2pdf --no-preview --force --output=manual.pdf .`.

After installing the current package, run `Rscript tools/render-guides.R`
to refresh the GitHub versions of all seven guides.
