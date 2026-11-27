set -euo pipefail
DATA=${1:-data}
OUT=${2:-output}
TARGETS="action comedy horror romance"
SEP=' \\+\\+\\+\\$\\+\\+\\+ '   # the corpus field separator " +++$+++ "

mkdir -p "$OUT"

iconv -c -f WINDOWS-1252 -t UTF-8 "$DATA/movie_lines.txt" \
  | sed -E "s/([A-Za-z])í([A-Za-z])/\1'\2/g" > "$OUT/movie_lines.utf8.txt"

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

awk -F"$SEP" '
BEGIN { OFS = "\t" }
NR == FNR { split($0, f, "\t"); G[f[1]] = f[2]; next }
($3 in G) && $5 != "" { gsub(/\t/, " ", $5); print $1, $3, G[$3], $5 }
' "$OUT/genre_map.tsv" "$OUT/movie_lines.utf8.txt" > "$OUT/lines.tsv"

echo "Movies per genre:"; cut -f2 "$OUT/genre_map.tsv" | sort | uniq -c
echo "Lines per genre:";  cut -f3 "$OUT/lines.tsv"     | sort | uniq -c
