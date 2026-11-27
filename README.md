# Requests and Politeness Across Movie Genres

Course project for APLN 553, Montclair State University.

**Research question:** Do characters in different movie genres make requests differently?
This project compares action, comedy, horror and romance films in the Cornell Movie-Dialogs
Corpus on imperatives, questions and politeness markers drawn from Brown & Levinson (1987).

## Data

Cornell Movie-Dialogs Corpus (Danescu-Niculescu-Mizil & Lee, 2011). The corpus is not
included here. Download it from Cristian Danescu-Niculescu-Mizil's Cornell page
("Legacy Data") and put the `.txt` files in `data/`. `data_samples/` shows the first rows
of each intermediate file.

## Setup and running

```bash
pip install spacy
python3 -m spacy download en_core_web_sm
bash run_all.sh
```

## Pipeline

| Step | Script | What it does |
|---|---|---|
| 1 | `01_prepare.sh` | Fixes encoding (`iconv`) and apostrophes (`sed`); assigns each movie one genre and joins lines to genres (`awk`) |
| 2 | `02_tag.py` | Part-of-speech tags each line with spaCy, as `word_TAG` |
| 3 | `03_features.sh` | Counts imperatives, questions and politeness markers per utterance (`awk`). Feature definitions are in the script's header |
| 4 | `04_summarize.sh` | Rates per genre; chi-square and Cramér's V (`awk`) |
| 5 | `05_sample_check.sh` | Random sample of flagged imperatives for hand-checking (`shuf`, `awk`) |
| 6 | `06_per_movie.sh` | Movie-level rates and Kruskal-Wallis tests (`awk`, `sort`) |

## Results

- `results/genre_profile.tsv`: rates per genre
- `results/chisq.tsv`: chi-square and Cramér's V
- `results/imperative_check.tsv`: hand-annotated sample (precision 38/50 = 76%)
- `results/movie_profile.tsv`, `movie_spread.tsv`, `kruskal.tsv`: per-movie analysis
- `figures/`: pipeline diagram and tagged examples used in the write-up and slides
