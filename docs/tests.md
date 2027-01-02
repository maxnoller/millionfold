# The tests: what they cost, and how to write quick ones

More than 2,000 tests run for every change that can reach them. What they cost is paid by everybody who waits for a place on GitHub, where
twenty machines serve all pull requests.

## Where the time goes on GitHub
Measured on 1 January 2027, the tests on 2 January, in seconds on one machine with four cores:

| | |
|---|---|
| getting a machine ready | 15 to 30 |
| types and lint of the whole game | 25 to 30 |
| compiling the game for a program of tests, however few are in it | 45 to 65 |
| running all tests once they are compiled | about 175 |
| building and packing the game on the older system | 80 to 140 |

- **Blood puts at most 512 tests into one program** and compiles the whole game again for the next 512. So the number of tests counts, and
  `tools/shard.py` deals them out so that the machines together build as few programs as they can. 36 tests take 80 s, of which 5 are tests.
- One machine does all of it when it answers in about the time that building, packing and starting the game takes beside it. Otherwise
  there are two. More would answer hardly sooner, and each begins by compiling.
- Without `--release` compiling is twice as quick, but half of the tests then take 960 s instead of 109. `BLOOD_THREADS` makes no
  difference, and with two `BLOOD_JOBS` instead of four everything takes a quarter longer.

## What a pull request leaves out
`tools/shard.py` decides it from the files that changed, and "CI passed" takes a job that is missing only if the plan left it out.

- **Tests** that the change cannot reach.
- **Building, packing and starting the game** when only tests, texts or tools for people changed.
- **Starting it on a newer system** too, unless the change touches what that depends on: the packing, `package.blood`, CI, or a source that
  calls the system (`extern service`: window and OpenGL, sound, gamepads).

The complete run on `main`, about once an hour while something is merged, and every tag leave out nothing. When it is red, its summary lists
what was merged since the last green one, and `tools/pulls.py` says so above its list.

## Keeping the compiler's work between runs does not pay
Tried on 1 January 2027 with Blood 0.0.28, so that nobody has to try it again:

- A store (`~/.cache/blood`) from another machine is thrown away: Blood ties it to one folder on one disk. 253 s with it, 252 s without.
- If Blood took it, 3 to 91 of about 270 objects would still fit after four merges, for the whole game is split anew after each change. That
  saves 4 to 17 s a step and costs fetching 630 to 1,046 MB each time. GitHub keeps 10 GB for all branches.
- **The store also holds the results of tests.** Whoever shares it must set `BLOOD_NO_VERDICT_CACHE=1`, or a test may count as passed that
  never ran.

## Large pages and memory that is kept, but only together
Each copy of a city is more than 75 megabytes of fresh pages, and making them took a sixth of all tests. `tools/shard.py` therefore sets
`GLIBC_TUNABLES` so that the system hands out large pages and freed memory stays for the next copy. Measured on 2 January 2027, all tests, each
variant twice in turn on the same machines:

| | one at a time | four at a time |
|---|---|---|
| without | 442 s | 728 s |
| large pages alone | 385 s | |
| keeping freed memory alone | 444 s | |
| **both** | **367 s** | **667 s** |

Whoever waits for a program of tests gets it 3 to 9 s sooner. A test takes 15 % more memory. `tools/check.sh` runs
without the setting, for the computer of the agents hands out large pages to everybody.

## What would help the compiler
That is in Blood itself: larger programs of tests, or a split that stays the same where nothing has changed.

## No test takes longer than 5 s
Alone on one thread of a machine of GitHub. These differ by half, so aim at 3 s at most. `tools/shard.py` looks at the files with tests that a
pull request changes itself: whoever takes more than 8 s there beside the others is run once more alone, and only that time counts. So neither
a busy machine nor the test of somebody else stops a change. The few that may take longer stand in `tools/long-tests.txt`, each with its reason.

**What your tests cost.** Every pull request that changes files with tests says at its checks, and in `tools/pulls.py NUMBER`, for example
"these tests: 12.4 s, on main 7.1 s". Both are the seconds of every test in those files beside the others, and the time on `main`, from
`tools/test-times.txt`, is set right for the speed of the machine. It stops nobody. But new tests have taken back in one day four fifths of
what the quicker ones had saved, so look at it: can the new case be one more question to a town that a test there has grown already?

A long run that looks for the unexpected belongs into `soak.yml`, with a short test here that finds the same mistakes.

## Writing a quick test
- On one thread of a machine of GitHub a day of a small town takes 4 ms, or 10 with the whole interface, an empty city 23, a window 31, a
  `clone()` of a city 31, and all cars and people 2 to 4 s. Hundreds of days are seconds.
- Grow a town once and give each case a `clone()`. Look at one long run with several assertions instead of living it again in another test.
- Compare maps by a number, not by a text: `millionfold.tileprint.print`. Load and save without packing: `Loader`, `written` and `apart` in
  `src/save_twins_tests.blood`. Listen to one recording several times: `millionfold.sound_bench.levels`.
- The same seed finds the same faults every time. A few rounds belong here, other seeds each time into the long runs (`soak.yml`).
- Before you make a test quicker, plant faults: break the code in ten places, one at a time, and see that the quick test finds what the slow
  one found.
- A rule between two vehicles needs no town in which they meet by chance: put both in their places, at every junction of a small one, and ask
  the rule itself (`src/siren_rules_tests.blood`, a tenth of a second each).

## What no test finds yet
These faults were planted on purpose and stay unnoticed. All of them only look or sound a little different, and what would find them costs more
than it is worth: nobody loses a town, money, people or time.
- Where a bicycle waits at a corner while cars turn: 10 to 25 cm nearer to them, at most 3 m or a fifth of a short lane before the line, or
  clear only of its front wheel or of the last of several turns. That lorries do not touch it is tested.
- The banks of what has fallen dry keep the height that the water had beside them.
- In the music the bass and the reed begin at once instead of swelling within a tenth of a second. That they do not break off is tested.
- The volume and the sounds of a place change within a hundredth of a second instead of gently.
