# Millionfold: notes for agents

An original city-builder written entirely in Blood 0.0.26 (anomalyco/blood) with GLSL shaders. No C, no engine. The goal
is a full-featured game of the genre with cities of 1,000,000 residents and more, on a map of about 16 km.

**Original work only.** Own name, art, buildings, maps, texts, sounds, music and numbers. Never copy names, assets, text,
interface or data from Cities: Skylines or any other game, and no real brands.

## Blood
- `export PATH=$HOME/.blood/bin:$PATH`. Guides: `~/.blood/toolchains/v0.0.26/share/guide/*.md` (read language, ownership and
  traps first); signatures: `~/.blood/toolchains/v0.0.26/share/skill/std.sig` and `pkg.sig`.
- Only the entry `millionfold.main` may provide `std.Unsafe`; everything else asks for it with `needs`.
- A closure cannot read a struct while one of its fields is written: take the field out with `std.mem.take`, then put it back.

## Shared contracts
- `src/roads.blood` (types `Point`, `Curve`, `Joint`, `Segment`, `Lot`, `Roads`) and `src/mesh.blood` (`Mesh`, `Vertex`,
  `Material`). Add defaulted fields if you must; do not change what is there.
- The map will grow. Never write 512 or 262144: use `millionfold.world.N` and `TILES`, and hand N to shaders.
- Curved roads replace road tiles. Keep code that needs the network on nodes, edges, lengths and positions, not on tiles.
- The same seed gives the same city, whatever the number of threads.

## Working side by side
- One worktree and branch per agent; own your files, touch others' files with a few lines at most, and report each such edit.
- 12 cores are shared by about sixteen agents: `BLOOD_THREADS=2 BLOOD_JOBS=2` for builds, tests and runs.
- Timings that matter: take the machine-wide lock and use all cores, at most a minute each:
  `flock /tmp/millionfold-bench.lock env BLOOD_THREADS=12 ./program`.
- Render under `xvfb-run -a`, never on the user's display; never play sound on the user's speakers.
- Temporary files go in a `mktemp -d` directory. Commit small; never push, open pull requests or merge.
- Before finishing: `blood check`, `blood lint` on your files, `blood test --release`.
