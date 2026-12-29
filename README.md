<img src="assets/icon.svg" width="64" height="64" alt="">

# Millionfold

[![CI](https://github.com/maxnoller/millionfold/actions/workflows/ci.yml/badge.svg)](https://github.com/maxnoller/millionfold/actions/workflows/ci.yml)

An original city-builder written entirely in [Blood](https://github.com/anomalyco/blood), with OpenGL called directly from
the language: no engine and no C. The goal is cities of a million residents and more, each simulated one by one, on a map
16 km across. In development.

![A town with the budget open](docs/pictures/budget.png)

## Play

Needs Linux on x86-64 with X11 or XWayland and OpenGL 4.3.

Every green run of [CI](https://github.com/maxnoller/millionfold/actions/workflows/ci.yml) keeps the packed game for two
weeks under "Artifacts", for those who are signed in to GitHub. Versions with a number appear under
[Releases](https://github.com/maxnoller/millionfold/releases). Unpack it and start `./play.sh`. Press F1 in the game for the
keys. The game speaks English and German.

To build it yourself, install Blood 0.0.26, a C compiler to link with, and the headers of GL, EGL, X11 and ALSA:

```sh
blood build -o build/millionfold --release
build/millionfold
```

Start it from this folder, since it reads `assets/`.

## Work on it

- `blood check` and `blood test --release` must pass; `tools/shard.sh 1 8` runs an eighth of the tests.
- [AGENTS.md](AGENTS.md) has the rules. Most of the game was written by AI agents that follow them.
- [docs/features.md](docs/features.md) lists the features, with a test for each and the gaps that are left.
- [docs/modding.md](docs/modding.md) shows how to add land, buildings, rules and scripts, and
  [docs/first-map.md](docs/first-map.md) how to make a map.

## Licence

None has been chosen yet, so all rights are reserved: you may read the code here, but not reuse it. The letters in
`assets/font` come from the DejaVu fonts, whose [licence](assets/font/LICENSE.txt) goes with them.
