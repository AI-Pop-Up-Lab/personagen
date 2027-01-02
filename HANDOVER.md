# PersonaGen handover · 2 January 2027

PersonaGen 0.4.0 is on `main`. The last implementation commit before this
handover was `fd0642b`. The biography review is complete for now. The owner
wants to review the remaining modules one at a time. No further prompt edits
or retrieval design have been approved.

## Where to resume

If the owner wants to continue in workflow order, start with
[03 · Media diet](vignettes/v03-media-diet.md). Compare the actual request
with Figure A.3 in the [appendix](paper/APPENDIX_POLLING_WITHOUT_PEOPLE-3.pdf).
Inspect the rendered page because the prompts are images. Show the current
and proposed wording side by side for review. The previous suggestion was
“Which five of the following news sources would you be most likely to read?”
The package still uses [the existing prompt](inst/prompts/media_diet.txt).
Keep the five-domain response contract in mind. The owner deferred changes
to media diet and event memories while we reviewed the biography.

Read [AGENTS.md](AGENTS.md) before testing. No outstanding live approval.
Do not make model or embedding calls, run paid tests or deploy without
the specific cost estimate and approval described there. Never print keys.
Use offline clients and local fixtures. No live endpoint was validated.

## Decisions to preserve

- [Jonaitis mode](R/modules.R) supports the US only. Non-US studies can
  assemble individual modules with their own fields, labels, country,
  subdivision codes and publishers. The prompts adapt the paper.
- The profile opens with “You are a respondent from a survey panel recruited
  via random-digit dialing (RDD).” It uses “socio-demographic characteristics”
  and “House of Representatives vote on November 5th 2024”. The RDD wording
  describes the role in the prompt. The package does not recruit respondents.
- [Biography](vignettes/v02-bio.md) uses respondent-facing language. Keep
  the owner's internal-thoughts sentence and the turnout explanation.
  The privacy wording is part of the prompt. Generated text is exported.
  The US voting supplement runs when a generated US profile includes
  `past_vote`. Abstention has its own sentence. The bakery reply in the
  guide is a hand-written offline example.
- Every person in the full workflow gets a media diet and news sampling.
  Judgment assignment and survey answers belong downstream in cognition.
  [JSON Lines](R/export.R) schema 1.0 is the sole export. Keep the assembled
  system prompt internal. Input columns, including IDs excluded from the
  prompt, still appear in `demographics`. Use “event memories” in prose.
  The R module is `salient_events()` and the JSON field is `event_memories`.
- [News exposure](vignettes/v06-news-exposure.md) uses daily NewsDragger
  inventories. Pass `news_pool(day - 0:6)` for a week or `news_pool(day)`
  for one day. The seven-day window ends on the simulation day. Sampling
  is across the pooled URLs. Fetch missing story text before export.

## Open research decision

NewsDragger 0.5.0 supplies the shared Wikipedia catalogue. The package
accepts a collection, event table or JSON Lines path. [Event preparation
and selection](R/events.R) and [the module](R/modules.R) filter by location
and date. Check the source revision as well as the event date for historical
work. Later edits to Wikipedia and news pages can leak future information.

[Guide 04](vignettes/v04-event-selection.md) documents the temporary draw.
For N eligible events, choose a size uniformly from zero through N and sample
without replacement. Zero skips the event request. Assigned IDs record
evidence and can differ from [what is recalled](vignettes/v05-event-memories.md).
An empty draw exports an empty array. Supplied text has null IDs.

No RAG method, embedding model or candidate budget has been chosen. When
the owner returns to this question, compare approaches offline on the same
short profile and catalogue. Consider relevance, missed prominent events,
date leakage, variation, context size and cost. Replace the temporary
sampler and guide together. Keep the disclaimer local to event selection.

## Fresh Codespace and verification

Start with `git status -sb`, [README](README.md) and the
[complete offline walkthrough](vignettes/v08-workflow.md). Do not rely on
the previous Codespace's temporary R library. Use R 4.1 or later, dependencies
from DESCRIPTION, roxygen2, knitr, rmarkdown, Pandoc and LaTeX. Install
AI-Pop-Up-Lab/newsdragger to exercise the optional offline integration tests.
Use a fresh checkpoint directory after changing inputs, prompts or models.

Run from the repository root with a writable R library. Update documentation
from its sources. Install the current checkout before rendering so the
examples use the current prompts.

```sh
export R_RD4PDF=times,hyper
Rscript -e 'roxygen2::roxygenise()'
R CMD INSTALL .
Rscript tests/pipeline.R
Rscript tools/render-guides.R
R CMD Rd2pdf --no-preview --force --output=manual.pdf .
R CMD build .
R CMD check personagen_0.4.0.tar.gz
```

Adjust the archive name after a version change. Keep build archives and
check directories out of commits. Parallel tests need local socket access.
The last full check passed, including all eight guides and the PDF manual.
Afterward guide 02 was clarified and all guides were successfully rerendered.

Keep numbered Rmd sources, generated Markdown and the official PDF manual
current. No standalone HTML previews. Guide 01 covers profiles only. Show
actual messages through offline clients and label example replies clearly.
Keep the manuscript and appendix in `paper/` until the owner requests removal.
On a version change, also update the README citation and CITATION.cff.
When asked to commit and push, review the diff, push to `origin/main` and
verify the working tree is clean.
