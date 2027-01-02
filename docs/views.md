# The reference views

Twenty places in the game, always seen from the same spot, at the same hour and in the same weather. They tell whether a picture
looks more like a photograph than it did a month ago, and what it costs. The list is `assets/views.txt`: ten views at eye level in the
street, seven from the height at which people play, one of a whole town, one of a city of a million and one of three million
people from as far up as the game goes.
They are honest places, not handsome ones: what looks bad there looks bad in the game.

## Taking them

    millionfold views DIR [VIEW...] [--level low|middle|high|best|cinema] [--sharp 70..100] [--pictures] [--film] [--window]

writes `DIR/VIEW.png` (1920 by 1080) and a line for each into `DIR/times.txt`: name, level, milliseconds on the card (the middle
one of 63 frames, and the worst), thousands of triangles, megabytes of the card's memory, and with `--film` the points that are
restless. Another column tells what each pass of the frame took on the card, in microseconds: shadows, near meshes (houses and
streets in full detail), plants, near light and so on. The last three are the mean of all frames, and the frames a quarter and three
quarters of the way from the quickest to the slowest. `DIR/VIEW-frames.txt` has a line for each of the 63 frames in their order, with its
microseconds and those of its passes: some work is not done in every frame, so there can be two kinds of frames, and the middle one
jumps when the number of each changes a little. The towns are grown once, and kept in `~/.cache/millionfold/views`; `views --grow [VIEW...]` does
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

On 2 January 2027, the state of 0.4.0 (dee4c0cc), three rounds, lowest to highest, beside 0.3.0 (its fastest round on that day) and `main`
with #72 (3b93ec1, 1 January, one round). `market` is no line of the gate, but the other view at eye level:

| View | Level | Limit | 0.3.0 | 1 January | dee4c0cc | 3 % under | Dearest passes of dee4c0cc |
|---|---|---|---|---|---|---|---|
| million | Best | 16 | 12.62 | 21.36 | 12.29 to 12.34 | yes | near meshes 5.93, land 1.34, plants 1.12, near light 0.83 |
| million | High | 11 | 9.13 | 15.98 | 8.74 to 8.84 | yes | near meshes 3.77, land 1.04, plants 0.84, far meshes and moving things 0.79 |
| million | Middle | 7 | 6.47 | 10.82 | 6.02 to 6.05 | yes | near meshes 1.89, far meshes and moving things 0.91, land 0.86, plants 0.56 |
| night | Best | 16 | 12.49 | 17.72 | 12.50 to 12.52 | yes | near meshes 5.10, plants 1.91, land 1.72, shadows 1.59 |
| night | High | 11 | 9.96 | 14.94 | 8.48 to 8.58 | yes | near meshes 3.14, land 1.38, plants 0.93, shadows 0.87 |
| night | Middle | 7 | 7.44 | 11.30 | 6.23 to 6.24 | yes | near meshes 2.09, land 1.08, plants 0.59, shadows 0.56 |
| towers | Best | 16 | 11.50 | 15.15 | 13.56 to 13.62 | yes | shadows 4.40, near meshes 4.17, far meshes and moving things 1.28, land 1.05 |
| towers | High | 11 | 8.51 | 12.89 | 9.73 to 9.76 | yes | near meshes 3.06, shadows 2.16, far meshes and moving things 1.30, land 0.79 |
| towers | Middle | 7 | 6.31 | 9.91 | 6.99 to 7.02 | **no, +0.02** | near meshes 2.04, far meshes and moving things 1.29, shadows 1.23, land 0.64 |
| pavement | Best | 16 | 6.92 |  | 10.39 to 10.42 | yes | near meshes 4.35, plants 1.60, shadows 1.43, far meshes and moving things 0.91 |
| pavement | High | 11 | 5.73 |  | 7.69 to 7.74 | yes | near meshes 3.01, plants 1.11, far meshes and moving things 0.87, shadows 0.80 |
| pavement | Middle | 7 | 5.04 |  | 5.43 to 5.45 | yes | near meshes 1.63, far meshes and moving things 0.83, plants 0.78, shadows 0.57 |
| market | Best |  | 5.73 |  | 9.37 to 9.44 |  | near meshes 3.52, plants 1.66, shadows 1.27, far meshes and moving things 0.80 |
| market | High |  | 4.45 |  | 7.03 to 7.04 |  | near meshes 2.35, plants 1.12, far meshes and moving things 0.79, shadows 0.72 |
| market | Middle |  | 3.47 |  | 4.96 to 4.99 |  | near meshes 1.36, plants 0.78, far meshes and moving things 0.75, smoothing 0.49 |

**Eleven of the twelve lines** are 3 % under their limit. `towers` at Middle is at its limit: 6.99, 7.02 and 7.01 ms. What weighs, by pass:

- **Near meshes**, houses and streets near by, are still the dearest pass nearly everywhere.
- **Shadows of the sun** are the dearest in `towers` at Best (4.4 ms) and take 1.2 there at Middle; elsewhere 1.6 at most. In `pavement` they took 3.9 ms at
  Middle until #420, and 0.6 since.
- **Far meshes and moving things** take 1.3 ms of `towers` at every level, so they do not get cheaper with the level. At Middle that is the second pass.
- **Near light, smoothing, glow and tone** together take 1.3 to 1.4 ms at High and 1.1 to 1.2 at Middle, far from their goal.

`million` and `night` cost less than in 0.3.0 (`night` at Best the same), `towers`, `pavement` and `market` cost more. High and Middle draw fewer points than all since #268, which 0.3.0 did not;
that alone was 1.8 ms of `million` at High (10.6 against 12.4 ms with all points, measured at 674bfe65 on the same day).

`avenue` took 7.10, 6.31 and 5.57 ms in 0.3.0, and `pavement` from the same street 6.92, 5.73 and 5.04: the two can stand for each other.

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
