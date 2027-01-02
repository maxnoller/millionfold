# How a panel is written

Whatever stands on the screen tells the player a state, a place or the next step. Everything else goes.

1. **Filled means one thing**: this is chosen, or this is what the window is for. At most one filled button for the latter.
2. **A page is an underlined word** (`App.pages`, `App.tabs`), **an action a framed button** (`Ui.button`), **one of a list a plain
   row** (`App.list_row`), **yes or no a switch** (`Ui.toggle`).
3. **Brick and ochre only where something is wrong** or soon will be. Normal income, costs, work and gauges are in ink and teal.
4. **Say what is missing, not what is always there**: no "Running", no tick for power.
5. **A reason is said once**, where it holds: for a whole page at its head, for one row in that row. It says what to do about it.
6. **A heading stands alone**: no small label above it, no sentence below it that says it again. The window's title is its name.
7. **No sentence about how the game is made**, and none that praises it. What explains itself needs no hint.
8. **Nothing moves, shines or carries a dot** unless that is a state the player can read, and the legend or the row says which.
9. **No text runs under another**: measure with `Ui.measure`, shorten the sentence rather than the letters, in both languages.
10. **See it** in both languages at 1280 x 720, once with letters at 130 %: `build/panels DIR/ 1280 720 de 130 STATE...`.

Tests that hold this: `app_audit` (texts nobody uses, advertising, cut texts), `sheets` (every sheet settles), `toolbox` (drawers),
`contrast` (letters stand out from their ground by 4.5, large ones and signs by 3). Its list of exceptions may only get shorter.

**Play it** without the graphics card: `build/panels DIR/ 1280 720 en 100 -` reads the commands of `src/handplay.blood` line by line
(`press Roads`, `drag 330 372 342 372`, `days 5`, `shot NAME`). The interface is the game's, the land behind it a sketch.
