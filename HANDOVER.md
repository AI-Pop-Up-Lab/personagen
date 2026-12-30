# PersonaGen handover · 30 December 2026

**Resume at the memory design discussion.** The owner paused before choosing
how to retrieve events. No new retrieval method has been approved. Begin with
a short discussion of the alternatives below. The package is a working
research preview (0.1.0). Do not advertise exact reproduction of the paper.

## Read first

1. [AGENTS.md](AGENTS.md) governs all live calls and deployments. No live
   Azure, Cohere or embedding tests were run. There is no outstanding approval.
2. [README](README.md) links to the six module guides and the complete
   [workflow](vignettes/workflow.md). [REPLICATION.md](REPLICATION.md)
   records differences between the manuscript, draft and R code.
3. [Prompt comparison](prompt-review.html) compares the original appendix and
   Python draft side by side. Open the HTML locally. The current R text is in
   [inst/prompts](inst/prompts). Do not overwrite the historical comparison
   with the edited prompts.
4. The owner supplied [the manuscript](ACCEPTED_MANUSCRIPT_CERINA-1.docx)
   and [appendix](APPENDIX_POLLING_WITHOUT_PEOPLE-3.pdf). Start with Figure 1,
   Figures A.1–A.3 and pp. A–23 to A–24. The prompts are images in the PDF.
   Read the rendered pages. Figure A.4 belongs downstream.

The owner wants concise discussion, legible idiomatic R and precise documentation.
Review one prompt at a time, showing the paper, Python and proposed wording
side by side. Flag disagreements and ask before settling them. Preserve the
reason for each change. Follow the sibling packages' conventions.

## Scope and integration

A user supplies one sampled cell or a data frame of sampled cells. Repeated
cells represent separate individuals. Sampling and expansion of population
counts stay upstream. The target is one to about 10,000 people per run.
Each person needs a reusable constitution, structured fields and the actual
texts of any stories selected. PersonaGen assigns construction or retrieval.
Question interpretation, news interpretation, judgement, turnout, vote choice
and CASM administration stay downstream.

Sources inspected in this session were
[SynthFrame](https://github.com/AI-Pop-Up-Lab/synthframe/tree/398472a2efca3c10b1540552babbe48ce6fd6a58),
[NewsDragger](https://github.com/AI-Pop-Up-Lab/newsdragger/tree/fbba2be156c357986ed40f3c936b2747fbceb290)
and the public [Python draft](https://github.com/AI-Pop-Up-Lab/sampling-pipeline/tree/e8f1db066878ac7059bb45404bf2e30c0abf1857).
Local temporary checkouts are disposable. SynthFrame integration is by labelled
data frame. NewsDragger is an optional dependency for inventories and downloads.
The R sampler implements the same uniform URL rule locally across multiple days.

## What runs today

| File | Responsibility |
| --- | --- |
| [R/generate.R](R/generate.R) | Single and multiple generation, ordered steps, per-row local RNG seeds, socket workers, checkpoints, prompt assembly |
| [R/modules.R](R/modules.R) | Module constructors, profile, biography, diet, memories, current jonaitis2026 sequence |
| [R/client.R](R/client.R) | Deferred model requests, pluggable client, Azure chat and Cohere-compatible document requests |
| [R/news.R](R/news.R) | Inventory, assignment, weekly draw, matching diagnostics and deduplicated downloads |
| [R/export.R](R/export.R) | Data frame conversion and self-contained UTF-8 CSV |
| [tests/pipeline.R](tests/pipeline.R) | Offline model substitutes, evidence boundaries, worker equivalence, recovery, CSV round trip, NewsDragger fixture and errors |

Current preset order is profile → biography → media diet → salient events →
pathway → news. The profile uses age, race, gender, state, education_level and
past_vote. Every original input column survives in the exported cell. Remove
sensitive columns before generation. Custom steps use persona_module() and
can return request_text(). Supplied values can bypass the corresponding model.
The client receives module, prompt, system and documents. Model replies are
strings. Checkpoints save complete personae, before deferred downloading.
Reuse only with unchanged inputs and an explicit seed. Settings checks cannot
detect all altered closures, evidence or prompts. Use a new directory after
changes. Local seeds do not guarantee deterministic model replies.

**Constitution gap.** The current system prompt concatenates profile, bio and
memories with blank lines. Media diet is a separate field. The latest request
is for labelled sections in the order demographics, biography, memories,
media diet. This remains to implement. Decide explicitly whether A.3 should
see the memories. Its current context, like A.2, is profile plus biography.
Keep pathway and article text outside the constitution. Preserve standalone
and custom modules when changing assembly.

### Decisions already made

- Use the name jonaitis2026, never alpha. The owner initially wanted exact
  reproduction and subsequently approved specific departures. Keep these
  visible. Discuss how to label a task-independent variant before claiming
  compatibility or changing the replication preset.
- A.1 now uses “2024 House of Representatives vote”, corrected English and
  punctuation, and a distinct sentence for “Did not vote”. Verified against
  the draft panel's Democratic, Republican and Did not vote labels. The
  300–600 word instruction is not an output validator.
- A.3 currently uses the ten appendix domains and requires five distinct
  listed domains. The draft's user message matches after normalising whitespace.
  Supplied diets may differ. Do not evaluate model replies as code.
- Assign the pathway once per person, default probability 0.5 of construction,
  with overrides. Reuse across questions. Only constructors draw news in
  the preset. The standalone news step draws for everyone if pathway is absent.
- Draw one integer uniformly from 0 to 120 daily minutes. Multiply by five
  days and divide by 20 minutes per story. Round ties to even, enforce at
  least one even at zero minutes, cap at available distinct URLs. Window
  includes the survey date and preceding six days. Sample uniformly without
  replacement across matching exact domains. No tone_activity weights.
- An empty constructor pool is a fatal no_match error. Include row, dates,
  outlets and diagnostic reason. No skipping, reassignment or empty CSV
  fallback. Parallel workers can finish the current batch only. Retrievers
  bypass the draw. An explicit custom count of zero is a different case.
- Use NewsDragger in place of Newspaper4k. news_pool() defaults to metadata.
  fetch_news() downloads selected URLs once across the sample. Missing
  selected text blocks write_personas(). JSON fields include cell, settings,
  media_diet and news. Decode news with jsonlite::fromJSON() to recover
  articles. Archive source text for historical replay. GDELT timestamps
  alone cannot rule out later publisher edits.

## The open problem · memories after the training cutoff

**Agreed outcome.** Given a simulation date, the post-cutoff national and
state Wikipedia logs, the demographics and the biography, produce plausible
first-person memories. Avoid anticipating any survey topic or question.
People can remember different numbers of events, including none. Let the
bio inform attentiveness, geographic relevance and whether even widely known
facts are familiar. Avoid prescribing opinions, assigning relevance from
identity alone or labelling events as politically important in advance.
The owner wants a simple, affordable and general method.

**Present limitation.** salient_events() takes a supplied date/state/text
table. It sends all eligible US and matching state entries from 1 July 2024
through the simulation day as documents. It stops on no eligible evidence.
That differs from having evidence and remembering nothing. Empty model
strings currently fail validation. Define an explicit representation for
“nothing recalled”. A.2 still asks about answering political questions and
requests at most 200 words. The new neutral wording is pending review.
There is no Wikipedia downloader, historical revision selection, event
index, embedding backend, automatic prominence assessment, salience scoring
or separate world_context() step. None of the proposed candidate numbers
or weights has been validated.

### Why revisit the Python draft?

The active files are modules/memory.py, modules/biography.py,
modules/chat.py, main.py and modules/news.py. Top-level news.py concerns
the Netherlands. The public draft may differ from the actual study run.
In the draft each annual national or state log becomes one document.
The same helper used for news interpretation sends only the first 1,500
**characters** per document to Command R+ via Chat V2. For California,
2024–26, six logs totalled 405,319 characters and at most 9,000 were sent.
The 2025 national log had 144,086 characters and the Events heading began
around character 6,625. The introduction can contain major developments
but misses the dated chronology. No documented Cohere requirement for
that cutoff was found. The author's reason is unknown. The Python loop
also destructively narrows the source list between respondents.

This is document-grounded RAG. The application retrieves by geography and
year. The supplied snippets consume context. There is no explicit embedding
or reranking call and no evidence that the full pages can be searched by
the model after truncation. See [Cohere's RAG guide](https://docs.cohere.com/v2/docs/retrieval-augmented-generation-rag)
and [Command R+](https://docs.cohere.com/docs/command-r-plus).
The original helper returns citations. The R client currently extracts
only response text. Consider retaining event IDs and evidence separately.

### Options discussed, still undecided

1. Construct one reusable catalogue of individual dated events from archived
   revisions available as of the simulation date. Keep geography, stable ID,
   description, revision, URL and a record of exclusions. Avoid future
   information, remove duplicate reports and account for changing cutoffs.
   The same catalogue can support different personal selections.
2. Compare local retrieval using the entire biography and demographics,
   separate biography sentences, or short search queries generated with the
   biography. Whole biographies can dilute details. Sentence retrieval keeps
   original wording but may lose context. Generated queries may introduce
   stereotypes and would change A.1 output parsing. No approach was chosen.
   A simple local keyword baseline is also worth testing before new dependencies.
3. If embeddings are used, encode each event once, cache by model and source
   version, and compare locally to each persona's text using cosine similarity.
   Similarity offers candidates. It does not establish awareness or recall.
   Consider a small shared set of broadly prominent candidates to catch events
   with low semantic overlap. The owner accepts LLM prominence assessment in
   principle. No paid scoring is approved. Earlier discussions entertained
   universal facts in world_context(). The latest preference is to let the
   biography determine awareness, even of the president.
4. A single generative call per person could select memories from bounded
   evidence. Review the proposed neutral A.2 alongside both originals before
   implementation. Keep the final prompt independent of future survey tasks.
   Then review A.3 and system messages. Preserve provenance for each decision.
5. For validation vary candidate budgets and order, check missed events against
   independent judgements, date leakage, stability, individual differences,
   cost and evidence support. The earlier 15 prominent plus 25 personal
   candidates were examples only. Retrieval count and recalled count are
   different. [Adaptive-k](https://aclanthology.org/2025.emnlp-main.1017/)
   and [Lost in the Middle](https://aclanthology.org/2024.tacl-1.9/) concern
   context selection. [Public event memory research](https://www.sciencedirect.com/science/article/pii/S0010027721001645)
   and [Pew's survey](https://www.pewresearch.org/politics/2016/12/15/americans-name-the-10-most-significant-historic-events-of-their-lifetimes/)
   motivate heterogeneity. None establishes a universal candidate count.

**Suggested next conversation.** Show the same short biography and small
invented event list under the competing retrieval approaches. Explain which
events each would miss and ask which trade-off the owner prefers. Keep this
offline. Do not implement the last suggestion merely because it was last.

## Infrastructure, tests and maintenance

The owner supplied Azure resource and Foundry project endpoints in the
conversation. Keep environment-specific configuration outside the package.
The owner reports a GitHub repository secret AZURE_OPENAI_API_KEY. It is
not automatically present in an R session. Do not read or print secrets.
AZURE_CHAT_URL expects a complete HTTPS scoring URL. AZURE_CHAT_KEY is a
fallback. Event requests require AZURE_EVENT_URL and AZURE_EVENT_KEY with
Cohere v2 messages and documents. A generic OpenAI chat endpoint cannot
be assumed to support that format. The proposed cheap test deployment is
gpt-5.4-nano. No deployment compatibility has been verified. The historical
defaults are gpt-oss-120b at temperature 0.7 and command-r-plus-08-2024
with no explicit event sampling parameters. Model and parameter overrides
are supported. Check endpoint compatibility before proposing any test.
The client allows up to four attempts. Account for retries when estimating
costs. Follow AGENTS.md every time, including tests and embedding requests.

The previous offline check passed all seven vignettes and tests. An earlier
two-worker 10,000-row smoke test with fixed text and one story preserved
CSV order. It preceded later scheduling changes and provides no benchmark
for API throughput or realistic article sizes. No live Azure or publisher
retrieval was validated. NewsDragger's bundled fixture was tested locally.

Use R >= 4.1, the dependencies in DESCRIPTION, roxygen2, Pandoc and LaTeX.
Install NewsDragger for its optional fixture test. The session used a
temporary library at /tmp/rlib. Recreate it as needed. Run from repo root:

```sh
Rscript -e 'roxygen2::roxygenise()'
R CMD INSTALL .
Rscript tests/pipeline.R
Rscript tools/render-guides.R
R_RD4PDF=times,hyper R CMD Rd2pdf --no-preview --force --output=manual.pdf .
repo=$PWD
build=$(mktemp -d)
cd "$build"
R CMD build "$repo"
R CMD check --no-manual personagen_*.tar.gz
```

Socket workers need loopback permission. Build the manual separately.
Maintain paired Rmd and GitHub md for each module plus the complete workflow.
Model guides capture the actual messages using offline clients. Keep full
prompts visible, regenerate after changes, and update tests, REPLICATION.md,
README and manual together. The original logo and the copy in man/figures
are intentional. The paper, comparison, GitHub renderings and handover
remain in Git but are excluded from the package build.
