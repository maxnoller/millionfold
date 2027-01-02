# Millionfold: notes for agents

An original city-builder written entirely in Blood (anomalyco/blood; `package.blood` names the version) with GLSL shaders. No C, no
engine. The goal is a full-featured game of the genre with cities of 1,000,000 residents and more, on a map of about 16 km.

**Original work only.** Own name, art, buildings, maps, texts, sounds, music and numbers. Only scans of surfaces may come from
CC0 libraries, listed in `assets/SOURCES.md`: see `docs/realism.md`, the plan for how the game should look. Never copy names, assets, text,
interface or data from Cities: Skylines or any other game, and no real brands.

## Every day
In `tools/`; each explains itself in its first lines. They set the paths, wait for their turn and say little.

| | |
|---|---|
| `tools/check.sh` | types, lint and the tests of what you changed; `tools/check.sh land save` only those tests |
| `tools/turn.sh blood build millionfold.main -o build/millionfold --release` | builds the game when it is your turn |
| `tools/program.sh "$(git merge-base HEAD origin/main)" build/before` | the "before" program of your branch in seconds: GitHub has built it. Also `main`, any commit of it, or the number of a pull request. Never build a state of `main` here to compare pictures or times of the card: both are the same. For times of the processor both programs come from the same side, for the compilers differ |
| `tools/shots.py now.jpg build/millionfold ui-shot @ 1280 720 found,road` | pictures on one sheet; two programs `before,after` side by side |
| `tools/turn.sh blood build millionfold.panel_shots.main -o build/panels --release` | then `build/panels DIR/ 1280 720 en 100 start budget`: windows and panels alone as PNG, in seconds, without the graphics card and its queue |
| `tools/pictures.sh NAME before.jpg after.jpg` | puts pictures online for a pull request |
| `tools/card.sh measure COMMAND` | alone on the graphics card, for the times of frames; `tools/card.sh queue` shows who has it, who waits, for about how long, and in its last line how many runs of each workspace wait. In each line the agents take turns, so many runs at once bring nobody forward. `tools/card.sh drop TEXT` ends your waiting runs of a state that no longer matters. A program built with `tools/turn.sh` says by itself if its branch has gone on since (`BEHIND` in the queue). `URGENT=1` is for a run of the large town (`million`) that an open pull request or an order of the lead waits for. `… measure build/millionfold views DIR VIEW...` overtakes all scripts, for it needs the card two seconds for each view. Never write a loop around it. In every checkout the `card.sh` of `origin/main` runs, unless the branch changes it |
| `tools/ab.py VIEW[,VIEW...] OLD NEW...` | compares programs by the time of their frames, in turns, and prints the table; never write a script for it |
| `tools/bench.sh COMMAND` | most of the processors for a minute, for all other times |
| `tools/runs.py run 'COMMAND' ...`, `test FILE...` | long simulations and many tests, each command on a machine of GitHub: free, up to three hours, and no load here; `join RUN` brings the output of one later |

## Reading the code
Ask the compiler before you read a file: it answers in seconds, and a whole file or long ranges of one fill your memory.
- `blood map src/scene.blood`: every type and function with its signature and first comment, an eighth of the file
- `blood show millionfold.scene.Scene.draw`: the source of one function; `--callers` who uses it, `--sig` how it is called
- `blood test --all-reaching src/land.blood --list`: the tests that a change of this file can reach (a minute; GitHub does it for you)
- [docs/blood.md](docs/blood.md): what everybody got wrong in Blood at first, and what works. `blood guide list` has the rest,
  for the version that `package.blood` names: `blood` runs that one in each checkout. Signatures: `blood map --sig std.Vec.push`
- Shaders: `python3 tools/shaders.py` translates them all in seconds without a build, as a computer without a graphics card does;
  `tools/card.sh picture python3 tools/shaders.py card` does it on the card. Whatever is drawn fills a `Surface` (`surface(...)` in `src/surfaces.blood`) and ends in
  `lit(surface, place)`; nobody else reckons sun, sky, shadow or haze. Texture units are listed in `shaders.FRAME`.
- `src/app.blood` is the game with its window, `scene` the picture, `city` a day of the simulation, `world` the map, `save` the files,
  `words` all texts in both languages. What is measured stands in [docs/scale.md](docs/scale.md)
- Before you write a panel, a sheet or a text in the game: the ten rules in [docs/interface.md](docs/interface.md)

## Agreements in the code
- `src/roads.blood` (types `Point`, `Curve`, `Joint`, `Segment`, `Lot`, `Roads`) and `src/mesh.blood` (`Mesh`, `Vertex`,
  `Material`). Add defaulted fields if you must; do not change what is there.
- The map will grow. Never write 512 or 262144: use `millionfold.world.N` and `TILES`, and hand N to shaders.
- Curved roads replace road tiles. Keep code that needs the network on nodes, edges, lengths and positions, not on tiles.
- The same seed gives the same city, whatever the number of threads.
- Only the entry `millionfold.main` may provide `std.Unsafe`; everything else asks for it with `needs`.
- New state in `City` or `World` must be saved: extend `src/save.blood` and its tests, and keep older saves loading.
- Every release gets a town written by its own program in `assets/old_saves` (`src/oldtown.blood`, see the README there), and it
  must always open.
- A module name belongs to whoever is on `main` first. Settled: `land` draws the ground, `rules` runs mods. The economy
  uses `estate` (owned land), `difficulty` and `money_causes`; `causes` is city life's. `roadplan` and `roadview` belong to the
  curved road network; the road meshes use `roadlayout` and `roadmeshview`.
- In `docs/features.md` change only the line of an entry: its box, its State and the tests that prove it.

## One computer for all
- About ten agents share 12 cores and 31 GB: `BLOOD_THREADS=2 BLOOD_JOBS=2` for whatever you run without the tools above. Every
  `blood build` and `blood test` goes through `tools/turn.sh`: too many compilers at once have already killed an agent.
- The whole suite runs on GitHub, not here. Send what takes minutes to the background and go on; do not wait for it with `sleep`.
- Times that matter: whatever draws takes `tools/card.sh measure`, everything else `tools/bench.sh`, never both. Both serve in the order
  of asking, end a run that takes too long, and keep the compilers of the others away from it. Compare two versions in turn, A B A B, and never
  with times from another hour: beside the others the same game has been 60 % slower. Of frames, compare the fastest runs that
  `card.sh` does not call DISTURBED ([docs/views.md](docs/views.md)). Times of frames without its line "others used up to N % of the
  card" (older than #176) do not count: programs drew beside them without a turn. Measure again before anybody decides on them.
- Never open a window on the user's display and never play sound on the user's speakers. Programs draw without a window unless told
  `--window`; take a few seconds at a time and always `tools/card.sh`, for the card also draws the user's desktop, and
  without it a hidden program refuses (exit code 77). In your own viewer:
  `let hidden = millionfold.gl.wants_hidden(mut args)`, `millionfold.gl.Window.make(hidden, w, h)?`, `window.swap()`, and a line in
  `src/orders.blood`. Without the card, one at a time and with `--window`, which is the one of `xvfb-run`:
  `flock /tmp/millionfold-render.lock env -u DISPLAY LP_NUM_THREADS=3 xvfb-run -a -s "-screen 0 1280x720x24" ./program … --window`.
- Temporary files go in a `mktemp -d -p /var/tmp` directory (`/tmp` is memory) and are deleted afterwards. Sources stay in one checkout:
  the compiler starts from nothing in each new folder and with each new `--db`, which takes a minute and up to 1 GB.
- Rented machines (`tools/cloud.sh`): **none until 26 January 2027, unless the lead says otherwise.** The hours that the plan includes are used
  up, and every further one would cost the owner money, so the script refuses (exit code 75). `tools/runs.py` does the same on GitHub for
  nothing. Later, all of us together have 18 counted hours a day, and a machine counts six when it starts, until it ends: two for each of its
  three hours (`tools/cloud.sh pool` shows what is left). Never start one in another way, change the account or switch on paid starts.
  Neither kind has a graphics card, and their times say nothing.
- One worktree per agent; own your files, touch others' files with a few lines at most, and report each such edit.

## Pull requests
`main` on GitHub is the only line of the game. It takes nothing but pull requests, each squashed into one commit, once "CI passed"
is green. Nobody pushes to `main`.

1. **Start** each topic from the newest state: `git fetch origin && git switch -c AREA/TOPIC origin/main`. `AREA` is your field
   (`light`, `buildings`, `roads`, `economy` …). One topic per pull request, small enough to be read at one go: a pull request that
   waits for days is worth less than three that go in today.
2. **Commit** as often as you like; the single commits vanish. Before you push: `tools/check.sh`.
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
   check fails, repair it in the same branch. Ask with `tools/pulls.py NUMBER...`, not with `gh pr checks` or `gh pr view`, and
   never in a loop: GitHub answers all of us together 5,000 such questions an hour, and without them nothing merges.
7. **Do not wait** for the review or the checks: start the next topic from `origin/main`. After the merge the branch is gone. If
   you went on from an unmerged branch: `git rebase --onto origin/main OLD_HEAD`, where `OLD_HEAD` is the last commit that was merged.

- The repository is public, and so is every commit of a pull request, for good: no names of people, addresses, paths of this
  computer or keys in files, messages, branch names and pull requests. `tools/private.sh` checks every push and every pull request.
- Every change that a player notices brings its own file `changes/AREA-TOPIC.md` (see the README there), never a line in `CHANGELOG.md`.
- `.github/workflows/ci.yml` runs check, lint, the packed game without a screen and the tests that a pull request can reach.
  What a test costs there, and how to write a quick one: [docs/tests.md](docs/tests.md). Grow a town once and `clone()` it for each case.
  `hourly.yml` runs all tests on the newest `main`, a tag does so too, and `soak.yml` the long runs twice a week. Try a workflow with
  `actionlint`.
- A new version of Blood is noticed by `blood.yml`, which looks once a day, tries it and opens a pull request. By hand:
  `tools/blood_update.sh 0.0.29`, repair what `blood check` refuses, and compare `stress hash` and the times of both versions
  before it goes in. Nothing else belongs into that pull request.

For the lead alone: `tools/pulls.py` (what is open, what collides, and merging), tags, and
`tools/prune.sh` when the disk is full (`blood cache prune` beside a running build breaks it).

### Releases
- **When:** a new version every one or two days while as much comes in as now, otherwise when players would notice something. It does
  not wait for unfinished work: what is not ready goes into the next one.
- **What it waits for**, and nothing else: everybody's saved towns open; no crash and no loss of a town is known; the last complete run on
  `main` is green; the long runs are clean; the medals can still be won and are not free; pictures and README are right.
- `tools/release.sh check 0.4.0` says in seconds which of these hold and what is missing. It starts nothing: `tools/release.sh start soak`
  and `start medals` do, an hour or two before.
- `tools/release.sh prepare 0.4.0` makes the branch: notes joined by area, the numbers of the README, the town for `assets/old_saves`, with
  `PICTURES=1` the pictures. A person then shortens the notes by hand and looks at the pictures. The lead reads, merges and tags.
- The economy moves these days, and gold lies right at the quickest games: if the medals are wrong, the days stand in `Scenario.rules`.
