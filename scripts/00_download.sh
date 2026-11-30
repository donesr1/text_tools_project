#!/usr/bin/env bash
# Step 0: data collection.
# Downloads the Cornell Movie-Dialogs Corpus (Danescu-Niculescu-Mizil & Lee, 2011)
# with wget and unpacks its .txt files into data/.
#
# Usage: bash scripts/00_download.sh

set -euo pipefail
URL="https://www.cs.cornell.edu/~cristian/data/cornell_movie_dialogs_corpus.zip"
DATA=data

mkdir -p "$DATA"
wget -nc -O "$DATA/cornell_movie_dialogs_corpus.zip" "$URL"
# -j drops the folder names inside the zip; only the .txt files are needed
unzip -o -j "$DATA/cornell_movie_dialogs_corpus.zip" '*.txt' -d "$DATA"

# quick check: line counts of the two files the pipeline uses
wc -l "$DATA/movie_lines.txt" "$DATA/movie_titles_metadata.txt"
