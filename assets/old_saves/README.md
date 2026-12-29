# Towns from older versions

Each file was written by the program as it was at that commit, never by a newer one, and is not to be written anew.
`src/old_saves_tests.blood` opens all of them, compares people, money, houses and roads with what the old program said, and
lets them live on.

| File | Commit | State of the game | People | Money | Houses |
|---|---|---|---|---|---|
| `old1.city` | 4181794 | the first with the map of 1,024 tiles | 6,984 | 2,893,762 | 326 |
| `old2.city` | 45ed638 | new renderer, mods and photo mode | 5,293 | 3,035,376 | 292 |
| `old3.city` | e6c228c | time lapse, painted ground | 3,462 | 2,939,328 | 197 |
| `old4.city` | 98d068b | economy and city life joined | 1,334 | 2,859,953 | 47 |
| `old5.city` | d1730ff | the state of the afternoon of the first day | 1,052 | 2,853,010 | 42 |

It is the same town in all of them: a plain with a river, 592 tiles of road, homes, shops and industry, a gas plant, a pump, a
school, a clinic, a fire house and a park, after 30 days. In all but the first, the park and a rule belong to the mod `towers`,
which does not exist here, to show what becomes of a town whose mod is missing.

When the format of saves changes, add a town that the version before the change has written.
