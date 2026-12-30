One file for each change that a player notices, named `AREA-TOPIC.md`, so that no two pull requests write in the same place:

```md
- **Bold name**: what is different for the player, in one or two lines
  of at most 120 characters
```

`tools/notes.sh next` shows them all. Before a release the lead moves them into `CHANGELOG.md` with `tools/notes.sh join 0.4.0`.
