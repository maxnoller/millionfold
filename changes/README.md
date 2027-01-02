One file for each change that a player notices, named `AREA-TOPIC.md`, so that no two pull requests write in the same place:

```md
- **Bold name**: what is different for the player, in one or two lines
  of at most 120 characters
```

What only repairs a fault begins with `- Repaired: ` and has one sentence: such notes stand in short at the end of a version. The others
stand by area, the largest first.

`tools/notes.sh next` shows them all. Before a release `tools/release.sh prepare 0.4.0` moves them into `CHANGELOG.md`.
