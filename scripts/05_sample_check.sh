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
