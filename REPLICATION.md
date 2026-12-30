# Replication record

The primary sources are Figure 1 of *Polling Without People* and appendix
Figures A.1–A.3 and pages A–23 to A–24. The comparison below refers to
[sampling-pipeline at e8f1db0](https://github.com/AI-Pop-Up-Lab/sampling-pipeline/tree/e8f1db066878ac7059bb45404bf2e30c0abf1857).
Use this record when deciding which results can be compared.

## What was transcribed

The [side-by-side review](prompt-review.html) preserves the paper and draft.
The [active templates](inst/prompts) include the agreed A.1 edits. The
label is “2024 House of Representatives vote”. The nonvoter sentence
reads “You did not vote in the 2024 House of Representatives election.”
Grammar and punctuation were edited for readability. A.2 and A.3 retain
the published wording pending review. Generated prose is returned unchanged.

The draft's top-level news.py concerns the Netherlands. The active US code
is in main.py, modules/news.py, modules/biography.py and modules/chat.py.
The older promptcard.md uses different fields. The draft's Azure model is
an environment variable. The appendix supplies the model names. The chat
helper supplies temperature 0.7. Its Command R+ call leaves sampling
parameters unspecified.

## Differences affecting the study

| Source | Finding | Current R behaviour |
| --- | --- | --- |
| biography.py 68–85, 103–107 | A.1 uses “congressional election vote” where Python uses “house of representatives vote”. A.2 says “Ensure they are consistent” where Python says “Ensure that you are consistent”. | Edited A.1 as described above. A.3 has the same ten domains. |
| biography.py 98–132 | The loop overwrites its event list after each person. A different state can lose all its local documents. The context can include a missing memory before it has been generated. | Each row filters the original evidence independently. A.2 and A.3 see the profile and biography. |
| memory.py and chat.py 34–45 | The draft uses annual Wikipedia pages for 2024–26, with just the first 1,500 characters per document. The national scraper returns lines and the state scraper returns text. | Supply dated, reviewed entries. Current filtering takes July 2024 through the simulation day. No automated extraction from annual pages. |
| biography.py 116–132 and main.py 259 | The helper includes district and additional instructions. The survey call joins only the biography and memory. Figure 1 includes demographics. | Profile from A.1, biography and memory, separated by blank lines. No additional district or invented system instructions. |
| main.py 198–203 and modules/news.py 81,119 | Subtracting seven days then including both endpoints gives eight dates, including survey day. | Use seven dates ending on the survey date, inclusive. |
| main.py 278–307 | Only constructors receive news. No matches can skip a respondent. Rounding forces at least one despite the published 0–30 range. | Assign a pathway with probability 0.5 of construction. Only constructors draw. Round and cap, with at least one if available. Stop generation for review on no_match. |
| main.py 293–307 | Sampling uses tone_activity, absent from the article description and standard NewsDragger inventory. | Use uniform NewsDragger sampling. Distinct URLs, without replacement. |
| main.py 272–277 | The draft derives random seeds from biography and panel date. | R draws reproducible per-row seeds from a run seed. Exact Python draws will differ. |
| biography.py 63–66, 88–89 | Saving after biography and skipping rows with a biography can leave incomplete memories and diets. | Checkpoint complete rows only. |
| main.py 288 | The draft evaluates a model-generated source list as code. | Parse a literal list and validate domains without execution. |

NewsDragger replaces Newspaper4k at the project owner's request. Extraction
can change the text or availability of a story. Retain the exported CSV
for exact replay. Figure A.4 and all judgement tasks belong downstream.
