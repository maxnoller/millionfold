#!/bin/sh
# pictures.sh NAME FILE…   Puts pictures online for a pull request and prints the Markdown that shows them, for example
#   tools/pictures.sh evening before.jpg after.jpg
# They hang on a ref of their own (refs/pictures/NAME), so that no clone has to carry them. JPEG, at most 600 kB each.
set -eu
name=$1; shift
index=$(mktemp -u)
trap 'rm -f "$index"' EXIT
for file; do
    [ "$(wc -c < "$file")" -le 600000 ] || { echo "$file is over 600 kB" >&2; exit 1; }
    if command -v exiftool >/dev/null; then exiftool -q -overwrite_original -all= "$file"; fi
    blob=$(git hash-object -w "$file")
    GIT_INDEX_FILE=$index git update-index --add --cacheinfo "100644,$blob,$(basename "$file")"
done
tree=$(GIT_INDEX_FILE=$index git write-tree)
commit=$(git commit-tree "$tree" -m "Pictures: $name")
git push -q -f origin "$commit:refs/pictures/$name"
for file; do
    file=$(basename "$file")
    echo "![${file%.*}](https://raw.githubusercontent.com/maxnoller/millionfold/$commit/$file)"
done
