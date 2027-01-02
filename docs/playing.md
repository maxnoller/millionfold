# How to play Millionfold

## Start

You need Linux on x86-64 (Ubuntu 22.04 or newer, or similar), X11 or XWayland, and a graphics driver with OpenGL 4.3.
Unpack the archive and start `./play.sh`. Nothing is installed; to remove the game, delete its folder.

## The first town

Choose **New city**, a kind of land, and a difficulty. A guide with nine steps then builds a first town with you:

1. Lay a street that joins the road from outside.
2. Paint homes beside it, and shops and works a little apart.
3. Give the town power, water and drains. People move in as soon as they have these and a road.
4. Watch the bars under **Demand**: they say what the city wants more of.
5. When something is wrong, a note appears at the bottom. Click it to go there, or ask the **Advisor** for the remedy.

You can skip the guide at any time. The **Handbook** in the menu explains every rule.

## A city to look at

**Visit a city** on the start screen shows what a grown town can look like: Velmouth, on a river bay, with some 155,000 people,
an old centre, a harbour, a business quarter and garden suburbs. The first visit builds it, which takes ten seconds to half a
minute; later visits load it. A flight then takes you to nine places. End it whenever you like: the city waits, and from then on it is yours to
change. Saving asks for a name, so the next visit finds Velmouth as it was.

## Keys

All of them can be changed under Settings, and F1 shows them in the game.

| Key | |
|---|---|
| W A S D or arrows | Move |
| Q, E | Turn |
| Page up, Page down | Look down, look ahead |
| + and -, or the mouse wheel | Closer, farther |
| Space, 1, 2, 3 | Pause, and three speeds |
| Ctrl Z, Ctrl Y | Take back, do again |
| Tab | Search for anything |
| Enter | Pick up a tool from the map |
| , and . | Smaller or larger brush, lower or higher road |
| 0 | Below ground |
| 5 to 9, with Ctrl to keep | Five kept views |
| M | Small map |
| Ctrl S, Ctrl O | Save, load |
| F11, F12 | Full screen, photo mode |

## Where things are

| | |
|---|---|
| Saved cities | `~/.local/share/millionfold` |
| Settings | `~/.config/millionfold` |
| Mods | `mods/` beside the game; see `docs/modding.md` |

## When something is wrong

- **The window does not open:** the driver has to offer OpenGL 4.3 (`glxinfo -B` shows it), and `DISPLAY` must be set. On
  Wayland the game needs XWayland.
- **It is slow:** lower the quality under Settings. The game chooses a level by itself at first.
- **Something else:** please [report it](https://github.com/maxnoller/millionfold/issues/new/choose) with the version, the
  graphics card and, if you can, the saved city.
