#!/bin/sh
# usage: tools/blood_update.sh VERSION
# Moves this checkout to another version of Blood: the pin, the locked packages, the version in the README, and what the
# migration rules of that version rewrite. Installs the version beside the others and leaves the default of this computer
# alone. Changes files, commits nothing. What the rules leave to people stands in the output, and in
# ~/.blood/toolchains/vVERSION/share/migrations/UPGRADE.md.
set -eu
cd "$(dirname "$0")/.."
new=${1:?"which version? For example: tools/blood_update.sh 0.0.28"}
case "$new" in *[!0-9.]* | *..* | .* | *.) echo "a version looks like 0.0.28" >&2; exit 2 ;; esac
[ -z "$(git status --porcelain)" ] || { echo "commit your own changes first" >&2; exit 2; }
old=$(sed -n 's/^ *toolchain: "\(.*\)"/\1/p' package.blood)
[ "$old" != "$new" ] || { echo "already on $new"; exit 0; }
PATH="$HOME/.blood/bin:$PATH"
export PATH
if [ ! -x "$HOME/.blood/toolchains/v$new/blood" ]; then
    installer=$(mktemp)
    # The installer checks the archive against the sums of the release.
    curl --proto '=https' -fsSL --retry 5 https://blood-lang.org/install.sh -o "$installer"
    sh "$installer" --version "$new" --no-default
    rm "$installer"
fi
sed -i "s/^\( *toolchain: \)\".*\"/\1\"$new\"/" package.blood
sed -i "s/Install Blood [0-9.]*,/Install Blood $new,/" README.md
blood --version
blood pkg update
# One step after the other, as each version brings rules only for the one before it.
blood rewrite --to "$new" --from "$old" --apply --allow-dirty || echo "the migration rules did not go through: see above"
# The image for rented machines, so that it is there before anybody needs it. GitHub has no account for them.
if [ -x "${BOAT:-$HOME/.ascii/bin/boat}" ]; then tools/cloud.sh base || echo "no image for rented machines yet: tools/cloud.sh base"; fi
git --no-pager diff --stat
