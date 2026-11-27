#!/usr/bin/env bash
# Step 3: extract request / politeness features from each tagged utterance.
#
# Input : output/tagged.tsv  (lineID, movieID, genre, word_TAG tokens)
# Output: output/features.tsv, one row per utterance:
#   lineID genre words imp_clauses imp_please question please thanks apology indirect hedge
#
# Feature definitions (Brown & Levinson 1987 in brackets):
#   words       tokens that are not punctuation
#   imp_clauses clauses whose first word is a base-form verb (VB): "Get out", "Sit down"
#               [bald on-record request]. A clause starts at the beginning of the
#               utterance or after . ! ? , ; : -- . Leading "please", interjections (UH)
#               and "now"/"just"/"so" are skipped. "Do/Can/Will you ..." is NOT counted,
#               because the tagger sometimes tags question-initial auxiliaries as VB.
#               Negative imperatives ("Don't move", "Do not touch") are counted too;
#               "Don't you ...?" and one-word checks like "remember?" / "see?" are not.
#   imp_please  imperative clauses that also contain "please" [redressed request]
#   question    1 if the utterance contains "?"
#   please      count of "please" (incl. "pls") [negative politeness: minimizing imposition]
#   thanks      thank / thanks / thankyou [positive politeness: gratitude]
#   apology     sorry, apologize/apologise, "excuse me", pardon [negative politeness: apologize]
#   indirect    clause-initial can/could/would/will + you [negative politeness:
#               conventional indirectness, e.g. "Could you pass the salt?"]
#   hedge       maybe, perhaps, possibly, "I think", "I guess", "kind of", "sort of"
#               [negative politeness: hedging]
#
# Usage: bash scripts/03_features.sh output/tagged.tsv > output/features.tsv

set -euo pipefail
IN=${1:-output/tagged.tsv}

awk -F'\t' '
BEGIN {
    OFS = "\t"
    print "lineID","genre","words","imp_clauses","imp_please","question","please","thanks","apology","indirect","hedge"
    split(". , : ; -- ``  '"'"''"'"' -LRB- -RRB- HYPH NFP", p, " "); for (i in p) PUNCT[p[i]] = 1
    split("now just so oh well okay ok", s, " ");                   for (i in s) SKIP[s[i]] = 1
    split("do does did can could will would shall should may might must is are am was were have has had", a, " ")
    for (i in a) AUX[a[i]] = 1
    split("you i we they he she it", r, " ");                       for (i in r) SUBJ[r[i]] = 1
    split("can could would will", m, " ");                          for (i in m) REQMOD[m[i]] = 1
}
{
    n = split($4, tok, " ")
    for (i = 1; i <= n; i++) {                     # split word_TAG at the LAST underscore
        u = match(tok[i], /_[^_]*$/)
        w[i] = tolower(substr(tok[i], 1, u - 1)); t[i] = substr(tok[i], u + 1)
    }
    words = imp = impP = q = please = thanks = apol = ind = hedge = 0
    start = 1                                       # are we at the start of a clause?
    inImp = 0
    for (i = 1; i <= n; i++) {
        if (t[i] in PUNCT) {
            if (w[i] == "?") q = 1
            if (w[i] ~ /^[.!?,;:]|--/) { start = 1; inImp = 0 }
            continue
        }
        words++
        if (w[i] == "please" || w[i] == "pls") { please++; if (inImp) impP++ }
        if (w[i] ~ /^(thank|thanks|thankyou)$/) thanks++
        if (w[i] ~ /^(sorry|apologize|apologise|apologies|pardon)$/) apol++
        if (w[i] == "excuse" && w[i+1] == "me") apol++
        if (w[i] ~ /^(maybe|perhaps|possibly)$/) hedge++
        if (w[i] == "i" && w[i+1] ~ /^(think|guess)$/) hedge++
        if (w[i] ~ /^(kind|sort)$/ && w[i+1] == "of") hedge++

        if (start) {
            # skip clause openers that do not decide the clause type
            if (t[i] == "UH" || w[i] == "please" || (w[i] in SKIP)) continue
            if ((w[i] in REQMOD) && w[i+1] == "you") ind++
            # negative imperative: "Do not touch" / "Do n-t move" (tagger gives do_VBP);
            # n.t matches the tokenizer piece n-apostrophe-t (no quote allowed in here)
            negDo  = (w[i] == "do" && w[i+1] ~ /^(n.t|not)$/)
            negImp = (negDo && !(w[i+2] in SUBJ))
            isVB   = (t[i] == "VB" && !((w[i] in AUX) && (w[i+1] in SUBJ)) \
                      && !(negDo && (w[i+2] in SUBJ)) \
                      && w[i+1] != "?")         # one-word checks: "remember?", "see?"
            if (negImp || isVB) {
                imp++; inImp = 1
                # "please" right before the verb ("Please sit down") was already counted
                # as please; also credit it to this imperative clause
                if (i > 1 && w[i-1] == "please") impP++
            }
            start = 0
        }
    }
    print $1, $3, words, imp, impP, q, please, thanks, apol, ind, hedge
}' "$IN"
