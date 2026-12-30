#!/bin/sh
# usage: tools/package.sh VERSION
# Builds the game and packs it with what it reads into dist/millionfold-VERSION-linux-x86_64.tar.gz.
set -eu
cd "$(dirname "$0")/.."
name=millionfold-$1-linux-x86_64
rm -rf "dist/$name"
mkdir -p "dist/$name/docs"
blood build millionfold.main -o "dist/$name/millionfold" --release
cp -R assets mods "dist/$name/"
cp docs/playing.md "dist/$name/README.md"
cp CHANGELOG.md "dist/$name/"
cp docs/modding.md docs/first-map.md docs/first_town.lua "dist/$name/docs/"
# The runtime of Blood is part of the program, so its licences go along.
mkdir "dist/$name/licences"
blood_home=$(dirname "$(readlink -f "$(command -v blood)")")
cp "$blood_home/LICENSE" "dist/$name/licences/blood.txt"
cp "$blood_home/THIRD-PARTY-NOTICES.md" "$blood_home/UNICODE-LICENSE.txt" "dist/$name/licences/"
# Only the tests read these.
rm -rf "dist/$name/assets/old_saves"
cat > "dist/$name/play.sh" <<'P'
#!/bin/sh
# The game reads assets/ beside it.
cd "$(dirname "$(readlink -f "$0")")" && exec ./millionfold "$@"
P
chmod +x "dist/$name/play.sh"
tar -C dist --sort=name --owner=0 --group=0 --numeric-owner -czf "dist/$name.tar.gz" "$name"
(cd dist && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
rm -rf "dist/$name"
ls -l dist
