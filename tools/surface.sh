#!/bin/sh
# usage: tools/surface.sh DIRECTORY NAME
# Turns an unpacked scan of ambientCG (…_Color.jpg, …_NormalGL.jpg, …_Roughness.jpg, …_AmbientOcclusion.jpg,
# …_Displacement.jpg) into the two pictures the game keeps of a surface, see `src/scans.blood`:
#   assets/surfaces/NAME.jpg          colour, 1024 x 1024
#   assets/surfaces/NAME-relief.jpg   grey, 1024 x 3072: slope to the right, slope upwards, and below them at half the size
#                                     roughness, openness, height and an empty field
# Needs ffmpeg. Look at a scan before it goes in, and list it in assets/SOURCES.md.
set -eu
[ $# -eq 2 ] || { sed -n 2,9p "$0"; exit 2; }
from=$(readlink -f "$1")
cd "$(dirname "$0")/.."
mkdir -p assets/surfaces
one() { set -- "$from"/*_"$1".jpg; [ -f "$1" ] || { echo "no such picture: $1" >&2; exit 1; }; echo "$1"; }
ffmpeg -v error -y -i "$(one Color)" -vf "scale=1024:1024:flags=lanczos,format=yuvj420p" -map_metadata -1 -fflags +bitexact -flags +bitexact -q:v 2 "assets/surfaces/$2.jpg"
ffmpeg -v error -y -i "$(one NormalGL)" -i "$(one Roughness)" -i "$(one AmbientOcclusion)" -i "$(one Displacement)" -filter_complex "
  [0]scale=1024:1024:flags=lanczos,format=gbrp,split[a][b]; [a]extractplanes=r[x]; [b]extractplanes=g[y];
  [1]scale=512:512:flags=area,format=gray[r]; [2]scale=512:512:flags=area,format=gray[o]; [3]scale=512:512:flags=area,format=gray,split[h][e]; [e]lutyuv=y=128[n];
  [r][o]hstack[p]; [h][n]hstack[q]; [x][y][p][q]vstack=inputs=4,format=gray,scale=out_range=full,format=yuvj420p" \
  -map_metadata -1 -fflags +bitexact -flags +bitexact -q:v 4 "assets/surfaces/$2-relief.jpg"
ls -l "assets/surfaces/$2.jpg" "assets/surfaces/$2-relief.jpg"
