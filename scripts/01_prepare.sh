#!/usr/bin/env bash
# Step 1: assign each movie to ONE genre group and pull its dialogue lines.
#
# Rule: a movie is kept only if exactly one of the target genres appears
# in its IMDB genre list, so no movie (and no line) is counted in two groups.
#
# Usage: bash scripts/01_prepare.sh [data_dir] [out_dir]
# Output: out_dir/genre_map.tsv   movieID <TAB> genre <TAB> title
#         out_dir/lines.tsv       lineID <TAB> movieID <TAB> genre <TAB> text

set -euo pipefail
DATA=${1:-data}
OUT=${2:-output}
TARGETS="action comedy horror romance"
SEP=' \\+\\+\\+\\$\\+\\+\\+ '   # the corpus field separator " +++$+++ "

mkdir -p "$OUT"

# movie_lines.txt is Windows-1252, not UTF-8 (e.g. byte 0x96 = en dash, 0xF1 = ñ).
# Convert once so every later tool sees clean UTF-8 (-c skips undefined bytes).
# A few scripts used a curly apostrophe that survives only as "í" (Donít, Iím);
# in the selected movies every "í" between two letters is one of these, so restore "'".
iconv -c -f WINDOWS-1252 -t UTF-8 "$DATA/movie_lines.txt" \
  | sed -E "s/([A-Za-z])í([A-Za-z])/\1'\2/g" > "$OUT/movie_lines.utf8.txt"

# movieID -> genre (only movies with exactly one target genre)
awk -F"$SEP" -v T="$TARGETS" '
BEGIN { n = split(T, t, " "); for (i = 1; i <= n; i++) tgt[t[i]] = 1; OFS = "\t" }
{
    g = $6
    gsub(/[\[\]'"'"' ]/, "", g)          # strip brackets, quotes, spaces
    m = split(g, a, ",")
    delete seen; k = 0; label = ""
    for (i = 1; i <= m; i++)
        if ((a[i] in tgt) && !(a[i] in seen)) { seen[a[i]] = 1; k++; label = a[i] }
    if (k == 1) print $1, label, $2
}' "$DATA/movie_titles_metadata.txt" > "$OUT/genre_map.tsv"

# keep the lines from those movies; drop empty utterances; turn any tabs into spaces
awk -F"$SEP" '
BEGIN { OFS = "\t" }
NR == FNR { split($0, f, "\t"); G[f[1]] = f[2]; next }
($3 in G) && $5 != "" { gsub(/\t/, " ", $5); print $1, $3, G[$3], $5 }
' "$OUT/genre_map.tsv" "$OUT/movie_lines.utf8.txt" > "$OUT/lines.tsv"

echo "Movies per genre:"; cut -f2 "$OUT/genre_map.tsv" | sort | uniq -c
echo "Lines per genre:";  cut -f3 "$OUT/lines.tsv"     | sort | uniq -c
