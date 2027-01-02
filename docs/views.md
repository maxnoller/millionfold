# The reference views

Twenty places in the game, always seen from the same spot, at the same hour and in the same weather. They tell whether a picture
looks more like a photograph than it did a month ago, and what it costs. The list is `assets/views.txt`: ten views at eye level in the
street, seven from the height at which people play, one of a whole town, one of a city of a million and one of three million
people from as far up as the game goes.
They are honest places, not handsome ones: what looks bad there looks bad in the game.

## Taking them

    millionfold views DIR [VIEW...] [--level low|middle|high|best|cinema] [--sharp 70..100] [--split] [--pictures] [--film] [--window]

writes `DIR/VIEW.png` (1920 by 1080) and a line for each into `DIR/times.txt`: name, level, milliseconds on the card (the middle
one of 63 frames, and the worst), thousands of triangles, megabytes of the card's memory, and with `--film` the points that are
restless. Another column tells what each pass of the frame took on the card, in microseconds: shadows, near meshes (houses and
streets in full detail), plants, near light and so on. The last three are the mean of all frames, and the frames a quarter and three
quarters of the way from the quickest to the slowest. `DIR/VIEW-frames.txt` has a line for each of the 63 frames in their order, with its
microseconds and those of its passes: some work is not done in every frame, so there can be two kinds of frames, and the middle one
jumps when the number of each changes a little. With `--split` the column names, in place of `shadows`, those of each kind of thing:
`shadows of plants`, `of buildings`, `of roads`, `of things put up` (decoration), `of what moves` and so on, all shadow pictures together. That
takes some more orders, so compare only runs with it with each other. The towns are grown once, and kept in `~/.cache/millionfold/views`; `views --grow [VIEW...]` does
only that, without a window. With `--pictures` nothing is measured, so that it can run while others use the card. The pictures are what the player sees, without names and panels: no photo mode, no filter.

Two programs side by side, for a pull request:

    git worktree add /tmp/main origin/main     # and build it there: that is "before"
    tools/views.sh /tmp/main/millionfold ./millionfold /tmp/sheets pavement rain
    tools/pictures.sh TOPIC /tmp/sheets/pavement.jpg /tmp/sheets/rain.jpg

Each program loads its town once, builds what a view shows while others draw, and has the card only for the pictures themselves, one to
three seconds for each view; while others wait it takes several views in a turn. That is how `tools/card.sh measure PROGRAM views DIR
VIEW...` shares it, if no script of your own stands in between. A script around the program has the card from its start to its end, so name several
views instead of writing a loop. Programs built before January 2027 cannot ask; they have the card for each view from loading to the
end. If the card's memory was full meanwhile, the times do not count: `tools/card.sh measure` then ends with 75. `tools/views.sh`
then measures once more, `tools/ab.py` and `tools/budget.py` up to five times; they keep what they have and name what they had to leave out.
The last line of a measurement says how much of the card others used meanwhile, the desktop above all; `DIR/others.txt` keeps it.
If that was a program of ours without a turn, the line names it and its folder: write to whoever works there.
From 10 % on it is DISTURBED: 24 starts of `million` below that lay within 1.3 %, with the desktop at 26 and 42 % it took 5 and 16 %
longer, and beside a program that drew it once took 12.9 and once 23 ms. The share tells that something was there, not how much is
wrong. Such a run measures once more by itself, if that took less than a minute; a script has to do that itself. **Compare the
fastest undisturbed runs**, taken in turns (A B A B), for all such errors go upwards.
Each sheet has before on the left and after on the right: above the whole picture, below a piece of it at full size.
`/tmp/sheets/table.md` holds the table with times. Instead of a program, a folder of an earlier run will do.

## Reading the numbers

- **The same twice**: people, vehicles, clouds and rain stand in the same places in every run, in whatever order the views are taken.
  Only birds and a few other small things far away differ, at most one point in a thousand. A larger difference comes from the program.
- **The same town**: Velmouth is `velmouth-3` since 2 January 2027 (other people, newer ramps, lines in colour). A program from before
  shows `velmouth-1` or `velmouth-2` and still finds it in its store. Compare two programs with the same one, both from before or both from after:
  `tools/ab.py` refuses others, and measurements from before have to be taken anew on both sides once your branch has the new one.
- **Time** only compares on the same computer, one run right after the other. Other programs on the card make the worst frame worse
  and hardly touch the middle one.
- **Memory** is what the driver counts for this program alone. Called without `tools/card.sh` it is what was free before the game
  started, less what is free afterwards; then other programs count, too.
- **Restless points**: the camera turns by a tenth of a pixel in each of forty frames while the world stands still. A point can
  grow brighter or darker at most four times through that movement. Points that do it more often flicker or shimmer.
  `DIR/VIEW-unrest.png` shows them in red, and `times.txt` counts them for each field of `docs/realism.md`. "At rest" are points that change although nothing moves at all; there should be none.
  `--film=keep` also leaves forty pictures of a walk through the living view, to be looked at one after the other, and twelve each of
  a quick turn, of the first moments after a jump of the camera, of a street that goes on before a camera that stands, and of a map laid over it
  and taken off again.

## The time a frame may take

On the card that [the plan](realism.md) is made for, at 1920 by 1080, the limits are **16 ms at Best, 11 at High and 7 at Middle**.
Four views stand for all: `million`, the dearest by day; `night`; `towers`; and `pavement` at eye level. The limits stay, but a release,
which comes every one or two days, may go out above one. Then its notes name the measured times of all three levels beside those of the
last release, and whoever made a line slower than announced repairs that before anything new. One command measures the twelve lines:

    tools/budget.py BEFORE AFTER

Every view is measured twice with each, and the exit code is 1 unless AFTER is 3 % under every limit in every round. The table names the dearest passes of
each line. `tools/budget.py BEFORE AFTER million` measures one view, `PAIRS=1` once.

Middle and High draw 0.8 and 0.85 of the points along each side in a frame, and smoothing over time gathers the rest from the frames before.
The last line of the table is `million` at High with all of them (`--sharp 100`). It has no limit, but it shows whether the passes
themselves get cheaper; whoever makes it dearer says why.

While you work, compare two or more programs of your own, in the views that the change can touch:

    tools/ab.py quarter,night OLD NEW [NEWER...] --level high

They run in turns (A B A B), one right after the other, and the table for the pull request comes out: each round, the fastest, the
difference, what others used of the card, and the passes that changed. It says "no difference shown" where the same program varies by
as much from round to round. No script of your own can do that in the line of those that get ready beside others.

Until #141 the fourth view was `avenue`. Since then houses stand at the edge of their road, and its camera would stand in the wall of a
shop; `pavement` looks along the same street from its pavement, six metres beside it. #141 made `pavement` 0.4 ms dearer at Best
(12.26 to 12.64 ms): the price of shop fronts that stand where they belong, up to 4 m nearer. `quarter` became 0.1 ms cheaper.

On 1 January 2027, 0.3.0 against `main` with #72 (3b93ec1), one round, load 20 to 24:

| View | Level | Limit | 0.3.0 | `main` | Over by | Near meshes, 0.3.0 | Near meshes, `main` |
|---|---|---|---|---|---|---|---|
| million | Best | 16 | 12.57 | 21.36 | **5.4** | 5.50 | 12.66 |
| million | High | 11 | 9.11 | 15.98 | **5.0** | 3.47 | 8.73 |
| million | Middle | 7 | 6.03 | 10.82 | **3.8** | 1.60 | 4.61 |
| night | Best | 16 | 12.35 | 17.72 | **1.7** | 4.50 | 8.68 |
| night | High | 11 | 9.90 | 14.94 | **3.9** | 3.53 | 6.95 |
| night | Middle | 7 | 7.18 | 11.30 | **4.3** | 2.45 | 5.52 |
| towers | Best | 16 | 10.90 | 15.15 | – | 4.71 | 7.91 |
| towers | High | 11 | 8.57 | 12.89 | **1.9** | 3.85 | 7.15 |
| towers | Middle | 7 | 6.12 | 9.91 | **2.9** | 2.69 | 5.43 |
| avenue | Best | 16 | 7.10 | 12.48 | – | 2.95 | 6.61 |
| avenue | High | 11 | 6.31 | 10.79 | – | 2.79 | 6.16 |
| avenue | Middle | 7 | 5.57 | 9.28 | **2.3** | 2.63 | 5.54 |

Nearly all of the rise is the shading of houses and streets near by. Soft shade in corners, smoothing, glow and tone add 1.1 to
1.4 ms at every level, which is little at Best and much at Middle. The goals until 0.4.0: near meshes of `million` 7.0, 4.5 and
2.0 ms; shade, smoothing, glow and tone together 0.8 ms at High and 0.4 at Middle.

## What flickers, and whose it is

    FILM=1 tools/views.sh BEFORE AFTER /tmp/sheets quarter snow country

prints a second table: the restless points of each view before and after, split by whose they are. Trees, ground and water, moving things and
rails are known from the pass that drew the point. Houses and streets are told apart by the place: on a road with its pavements it is
`streets`; on the plot of a home, a shop or an office with all that stands in its garden `buildings`; on any other plot `civic`. A pull request
that draws something shows this table for the views it touches. It may not add restless points without saying why. The same program counts the same
points again to about one in a thousand, so a difference of a few in a hundred is real.

## Judging

1. Look at the whole picture for one second. What gives it away as computed? That comes first.
2. Look at the piece at full size: surfaces, edges, leaves, where things meet the ground.
3. Think of a real photograph of such a place, at that hour, and name what differs: light, colour, dirt, detail, shapes.
4. Say what is worse than before. Nearly every step forward breaks something elsewhere.
