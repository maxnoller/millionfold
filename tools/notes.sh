#!/bin/sh
# usage: tools/notes.sh v0.1.0
# Prints the text of a release: what CHANGELOG.md says about this version, and how to start and check the archive.
set -eu
cd "$(dirname "$0")/.."
tag=$1
number=${tag#v}
text=$(awk -v n="## ${number%%-*}" '$0 == n { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md)
[ -n "$text" ] || { echo "CHANGELOG.md says nothing about $number" >&2; exit 1; }
name=millionfold-$tag-linux-x86_64.tar.gz
cat <<N
![A city on both banks of a river in the evening sun](https://raw.githubusercontent.com/maxnoller/millionfold/$tag/docs/pictures/evening.jpg)
$text

## Start it

For Linux on x86-64 (Ubuntu 22.04 or newer, or similar) with X11 or XWayland and OpenGL 4.3:

\`\`\`sh
tar -xzf $name
millionfold-$tag-linux-x86_64/play.sh
\`\`\`

To make sure that the archive is the one that CI built from this version:

\`\`\`sh
sha256sum -c $name.sha256
gh attestation verify $name --repo maxnoller/millionfold
\`\`\`
N
