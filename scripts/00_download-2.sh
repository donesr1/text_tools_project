#!/usr/bin/env bash
# Step 0: data collection.
# Downloads the Cornell Movie-Dialogs Corpus (Danescu-Niculescu-Mizil & Lee, 2011)
# with wget and unpacks its .txt files into data/.
#
# Usage: bash scripts/00_download.sh

set -euo pipefail
URL="https://www.cs.cornell.edu/~cristian/data/cornell_movie_dialogs_corpus.zip"
DATA=data
ZIP="$DATA/cornell_movie_dialogs_corpus.zip"

mkdir -p "$DATA"
# download only if we don't already have the zip
if [ -f "$ZIP" ]; then
    echo "Already downloaded: $ZIP"
else
    wget -O "$ZIP" "$URL"
fi

# -j drops the folder names inside the zip; keep only .txt files, skip Mac metadata
unzip -o -j "$ZIP" '*.txt' -x '__MACOSX/*' -d "$DATA"

# quick check: line counts of the two files the pipeline uses
wc -l "$DATA/movie_lines.txt" "$DATA/movie_titles_metadata.txt"
