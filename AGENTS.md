# Millionfold: notes for agents

An original city-builder written entirely in Blood 0.0.26 (anomalyco/blood) with GLSL shaders. No C, no engine. The goal
is a full-featured game of the genre with cities of 1,000,000 residents and more, on a map of about 16 km.

**Original work only.** Own name, art, buildings, maps, texts, sounds, music and numbers. Only scans of surfaces may come from
CC0 libraries, listed in `assets/SOURCES.md`: see `docs/realism.md`, the plan for how the game should look. Never copy names, assets, text,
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
- Every `blood build`, `blood test` and `blood check` here goes through the queue, one at a time per agent:
  `tools/turn.sh blood test --release src/NAME_tests.blood`. It lets six run at a
  time and only while memory is free: a compiler takes up to 2.5 GB, and thirteen at once have already killed an agent.
- Timings that matter: take the machine-wide lock and use all cores, at most a minute each:
  `flock /tmp/millionfold-bench.lock env BLOOD_THREADS=12 ./program`.
- Whoever needs both locks takes the bench lock first, then the card, never the other way round:
  `flock /tmp/millionfold-bench.lock flock /tmp/millionfold-gpu.lock ...`. Otherwise two runs wait for each other for good.
- Never open a window on the user's display and never play sound on the user's speakers. Unset `DISPLAY` and
  `WAYLAND_DISPLAY` in your shell. Software rendering takes every core it finds, so always limit it, one run at a time:
  `flock /tmp/millionfold-render.lock env LP_NUM_THREADS=3 xvfb-run -a -s "-screen 0 1280x720x24" ./program`.
  Take few and small pictures while you work.
- For pictures prefer the graphics card without any window: `flock /tmp/millionfold-gpu.lock ./program shot|ui-shot … --hidden`,
  a few seconds at a time, because the card also draws the user's desktop. In your own viewer: `let hidden =
  millionfold.gl.wants_hidden(mut args)`, `millionfold.gl.Window.make(hidden, w, h)?`, `window.swap()`.
- In `docs/features.md` change only the line of an entry (its box, its State and the tests that prove it), then run
  `python3 tools/features.py`: it counts the totals, the list of short proofs and the ranked gaps.
- Temporary files go in a `mktemp -d` directory. Commit small; never push, open pull requests or merge.
- While you work, run only the test files you touched: `blood test --release src/NAME_tests.blood`.
- The whole suite runs on rented machines, not here: `tools/cloud.sh test 2` tests the committed state in about ten minutes
  and costs this computer nothing. Once before you report is enough. Machine starts are scarce (60 an hour and 200 a day for
  all of us together), hours are not, so machines are shared: a run takes over free ones (`tools/cloud.sh pool` shows them).
  Two machines at a time, and one longer run rather than several short ones; single files run here.
- Long simulations and soak runs go there, too. A program is built there only when this computer is crowded (load over 14):
  `tools/cloud.sh run 'blood build millionfold.stress.main -o s --release && ./s soak 1 4 400 60000 jobs=2'` and
  `tools/cloud.sh build millionfold.main PROGRAM`, which brings the program here.
- Do not start machines in any other way, do not change the account, and never switch on paid extra starts. Only if it says
  that the account is not signed in or the day is used up: `tools/suite.sh` here, which queues with everybody else's.
- Rented machines have no graphics card, and their timings say nothing: pictures and measurements stay here.
- Before finishing: `blood check`, `blood lint` on your files, `tools/cloud.sh test 2`.

## GitHub
- `.github/workflows/ci.yml` runs check, lint, all tests in eight parts, and the packed game without a screen. Try a workflow with
  `actionlint`. `tools/shard.sh`, `tools/package.sh` and `tools/smoke.sh` do the work and run here as well.
- `soak.yml` holds the long runs, twice a week. A tag `v0.1.0` runs CI and publishes the game. Only the lead pushes and tags.
- The repository is public: no names of people, addresses, paths of this computer or keys in files and commit messages.

## Merging
- The lead merges into `millionfold`. Bring `millionfold` into your own branch before you report, and solve the conflicts there:
  you know your code best. After a merge run the check, your tests and everybody else's.
- The simulation branches go in one after the other: economy, traffic, city life, scale. Then curved roads, then what draws them.
- A module name belongs to whoever is on `millionfold` first. Settled: `land` draws the ground, `rules` runs mods. The economy
  uses `estate` (owned land), `difficulty` and `money_causes`; `causes` is city life's. `roadplan` and `roadview` belong to the
  curved road network; the road meshes use `roadlayout` and `roadmeshview`.
- New state in `City` or `World` must be saved: extend `src/save.blood` and its tests, and keep older saves loading.
- Every release gets a town written by its own program in `assets/old_saves` (`src/oldtown.blood`, see the README there), and it must always open.
