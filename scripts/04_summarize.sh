#!/usr/bin/env bash
# Step 4: per-genre profile + chi-square test of each feature across genres.
#
# Input : output/features.tsv
# Output: output/genre_profile.tsv  rates per genre
#         output/chisq.tsv          chi-square (genre x feature present/absent, df = 3)
#
# Rates:  "% utt"   = percent of utterances containing the feature
#         "per 1k"  = occurrences per 1,000 words (normalizes for line length)
# Effect size: Cramer's V = sqrt(chi2 / N) for a k x 2 table. With ~140k
# utterances almost any difference is "significant", so V is what to interpret
# (rough guide for df = 3: 0.06 small, 0.17 medium, 0.29 large).
#
# Usage: bash scripts/04_summarize.sh output/features.tsv output

set -euo pipefail
IN=${1:-output/features.tsv}
OUT=${2:-output}

# ---- 1. genre profile -------------------------------------------------------
awk -F'\t' '
NR == 1 { next }
{
    g = $2; G[g] = 1
    U[g]++; W[g] += $3
    IMP[g] += $4; IMPP[g] += $5; IMPU[g] += ($4 > 0)
    Q[g] += $6
    PL[g] += $7; TH[g] += $8; AP[g] += $9; IN[g] += $10; HE[g] += $11
}
END {
    OFS = "\t"
    print "genre","utterances","words","imp_%utt","imp_per1k","imp_with_please_%","question_%utt", \
          "please_per1k","thanks_per1k","apology_per1k","indirect_per1k","hedge_per1k"
    for (g in G)
        printf "%s\t%d\t%d\t%.1f\t%.2f\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\n", g, U[g], W[g],
            100*IMPU[g]/U[g], 1000*IMP[g]/W[g], (IMP[g] ? 100*IMPP[g]/IMP[g] : 0), 100*Q[g]/U[g],
            1000*PL[g]/W[g], 1000*TH[g]/W[g], 1000*AP[g]/W[g], 1000*IN[g]/W[g], 1000*HE[g]/W[g]
}' "$IN" | (read -r h; echo "$h"; sort) > "$OUT/genre_profile.tsv"

# ---- 2. chi-square: is each feature (present in an utterance or not) independent of genre?
awk -F'\t' '
NR == 1 { for (c = 4; c <= NF; c++) name[c] = $c; next }
{
    g = $2; G[g] = 1; N++; rowN[g]++
    for (c = 4; c <= NF; c++) if (c != 5) { yes = ($c > 0); cell[c, g, yes]++; colN[c, yes]++ }
}
END {
    OFS = "\t"
    print "feature","chi2","df","p","cramers_V"
    k = 0; for (g in G) k++
    for (c = 4; c <= 11; c++) {
        if (c == 5) continue                       # imp_please is a subset; skip
        chi = 0
        for (g in G) for (yes = 0; yes <= 1; yes++) {
            e = rowN[g] * colN[c, yes] / N
            if (e > 0) chi += (cell[c, g, yes] - e)^2 / e
        }
        df = k - 1
        # critical values for df = 3
        p = (chi > 16.266) ? "<.001" : (chi > 11.345) ? "<.01" : (chi > 7.815) ? "<.05" : "n.s."
        printf "%s\t%.1f\t%d\t%s\t%.3f\n", (c == 4 ? "imperative" : name[c]), chi, df, p, sqrt(chi / N)
    }
}' "$IN" > "$OUT/chisq.tsv"

# pretty-print (column is missing on some minimal systems, so fall back to cat)
show() { if command -v column >/dev/null; then column -t -s $'\t' "$1"; else cat "$1"; fi; }
show "$OUT/genre_profile.tsv"; echo; show "$OUT/chisq.tsv"
