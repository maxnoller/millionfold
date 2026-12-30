# A million residents: what was measured

Machine: Ryzen 5 2600X (6 cores, 12 threads), GTX 1080, shared with the builds and tests of other work. **Load** is the first number of
`/proc/loadavg` at the time; above 12 the threads of a measurement did not all have a processor to themselves, and times are too long,
never too short. All on curved roads. 29 December 2026.

## The cities
| Name | What it is | People | Buildings | In work |
|---|---|---|---|---|
| grown | Built by the scripted player from an empty map with its own money, difficulty Gentle, seed 7: a million on day 223 | 1,006,038 | 4,362 | 534,000 |
| generated 1M | `lively.build`: streets, homes and firms from a generator, 23 lines, fields, mines | 1,015,718 | 52,559 | 162,000, a year later 471,000 |
| generated 3M | the same, larger | 3,021,447 | 158,355 | 445,000, a year later 1,343,000 |

The grown city is dense: few buildings, very large ones. The generated ones have about twelve times as many buildings for each resident, so
their pictures cost more; their economy starts out of balance, and they lose money and a few people in the first year. The scripted player
that reaches a million came from the economy branch, joined with the curved roads in a scratch copy.

## A year (12 days) with everything counted
`stress year [PEOPLE] [DAYS] [from=FILE]`. After every day it compares with the day before: residents (born, came, died, left), all money
to the cent, every good by the piece, the page of the books, and all rules of the soak test (plots, buildings, roads, ways).

| City | People | Money | A day, fastest / usual | Memory at start / end / most | Load |
|---|---|---|---|---|---|
| grown | 1,006,038 to 1,056,467 | 148.4 to 176.6 million | 187 / 246 ms | 314 / 352 / 371 MB | 29 |
| generated 1M | 1,015,718 to 995,380 | 6.1 to -7.8 million | 711 / 851 ms | 275 / 295 / 295 MB | 34 |
| generated 3M | 3,021,447 to 2,914,204 | -7.6 to -52.6 million | 1,286 / 1,658 ms | 609 / 647 / 647 MB | 28 to 31 |

Nothing was lost in any of them. The grown city went on for ten more years (120 days) without a single order: up to 1,243,929 people, then
1,187,595, memory 342 to 359 MB, nothing lost (load 27).

| Month | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| People, grown, thousands | 1,013 | 1,018 | 1,023 | 1,028 | 1,032 | 1,036 | 1,039 | 1,043 | 1,047 | 1,050 | 1,054 | 1,056 |
| Money, grown, millions | 150.7 | 153.0 | 155.3 | 157.6 | 160.0 | 162.3 | 164.6 | 167.0 | 169.4 | 171.8 | 174.2 | 176.6 |

**1,000 days of money.** `stress year 8000 1000 seed=1`: 1,000 days in a row in a town of 8,000 to 17,000 people, every page of the books
adds up to the unit and follows on the one before. The tests in `stress_year_tests` live through five towns for 200 days each, three of them
while somebody builds, tears down and changes taxes.

## Saving and loading
`stress keep`: saves to a file on the disk, loads it, and lets both cities live on side by side. They agreed after every one of the 25 phases
of a day, and at the end in every byte that would be saved.

| City | File | Saving, fastest / usual | Loading, fastest / usual | Compared | Load |
|---|---|---|---|---|---|
| grown | 18 MB | 0.84 / 1.03 s | 1.33 / 1.39 s | 3 days | 22 |
| generated 1M | 22 MB | 1.26 / 1.26 s | 1.29 / 1.39 s | 3 days | 25 to 27 |
| generated 3M | 50 MB | 2.19 / 2.24 s | 1.84 / 1.84 s | 2 days | 27 |

**While playing** (`pace saves=DIR`, a save every few seconds, 1600x900, "high"). Saving goes on behind the frames and does not make them longer:

| City | Work in a frame while saving: median / p99 / longest | In all frames | Load |
|---|---|---|---|
| grown | 5.2 / 10.6 / 21 ms | 5.0 / 11.9 / 60 ms | 17 |
| generated 1M | 10.1 / 31.8 / 54 ms | 10.5 / 28.1 / 54 ms | 18 to 20 |
| generated 3M | 14.7 / 46.1 / 79 ms | 14.3 / 46.7 / 79 ms | 20 to 24 |

## Frames at a million residents, 1600x900
`millionfold pace 1 20 1600 900 from=FILE tour=0123 frames=240 --hidden`: days pass at the fastest speed, a road is ordered every second, the
camera moves. *Near* is 10 tiles from the ground, *middle* 80, *far* 768, as high as the game goes. **Frame** is the longer of the processor's
work and the card's, because the card draws one picture while the processor prepares the next. The processor's work leaves out the time it
waited for a core, and the card's column only counts frames in which the processor was never kept waiting. Median / p99 / longest, in ms.

These tables leave out what falls between two frames once a day: sending a day off and taking it back. See below.

**Grown city, load 7 to 10**

| Quality | Light | Near | Middle | Far |
|---|---|---|---|---|
| low | day | 3.5 / 8.1 / 8.9 | 4.5 / 9.4 / 10.7 | 5.4 / 8.9 / 10.3 |
| low | night | 3.9 / 8.5 / 9.0 | 4.9 / 10.4 / 12.2 | 5.5 / 9.3 / 9.8 |
| middle | day | 3.7 / 7.8 / 9.7 | 4.8 / 9.9 / 10.3 | 5.9 / 10.1 / 11.8 |
| middle | night | 4.7 / 7.6 / 8.5 | 5.2 / 8.0 / 9.8 | 5.9 / 10.8 / 11.3 |
| high | day | 3.8 / 7.2 / 8.4 | 5.8 / 10.4 / 10.6 | 6.4 / 10.1 / 10.1 |
| high | night | 5.0 / 7.3 / 8.1 | 6.2 / 12.4 / 12.4 | 5.5 / 9.5 / 9.5 |
| best | day | 4.4 / 8.6 / 9.2 | 6.7 / 11.3 / 13.2 | 7.4 / 12.1 / 12.3 |
| best | night | 7.0 / 10.0 / 10.6 | 6.8 / 12.8 / 15.8 | 7.3 / 11.2 / 12.1 |

**Generated city of a million, load 7 to 13**

| Quality | Light | Near | Middle | Far |
|---|---|---|---|---|
| low | day | 8.1 / 20.3 / 20.4 | 11.4 / 16.8 / 17.5 | 7.9 / 16.2 / 23.4 |
| low | night | 9.4 / 22.5 / 25.5 | 9.8 / 18.9 / 20.6 | 8.4 / 15.2 / 16.6 |
| middle | day | 7.7 / 16.5 / 20.4 | 9.4 / 18.9 / 23.1 | 9.4 / 17.9 / 18.0 |
| middle | night | 8.4 / 17.5 / 20.8 | 10.1 / 21.4 / 21.6 | 10.3 / 23.3 / 23.3 |
| high | day | 8.5 / 19.5 / 21.2 | 12.7 / 23.8 / 24.7 | 11.7 / 17.2 / 17.6 |
| high | night | 9.8 / 18.9 / 22.1 | 12.6 / 17.9 / 18.2 | 11.9 / 19.6 / 22.4 |

At "best" the machine was too busy (load 12 to 17) for a table: only 1 to 25 of 240 frames in each view were undisturbed.

**What a step of quality is worth.** The card alone, median, grown city, low / middle / high / best:

| Light | Near | Middle | Far |
|---|---|---|---|
| day | 1.0 / 2.7 / 2.9 / 4.0 ms | 1.4 / 3.5 / 5.3 / 6.7 ms | 4.4 / 5.9 / 6.3 / 7.4 ms |
| night | 1.9 / 4.5 / 5.0 / 7.0 ms | 1.8 / 3.9 / 5.9 / 6.6 ms | 5.2 / 5.8 / 5.3 / 7.2 ms |

Each step down spares the card work, but for "high" to "middle" from far away at night. The processor's part stays the same, so the whole frame does
not always get shorter: in the generated city, near by day, "low" (8.1 ms) was no faster than "middle" (7.7 ms). All four qualities can
be changed while the game runs (`tour=3210` in one go).

**With everything counted.** Here the work between two frames is in as well, that is, sending a day off and taking it back, and so is every
frame, also those in which other programs held the processor. Work of the processor for a frame, all six views together:

| City | Quality | Median | p99 | Longest | Over 16.7 ms | Over 16.7 ms by view | Load |
|---|---|---|---|---|---|---|---|
| grown, all four qualities, 24 views | low to best | | | 16.1 ms | none of 1,497 | none | 20 to 26 |
| grown | high | 5.6 ms | 13.7 ms | 231.7 ms | 4 of 1,644 (0.2 %) | one view | 28 to 31 |
| generated 1M | high | 11.3 ms | 34.1 ms | 658.9 ms | 206 of 1,668 (12 %) | all | 27 to 28 |
| generated 1M | best | 12.0 ms | 31.2 ms | 43.1 ms | 252 of 1,645 (15 %) | all | 27 to 29 |

So the grown city keeps 60 frames a second also on a crowded machine, but the generated one does not at that load. On a quieter machine (load 7 to 13,
the table above) its p99 is 16 to 24 ms, which is still more than 16.7. **Open:** single frames of 230 to 660 ms, about one in a thousand, in which giving
the orders to the card stood still. Whether the driver, a shader used for the first time or the other programs on the card cause them is not known.

Time in the game keeps up: 37 days passed in 38 s at the fastest speed, where a day should take 1 s (grown city, load 20 to 26).

**Starting.** From the start of the program to the saved city of a million on the screen (`pace from=FILE programs=DIR`), with 90 frames drawn: 4 to 5 s. When a
version starts for the first time, the card's driver has to translate all shaders:

| First start | Load | The city runs after | With 90 frames |
|---|---|---|---|
| one after the other, as before | 14 to 19 | 8.9, 9.5 s | 11.5, 12.3 s |
| with five copies of the game that translate side by side | 13 to 18 | 5.7, 6.0, 6.1, 8.2, 9.6 s | 7.9, 8.2, 8.6, 11.1, 12.3 s |
| the same | 24 | 11.0 s | 14.2 s |

What the copies made is kept in `~/.cache/millionfold/programs`. That saves only half of the work: the driver finishes each program itself when it is first drawn with,
one at a time, so the game does that while the window says that the graphics card is getting ready (`opening.blood`). To be faster still, the shaders would have to
become cheaper to translate: land, solids and the three kinds of meshes take three quarters of the time. Forbidding the driver to unroll loops did not help reliably.

**One report.** `millionfold pace PEOPLE SECONDS 1600 900 report=FILE` prints the time of each phase of a day and of each part of a frame, names what the slow frames
spent their time on, and compares everything with the report that FILE held before.

## The slow frames at three million
`pace`, "high", load 25 to 28: 235 of 528 frames worked longer than 16.7 ms. Mean time by part, slow frames against all frames, in ms:

| Part | Slow | All |
|---|---|---|
| a step of the city | 3.5 | 2.4 |
| street life | 4.7 | 4.1 |
| drawing | 14.9 | 10.6 |
| of it, choosing what is seen | 1.7 | 1.4 |
| of it, orders to the card | 6.6 | 5.3 |
| news of the city for the picture | 17.8 | 11.2 |
| of it, roads | 8.5 | 5.5 |
| player's orders | 1.2 | 0.5 |
| taking a day back | 0.9 | 0.4 |

Taking a day back comes once a day and takes 48 ms (longest 55), sending it off 15 ms.

## Traffic near the camera
`trials crowd STEPS SEED VEHICLES` fills a town with about 24,900 vehicles at once and looks for overlaps, vehicles off the road and red lights run.
100 steps: none. The test "twenty thousand vehicles keep apart and on the road" takes 40 steps.

**10,000 steps**, twice (state of 29 December, 15:00):

| Seed | Vehicles at first / at the end | Overlaps | Off the road | Through a red light | Longest wait |
|---|---|---|---|---|---|
| 9 | 24,576 / 35,470 | 11 | 0 | 0 | 992 s |
| 4 | 24,209 / 32,335 | 11 | 0 | 0 | 971 s |

**Not reached yet:** the aim is no overlap at all. Three things cause those that remain: a lorry just round a corner touches a bicycle beside it by 4 to
12 cm (most of them), a car still changing lanes at the stop line meets a turning lorry, up to 32 cm, and single cases with a bicycle. The long waits
are cars that want to the kerb and stand beside a cycle lane in which bicycles stand as well.

## Random orders for hours
`millionfold.roam.main` plays without a picture: a player who gives random orders at the fastest speed (roads, interchanges, tearing down, zones, lines and
their stops, land, rules, undo and redo), flies from place to place at street level, and half the time also presses keys and clicks at random. After every order
and every day it checks that plots, buildings, roads, lots and residents agree. A run ends early when they do not, or when the orders have driven out
four people in five.

    blood build millionfold.roam.main -o roam --release
    ./roam soak FIRST SEEDS FRAMES PEOPLE jobs=N      many seeds side by side; the last orders of each that ended early
    ./roam one SEED FRAMES PEOPLE loud                one of them again, with every order

| Run | Cities | Frames at most | Crashes of the game | Contradictions |
|---|---|---|---|---|
| first, 12,000 people | 500 | 3,000 | 0 | 71 |
| first, 60,000 people | 40 | 6,000 | 0 | 19 |
| second, 12,000 people | 500 | 3,000 | 0 | 7 |
| second, 60,000 people | 40 | 6,000 | 0 | 2, and one end that was the program's own fault |

There were up to 624 vehicles and 10,214 people on foot near the camera at once. Nearly all contradictions of the first run came right after an undo: roads that came
back through lots divided anew, houses with two lots or none, and houses in the middle of a road. They are repaired and tested in `undo_tests`. Seven of the nine left come from
laying an interchange or a roundabout, where lots at the edge of its surroundings may overlap others.
