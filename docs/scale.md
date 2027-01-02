# A million residents: what was measured

Machine: Ryzen 5 2600X (6 cores, 12 threads), GTX 1080, shared with the builds and tests of other work. **Load** is the first number of
`/proc/loadavg` at the time; above 12 the threads of a measurement did not all have a processor to themselves, and times are too long,
never too short. All on curved roads. The grown city was measured on 29 December 2026 unless it says otherwise, the generated ones
on 30 December, after their generator had been repaired (until then nine homes in ten had no water at a million).

## The cities
| Name | What it is | People | Buildings | In work |
|---|---|---|---|---|
| grown | Built by the scripted player from an empty map with its own money, difficulty Gentle, seed 7: a million on day 223 | 1,006,038 | 4,362 | 534,000 |
| generated 1M | `lively.build`: streets, homes and firms from a generator, water, power, sewage, crematoria, 23 lines, fields, mines | 1,091,750 | 51,855 | 706,000 |
| generated 3M | the same, larger | 3,118,355 | 157,254 | 2,011,000 |

The grown city is dense: few buildings, very large ones. The generated ones have about twelve times as many buildings for each resident, so
their pictures cost more. The scripted player that reaches a million came from the economy branch, joined with the curved roads in a scratch copy.

## A year (12 days) with everything counted
`stress year [PEOPLE] [DAYS] [from=FILE]`. After every day it compares with the day before: residents (born, came, died, left), all money
to the cent, every good by the piece, the page of the books, and all rules of the soak test (plots, buildings, roads, ways).

| City | People | Money | A day, fastest / usual | Memory at start / end / most | Load |
|---|---|---|---|---|---|
| grown | 1,006,038 to 1,056,467 | 148.4 to 176.6 million | 187 / 246 ms | 314 / 352 / 371 MB | 29 |
| generated 1M | 1,091,750 to 1,165,877 | 16.0 to 26.0 million | 132 / 141 ms | 279 / 329 / 329 MB | 9 |
| generated 3M | 3,118,355 to 3,462,383 | 23.4 to 61.0 million | 465 / 559 ms | 584 / 643 / 643 MB | 9 to 10 |

Nothing was lost in any of them. The whole year takes 1.8 s at a million and 6.8 s at three. The grown city went on for ten more years (120 days) without a single order: up to 1,243,929 people, then
1,187,595, memory 342 to 359 MB, nothing lost (load 27).

| Month | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| People, grown, thousands | 1,013 | 1,018 | 1,023 | 1,028 | 1,032 | 1,036 | 1,039 | 1,043 | 1,047 | 1,050 | 1,054 | 1,056 |
| Money, grown, millions | 150.7 | 153.0 | 155.3 | 157.6 | 160.0 | 162.3 | 164.6 | 167.0 | 169.4 | 171.8 | 174.2 | 176.6 |

**1,000 days of money.** `stress year 8000 1000 seed=1`: 1,000 days in a row in a town of 8,000 to 17,000 people, every page of the books
adds up to the unit and follows on the one before. The tests in `stress_year_tests` live through five towns for 200 days each, three of them
while somebody builds, tears down and changes taxes.

**On 2 January 2027**, 9db75bc, with the share of the processors that `tools/bench.sh` gives and a load of 30 to 32 from other work:

| City | People | A day, fastest / usual | Memory at start / end / most | File | Saving, fastest / usual | Loading, fastest / usual |
|---|---|---|---|---|---|---|
| grown anew by the scripted player, valley, seed 7, a million on day 423 | 1,001,761 to 1,016,936 in 12 days | 199 / 218 ms | 334 / 342 / 392 MB | 23 MB | 0.59 / 0.61 s | 0.69 / 0.73 s |
| generated | 3,296,389 to 3,442,542 in 5 days | 1,148 / 1,320 ms | 490 / 630 / 630 MB | 52 MB | 1.45 / 1.67 s | 1.66 / 1.67 s |

Nothing was lost in either. A generated million went the same way on 1, 4 and 12 threads (`stress same`, 2 days, 51 digests). A day at three
million looks slower than on 30 December (0.56 s), but only the load differs: in turns with 0.3.0, two rounds of 3 days at a load of 23 to 26, 0.3.0
took 1.03 and 1.19 s and this version 0.96 and 1.20 s.
**Saved and loaded again**, a city stays the same in every byte (`stress keep`, 2 days each, with the traffic lights saved since #322): 67,231 and 249,710 people
at 48268b6e, 1,092,786 and 3,119,135 at ec80b3d6. In between, from 60,000 people on, the lights that the city puts up by itself were lost in the file.

## Saving and loading
`stress keep`: saves to a file on the disk, loads it, and lets both cities live on side by side. They agreed after every one of the 25 phases
of a day, and at the end in every byte that would be saved.

| City | File | Saving, fastest / usual | Loading, fastest / usual | Compared | Load |
|---|---|---|---|---|---|
| grown | 18 MB | 0.84 / 1.03 s | 1.33 / 1.39 s | 3 days | 22 |
| generated 1M | 23 MB | 0.47 / 0.47 s | 0.73 / 0.74 s | 2 days | 10 |
| generated 3M | 49 MB | 0.89 / 0.91 s | 1.08 / 1.11 s | 2 days | 10 to 11 |

**While playing** (`pace saves=DIR`, a save every few seconds, 1600x900, "high"). Saving goes on behind the frames and does not make them longer:

| City | Work in a frame while saving: median / p99 / longest | In all frames | Load |
|---|---|---|---|
| grown | 5.2 / 10.6 / 21 ms | 5.0 / 11.9 / 60 ms | 17 |
| generated 1M | 11.0 / 17.1 / 19 ms | 10.7 / 22.7 / 29 ms | 10 |
| generated 3M | 13.8 / 32.8 / 36 ms | 14.3 / 41.5 / 46 ms | 12 |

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

**Generated city of a million, load 7 to 8** (`frames=150`; 88 to 161 of them undisturbed in each view)

| Quality | Light | Near | Middle | Far |
|---|---|---|---|---|
| low | day | 7.2 / 15.9 / 27.6 | 9.5 / 19.3 / 19.9 | 6.4 / 15.6 / 17.8 |
| low | night | 8.4 / 17.0 / 17.5 | 8.9 / 16.1 / 16.7 | 6.7 / 14.2 / 15.8 |
| middle | day | 9.9 / 19.1 / 20.5 | 8.8 / 17.9 / 18.1 | 6.5 / 16.9 / 18.8 |
| middle | night | 8.1 / 15.5 / 15.5 | 8.5 / 19.2 / 24.2 | 6.5 / 16.4 / 16.9 |
| high | day | 8.8 / 16.7 / 17.6 | 11.1 / 19.2 / 19.8 | 7.5 / 14.8 / 16.9 |
| high | night | 10.1 / 16.9 / 17.9 | 9.6 / 16.1 / 19.7 | 8.4 / 15.4 / 17.0 |
| best | day | 10.7 / 19.6 / 23.3 | 10.0 / 25.5 / 30.6 | 7.8 / 17.2 / 20.3 |
| best | night | 10.8 / 18.6 / 18.9 | 12.5 / 20.3 / 23.4 | 8.2 / 20.0 / 20.0 |

In no view was a frame longer than 31 ms, and at "high" 0.7 to 4.3 % of the undisturbed frames took longer than 16.7 ms.

**What a step of quality is worth.** The card alone, median, grown city, low / middle / high / best:

| Light | Near | Middle | Far |
|---|---|---|---|
| day | 1.0 / 2.7 / 2.9 / 4.0 ms | 1.4 / 3.5 / 5.3 / 6.7 ms | 4.4 / 5.9 / 6.3 / 7.4 ms |
| night | 1.9 / 4.5 / 5.0 / 7.0 ms | 1.8 / 3.9 / 5.9 / 6.6 ms | 5.2 / 5.8 / 5.3 / 7.2 ms |

Each step down spared the card work then, but for "high" to "middle" from far away at night. The whole frame gets shorter with each step, there too.
In a city of 1,000,000 (`smooth steps 1000000`, 1920x1080, all four in turns in one run, the time that a quarter of 80 frames kept to),
best / high / middle / low, two runs by day and one at night:

| | Day | Day again | Night, newer version |
|---|---|---|---|
| street | 18.8 / 17.5 / 11.5 / 6.3 ms | 19.2 / 17.8 / 11.9 / 6.4 ms | 20.1 / 18.2 / 11.3 / 6.5 ms |
| quarter | 20.7 / 18.5 / 11.6 / 5.2 ms | 21.7 / 19.2 / 12.0 / 5.2 ms | 19.1 / 17.0 / 10.1 / 4.8 ms |
| city | 12.6 / 12.4 / 10.8 / 5.4 ms | 13.2 / 12.8 / 11.5 / 6.1 ms | 12.2 / 11.5 / 10.0 / 5.5 ms |

From far away "best" and "high" are close together, 0.2 to 0.8 ms. All four qualities can
be changed while the game runs (`tour=3210` in one go).

**With everything counted.** Here the work between two frames is in as well, that is, sending a day off and taking it back, and so is every
frame, also those in which other programs held the processor. Work of the processor for a frame, all six views together:

| City | Quality | Median | p99 | Longest | Over 16.7 ms | Over 16.7 ms by view | Load |
|---|---|---|---|---|---|---|---|
| grown, all four qualities, 24 views | low to best | | | 16.1 ms | none of 1,497 | none | 20 to 26 |
| grown | high | 5.6 ms | 13.7 ms | 231.7 ms | 4 of 1,644 (0.2 %) | one view | 28 to 31 |
| grown, 30 December, middle view | high | 4.6 ms | 12.1 ms | 18.6 ms | 1 of 1,185 (0.1 %) | | 14 to 16 |
| generated 1M, middle view | high | 11.0 ms | 21.5 ms | 27.4 ms | 71 of 1,141 (6 %) | | 13 to 16 |
| generated 3M, middle view | high | 18.0 ms | 43.9 ms | 61.1 ms | 737 of 1,221 (60 %) | | 13 to 16 |
| *the same three flights, 20 s each, after the work of 30 December on slow frames:* | | | | | | | |
| grown, middle view, three times | high | 4.4 to 4.8 ms | 10.2 to 10.7 ms | 28.6 ms | 12 of 3,552 (0.3 %) | | 5 to 6 |
| generated 1M, middle view, three times | high | 8.1 to 8.9 ms | 15.2 to 17.2 ms | 24.6 ms | 25 of 3,529 (0.7 %) | | 5 to 7 |
| generated 3M, middle view | high | 12.1 ms | 27.1 ms | 35.9 ms | 124 of 979 (13 %) | | 7 |
| *and with release 0.3.0 merged, on a crowded machine:* | | | | | | | |
| grown, middle view | high | 4.9 ms | 21.8 ms | 39.8 ms | 21 of 823 (3 %) | | 29 |
| generated 1M, middle view, three times | high | 9.1 to 9.8 ms | 22.1 to 26.3 ms | 100.5 ms | 199 of 2,732 (7 %) | | 14 to 26 |
| generated 3M, middle view, three times | high | 11.3 to 12.1 ms | 28.8 to 30.6 ms | 60.4 ms | 365 of 2,088 (17 %) | | 12 to 26 |
| *0.0.28 and the work of 1 January (advisor in small pieces), with the version of the morning in turn, A B A B, 20 s each:* | | | | | | | |
| grown, middle view, morning | high | 5.7 to 5.9 ms | 18.1 to 21.1 ms | 806.6 ms | 36 of 2,214 (1.6 %) | | 14 to 25 |
| grown, middle view, now | high | 5.9 to 6.3 ms | 14.5 to 15.5 ms | 30.2 ms | 18 of 2,295 (0.8 %) | | 14 to 25 |
| generated 1M, middle view, morning | high | 9.6 to 10.1 ms | 21.0 to 25.5 ms | 42.9 ms | 161 of 2,095 (7.7 %) | | 14 to 25 |
| generated 1M, middle view, now | high | 10.4 to 10.5 ms | 22.2 to 23.1 ms | 45.0 ms | 212 of 2,125 (10 %) | | 14 to 25 |
| generated 3M, middle view, morning | high | 12.1 to 13.0 ms | 28.0 to 32.1 ms | 45.9 ms | 408 of 1,920 (21 %) | | 14 to 25 |
| generated 3M, middle view, now | high | 12.2 to 13.3 ms | 28.3 to 32.5 ms | 143.2 ms | 451 of 1,805 (25 %) | | 14 to 25 |
| *2 January, 9db75bc, one flight of 20 s each, while the desktop used up to a third of the card:* | | | | | | | |
| grown, 1.0 million, middle view | high | 7.6 ms | 15.3 ms | 33.1 ms | 5 of 1,147 (0.4 %) | | 30 |
| generated, 3.3 million, middle view | high | 11.8 ms | 35.0 ms | 79.8 ms | 198 of 815 (24 %) | | 30 |

**1 January, `main` and 0.3.0 in turn** (2 January, for 0.4.0). The generated city (1.2 million people), `pace 1 20 1600 900 from=FILE --hidden`, quality High, the order
A B C C B A, load 21 to 30, others used at most 2 % of the card. First and second flight; means over all frames:

| | 1 January (6d47be47) | main (734c9bd9) | 0.3.0, as published |
|---|---|---|---|
| median | 11.0, 10.4 ms | 10.7, 10.2 ms | 16.0, 14.8 ms |
| over 16.7 ms | 14, 16 % | 20, 18 % | 44, 31 % |
| one frame in a hundred | 24.3, 31.0 ms | 26.5, 26.1 ms | 29.8, 28.4 ms |
| longest | 33, 123 ms | 31, 180 ms | 41, 40 ms |
| simulation, mean | 1.1, 1.2 ms | 1.4, 1.2 ms | 2.2, 1.8 ms |
| street life, mean | 3.4, 3.6 ms | 3.3, 3.2 ms | 3.1, 3.1 ms |
| news of the city, mean | 3.3, 2.9 ms | 3.3, 3.6 ms | 7.9, 7.3 ms |
| all drawing with that news, mean | 7.3, 7.5 ms | 7.6, 7.6 ms | 10.6, 10.1 ms |
| the card, median | 6.7, 6.5 ms | 4.7, 5.1 ms | 5.0, 4.7 ms |

The 123 ms were sleep in the card's driver. The 180 ms were one page of memory that had been put out and came back from the disk, in a step that cannot open files; that is the crowded
computer. **P1 is met in the grown city and not in the generated one:** it allows 5 % of the frames over 16.7 ms and none over 33 ms. In the grown city, flown twice the same day with a
program between the two (main at efa09fc3 with #342 and an early #359), 0.7 and 0.9 % took longer, the longest 32 ms. The share from 1 January in the table above, 8 to 10 %, was measured
at another hour; flown beside today's main the program of that day has 14 to 16 %. Compare only what flew in turn.

On a quiet machine a city of a million now keeps 60 frames a second, and no frame took longer than 29 ms. That was measured before 0.3.0 was merged; with
0.3.0 there are only measurements on a crowded machine so far, where single frames wait for a processor (the 100 ms were in the threads that move cars and
people). At three million one frame in eight is still too long; before, on a machine as quiet, it was 557 of 950 (59 %), with a median of 17.6 ms.

Time in the game keeps up: 37 days passed in 38 s at the fastest speed, where a day should take 1 s (grown city, load 20 to 26); at three million a day takes 1.3 s behind the frames, and 19 days passed in 20 s.

**Starting.** From the start of the program to the saved city of a million (`pace 1 1 1920 1080 from=FILE start`, which prints this split), load 14 to 18. When a version
starts for the first time, the card's driver has to translate all shaders, and keeps the result in a store of its own:

| | The city is loaded after | Its first picture is there after | With 90 frames |
|---|---|---|---|
| Later start | 1.5, 1.5 s | 3.1, 3.1 s | 4.6, 4.6 s |
| First start, the driver translates side by side | 8.1, 9.3 s | 9.8, 10.9 s | 11.3, 12.5 s |
| First start, one program after the other, for drivers that cannot do that | 14.9 s | 16.8 s | 18.4 s |
| First start before, with five copies of the game | 11.5, 11.2 s | 13.5, 13.2 s | 15.0, 14.8 s |

A later start spends 0.6 s on the scene without its programs, 0.2 s on the programs, 0.6 s on loading and 1.6 s on the first frame. The scans are on the card 0.1 s after it.
All of this was measured before the two lean house programs (`mesh_plain`) came, which a first start now translates as well. With them, a single first start at High took 15.7 s
to the end of the first frame, with 8 of 12 processors busy and the first frame already on many threads.

**The first frame of a large city** takes in the whole map. Since January 2027 many threads work out its land, houses and plants, and the card gets them in the same order as
before. Four starts of each version in turn, no new builds meanwhile, but other programs kept 4.6 to 7.7 of the 12 processors busy. From the lowest to the highest:

| Saved city of a million, later start | One thread | Many threads |
|---|---|---|
| From the start of the program to the end of the first frame | 3.45 to 3.67 s | 2.62 to 2.94 s |
| News of the city in that frame | 1.44 to 1.58 s | 0.91 to 1.02 s |
| of it, land and houses | 0.52 to 0.62 s | 0.14 to 0.17 s |
| of it, plants | 0.25 to 0.32 s | 0.13 to 0.18 s |
| of it, roads, which had many threads already | 0.33 to 0.39 s | 0.32 to 0.39 s |

The desktop used up to 10 % of the card meanwhile. What is left beside the roads: cutting the land, on many threads already, 0.11 to 0.14 s, and its shores and heights, where
each point needs its neighbour, 0.10 to 0.12 s. `pace ... start` prints this split.

Translating has two halves. One after the other, the programs that `tools/shaders.py` knows took 19.6 s in January 2027, where it had been about eight when the game first did this.
Understanding the text can be done side by side if the game asks for it (`gl.side_by_side`). Making the code of the card cannot: the driver makes it for one program at a time, whatever
the number of threads or contexts, and a program that was saved with `glGetProgramBinary` does not contain it. Another process can, if it is the only one
and has ended before the game draws for the first time: the driver reads its store once, and of two processes that fill it at the same time it reads only one. So a
helper (`millionfold prepare`, `src/prepare.blood`) fills the store before the title, and the processor paints the page meanwhile.
On 2 January 2027 (98be5e07, all 12 processors busy, load 20 to 28) nine first starts showed a saved city of a million after 20.6 to 23.2 s, of which the page took 15.2 to 18.3 s.

While the helper works, the game must give the card nothing. Building the scene beside it, without making a single program, was tried: the driver then looks into its store too
early and makes everything a second time (first picture after 37 to 40 s, `main` in turns 21 to 23 s). Which call does it is not known. Working out only what needs no card beside
the page (houses, tables of the sky, farmland, grain) is safe, but saved 0.3 s of 21, less than two starts differ by, so it was left out.

Making the code of the card is most of the 7 to 8 s that a first start spends on programs, and only smaller shaders shorten it. At that load, 1,000 instructions cost about 0.2 s in each program that contains them:

| Program | Instructions | Both halves, alone | Code of the card |
|---|---|---|---|
| houses (`mesh`) | 12,000 | 6.0 s | 2.4 s |
| houses that fade (`mesh_melt`) | 12,000 | 6.6 s | 2.8 s |
| distant houses (`mesh_far`) | 5,400 | 2.8 s | 1.1 s |
| land | 5,600 | 2.1 s | 1.3 s |
| solids | 3,600 | 1.0 s | 0.3 s |

Since then houses have programs of their own, without streets, paving, signs and things. What the driver made of them on 2 January 2027:

| Program | Instructions | Registers | Draws |
|---|---|---|---|
| `house` | 5,400 | 41 | houses close by, from High on |
| `house_plain` | 4,400 | 34 | the same at Low and Middle, without rooms and scanned stones |
| `house_away` | 3,200 | 25 | houses from nine tiles on |
| `house_away_melt` | 3,200 | 25 | the same while they fade |
| `mesh` | 8,200 | 35 | streets and things close by, from High on |
| `mesh_plain` | 7,400 | 28 | the same farther away, and at Low and Middle |

That is 31,900 instructions. The four programs before, which drew everything and had two for what fades, had 47,900 and up to 46 registers on the same day; `mesh_far`, for
distant quarters, has 5,100 as before. What fades from one level of detail into the next had programs of its own, a second copy of nearly everything; now the same ones do
both wherever that takes no longer. In `million` at High a copy for none but houses farther away takes as long as one for each (two rounds, 11.87 and 11.97 ms against 11.90 and
11.96), and no copy at all 0.18 more. All programs are made before the first picture: made later, one would stop the game for a second or more.

**One report.** `millionfold pace PEOPLE SECONDS 1600 900 report=FILE` prints the time of each phase of a day and of each part of a frame, names what the slow frames
spent their time on, and compares everything with the report that FILE held before.

`pace 1 20`, "high", 3,200,000 people, load 7: 124 of 979 frames worked longer than 16.7 ms. Mean time by part, slow frames against all
frames, in ms, and all frames before the work of 30 December (load 13 to 16):

| Part | Slow | All | All, before |
|---|---|---|---|
| a step of the city | 1.6 | 1.4 | 2.6 |
| street life | 5.7 | 3.7 | 4.0 |
| drawing | 12.6 | 7.2 | 12.2 |
| of it, news of the city for the picture | 9.9 | 3.6 | 9.0 |
| of that, roads | 3.7 | 1.2 | 3.3 |
| of it, choosing what is seen | 1.8 | 1.4 | 1.0 |
| of it, orders to the card | 5.9 | 3.0 | 3.0 |
| player's orders | 0.3 | 0.1 | 0.3 |

An order takes 2.4 ms (longest 6.1) at three million and 1.4 ms (longest 2.6) at a million, before 12 ms (longest 24). Sending a day off and taking it back,
63 ms once a day on 29 December, now take 0.04 and 1.1 ms, at most 11 and 1.7.

What made the difference: whatever is only looked at (wear of roads, light and level of houses) waits for a frame that has time, and a frame that has already
worked for 6 ms puts off news of the city, two frames in a row at most; the small map, the advisor's stock and new street names are taken in over several
frames; buffers on the card get room to grow when the city is first drawn. The price: a new shape reaches the picture a little later at
three million; in one frame of a hundred 117 to 131 pieces of land wait for it, before 80 to 85.

**Orders for lines and signs** in a grown city of 1,020,000 people with 24 lines (`net_bench from=FILE`), 30 December, 12 threads. Before, load 17 to 20;
after, load 24. The middle one of nine, for the order itself. Before, a copy of the whole city for the undo came on top; whole orders of this kind took the
random player 5 to 15 ms (load 5). Now what the undo needs is written down in 0.03 ms:

| Order | Before | After |
|---|---|---|
| running hours of a line | 9.3 ms | 0.05 ms |
| vehicles of a line | 6.4 ms | 0.10 ms |
| a stop put in, moved or taken away | 9 to 15 ms | 0.8 to 1.9 ms |
| signals, one-way street, cycle lanes, speed limit, crossing | 2.5 to 3.9 ms | 0.01 to 0.07 ms |
| the picture of the city follows such an order, once a day | 6.9 ms | 1.3 ms |

The stops of this measurement lie anywhere in the city, so that the search for the way between them is a long one. The road network grows anew after an
order for signs in ten pieces, one in a frame; a piece takes 2 to 5 ms, and on a crowded machine up to 14.

**Random orders in flight.** `pace … wild=SEED each=MS` gives any order a player can give, near the camera, every MS milliseconds (usually 1000), and names the
slowest orders at the end. Generated city of 1.0 to 1.2 million, fastest speed, 20 s each, three seeds at one order a second and five at four:

| Orders | State | Load | Frames | Over 16.7 ms | Over 50 ms | Longest |
|---|---|---|---|---|---|---|
| one a second | before 0.3.0 | 8 | 3,440 | 61 (1.8 %) | 2 | 144 ms |
| four a second | before 0.3.0 | 15 to 28 | 4,424 | 442 (10 %) | 9 | 175 ms |
| one a second | with 0.3.0 | 24 to 30 | 2,297 | 177 (8 %) | 3 | 69 ms |

**Ten minutes.** The aim (P2) is ten minutes without a frame over 50 ms, and at most 4 ms for a step of the city. Flown on 1 January, a minute for each of the
seeds 31 to 40 at one order a second, on a computer that others kept busy (load 22 to 37):

| | |
|---|---|
| frames | 29,771 |
| over 16.7 ms | 3,395 (11 %) |
| over 50 ms | 28 (0.09 %), none to six in a minute |
| a step of the city | 1.0 to 1.5 ms (median), 2.6 to 3.9 ms in one frame of a hundred, longest 18.0 ms |
| slowest orders | undo of a lane 67 ms, undo of cleared land 52 ms, a ramp 36 ms, a brush by the water 31 ms |

It is not met. In one of the ten minutes the computer ran out of memory, and a single frame stood still for 4.2 s. Since then `pace` tells of every slow part of a
frame how long its thread ran, waited for a processor, or slept. Two of the seeds flown again show which frames were the game's own work:

| Work of one frame | Time | Of that the thread ran | What became of it |
|---|---|---|---|
| cutting the land for roads after a ramp or a brush | 63 ms | 53 ms | a few chunks a frame, `Land.cut_some` |
| a road mesh with a large junction | 43 ms | 49 ms, with what is drawn after it | goes on in the next frame, `Feed.hurry` |
| a ramp | 39 ms | 39 ms | open |
| undoing an even slope | 32 ms | 32 ms | open |
| undoing a lane | 67 ms | not slow when flown again | had probably waited |

`news_bench` gives the same orders without a picture and times what follows them. Before and after in turn, alone on the computer (`tools/bench.sh`), two seeds, for
one frame in a hundred: layout and cuttings 10.2 and 8.5 ms before, 4.9 and 6.6 ms now; the longest piece of a road mesh 8.4 and 11.4 ms before, 2.5 and 4.2 ms now.
The land under a wide ramp takes up to eight frames to follow instead of one.

**News of houses far away** (1 January 2027). A chunk is drawn anew when a house in it rises, falls, fills, empties or shows its age, in the quiet time of a frame (`CALM`, 0.4 ms). The
city of a million that `views` and `pace` use is young: it stands for 400 days and still rises. Left to itself for 330 more days on a rented machine:

| Days | People | Rises in 30 days | Falls | Houses a day whose light changes | Chunks a day with news, of 799 |
|---|---|---|---|---|---|
| 402 to 432 | 1,245,000 | 32,736 | 126 | 405 | 617 |
| 462 to 492 | 1,540,000 | 28,024 | 246 | 212 | 580 |
| 522 to 552 | 1,678,000 | 14,289 | 634 | 257 | 466 |
| 582 to 612 | 1,658,000 | 5,702 | 2,539 | 588 | 458 |
| 642 to 672 | 1,524,000 | 2,740 | 3,749 | 717 | 462 |
| 702 to 732 | 1,498,000 | 1,808 | 2,415 | 685 | 479 |

So the rises calm down, and the queue does not: later it is people who move in and out. Nor do the rises and falls undo each other: of 50,400 houses at most 502 in a month rose within 90 days
after a fall. Since then, chunks more than a kilometre away take up such news once in ten days (`SELDOM`) and only a failure of power at once: 182 chunks a day instead of 617.

Played at the fastest speed for 45 s on the card, the same city with and without that rule: a chunk waits for its new light and level 77 frames instead of 551 (median; of a
hundred, one waits longer than 143 instead of 687). A frame does not get shorter by it, 9.8 and 9.9 ms of work: each builds as much as its quiet time allows, in both.

**Roads under the pointer.** While a road or an interchange is being placed, the game tries it out whenever the pointer moves. `roadbench hover CITY.city`
does so at 96 places near streets for each sort of order, 1 January, 2 threads, alone on the computer (`tools/bench.sh`). Milliseconds, the middle one and the
slowest, in a grown city of 447,000 people with 1,045 pieces of road (the worse of two runs, in turn), and in a generated one of a million with 6,565. Before, each
try made an index for the whole map, twice; now it covers the surroundings of the order, so a larger map costs nothing more:

| Order | 447,000: before | Now | A million: before | Now |
|---|---|---|---|---|
| roundabout, fits | 3.4, 4.5 | 1.4, 1.8 | 3.7, 5.8 | 1.6, 2.1 |
| roundabout, refused | 2.1, 3.3 | 0.2, 0.3 | 2.4, 4.2 | 0.2, 2.7 |
| interchange, refused | 3.4, 18.6 | 0.8, 2.7 | 4.0, 35.2 | 1.6, 10.9 |
| ramps alone, fit | none | none | 6.5, 11.5 | 4.2, 6.5 |
| cloverleaf, refused | 3.1, 13.3 | 0.9, 1.7 | 4.4, 19.4 | 2.0, 5.4 |
| moving a joint, fits | 7.2, 10.6 | 4.9, 12.0 | 6.4, 10.3 | 4.1, 7.5 |
| street | 0.03, 0.08 | 0.03, 0.08 | 0.02, 0.04 | 0.02, 0.03 |

One of the tries before took 121 ms, a joint that was moved, in one of two runs; it did not come again and is left out. The slowest are interchanges that are refused:
their ramps are tried at up to eight more places along the road before the game says no, now without dividing the land beside them.

**Orders for the land** in the same city (`net_bench land=FILE`), 30 December, 12 threads, load 20; both ways in the same run, the middle one of nine at random
places near streets. Before, undo copied the city and compared all of it; now whoever moves earth or plants notes the tiles first:

| Order | Whole order before | Now | of it for undo, before | Now |
|---|---|---|---|---|
| raise | 11.1 ms | 1.5 ms | 7.3 ms | 0.03 ms |
| lower | 8.7 ms | 2.2 ms | 6.3 ms | 0.04 ms |
| level | 11.1 ms | 1.8 ms | 6.9 ms | 0.03 ms |
| smooth | 9.8 ms | 1.6 ms | 7.5 ms | 0.03 ms |
| plant | 7.4 ms | 0.6 ms | 6.9 ms | 0.01 ms |
| clear | 7.9 ms | 0.6 ms | 7.0 ms | 0.02 ms |
| ramp | 11.5 ms | 2.3 ms | 9.0 ms | 0.04 ms |

**At a shore** the water has to find its level anew. Nine orders of each sort within three tiles of water, both versions twice in turn;
the range of the middle ones of raise, lower, level, smooth and ramp, and the worst of all. 2 January, load about 27:

| | The whole map every time | A look around |
|---|---|---|
| an order that moves the waterline | 20 to 29 ms, worst 103 | 7.4 to 8.9 ms, worst 10.1 |
| taking it back | 21 to 28 ms, worst 30 | 7.7 to 8.9 ms, worst 11.8 |
| smoothing, which here leaves the waterline | 20 to 22 ms, worst 25 | 1.3 ms, worst 9.4 |

Where all water stands as high as the sea, as on every map the game makes, it changes only where the ground crosses that level.
`terraform.follow` finds the same as `terraform.settle`, to the last bit. The whole map is searched only with lakes and streams, and where
a dam may have cut off a part. What is left is finding the rivers' reaches (4 ms) and looking at the map.

## Blood 0.0.28 against 0.0.26

30 December and 1 January, the same sources built with both versions, in turns. Digests were identical: three cities of 200,000 people after four
days, one of 60,000 after ten, and all eight old saves after three.

**A usual day at a million residents**, median of ten rounds in ms, on a quiet machine of GitHub with four cores, `BLOOD_THREADS` not set:

| Machine | 0.0.26 | 0.0.28 | 0.0.28, number of threads fixed |
|---|---|---|---|
| nothing else runs | 149.8 | 149.4 | 149.2 |
| half the cores busy | 261.6 | 262.2 | 261.4 |
| all cores busy | 400.8 | 391.3 | 405.6 |

Since 0.0.27 Blood adds threads while long tasks hold all of them, unless `BLOOD_THREADS` is set. That costs nothing here, and a fixed
number gains nothing: a program that started itself again with a fixed number was tried and dropped.

**A frame** in a generated city of a million at 1600x900, level High, in ten pairs at a load of 22 to 42. Median of the work and of the card's time;
the ratio is the median of the ratios new to old, so it need not be the quotient of the two medians beside it:

| View, in ms | Work 0.0.26 | Work 0.0.28 | Ratio | Slower in | Card 0.0.26 | Card 0.0.28 | Ratio | Slower in |
|---|---|---|---|---|---|---|---|---|
| near, day | 8.5 | 8.1 | 0.97 | 4 of 10 | 4.4 | 4.3 | 0.98 | 3 of 10 |
| near, night | 16.7 | 16.2 | 0.96 | 2 of 10 | 5.0 | 4.7 | 0.96 | 3 of 10 |
| middle, day | 16.7 | 15.8 | 0.92 | 3 of 9 | 7.0 | 5.3 | 0.80 | 1 of 9 |
| middle, night | 16.8 | 16.3 | 0.97 | 4 of 10 | 7.1 | 6.6 | 0.95 | 2 of 10 |
| far, day | 12.7 | 13.0 | 1.01 | 5 of 10 | 6.4 | 6.2 | 0.95 | 3 of 10 |
| far, night | 13.0 | 13.1 | 1.06 | 7 of 10 | 7.0 | 7.0 | 0.99 | 3 of 10 |
| all six, per pair | | | 0.98 | 2 of 10 | | | 0.93 | 2 of 10 |

At this load a single ratio is uncertain by several percent. Only the far view at night points to more work for the processor.

**The compiler's options for speed**, 1 January, the simulation on a quiet machine of GitHub with four cores, twelve rounds in turns, a usual day at a
million residents. All builds give the same two cities of 60,000 to the bit after five days. The ratio is the median of the twelve ratios to today's build:

| Options of `blood build --release` | Day in ms | Ratio | Faster in | Build in s | Size in MB |
|---|---|---|---|---|---|
| none, as today | 143.0 | 1 | | 31 | 3.50 |
| `--opt 3` | 143.3 | 1.00 | 4 of 12 | 1, so apparently the same program as today | 3.50 |
| `--lto thin` | 137.0 | 0.96 | 12 of 12 | 39 | 3.80 |
| `--pgo`, guided by a recorded run | 140.4 | 0.98 | 11 of 12 | 27 and 23 | 3.27 |
| `--pgo` and `--lto thin` | 136.0 | 0.96 | 12 of 12 | 27 and 38 | 3.70 |

They are not used: we had agreed on a gain of at least 5 %, and the best of them stay just below. `--lto thin` is the one to try again first, in the packed game
only. What it does for the time of a frame was not measured.

**Measurements of what players get run without `BLOOD_THREADS`**, because players never set it. With it, compare only programs that were
both started with the same number. Rented machines cannot show a few percent: the same program took between 107 and 264 ms on them.

## Traffic near the camera
`trials crowd STEPS SEED VEHICLES` fills a town with about 24,900 vehicles at once and looks for overlaps, vehicles off the road and red lights run.
100 steps: none. The test "twenty thousand vehicles keep apart and on the road" takes 40 steps.

**10,000 steps** with 24,200 to 26,200 vehicles at first and up to 36,900 at most. Counted is every step in which two vehicles overlap by more than 2 cm each:

| State | Seeds | Overlaps | Off the road | Through a red light | Longest wait |
|---|---|---|---|---|---|
| 30 December, before any repair | 1 to 10 | 131 | 0 | 0 | 994 s |
| bicycles and jams repaired (#16) | 1 to 12 | 21, in 15 meetings | 0 | 0 | 960 s |
| nobody moves over beside a long one that turns, 1 January | 1 to 12 | 2, in 2 meetings | 0 | 0 | 978 s |
| the same, other seeds | 13 to 24 | 31, in 4 meetings | 0 | 0 | 933 s |
| bicycles stay behind a tail (#94), long waits end (#104), and nobody comes out of a drive into which somebody turns | 1 to 24 | 4, in 1 meeting | 0 | 0 | 864 s |
| the same with the cycle lane counted at drives (#113, #123) | 1 to 24 | 5, in 2 meetings | 0 | 0 | 886 s |
| long ones beside bicycles, forks, out of roundabouts (#142) | 1 to 24 | 3, in 1 meeting | 0 | 0 | 821 s |
| lorries out of a bend, short pieces of a ring, where bicycles wait (#170) | 1 to 24 | 0 | 0 | 0 | 834 s |
| the same with the lights of #175, as it came to `main` | 1 to 24 | 2, in 1 meeting | 0 | 0 | 885 s |
| bicycles wait clear of lorries that cut a corner out of a roundabout (#238) | 1 to 24 | 0 | 0 | 0 | 885 s |
| junctions that pass more, as first tried (never on `main`) | 1 to 12 | 157 | 0 | 0 | 798 s |
| **junctions that pass more, see below** | 1 to 24 | **0** | 0 | 0 | 821 s |
| roundabouts that never lock up, see below | 1 to 24 | 0 | 0 | 0 | 979 s |

**No overlap in twenty-four cities**, 24,130 to 34,149 vehicles. In these 1,000 seconds 446,349 vehicles arrive, and 406,398 before the junctions passed more.
This is no promise for every city: any change of the rules gives every city another course, and three versions on the way to #238 were clean in 23 of 24, each
with another seed. So these seeds run again after each change of how vehicles drive, on the state that goes to `main`.
**Not reached yet:** some vehicles stand for more than ten minutes. Two touches outside of these cities are known and
not repaired: a lorry and a bicycle on hairpins shorter than 10 m, and a fire engine beside an ambulance that changes lanes (dead ends of an avenue, `turnings` in
`streetlife_rescue_tests` with seed 100, 1 of 60 runs). These cities have nobody who is called out.

**Why they stand** (`streetlife.jams`, 1 January): this town is asked for far more than its lights can pass. In six seeds no ring of lanes blocked itself, and
pieces under 40 m between two junctions hardly occur. In green, the first of a queue mostly waits because the road beyond is full. With fewer trips, after
10,000 steps (before #142):

| Trips an hour | Seeds | Vehicles | Standing over five minutes | Over ten |
|---|---|---|---|---|
| 1,000,000 | 17, 9, 15, 2, 5, 12 | 33,900 to 36,400 | 636 to 1,022 | 0 to 93 |
| 500,000 | 17, 9, 2 | 44,400 to 45,000 | 400 to 686 | 7 to 15 |
| 200,000 | 17 | 33,700 | 206 | 0 |
| 100,000 | 17, 9, 2 | 20,300 to 21,200 | 4, 2, 0 | 0 |
| 50,000 | 17, 9 | 10,300 | 0 | 0 |

So waits are judged at 100,000 trips, which still keeps more than 20,000 vehicles on the road; overlaps are looked for at 1,000,000.

**In saved cities** it is the same: the street near the camera is sent more cars than its lanes can take. The traffic model counts each car three times,
since the map is about a third as wide as a real city (`Purpose.rush` in `src/travel.blood`), and the street takes that number as it is. Ten minutes, one
seed each, `jams 6000 CITY.city X Z RULE SHARE`:

| Streets around | Cars sent | Vehicles at the end | Standing over a minute | Longest wait |
|---|---|---|---|---|
| million city, 512.5 512.5 | all | 3,941 | 500 | 286 s |
| | a third | 1,482 | 62 | 172 s |
| | a third, lights where the model has them | 1,431 | 99 | 160 s |
| Velmouth, 470 437.5 | all | 919 | 24 | 273 s |
| | a third | 261 | 15 | 76 s |
| | a third, lights where the model has them | 223 | 0 | 49 s |

With all the cars, other rules at the 84 junctions of the million city where everybody stops do not help: 509 stand over a minute with lights, 514 where side
roads give way, 617 with roundabouts. Nor do lights where a fast road is crossed (750), with a green of its own for every arm even less (1,254).

## What junctions pass
`blood run --release millionfold.streetlife.flows.main -- [RULE [ROAD ROAD [FLOW [WALK]]]] [why]` builds one junction whose roads are free beyond it, sends as many
vehicles as one likes and counts for an hour who gets through; `why` also tells what the first of each queue waits for. Vehicles an hour for each lane, in
hours of street time (seconds in which the vehicles move), ten people on each pavement, 2 January:

| Crossing | Come on each lane | Lights before | Lights now | Stop for all before | Stop now | Give way before | Give way now |
|---|---|---|---|---|---|---|---|
| two streets | 300 | 150, 186 | 262, 258 | 153, 150 | 237, 239 | 189, 108 | 263, 236 |
| two streets | 900 | 117, 99 | 361, 350 | 102, 87 | 291, 285 | 141, 102 | 439, 187 |
| avenue and street | 300 | 137, 198 | 258, 266 | 119, 96 | 205, 214 | 200, 87 | 262, 175 |
| avenue and street | 900 | 138, 96 | 312, 351 | 126, 87 | 225, 256 | 122, 63 | 361, 196 |
| two avenues | 300 | 194, 158 | 253, 246 | 117, 120 | 196, 178 | 182, 117 | 253, 156 |
| two avenues | 900 | 138, 116 | 318, 306 | 111, 105 | 187, 211 | 104, 69 | 304, 176 |

Two numbers are the first road and the second; where one gives way, it is the second. Before: ten minutes, now: an hour. With 3,600 coming on each lane no fewer
pass than with 900, and none of the vehicles touch. At lights this size a lane has green for 24 s of 56, and without anybody on foot it passes 380 on streets and
330 to 340 on avenues, with 28 % turning each way: so people take less than a tenth of it now. Longer greens (10 to 24 s more) and quicker bends brought nothing,
and a place to wait inside the junction would lie only 3 m past the line on a street. People set off together in the first six seconds of a light and cross a
street after 24 s on average, at most after 56; over two avenues after 31 to 44, where it was up to 75.
**What did not work:** to follow somebody through the junction who goes into the same lane, for both ways run side by side long before they meet; and to
count on a car to leave a bend as fast as it came. Both together gave 10 vehicles an hour more, and overlaps in each of twelve seeds of `trials crowd`.

**Roundabouts** of this size have room for one car between two exits. None locks up any more: 90 runs of an hour with three seeds, six pairs of roads and 150 to
900 vehicles an hour on each lane, where it was 3 of 30 (8 of 30 before the lights were repaired). Vehicles an hour for each lane, mean of three seeds now, one seed before:

| Roundabout | 300 come, now | 900 come, before | 900 come, now |
|---|---|---|---|
| two streets | 183, 192 | 163, 169 | 194, 200 |
| avenue and street | 89, 181 | 71, 142 | 90, 191 |
| two avenues | 81, 84 | 68, 59 | 81, 85 |
| lane and street | 228, 194 | | 239, 191 |

Vehicles follow each other round, even if they have to stop on the way. `ring_free` counts who could block a part of the ring if they had to wait, a long one
for one part more, and never lets in so many that every part is blocked; who leaves at the next exit blocks nobody and gets in at once.
**Not reached:** a roundabout still passes little more than half of what lights do, for it takes about 750 vehicles an hour from all sides together. Half of those
at the line wait because the ring is full or the part before them taken, a fifth for people on foot. To let a car that comes round go first brought nothing.

**What the panel foretells** has the order of the street again. With 75 on each lane both say: give way, roundabout, stop for all, lights. From 225 on a roundabout
is the slowest on both. The seconds differ: the panel still reckons lights to pass more than twice what the street lets through.

**The million city in the rush hour**, 900 m around its centre after ten minutes, mean of seeds 7 to 9: 1,172 of 4,601 vehicles had stood for more than a minute
before junctions passed more, then 904 of 3,821, and 898 of 3,745 with these rules; over five minutes 197, 261 and 262. There are no roundabouts there. Its model
sends up to 2,400 vehicles an hour towards a lane that passes 250 to 400.

## Random orders for hours
`millionfold.roam.main` plays without a picture: a player who gives random orders at the fastest speed (roads, interchanges, tearing down, zones, lines and
their stops, land, rules, undo and redo), flies from place to place at street level, and half the time also presses keys and clicks at random. After every order
and every day it checks that plots, buildings, roads, lots and residents agree. A run ends early when they do not, or when the orders have driven out
four people in five.

    blood build millionfold.roam.main -o roam --release
    ./roam soak FIRST SEEDS FRAMES PEOPLE jobs=N      many seeds side by side; the last orders of each that ended early
    ./roam one SEED FRAMES PEOPLE loud                one of them again, with every order
    ./roam one SEED FRAMES PEOPLE times from=FILE     in a saved city, with a table of what the frames waited for
    blood build millionfold.roamkill.main -o roam_kill --release
    ./roam_kill soak FIRST SEEDS TIMES PEOPLE DIR     games that are killed at any moment: what is left on the disk, and how much play is lost

Both run twice a week on GitHub with other seeds each time (`.github/workflows/soak.yml`). Seeds that end with a fault stand in the summary of the run,
each with the line that plays it again.

| Run | Cities | Frames at most | Crashes of the game | Contradictions |
|---|---|---|---|---|
| first, 12,000 people | 500 | 3,000 | 0 | 71 |
| first, 60,000 people | 40 | 6,000 | 0 | 19 |
| second, 12,000 people | 500 | 3,000 | 0 | 7 |
| second, 60,000 people | 40 | 6,000 | 0 | 2, and one end that was the program's own fault |

There were up to 624 vehicles and 10,214 people on foot near the camera at once. Nearly all contradictions of the first run came right after an undo: roads that came
back through lots divided anew, houses with two lots or none, and houses in the middle of a road. They are repaired and tested in `undo_tests`. What later runs found in
the roads (land beside a roundabout, at corners and at the rim of the map, crumbs of footpath) is repaired as well, each with a test in
`roadplan`, `roadwork` or `roadstamp`.
