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

On 2 January 2027 `main` at #380 (674bfe65), two rounds, load about 20, beside 0.3.0 (the faster of two rounds) and `main` with #72 (3b93ec1,
1 January, one round):

| View | Level | Limit | 0.3.0 | 1 January | 2 January | Over by | Dearest passes on 2 January |
|---|---|---|---|---|---|---|---|
| million | Best | 16 | 12.50 | 21.36 | 14.60 14.60 | – | near meshes 6.74, plants 2.31, land 1.59, shadows 0.87 |
| million | High | 11 | 9.05 | 15.98 | 10.57 10.55 | – | near meshes 4.46, plants 1.66, land 1.22, far meshes and moving things 0.80 |
| million | Middle | 7 | 6.00 | 10.82 | 6.90 6.89 | – (1 % left) | near meshes 2.13, plants 1.03, land 1.00, far meshes and moving things 0.92 |
| night | Best | 16 | 12.49 | 17.72 | 16.70 16.74 | **0.7** | near meshes 5.96, plants 3.59, shadows 2.98, land 2.13 |
| night | High | 11 | 9.96 | 14.94 | 11.31 11.31 | **0.3** | near meshes 3.85, plants 2.04, shadows 1.70, land 1.67 |
| night | Middle | 7 | 7.44 | 11.30 | 8.24 | **1.2** | near meshes 2.62, plants 1.53, land 1.31, shadows 0.86 |
| towers | Best | 16 | 11.50 | 15.15 | 16.31 16.40 | **0.4** | near meshes 4.83, shadows 4.80, plants 2.24, land 1.45 |
| towers | High | 11 | 8.51 | 12.89 | 11.20 11.18 | **0.2** | near meshes 3.58, shadows 2.49, far meshes and moving things 1.30, land 1.10 |
| towers | Middle | 7 | 6.31 | 9.91 | 8.21 | **1.2** | near meshes 2.40, shadows 1.50, far meshes and moving things 1.30, land 0.89 |
| pavement | Best | 16 | 6.92 |  | 14.63 14.88 | – | near meshes 5.57, shadows 4.62, plants 2.60, far meshes and moving things 0.91 |
| pavement | High | 11 | 5.73 |  | 12.14 12.09 | **1.1** | near meshes 4.22, shadows 4.09, plants 2.08, far meshes and moving things 0.87 |
| pavement | Middle | 7 | 5.04 |  | 10.38 | **3.4** | shadows 3.94, near meshes 3.10, plants 1.88, far meshes and moving things 0.85 |
| million | High, all points | | | | 12.36 12.36 | | near meshes 5.25, plants 1.89, land 1.66, far meshes and moving things 0.90 |

**Under their limits:** `million` at every level, at Middle with 1 % to spare instead of 3, and `pavement` at Best. **Over:** the other eight lines,
`night` and `towers` by 0.2 to 1.2 ms and `pavement` at Middle by far the most. `towers` at Best is the one line that got dearer since
1 January (15.15 to 16.4). What weighs, by pass:

- **Shadows of the sun** take 3.9 to 4.6 ms of `pavement` and hardly fall from Best to Middle; in `million` they take 0.3 to 0.9. No other
  pass has so much to give: at Middle they are more than all that `pavement` is over its limit. In `towers` they take 1.5 to 4.8 ms.
- **Near meshes**, houses and streets near by, are the dearest pass nearly everywhere, and 2.1 to 3.1 ms at Middle.
- **Far from their goals, but small:** near light, smoothing, glow and tone together take 1.3 to 1.4 ms at High and 1.1 to 1.2 at Middle, in every view.
- **Of no weight:** air, clouds, water, sky, smoke and names together take at most 0.7 ms.

0.3.0 had `pavement` at 5.0 to 6.9 ms, about what `avenue` took there (5.57 to 7.10), so the two views can stand for each other, and what made this line dear came later.
Merged since and not in the table: #363 (trees far away cost half as much) says it takes 0.6 to 1.2 ms off the plants of `million`.

High and Middle draw fewer points than all since #268. That alone is 1.8 ms of `million` at High, as the last line shows.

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
