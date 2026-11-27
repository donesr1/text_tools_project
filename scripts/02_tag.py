#!/usr/bin/env python3
"""Step 2: command-line POS tagger (a filter, like any other Unix tool).

Reads lines.tsv on stdin (lineID, movieID, genre, text) and writes the same
columns, with the text replaced by word_TAG tokens (Penn Treebank tags), so
that every later step can be done with awk/grep/sort/uniq.

Usage:  python3 scripts/02_tag.py < output/lines.tsv > output/tagged.tsv
Setup:  pip install spacy
        python3 -m spacy download en_core_web_sm
"""
import sys
import spacy

nlp = spacy.load("en_core_web_sm", disable=["parser", "ner", "lemmatizer"])

def rows():
    for line in sys.stdin:
        parts = line.rstrip("\n").split("\t")
        if len(parts) == 4:
            yield parts

meta, texts = [], []
for p in rows():
    meta.append(p[:3])
    texts.append(p[3])

for (lid, mid, genre), doc in zip(meta, nlp.pipe(texts, batch_size=1000)):
    # "_" inside a token would confuse the word_TAG format, so swap it out
    toks = " ".join(f"{t.text.replace('_', '-')}_{t.tag_}" for t in doc if not t.is_space)
    print(f"{lid}\t{mid}\t{genre}\t{toks}")
