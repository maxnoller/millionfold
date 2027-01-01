# The reference views

Nineteen places in the game, always seen from the same spot, at the same hour and in the same weather. They tell whether a picture
looks more like a photograph than it did a month ago, and what it costs. The list is `assets/views.txt`: ten views at eye level in the
street, seven from the height at which people play, one of a whole town, one of a city of a million.
They are honest places, not handsome ones: what looks bad there looks bad in the game.

## Taking them

    millionfold views DIR [VIEW...] [--level low|middle|high|best|cinema] [--pictures] [--film] [--window]

writes `DIR/VIEW.png` (1920 by 1080) and a line for each into `DIR/times.txt`: name, level, milliseconds on the card (the middle
one of 63 frames, and the worst), thousands of triangles, megabytes of the card's memory, and with `--film` the points that are
restless. Both towns are grown once, and kept in `~/.cache/millionfold/views`; `views --grow [VIEW...]` does
only that, without a window. With `--pictures` nothing is measured, so that it can run while others use the card. The pictures are what the player sees, without names and panels: no photo mode, no filter.

Two programs side by side, for a pull request:

    git worktree add /tmp/main origin/main     # and build it there: that is "before"
    tools/views.sh /tmp/main/millionfold ./millionfold /tmp/sheets avenue rain
    tools/pictures.sh TOPIC /tmp/sheets/avenue.jpg /tmp/sheets/rain.jpg

Both programs run at once. Each loads its town once, builds what a view shows while others draw, and has the card only for the pictures
themselves, one to three seconds for each view: that is how `tools/card.sh measure PROGRAM views DIR VIEW...` shares it, if it is
called directly. While one measures, the others that get ready stand still. A script around the program has the card from its
start to its end, so name several views instead of writing a loop. Programs built before January 2027 cannot ask; they have the
card for each view from loading to the end. If the card's memory was full meanwhile, the times do not count: `tools/card.sh measure` then
ends with 75, and `tools/views.sh` measures once more by itself.
Each sheet has before on the left and after on the right: above the whole picture, below a piece of it at full size.
`/tmp/sheets/table.md` holds the table with times. Instead of a program, a folder of an earlier run will do.

## Reading the numbers

- **The same twice**: people, vehicles, clouds and rain stand in the same places in every run, in whatever order the views are taken.
  Only birds and a few other small things far away differ, at most one point in a thousand. A larger difference comes from the program.
- **Time** only compares on the same computer, one run right after the other. Other programs on the card make the worst frame worse
  and hardly touch the middle one.
- **Memory** is what the driver counts for this program alone. Called without `tools/card.sh` it is what was free before the game
  started, less what is free afterwards; then other programs count, too.
- **Restless points**: the camera turns by a tenth of a pixel in each of forty frames while the world stands still. A point can
  grow brighter or darker at most four times through that movement. Points that do it more often flicker or shimmer.
  `DIR/VIEW-unrest.png` shows them in red, and `times.txt` counts them for each field of `docs/realism.md`. "At rest" are points that change although nothing moves at all; there should be none.
  `--film=keep` also leaves forty pictures of a walk through the living view, to be looked at one after the other.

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
