#!/usr/bin/env bash
# Step 5 (validation): draw a random sample of utterances flagged as containing
# an imperative, next to their original text, for checking by hand.
# Mark each row 1 (really an imperative) or 0 (false positive) in the last
# column; precision = (sum of 1s) / (rows).
#
# Usage: bash scripts/05_sample_check.sh [n] [seed] > output/imperative_check.tsv

set -euo pipefail
N=${1:-50}
SEED=${2:-42}
OUT=output

awk -F'\t' 'NR > 1 && $4 > 0 { print $1 }' "$OUT/features.tsv" \
  | shuf -n "$N" --random-source=<(yes "$SEED") > "$OUT/.sample_ids"

echo -e "lineID\tgenre\ttext\tcorrect(1/0)"
awk -F'\t' 'NR == FNR { k[$1] = 1; next } ($1 in k) { print $1 "\t" $3 "\t" $4 "\t" }' \
  "$OUT/.sample_ids" "$OUT/lines.tsv"
rm -f "$OUT/.sample_ids"
