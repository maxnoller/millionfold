#!/bin/sh
# usage: tools/smoke.sh ARCHIVE
# Unpacks a packed game, lets it run for half a minute without a real screen, a graphics card or sound, and draws a few
# pictures of the interface into pictures/.
set -eu
archive=$(readlink -f "$1")
cd "$(dirname "$0")/.."
mkdir -p pictures
out=$(readlink -f pictures)
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
tar -C "$d" -xzf "$archive"
cd "$d"/millionfold-*
export HOME="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" MILLIONFOLD_SOUND=null LIBGL_ALWAYS_SOFTWARE=1
screen() { xvfb-run -a -s "-screen 0 1280x720x24" "$@"; }

code=0
screen timeout 30 ./play.sh > "$d/log" 2>&1 || code=$?
if [ "$code" -ne 124 ]; then
    echo "the game ended by itself with $code:"
    cat "$d/log"
    exit 1
fi
echo "the game ran until it was stopped"

# Two pictures of the interface on empty land and one of a town. A town that has grown for weeks takes software drawing minutes.
for what in 'ui-shot shot- 1280 720 found,road' 'shot coast shot-town- 512,512,0.7,0.35,60,16'; do
    # shellcheck disable=SC2086
    screen timeout 300 ./play.sh $what > "$d/log" 2>&1 || { cat "$d/log"; echo "failed or took too long: $what"; exit 1; }
    grep 'gl error 0' "$d/log"
done
mv shot-*.ppm "$d/"
python3 - "$d" "$out" <<'P'
import glob, os, sys
from PIL import Image
files = sorted(glob.glob(sys.argv[1] + '/shot-*.ppm'))
assert len(files) == 3, files
for f in files:
    i = Image.open(f).convert('RGB')
    colours = i.resize((160, 90)).getcolors(160 * 90)
    assert colours is not None and len(colours) > 200, f + ' is almost empty'
    i.save(os.path.join(sys.argv[2], os.path.basename(f)[5:-4] + '.png'))
print(len(files), 'pictures')
P
