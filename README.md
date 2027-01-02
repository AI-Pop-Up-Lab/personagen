# PersonaGen <img src="man/figures/logo.png" align="right" width="130" alt="PersonaGen robot logo">

> **Temporary event selection.** Replace the random sampler with a validated
> retrieval model before studying recall. See the [event selection vignette](vignettes/event-selection.Rmd).

PersonaGen builds one synthetic survey participant per input row. Each person
in the full workflow gets a biography, a media diet, event memories and a sample of
news stories. The downstream cognition package chooses how to combine these
components into prompts, assigns judgment and answers questions.

```mermaid
flowchart LR
  cells[Selected demographics] --> profile[Profile]
  profile --> bio[Biography]
  bio --> diet[Media diet]
  bio --> memory[Event memories]
  events[NewsDragger catalogue] --> draw[Temporary random subset per person] --> memory
  diet --> news[Weekly reading sample]
  stories[NewsDragger articles] --> news
  cells & profile & bio & diet & memory & news --> jsonl[JSON Lines · one record per person]
  jsonl --> cognition[Downstream cognition]
```

## Try it offline

Install with `remotes::install_github("AI-Pop-Up-Lab/personagen")` using R 4.1
or later. This example supplies the text directly, so generation needs no keys.

```r
library(personagen)
cells <- data.frame(id = 101:102, age = c(30, 48), occupation = c("baker", "cook"))
day <- as.Date("2025-08-31")
articles <- data.frame(date = day, publisher = "local.example",
                       url = "https://local.example/1", text = "The market reopened.")
steps <- list(
  stratification_cell(fields = c(Age = "age", Job = "occupation")),
  bio("I work in a kitchen and start early."),
  media_diet("local.example"),
  salient_events(value = "I remember the market closing for repairs."),
  news_exposure(articles)
)
people <- generate_personas(cells, steps, day, seed = 12)
write_personas(people, "people.jsonl")
first <- jsonlite::fromJSON(readLines("people.jsonl", n = 1), simplifyVector = FALSE)
first$event_memories$text
```

## Configure a study

Use `jonaitis2026(events, articles, ...)` for the full sequence or compose a
list as above. The prompts adapt the research workflow. Inspect them in
[inst/prompts](inst/prompts). Supply a value to skip a model request or add
a custom step with `persona_module()`.

- Set `country` to the display name and `country_code` to its two-letter code.
  Defaults are United States and US. Use `fields` to choose and label any
  demographic columns. By default all columns enter the profile, so explicitly
  exclude identifiers and sampling weights. A US profile that includes
  `past_vote` uses the 2024 House election supplement.
- Set `region_field` to the column holding ISO subdivision codes. By default
  PersonaGen looks for `region`, then `state`. US state names and abbreviations
  also work. Without a region only national entries qualify.
- Pass at least five distinct domains to `publishers` for the model to choose
  five. Match these domains to the article inventory. A supplied diet can
  contain fewer outlets.

## Prepare the evidence

[NewsDragger 0.5.0](https://github.com/AI-Pop-Up-Lab/newsdragger#wiki-event-dragging)
collects Wikipedia entries and GDELT news. Install it separately with
`remotes::install_github("AI-Pop-Up-Lab/newsdragger")`. This example downloads
public data when run. Review the coverage report before generating people.

```r
batch <- newsdragger::collect_wiki_events(
  countries = "US", years = 2024:2025, include_regions = "US-SC",
  languages = "english", cache = "wiki-cache"
)
table(batch$report$status)
inventory <- news_pool(day - 0:6, country = "US")
steps <- jonaitis2026(batch, inventory, fields = c("age", "occupation"))
```

The event input can be the collection, its `events` table, or a JSON Lines
file from `write_wiki_events()`. Keep the source data with attribution and
revision links. For small studies a table of `date`, `state` and `text` also
works. Use the country code for national rows.

**Temporary sampler.** For each person, keep national and matching regional
events after `cutoff` (default 2024-06-30) through the simulation day. Exclude
uncertain dates, unfinished ranges and duplicate NewsDragger IDs. With N
eligible events, choose a count uniformly from 0 through N and sample that
many without replacement. A zero draw or empty eligible catalogue leaves
the event memories field blank and skips the event request. Supplied event memories bypass this
step. Relevance ranking remains open.

Event dates alone cannot rule out
later edits. Use archived revisions and article text for historical studies.

Each reader draws 0–120 daily minutes. The default weekly story count is
minutes divided by four, rounded to the nearest integer with ties to even,
bounded by one and the available stories. Sampling uses distinct URLs from
the simulation day and six preceding days. A missing match stops the run.
For inventories without text, call `people <- fetch_news(people)` before export.
This downloads each missing URL once across readers.

## Generate and export

Generated steps use the client documented in `?azure_client`. Chat uses
`AZURE_CHAT_URL` and `AZURE_OPENAI_API_KEY`. Grounded requests require a
Cohere v2 endpoint with `AZURE_EVENT_URL` and `AZURE_EVENT_KEY`. Keep keys
outside the repository. See [AGENTS.md](AGENTS.md) before live testing.

Use `workers` for local parallelism and `seed` for repeatable R draws.
Model responses can vary. To resume, reuse a dedicated `checkpoint` directory
with the same seed and unchanged inputs. Start a new directory after changes
to data, prompts, models or modules.

### JSON Lines for downstream cognition

`write_personas()` defaults to JSON Lines. Each UTF-8 line is one complete
record, so a reader can process a population one person at a time. Both
exports exclude the assembled system prompt. Modules you skip have no field.

| JSON field | Contents |
|---|---|
| `schema_version`, `id`, `date` | Schema "1.0", row number and ISO simulation date |
| `demographics` | All original input fields, including any input ID |
| `profile`, `biography` | Independent text components |
| `event_memories` | `text` and assigned `event_ids`. An empty draw gives `[]`. Supplied text gives `null` IDs |
| `media_diet` | Array of publisher domains |
| `news_exposure` | `daily_minutes`, `eligible`, `status` and an `articles` array with full text and source fields |
| `custom`, `settings` | Extra modules keyed by name, and generation metadata |

The temporary random event sampler needs a validated replacement. Keep
the source catalogue alongside the records to look up evidence IDs.

### Optional CSV for analysis

Use `write_personas(people, "people.csv")` for a flat table. An explicit
`format = "csv"` or `format = "jsonl"` overrides the filename. For existing
scripts writing CSV to extensionless paths, add `format = "csv"`.

| CSV fields | Contents |
|---|---|
| `id`, `date`, `cell_*` | Row number, simulation day and every original input field |
| `event_count`, `event_ids` | Temporary random draw size and IDs as a JSON array, for catalogue runs |
| `profile`, `bio`, `salient_events` | Profile, biography and event memories |
| `media_diet_1`, `media_diet_2`, … | One domain per column |
| `news_minutes`, `news_eligible`, `news_count`, `news_status` | Daily time, available and selected counts, draw status |
| `article_1_text`, `article_1_url`, … | Each article field by draw position, blank when absent |
| `settings` | Generation metadata as JSON |

Custom modules get their own columns. Structured custom values use JSON.
The in-memory persona retains its nested fields. Run `Rscript tests/pipeline.R`
after installing the package to check the workflow offline.
