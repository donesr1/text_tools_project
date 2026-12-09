set -euo pipefail
bash scripts/01_prepare.sh data output
python3 scripts/02_tag.py < output/lines.tsv > output/tagged.tsv
bash scripts/03_features.sh output/tagged.tsv > output/features.tsv
bash scripts/04_summarize.sh output/features.tsv output
bash scripts/05_sample_check.sh 50 42 > output/imperative_check.tsv
bash scripts/06_per_movie.sh output 100
