# PersonaGen <img src="man/figures/logo.png" align="right" width="130" alt="PersonaGen robot logo">

PersonaGen builds one synthetic survey participant per input row. Each person
in the full workflow gets a biography, a media diet, event memories and a sample of
news stories. The downstream cognition package chooses how to combine these
components into prompts, assigns judgment and answers questions.

```mermaid
flowchart LR
  cells[Selected socio-demographics] --> profile[Profile]
  profile --> bio[Biography]
  bio --> diet[Media diet]
  bio --> memory[Event memories]
  events[NewsDragger catalogue] --> draw[Temporary random subset per person] --> memory
  diet --> news[Weekly reading sample]
  stories[NewsDragger articles] --> news
  cells & profile & bio & diet & memory & news --> jsonl[JSON Lines · one record per person]
  jsonl --> cognition[Downstream cognition]
```

## Suggested citation

Run `citation("personagen")` in R for the installed version or
`toBibtex(citation("personagen"))` for BibTeX.

### APA

Cerina, R., & Jonaitis, D. (2027). *PersonaGen* (Version 0.4.0) [Computer software]. [GitHub](https://github.com/AI-Pop-Up-Lab/personagen)

### BibTeX

```bibtex
@Manual{cerina_jonaitis_2027_personagen,
  title   = {{PersonaGen}},
  author  = {Roberto Cerina and Danielius Jonaitis},
  year    = {2027},
  note    = {R package version 0.4.0},
  url     = {https://github.com/AI-Pop-Up-Lab/personagen}
}
```

If you use the research method behind `jonaitis2026()`, also cite
Jonaitis et al. (2026), [*Polling Without People*](https://doi.org/10.1017/S1049096526103084),
*PS: Political Science & Politics*. PersonaGen adapts the method.

## Install from GitHub

Use R 4.1 or later. Install `remotes` once.

```r
install.packages("remotes")
remotes::install_github("AI-Pop-Up-Lab/personagen", upgrade = "never")
```

To read the guides inside R, install Pandoc, then run

```r
install.packages(c("knitr", "rmarkdown"))
remotes::install_github("AI-Pop-Up-Lab/personagen", build_vignettes = TRUE,
                        force = TRUE, upgrade = "never")
vignette("v04-event-selection", package = "personagen")
```

## Guides and reference

[PersonaGen R reference manual](manual.pdf) · [Complete workflow](vignettes/v08-workflow.md)

Each guide runs offline. The rendered Markdown shows the messages passed
to the example clients and the event documents supplied separately. Local
steps explain when no prompt is sent. Guide 08 traces the full sequence.

| Guide | R Markdown source |
|---|---|
| [01 · Socio-demographic characteristics and the persona profile](vignettes/v01-stratification-cell.md) | [v01-stratification-cell.Rmd](vignettes/v01-stratification-cell.Rmd) |
| [02 · Biography generation](vignettes/v02-bio.md) | [v02-bio.Rmd](vignettes/v02-bio.Rmd) |
| [03 · Media diet and publisher choice](vignettes/v03-media-diet.md) | [v03-media-diet.Rmd](vignettes/v03-media-diet.Rmd) |
| [04 · Temporary random event selection](vignettes/v04-event-selection.md) | [v04-event-selection.Rmd](vignettes/v04-event-selection.Rmd) |
| [05 · Event memories from assigned evidence](vignettes/v05-event-memories.md) | [v05-event-memories.Rmd](vignettes/v05-event-memories.Rmd) |
| [06 · Weekly news exposure and article retrieval](vignettes/v06-news-exposure.md) | [v06-news-exposure.Rmd](vignettes/v06-news-exposure.Rmd) |
| [07 · Adding a custom persona module](vignettes/v07-custom-modules.md) | [v07-custom-modules.Rmd](vignettes/v07-custom-modules.Rmd) |
| [08 · From sampled rows to JSON Lines](vignettes/v08-workflow.md) | [v08-workflow.Rmd](vignettes/v08-workflow.Rmd) |

## Try it offline

This example supplies the text directly, so generation needs no keys.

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

Jonaitis mode (`jonaitis2026()`) currently supports US studies only. It
assumes a US survey panel, US election context and a US event catalogue.
For other countries, compose a list of individual modules as above.
Inspect the prompts in
[inst/prompts](inst/prompts). Supply a value to skip a model request or add
a custom step with `persona_module()`.

- For a custom workflow, set `country` in `stratification_cell()` and the
  two-letter `country_code` in `salient_events()`. Use `fields` to choose and label any
  socio-demographic columns. By default all columns enter the profile, so explicitly
  exclude identifiers and sampling weights. A US profile that includes
  `past_vote` uses the 2024 House of Representatives election supplement.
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

### Event selection

> Replace the random sampler with a validated
> retrieval model before studying recall. See the [event selection vignette](vignettes/v04-event-selection.md).

For each person, keep national and matching regional
events after `cutoff` (default 2024-06-30) through the simulation day. Exclude
uncertain dates, unfinished ranges and duplicate NewsDragger IDs. With N
eligible events, choose a count uniformly from 0 through N and sample that
many without replacement. A zero draw or empty eligible catalogue leaves
the event memories field blank and skips the event request. Supplied event memories bypass this
step. Relevance ranking remains open.

Event dates alone cannot rule out
later edits. Use archived revisions and article text for historical studies.

### News exposure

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

`write_personas()` writes JSON Lines only. Each UTF-8 line is one complete
record, so a reader can process a population one person at a time. The export excludes the assembled system prompt. Modules you skip have no field.

| JSON field | Contents |
|---|---|
| `schema_version`, `id`, `date` | Schema "1.0", row number and ISO simulation date |
| `demographics` | All original input fields, including any input ID |
| `profile`, `biography` | Independent text components |
| `event_memories` | `text` and assigned `event_ids`. An empty draw gives `[]`. Supplied text gives `null` IDs |
| `media_diet` | Array of publisher domains |
| `news_exposure` | `daily_minutes`, `eligible`, `status` and an `articles` array with full text and source fields |
| `custom`, `settings` | Extra modules keyed by name, and generation metadata |

Keep the source catalogue alongside the records to look up evidence IDs.

Run `Rscript tests/pipeline.R` after installing the package to check the workflow offline.

## Related packages and support

- [SynthFrame](https://github.com/AI-Pop-Up-Lab/synthframe) extends and calibrates population frames. Sample one row per person before calling PersonaGen.
- [NewsDragger](https://github.com/AI-Pop-Up-Lab/newsdragger) supplies event catalogues and news articles. Keep the source attribution and licensing information with your data.

Use `citation("synthframe")` or `citation("newsdragger")` to cite the packages
you used. See `help(package = "personagen")` for the function reference.
To refresh the help, install the checkout, render the guides and build the
manual, run these commands from the repository root with roxygen2, knitr,
rmarkdown, Pandoc and LaTeX installed.

```sh
Rscript -e 'roxygen2::roxygenise()'
R CMD INSTALL .
Rscript tools/render-guides.R
R_RD4PDF=times,hyper R CMD Rd2pdf --no-preview --force --output=manual.pdf .
```

[R source](R) · [Offline tests](tests) · [Report an issue](https://github.com/AI-Pop-Up-Lab/personagen/issues) · [MIT license](LICENSE.md)
