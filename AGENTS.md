# Millionfold: notes for agents

An original city-builder written entirely in Blood (anomalyco/blood) with GLSL shaders. No C, no engine. The goal
is a full-featured game of the genre with cities of 1,000,000 residents and more, on a map of about 16 km.

**Original work only.** Own name, art, buildings, maps, texts, sounds, music and numbers. Only scans of surfaces may come from
CC0 libraries, listed in `assets/SOURCES.md`: see `docs/realism.md`, the plan for how the game should look. Never copy names, assets, text,
interface or data from Cities: Skylines or any other game, and no real brands.

## Blood
- `export PATH=$HOME/.blood/bin:$PATH`. `package.blood` names the version, and `blood` runs that one in each checkout, whatever
  the default is. Guides of that version: `blood guide language`, `ownership` and `traps` first, then `blood guide list`;
  signatures: `blood map --sig std.Vec.push`, or `std.sig` and `pkg.sig` in `~/.blood/toolchains/vVERSION/share/skill`.
- Only the entry `millionfold.main` may provide `std.Unsafe`; everything else asks for it with `needs`.
- A closure cannot read a struct while one of its fields is written: take the field out with `std.mem.take`, then put it back.
- A new version of Blood is noticed by `blood.yml`, which looks once a day, tries it and opens a pull request. By hand:
  `tools/blood_update.sh 0.0.29`, repair what `blood check` refuses, and compare `stress hash` and the times of both versions
  before it goes in. Nothing else belongs into that pull request.

## Shared contracts
- `src/roads.blood` (types `Point`, `Curve`, `Joint`, `Segment`, `Lot`, `Roads`) and `src/mesh.blood` (`Mesh`, `Vertex`,
  `Material`). Add defaulted fields if you must; do not change what is there.
- The map will grow. Never write 512 or 262144: use `millionfold.world.N` and `TILES`, and hand N to shaders.
- Curved roads replace road tiles. Keep code that needs the network on nodes, edges, lengths and positions, not on tiles.
- The same seed gives the same city, whatever the number of threads.

## Working side by side
- One worktree per agent; own your files, touch others' files with a few lines at most, and report each such edit.
- 12 cores are shared by about sixteen agents: `BLOOD_THREADS=2 BLOOD_JOBS=2` for builds, tests and runs.
- Every `blood` command that checks, tests or builds goes through the queue: `tools/turn.sh blood test --release src/NAME_tests.blood`.
  Checks have a lane of their own and wait for no tests. Up to six others run, while memory is free: a compiler takes up to 2.5 GB,
  and thirteen at once have already killed an agent. `tools/turn.sh` alone shows who has a turn. The lead makes the compiler's cache
  smaller with `tools/prune.sh`; `blood cache prune` beside a running build breaks that build.
- Timings that matter: take the machine-wide lock and use all cores, at most a minute each:
  `flock /tmp/millionfold-bench.lock env BLOOD_THREADS=12 ./program`.
- The graphics card: `tools/card.sh picture ./program … --hidden` lets three take pictures at once, `tools/card.sh measure …` has the
  card alone, for times. With the bench lock as well, that comes first, or two runs wait for each other for good:
  `flock /tmp/millionfold-bench.lock tools/card.sh measure ./program … --hidden`.
- Never open a window on the user's display and never play sound on the user's speakers. Unset `DISPLAY` and
  `WAYLAND_DISPLAY` in your shell. Software rendering takes every core it finds, so always limit it, one run at a time:
  `flock /tmp/millionfold-render.lock env LP_NUM_THREADS=3 xvfb-run -a -s "-screen 0 1280x720x24" ./program`.
  Take few and small pictures while you work.
- For pictures prefer the graphics card without any window: `tools/shots.py sheet.jpg ./program ui-shot @ 1280 720 found,road` puts
  them on one sheet, and `before,after` as programs side by side. A few seconds at a time, because the card also draws the user's
  desktop. In your own viewer: `let hidden = millionfold.gl.wants_hidden(mut args)`,
  `millionfold.gl.Window.make(hidden, w, h)?`, `window.swap()`.
- Shaders: `python3 tools/shaders.py` translates them all in five seconds without a build, `tools/shaders.py soft` as a computer
  without a graphics card does. Whatever is drawn fills a `Surface` (from `surface(...)` in `src/surfaces.blood`, or by itself) and ends
  in `lit(surface, place)`; nobody else reckons sun, sky, shadow or haze. Texture units are listed in `shaders.FRAME`.
- In `docs/features.md` change only the line of an entry: its box, its State and the tests that prove it. `python3 tools/features.py`
  checks and counts them; no totals are kept in the file.
- Temporary files go in a `mktemp -d` directory, and are deleted afterwards: the disk is nearly full.
- While you work, run only the test files you touched: `blood test --release src/NAME_tests.blood`. The whole suite runs on
  GitHub for every pull request, in about seven minutes and at no cost. Do not run it here.
- Long simulations and soak runs go to rented machines: `tools/cloud.sh run 'blood build millionfold.stress.main -o s --release
  && ./s soak 1 4 400 60000 jobs=2'`. `tools/cloud.sh test 2` tests a committed state there, for changes that you do not want to
  publish yet. Machine starts are scarce (60 an hour and 200 a day for all of us), hours are not: `tools/cloud.sh pool` shows
  the shared ones. Never start machines in another way, change the account or switch on paid starts.
- Rented machines have no graphics card, and their timings say nothing: pictures and measurements stay here.

## Pull requests
`main` on GitHub is the only line of the game. It takes nothing but pull requests, each squashed into one commit, once "CI passed"
is green. Nobody pushes to `main`.

1. **Start** each topic from the newest state: `git fetch origin && git switch -c AREA/TOPIC origin/main`. `AREA` is your field
   (`light`, `buildings`, `roads`, `economy` …). One topic per pull request, small enough to be read at one go: a pull request that
   waits for days is worth less than three that go in today.
2. **Commit** as often as you like; the single commits vanish. Before you push: `blood check`, `blood lint` on your files, the tests
   you touched.
3. **Open it**: `git push -u origin HEAD`, then `gh pr create --title … --body-file …` with the template filled in. The title and
   the text become the commit on `main`, so they describe the result, not the way there. A title is a sentence of at most 70
   characters that a player or a reader of the code understands ("Windows show rooms behind the glass"). `--draft` while it is
   not finished: drafts cost no machine time.
4. **Pictures**: whatever changes how the game looks shows the same views before and after, at the same hour, with the time per
   frame on both sides: `tools/pictures.sh NAME before.jpg after.jpg` prints the Markdown for the text. The reference
   views and what they cost, before and after: `tools/views.sh BEFORE AFTER DIR [VIEW...]`, see `docs/views.md`.
5. **Conflicts** are solved in your branch, by whoever knows the code: `git fetch origin && git merge origin/main`. Never force-push
   while somebody is reading.
6. **The lead reads and merges.** Report with the address of the pull request, its last commit and the state of the checks. If a
   check fails, repair it in the same branch: `gh pr checks`, `gh run view --log-failed`.
7. **Afterwards** the branch is gone. The next topic starts from `origin/main` again. If you went on from an unmerged branch:
   `git rebase --onto origin/main OLD_HEAD`, where `OLD_HEAD` is the last commit that was merged.

- The repository is public, and so is every commit of a pull request, for good: no names of people, addresses, paths of this
  computer or keys in files, messages, branch names and pull requests. `tools/private.sh` checks every push and every pull request.
- `.github/workflows/ci.yml` runs check, lint, the tests in up to eight parts, and the packed game without a screen: for a pull request
  the tests that its changes can reach. `hourly.yml` runs all of them on the newest `main`, and so does a tag. Try a workflow with
  `actionlint`. `tools/shard.py`, `tools/package.sh` and `tools/smoke.sh` do the work and run here as well.
- `soak.yml` holds the long runs, twice a week. A tag `v0.1.0` runs CI and publishes the game. Only the lead tags.
- Every change that a player notices brings its own file `changes/AREA-TOPIC.md` (see the README there). Nobody writes in
  `CHANGELOG.md`: the lead joins the files into it before a release, with `tools/notes.sh join 0.4.0`.

## Lasting agreements
- A module name belongs to whoever is on `main` first. Settled: `land` draws the ground, `rules` runs mods. The economy
  uses `estate` (owned land), `difficulty` and `money_causes`; `causes` is city life's. `roadplan` and `roadview` belong to the
  curved road network; the road meshes use `roadlayout` and `roadmeshview`.
- New state in `City` or `World` must be saved: extend `src/save.blood` and its tests, and keep older saves loading.
- Every release gets a town written by its own program in `assets/old_saves` (`src/oldtown.blood`, see the README there), and it must always open.
