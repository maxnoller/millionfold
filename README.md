<img src="assets/icon.svg" width="64" height="64" alt="">

# Millionfold

An original city-builder written entirely in [Blood](https://github.com/anomalyco/blood), with OpenGL called directly from
the language. In development: the goal is cities of a million residents and more, each simulated one by one.

![A town with the budget open](docs/pictures/budget.png)

## Play

Needs Linux on x86-64, X11 or XWayland, OpenGL 4.3, Clang 16 or later and Blood 0.0.26.

```sh
blood build -o build/millionfold
build/millionfold
```

Start it from this folder, since it reads `assets/`. Press F1 in the game for the keys.

## Work on it

`AGENTS.md` has the rules, `docs/features.md` the list of features with a test for each. `blood check` and
`blood test --release` must pass.
