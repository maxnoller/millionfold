<div align="center">

<img src="assets/icon.svg" width="96" height="96" alt="">

# Millionfold

**Build a city for a million people, and get to know any one of them.**

[![CI](https://github.com/maxnoller/millionfold/actions/workflows/ci.yml/badge.svg)](https://github.com/maxnoller/millionfold/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/maxnoller/millionfold?include_prereleases&label=release&color=126062)](https://github.com/maxnoller/millionfold/releases)
![Linux x86-64](https://img.shields.io/badge/Linux-x86--64-126062)
![Written in Blood](https://img.shields.io/badge/written_in-Blood-a8322a)

[Download](https://github.com/maxnoller/millionfold/releases) · [How to play](docs/playing.md) · [Make mods](docs/modding.md) · [What is in it](docs/features.md) · [What it was measured to do](docs/scale.md)

</div>

![Towers by the water in the evening sun, a beach and trees below them](docs/pictures/evening.jpg)

Millionfold is an original city-builder. You draw the streets, and people move in: each resident has a home, a job or a
school, a purse, a family and a way to work, and every car you see is going somewhere. The whole game, simulation,
renderer, interface and sound, is written in [Blood](https://github.com/anomalyco/blood), with no engine and no C.

It is playable and still in development.

## Look around

<table>
<tr>
<td width="50%"><img src="docs/pictures/market.jpg" alt="Striped stalls with fruit on a cobbled square, with people buying"><br><sub>Market day in the old centre</sub></td>
<td width="50%"><img src="docs/pictures/street.jpg" alt="People walk past shops, trees stand between the pavement and the road"><br><sub>As many walk and drive here as the trips of the residents ask for</sub></td>
</tr>
<tr>
<td><img src="docs/pictures/bay.jpg" alt="A river bay with a bridge on cables, an old town on one side and towers on the other"><br><sub>Velmouth, the city to visit, with its river and its bay</sub></td>
<td><img src="docs/pictures/farmland.jpg" alt="Fields, farms and a river with a sailing boat, the towers of the city far behind"><br><sub>Farms around the city grow what its works and shops need</sub></td>
</tr>
<tr>
<td><img src="docs/pictures/harbour.jpg" alt="Cranes lift containers on a quay, a ship lies beyond"><br><sub>Freight comes by lorry, rail, ship and plane</sub></td>
<td><img src="docs/pictures/museum.jpg" alt="A museum with columns and a glass roof on its square"><br><sub>Every building is made by rules, in four styles</sub></td>
</tr>
<tr>
<td><img src="docs/pictures/snow.jpg" alt="Houses, pines and a road under snow, the towers far behind"><br><sub>Winter: snow on roofs, trees and roads, and higher use of power</sub></td>
<td><img src="docs/pictures/night.jpg" alt="Lit windows and street lamps around a crossing with trees"><br><sub>Lamps, windows and headlights after dark</sub></td>
</tr>
<tr>
<td><img src="docs/pictures/million.jpg" alt="Towers and streets up to the horizon"><br><sub>A city of a million, made by a generator</sub></td>
<td><img src="docs/pictures/bend.jpg" alt="A street is being drawn in a bend between fields, with its length and price"><br><sub>Streets bend as you draw them, and lots follow</sub></td>
</tr>
<tr>
<td><img src="docs/pictures/resident.jpg" alt="A sheet about one resident: mood, health, home, work and the way there"><br><sub>Follow anyone, and see what makes up their mood</sub></td>
<td><img src="docs/pictures/land-value.jpg" alt="The city coloured by the value of its land"><br><sub>The map of land value, and what it is under the pointer</sub></td>
</tr>
</table>

![The same crossing at four hours of a day, and in spring, summer, autumn and winter](docs/pictures/hours-and-seasons.jpg)

<sub>All pictures come straight from the game at its level "Best", made smaller and not retouched. All but the million show
Velmouth, a city of more than 170,000 people on a river bay that a script built with a player's own orders: "Visit a city" on the start
screen takes you there.</sub>

## What you can do

- **Roads as you like them.** Bends, arcs, grids at any angle, bridges, tunnels, roundabouts and interchanges, on lots that
  follow the street. Bend and move them later. Traffic keeps right or left.
- **An economy that adds up.** Goods travel from field and mine through works to the shops. The budget books every coin and
  says why it changed.
- **A city that moves.** Buses, trams, metro, trains and ferries, lorries, taxis, bicycles, harbours and
  airports. Speed limits by road and by district.
- **Services with limits.** Beds, school places, care for the very old, hearses, ploughs, cables and pipes: what is short has a queue.
- **People with lives.** Follow anyone through the day, read their story, and see what lifts or spoils their mood.
- **Somebody to ask.** The advisor names what the city lacks, how much of it and where. Twenty-nine maps show the rest.
- **Land to shape.** Six kinds of land 16 km across, rivers that flow and flood, forests that grow, and a map editor.
- **Districts with wishes, policies, scenarios**, disasters as often as you choose, a photo studio, camera flights and time-lapses.
- **Mods** with buildings, rules, land and Lua scripts. English and German. A full set of adjustable keys.

## A million, measured

A scripted player took an empty map to a million residents with the city's own money. Measured on 2 January 2027 with the
state of 9db75bc, on a six-core Ryzen 5 2600X with a GTX 1080, while some thirty other programs kept both busy:

| | The grown city, 1.0 million | A generated city, 3.3 million |
|---|---|---|
| A day in the city, usual | 0.22 s | 1.3 s |
| Memory of the simulation, at most | 392 MB | 630 MB |
| Saving, and size of the file | 0.6 s, 23 MB | 1.7 s, 52 MB |
| A picture at 1600 × 900, level "High", usual | 8 ms | 12 ms |

In these days every resident, every coin and every piece of goods was counted, and none was lost. The same start gives the
same city on 1, 4 or 12 threads. Single pictures still take much longer than the usual ones; [scale.md](docs/scale.md) has
all figures, the bad ones too.

## Play

You need Linux on x86-64 (Ubuntu 22.04 or newer, or similar), X11 or XWayland, and a graphics driver with OpenGL 4.3.

1. Download `millionfold-…-linux-x86_64.tar.gz` from the [releases](https://github.com/maxnoller/millionfold/releases).
2. Unpack it and start `./play.sh`.

[How to play](docs/playing.md) has the first steps, the keys, and what to do when something is wrong.

## Build it

Install Blood 0.0.30, a C compiler to link with, and the headers of GL, EGL, X11 and ALSA. Then, in this folder:

```sh
blood build -o build/millionfold --release
build/millionfold
```

- `blood check` and `blood test --release` must pass. `tools/shard.py 1 8` runs an eighth of the tests, of which there are
  more than 2,000. CI runs them all, and starts the packed game on machines without a screen.
- [docs/features.md](docs/features.md) names every ability, the tests that prove it, and the gaps that are left.
- [AGENTS.md](AGENTS.md) has the rules for working on the code. Most of the game was written by AI agents that follow them.

[Reports of faults](https://github.com/maxnoller/millionfold/issues/new/choose) are welcome, best with the saved city.

## Licence

No licence has been chosen yet, so all rights are reserved: you may read the code and play the released versions, but not
reuse the code. The letters in `assets/font` come from the DejaVu fonts, whose [licence](assets/font/LICENSE.txt) goes with
them.
