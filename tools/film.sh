#!/bin/sh
# usage: tools/film.sh PROGRAM CITY avenue|harbour OUT.webp [FRAMES]
# A flight over Velmouth as a film of 960x540, 25 pictures a second and without a window; 250 pictures unless said
# otherwise. CITY is a save that `PROGRAM playbook assets/cities/velmouth.play` wrote. QUALITY (21) decides the size.
set -eu
[ $# -ge 4 ] || { sed -n 2,4p "$0"; exit 1; }
game=$1 city=$2 out=$4 frames=${5:-250}
look=cloud=0.25,names=0
case "$3" in
# Along the main avenue and up over the towers while evening comes.
avenue) set -- "530,560,1.57,0.16,4,16.7,season=0.2,$look" "546,560,1.57,0.19,8,17.0,season=0.2,$look" \
    "562,560,1.5,0.25,17,17.35,season=0.2,$look" "572,560,1.3,0.31,32,17.7,season=0.2,$look" ;;
# From a ship at the quay past the mouth of the river to the market in the old centre, on a summer afternoon.
harbour) set -- "592.5,737,0.45,0.15,11,16.2,season=0.4,$look,out=725" "588,716,0.15,0.27,27,16.3,season=0.4,$look" \
    "568,668,-0.4,0.36,48,16.4,season=0.4,$look" "520,628,-0.6,0.36,38,16.5,season=0.4,$look" \
    "484,604,-0.2,0.3,14,16.6,season=0.4,$look" "473.4,596.6,0.3,0.19,2.2,16.7,season=0.4,$look" ;;
*) echo "no flight $3"; exit 1 ;;
esac
# The single pictures take 4 MB each, so they do not go into a /tmp that may be memory.
dir=$(mktemp -d /var/tmp/millionfold-film.XXXXXX)
trap 'rm -rf "${dir:?}"' EXIT
LIMIT=600 "$(dirname "$0")/card.sh" picture "$game" shot "$city" "$dir/f" film "$frames" "$@" --hidden
ffmpeg -loglevel error -y -threads 2 -framerate 25 -pattern_type glob -i "$dir/f*.ppm" -vf scale=960:540:flags=area \
    -c:v libwebp -quality "${QUALITY:-21}" -compression_level 6 -preset picture -loop 0 "$out"
ls -l "$out"
