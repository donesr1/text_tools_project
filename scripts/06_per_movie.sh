#!/usr/bin/env bash
# Step 6: per-movie analysis.
#
# Lines from the same movie share a writer, so they are not independent. Here each
# MOVIE is one data point: we compute each feature's rate per movie, keep movies with
# at least MIN utterances, and compare the four genres with a Kruskal-Wallis test
# (rank-based, so no normality assumption).
#
# Usage:  bash scripts/06_per_movie.sh [OUT_DIR] [MIN_UTTERANCES]
# Needs:  OUT_DIR/features.tsv  (step 3)   OUT_DIR/lines.tsv  (step 1: lineID, movieID, genre, text)
#         OUT_DIR/genre_map.tsv (step 1: movieID, genre, title)
# Makes:  OUT_DIR/movie_profile.tsv  one row per movie: rates for 5 features
#         OUT_DIR/movie_spread.tsv   per genre: n, min, Q1, median, Q3, max of each rate (the box plots)
#         OUT_DIR/kruskal.tsv        H, df, p, effect size (epsilon-squared = H/(n-1)), highest genre

set -euo pipefail
OUT=${1:-output}
MIN=${2:-100}
FEAT="$OUT/features.tsv"; LINES="$OUT/lines.tsv"; MAP="$OUT/genre_map.tsv"
TAB=$'\t'

# ---- 1. movie profile -------------------------------------------------------
# features.tsv has no movieID, so join it to lines.tsv on lineID first.
# Rates match the genre profile in step 4:
#   imperative and question = % of the movie's utterances; the rest = per 1,000 words.
awk -F'\t' -v MIN="$MIN" '
BEGIN { OFS = "\t" }
FILENAME == ARGV[1] { title[$1] = $3; next }                        # genre_map: movieID -> title
FILENAME == ARGV[2] { mov[$1] = $2; gen[$1] = $3; next }            # lines: lineID -> movie, genre
FNR == 1 { next }                                                    # features header
($1 in mov) {
    m = mov[$1]; G[m] = gen[$1]
    U[m]++; W[m] += $3
    IMP[m] += ($4 > 0); Q[m] += $6; TH[m] += $8; IND[m] += $10; HE[m] += $11
}
END {
    print "movie", "title", "genre", "utterances", "words", "imperative_%utt", "question_%utt", \
          "thanks_per1k", "indirect_per1k", "hedge_per1k"
    for (m in U) {
        if (U[m] < MIN || W[m] == 0) continue
        printf "%s\t%s\t%s\t%d\t%d\t%.3f\t%.3f\t%.4f\t%.4f\t%.4f\n", m, title[m], G[m], U[m], W[m], \
            100*IMP[m]/U[m], 100*Q[m]/U[m], 1000*TH[m]/W[m], 1000*IND[m]/W[m], 1000*HE[m]/W[m]
    }
}' "$MAP" "$LINES" "$FEAT" | (read -r h; echo "$h"; sort -t"$TAB" -k3,3 -k1,1V) > "$OUT/movie_profile.tsv"

# columns 6-10 of movie_profile.tsv are the five features
NAMES=(x x x x x x imperative question thanks indirect hedge)   # index = column number

# ---- 2. spread within genres (box-plot numbers) ----------------------------
{
  printf 'feature\tgenre\tn_movies\tmin\tq1\tmedian\tq3\tmax\n'
  for c in 6 7 8 9 10; do
    tail -n +2 "$OUT/movie_profile.tsv" | cut -f3,"$c" | sort -t"$TAB" -k1,1 -k2,2g |
    awk -F'\t' -v F="${NAMES[$c]}" '
    function q(p,   pos, lo) {                       # linear interpolation (same as numpy default)
        pos = (n - 1) * p + 1; lo = int(pos)
        return (lo >= n) ? v[n] : v[lo] + (pos - lo) * (v[lo + 1] - v[lo])
    }
    function flush() { if (n) printf "%s\t%s\t%d\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\n", F, g, n, v[1], q(.25), q(.5), q(.75), v[n] }
    $1 != g { flush(); g = $1; n = 0 }
    { v[++n] = $2 }
    END { flush() }'
  done
} > "$OUT/movie_spread.tsv"

# ---- 3. Kruskal-Wallis across the four genres -------------------------------
# H = 12 / (N(N+1)) * sum(R_g^2 / n_g) - 3(N+1), divided by the tie correction
# 1 - sum(t^3 - t) / (N^3 - N). Ties get the average of the ranks they span.
# p-value: chi-square survival function with df = k - 1 (df = 3 for four genres).
{
  printf 'feature\tH\tdf\tp\teffect_epsilon2\thighest_genre_(median)\n'
  for c in 6 7 8 9 10; do
    tail -n +2 "$OUT/movie_profile.tsv" | cut -f3,"$c" | sort -t"$TAB" -k2,2g |
    awk -F'\t' -v F="${NAMES[$c]}" -v SPREAD="$OUT/movie_spread.tsv" '
    function erfc(x,   t, y, s) {                    # Abramowitz & Stegun 7.1.26, error < 1.5e-7
        s = (x < 0) ? -1 : 1; x = (x < 0) ? -x : x
        t = 1 / (1 + 0.3275911 * x)
        y = 1 - (((((1.061405429*t - 1.453152027)*t) + 1.421413741)*t - 0.284496736)*t + 0.254829592) * t * exp(-x*x)
        return (s > 0) ? 1 - y : 1 + y
    }
    function chi3_sf(x) { return erfc(sqrt(x/2)) + sqrt(2*x/3.14159265358979) * exp(-x/2) }   # df = 3
    { N++; g[N] = $1; x[N] = $2; seen[$1] = 1 }
    END {
        i = 1; tie = 0
        while (i <= N) {                              # walk through runs of equal values
            j = i; while (j < N && x[j+1] == x[i]) j++
            avg = (i + j) / 2; t = j - i + 1; tie += t*t*t - t
            for (k = i; k <= j; k++) { R[g[k]] += avg; n[g[k]]++ }
            i = j + 1
        }
        k = 0; s = 0
        for (gg in seen) { k++; s += R[gg]^2 / n[gg] }
        H = (12 / (N * (N + 1)) * s - 3 * (N + 1)) / (1 - tie / (N^3 - N))
        df = k - 1
        # highest genre = largest median, taken from movie_spread.tsv
        best = ""; bm = -1
        while ((getline line < SPREAD) > 0) { split(line, f, "\t"); if (f[1] == F && f[6] + 0 > bm) { bm = f[6] + 0; best = f[2] } }
        close(SPREAD)
        p = (df == 3) ? chi3_sf(H) : -1
        printf "%s\t%.1f\t%d\t%s\t%.3f\t%s\n", F, H, df, (p < 0 ? "n/a" : (p < .001 ? "<.001" : sprintf("%.3f", p))), H / (N - 1), best
    }'
  done
} > "$OUT/kruskal.tsv"

column_show() { if command -v column >/dev/null; then column -t -s "$TAB" "$1"; else cat "$1"; fi; }
echo "Movies kept (>= $MIN utterances): $(($(wc -l < "$OUT/movie_profile.tsv") - 1))"
echo; column_show "$OUT/kruskal.tsv"
echo; column_show "$OUT/movie_spread.tsv"
