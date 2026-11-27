# Requests and Politeness Across Movie Genres

Course project for Text Analysis Tools (APLN 553), Montclair State University.

**Research question:** Do characters in different movie genres make requests differently?
Using the Cornell Movie-Dialogs Corpus, this project compares action, comedy, horror and
romance films on imperatives, questions and politeness markers drawn from Brown &
Levinson's (1987) politeness theory.

Everything after part-of-speech tagging is done with standard Unix tools (`iconv`, `sed`,
`awk`, `sort`, `uniq`, `shuf`).

## Data

Cornell Movie-Dialogs Corpus (Danescu-Niculescu-Mizil & Lee, 2011): 304,713 utterances
from 617 movies, with IMDB genre labels. The corpus is not included here. Download it from
Cristian Danescu-Niculescu-Mizil's Cornell page ("Legacy Data") and put the `.txt` files
in `data/`.

`data_samples/` has the first few rows of each intermediate file so you can see the
formats without running anything.

## Setup

```bash
pip install spacy
python3 -m spacy download en_core_web_sm
```

## Running

```bash
bash run_all.sh
```

Tagging takes about 1–2 minutes. The other steps take seconds.

## Pipeline

| Step | Script | What it does |
|---|---|---|
| 1 | `scripts/01_prepare.sh` | Converts `movie_lines.txt` from Windows-1252 to UTF-8 (`iconv`) and repairs broken apostrophes (`sed`). It assigns each movie to one genre group and pulls that movie's lines (`awk`). |
| 2 | `scripts/02_tag.py` | Part-of-speech tags each line with spaCy (Penn Treebank tags), written as `word_TAG`. It reads stdin and writes stdout, so it works like any Unix filter. |
| 3 | `scripts/03_features.sh` | Counts features in each utterance from the `word_TAG` text (`awk`). |
| 4 | `scripts/04_summarize.sh` | Computes per-genre rates and a chi-square test with Cramér's V for each feature (`awk`). |
| 5 | `scripts/05_sample_check.sh` | Draws a random sample of flagged imperatives to check precision by hand (`shuf`, `awk`). |

### Genre groups

IMDB gives most movies several genres. To keep the groups separate, a movie is used only
if **exactly one** of {action, comedy, horror, romance} is in its genre list. A movie
tagged *comedy, romance* is dropped. A movie tagged *action, thriller* counts as action.

| Genre | Movies | Utterances | Words |
|---|---|---|---|
| action | 113 | 45,290 | 496,215 |
| comedy | 67 | 39,842 | 441,041 |
| horror | 71 | 26,686 | 283,188 |
| romance | 55 | 31,583 | 354,631 |

### Features

| Feature | Definition | Brown & Levinson |
|---|---|---|
| imperative | A clause whose first word is a base-form verb (`VB`), e.g. *Sit down*, or a negative imperative, e.g. *Don't move*. A clause starts at the beginning of an utterance or after `. ! ? , ; : --`. Leading *please*, interjections (`UH`) and *now/just/so/well/okay* are skipped. Excluded: auxiliary + subject (*Do you…*), *Don't you…?*, and one-word checks (*remember?*). | bald on-record request |
| imperative with *please* | An imperative clause that contains *please* | redressed request |
| question | The utterance contains *?* | — |
| please | *please* | negative politeness: minimize the imposition |
| thanks | *thank*, *thanks* | positive politeness: gratitude |
| apology | *sorry*, *apologize*, *pardon*, *excuse me* | negative politeness: apologize |
| indirect request | Clause-initial *can/could/would/will* + *you* | negative politeness: conventional indirectness |
| hedge | *maybe*, *perhaps*, *possibly*, *I think*, *I guess*, *kind of*, *sort of* | negative politeness: hedge |

## Results

See `results/genre_profile.tsv` and `results/chisq.tsv`.
