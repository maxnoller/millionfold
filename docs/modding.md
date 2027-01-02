# Making mods

A mod is a folder in `mods/` with a `mod.toml` in it. It can add or change service buildings, looks for grown
buildings, policies, maps, scenarios and balance values, and it can bring scripts. Everything is text: models are lists
of simple solids, so no other program is needed. `mods/tidewater`, `mods/quiet_streets` and `mods/town_steward` are
complete examples. They come with the game and are off until the player switches them on, as is everything in the game's own
`mods/`. What lies in the player's own folder, which the window "Mods" names, is on from the start.

```sh
millionfold check-mods mods                      # every mistake, with file and line
millionfold run-script test.lua --days 100       # play without a window
```

If anything in a mod is wrong, the whole mod stays off and the message says why. The game and the other mods go on.

## The manifest

```toml
[mod]
id = "tidewater"          # a-z, 0-9 and _, starting with a letter
name = "Tidewater"
version = "1.0.0"
game = 1                  # the level of the game's mod format this mod was made for
author = "..."            # from here on everything is optional
text = "..."
needs = ["harbours >= 1.2"]   # must be there and on; loads first
after = ["big_parks"]         # loads first if it is there
clashes = ["dry_land"]        # cannot be on together
scripts = ["main.lua"]        # files in this folder, run in this order
```

The tables below may stand in `mod.toml` or in any other `.toml` file directly in the folder. A folder is read up to 64
files, a file up to 1 MiB. Links to other folders are not followed.

**Order.** Mods load in the order the player chose with the arrows in the window for mods, then by id, but always after those in `needs` and `after`. When two
mods set the same value, the later one wins and a warning names both places. There is no warning if the later mod lists the
earlier one in `needs` or `after`.

**Names.** What your mod adds is called `your_mod:thing`. Within your own mod, `thing` is enough. In scripts, always write
the full name. The game's own buildings have no prefix: `wind_farm`, `gas_plant`, `solar_field`, `pump`, `treatment`,
`clinic`, `hospital`, `fire_house`, `police`, `school`, `college`, `university`, `park`, `plaza`, `landfill`, `recycler`,
`cemetery`, `crematorium`, `bus_depot`, `metro_stop`, `town_hall`, `museum`, `arena`, `hotel`, `post_office`, `phone_mast`,
`shelter`, `reactor`, `battery`, `oil_plant`, `wood_plant`, `refuse_plant`, `river_dam`, `heat_well`, `sea_wind`, `outfall`,
`road_yard`, `winter_yard`, `tow_post`, `car_park`, `garage`, `deep_garage`, `welfare_office`, `night_shelter`, `care_house`.

## Adding and changing

Every entry has either `id`, which adds something, or `change`, which alters something that is there:

```toml
[[building]]
id = "tide_mill"
name = "Tide mill"
like = "wind_farm"        # it behaves like this building of the game
price = 5200

[[building]]
change = "clinic"         # or "other_mod:thing"
price = 9000              # all that is not mentioned stays as it was
```

### Buildings: `[[building]]`

| Field | Meaning |
| --- | --- |
| `name`, `text` | Up to 60 and 500 characters |
| `like` | Which of the game's buildings it behaves as; needed for a new one, and fixed afterwards |
| `price` | Needed for a new one |
| `upkeep` | Cost a day; the usual is a ninetieth of the price |
| `size` | Tiles along one side, 1 to 8; a tile is 16 m |
| `jobs` | 0 to 5000 |
| `reach`, `strength` | Radius of its service in tiles (1 to 400), and how good it is: 1 is as good as the building in `like`, 0.5 does half of it. Bus depots have 0.35 to begin with. Vehicles of the house go further or less far in the same proportion. Of no use to buildings that serve no surroundings, such as power stations |
| `[[building.part]]` | Its model; without parts it looks like the building in `like` |

### Models: `part`

Lengths are in metres. x runs east, y up and z south, and the origin is the middle of the plot on the ground. The model turns
with its plot: the south side is the front and looks to the street. Ground that slopes lies lower than the origin on one side, so
let walls begin a metre or two below it.

| Field | Meaning |
| --- | --- |
| `shape` | `box`, `gable` (a roof with its ridge along x), `hip` (a roof sloping on all sides; a pyramid if square), `cylinder`, `dome` |
| `size` | `[x, y, z]` |
| `at` | The middle of the underside; `[0, 0, 0]` if left out |
| `turn` | Degrees clockwise, seen from above |
| `material` | `plaster`, `brick`, `concrete`, `timber`, `metal`, `glass`, `roof_tile`, `roof_flat`, `asphalt`, `paving`, `marking`, `grass`, `leaf`, `bark`, `soil`, `paint`, `lamp`, `water` |
| `tint` | 0 to 1, picks one of the material's colours |
| `glow` | 0 to 1, light at night. `glass` shines only where people are still up, `lamp` always |
| `sides` | Corners of a cylinder or dome, 3 to 48 |
| `top` | Width of a cylinder's top as a share of its foot; 0 makes a cone |
| `axis`, `axle` | An axle along `x`, `y` or `z` through this point; without `axle` through the middle of the part |
| `around` | Copies in a ring around the axle, 1 to 60 in all: `around = 8` makes the paddles of a mill wheel from one |
| `turns` | How often the part turns around its axle in a minute, up to 40; clockwise seen from the east (`x`), from above (`y`) or from the south (`z`), and the other way below 0. Parts with the same axle and `turns` are one wheel, and a building has 8 at most. It stands still without power, in a fire and as a ruin. At least one part must not turn |
| `count`, `step` | Copies along x, y and z, and the distance between them: `count = [4, 2, 1]`, `step = [2.8, 1.8, 0]` |

A model may have 200 parts and 20,000 triangles, and must stay on its plot and below 400 m. From 14,000 triangles on,
`check-mods` warns that it is heavy. The game makes simpler versions for the distance by itself: from about 400 m on the largest
parts remain, from about 1,800 m on no more than a few solids. What is thinner than 25 cm is left out first. So let large
parts give the outline, and do not build walls out of many small ones.

A building of the game that comes with lamps, smoke, a turning rotor or visible add-ons loses them when it gets a model of its own.
While it is being built, the building in `like` shows as a shell.

### Looks for grown buildings: `[[style]]`

`name`; `zones`, a list of `homes_low`, `homes_mid`, `homes_high`, `terrace`, `low_cost`, `mixed`, `shops_low`, `shops_high`,
`industry` and `offices`; `size`, 1 to 3 tiles; `levels = [1, 3]`, the building levels it suits; `weight`, its chance against the game's own look,
which counts as 1; and `[[style.part]]`. Houses that stand already take the look as well, and lose it when the mod is switched off.
Beside a bend, where lots are narrower, the model is made smaller to fit.

A house for `homes_low` gets a lawn, a fence or hedge, a path to its front, bushes, and a drive where there is room, as its neighbours have: the
front is at south (z), and the drive at the side with more room. For that the house has to leave 1.3 m free all round, and no part flatter than
0.5 m may cover more than two fifths of the lot: a mod that lays its own ground has its own garden. `garden = "none"` leaves it out, too.

### Policies: `[[policy]]`

`name`, `text`, `cost` a day, `cost_per_1000` residents a day, and `effects`:

```toml
[policy.effects]
demand_homes = -0.15      # added to demand, which runs from 0 to 1; also _shops, _works and _offices
income = 0.02             # 2 percent more
upkeep = -0.05            # 5 percent less
```

### Balance: `[balance]`

The same names as `effects`, always in force, and `start_money`, what a new city begins with at every difficulty. Scenarios have a
purse of their own.

### German: `[german]`

The game speaks English and German. Write your texts in English and give the German ones in one table, in any of your
files. At the left stands the English text exactly as it is written elsewhere: a name, a description, or something a
script says. What is missing stays English, and nothing here changes a word of the game itself or of its interface. When
two mods translate the same text, the first in the load order has the word.

```toml
[german]
"Tide mill" = "Gezeitenmühle"
"{} That was €{}." = "{} Das macht {} €."     # {} stands for whatever a script puts there
```

Both sides need the same number of gaps. What fills a gap is looked up in the table as well. A line that does not fit is
pointed out and left aside; the mod runs all the same.

### Maps: `[[map]]`

`name`, `text`, `seed` (the land number it is offered with), `base` (metres of level land above the sea), `hills` (their height), `rim` (how much the land
rises towards the edge), `trees` (0 to 1), `climate`, features and roads. Positions are shares of the map from north-west
to south-east, so a map fits any map size:

```toml
[[map.feature]]
shape = "river"           # river, lake, hill or ridge
from = [0.24, 0.0]
to = [0.30, 1.0]          # leave it out for a round lake or hill
width = 260               # metres
size = 7                  # metres deep, or high
bend = 0.05               # how far it strays, as a share of the map
```

Water comes from the sea and over the edge of the map. A lake that nothing leads to gets a stream to the nearest water,
or to the edge.

`climate` is one of `temperate`, `rainy_coast`, `cold_north`, `harsh_inland`, `dry_south` and `humid_and_warm`.

Everybody comes to a new city by road, so say where one leads in. It is a highway that runs straight in from an edge:

```toml
[[map.road]]
edge = "west"             # north, east, south or west
at = 0.42                 # where on that edge, from its north or west end
deep = 0.2                # how far it reaches into the map; 0.2 if left out
```

If there is water at that spot, the road looks for dry land a little to either side. A map that names no road, or none
that finds dry land, gets one where the way in is easiest. The game looks at a mod's map as it does at one from the map
editor, and says why if nobody can play on it: no road in, no fresh water or sea, or too little land to build on.

### Scenarios: `[[scenario]]`

`name`, `text`, `map`, `seed`, `money`, `days` (0 for no end), and one or more goals. All goals must be met on the same
day. Any `limit` that is met ends the scenario in defeat, and so does running out of days.

```toml
[[scenario.goal]]
stat = "people"           # any of the numbers in the list below
at_least = 600            # or at_most

[[scenario.limit]]
stat = "money"
at_most = -20000
```

## Scripts

Scripts are written in Lua 5.1. A script defines functions that the game calls:

| Function | When |
| --- | --- |
| `on_start(day)` | A new city begins |
| `on_load(day)` | A saved city was opened; `memory` is back |
| `on_building(b)` | A building was raised, by whomever; at most 64 a day |
| `on_notice(topic, text)` | Something began to go wrong: `no_power`, `no_water`, `jobless`, `stranded`, `fire`, `debt` |
| `on_day(day)` | A day has passed |

The table `city` does everything a player can. Positions are whole tiles. An order that cannot be carried out gives `nil`
and the reason, and leaves the script running; a wrong name or type is an error.

| Call | Answer |
| --- | --- |
| `city.stat(name)`, `city.stats()` | One number, or a table of all |
| `city.size()`, `city.seed()` | Tiles along the map's side; the seed |
| `city.tile(x, y)` | `height`, `water`, `trees`, `road`, `zone`, `building`, `value`, `smoke`, `noise` |
| `city.building(id)` | `id`, `kind`, `x`, `y`, `size`, `level`, `used`, `cap`, `power`, `water`, `road`, `burning` |
| `city.buildings(name)` | Up to 1000 ids of a building, or of `homes`, `shops`, `works`, `offices` |
| `city.designs()`, `city.price(name)` | Names of all buildings; a price |
| `city.can_place(name, x, y)` | `true` |
| `city.find_site(name, x, y, reach)` | `x, y` of the nearest free plot by a road, within `reach` tiles (32, at most 256) |
| `city.place(name, x, y)` | The new building's id |
| `city.road(x0, y0, x1, y1, kind)` | `true`; `lane`, `street`, `avenue` or `highway`. Tiles laid before an obstacle stay |
| `city.zone(x0, y0, x1, y1, zone)` | How many tiles were zoned; `none` clears |
| `city.clear(x, y)` | `true` |
| `city.tax(group, rate)` | `true`; `homes`, `shops`, `works` or `offices`, from 0 to 0.3 |
| `city.policy(name, on)`, `city.has_policy(name)` | `true`; whether it is in force |
| `city.say(text)`, `city.warn(text)` | Shows the player a message, up to 5 for each call |
| `print(...)` | Writes to the log |

The numbers are `day`, `money`, `people`, `workers`, `employed`, `beds`, `jobs`, `students`, `mood`, `health`, `commute`,
`stranded`, `births`, `deaths`, `arrivals`, `departures`, `power_need`, `power_made`, `water_need`, `water_made`, `income`,
`upkeep`, `fires`, `buildings`, `demand_homes`, `demand_shops`, `demand_works`, `demand_offices`, `tax_homes`, `tax_shops`,
`tax_works` and `tax_offices`.

**Memory.** The table `memory` is saved with the city: numbers, texts, `true` and `false`, and tables of them, about
100 KiB in all. Other variables are gone after loading, so a script that keeps its state elsewhere plays on differently.

**Chance.** `math.random` gives the same numbers for the same city, day and script, so a city can always be played again.

**Limits.** A call may take 500,000 steps on `on_day`, 50,000 on `on_building` and `on_notice`, and 5,000,000 on
`on_start` and `on_load`. It may use 16 MiB of memory and look at or change 200,000 tiles (4,000,000 at the start).
A script has no files, network, clock or programs: `io`, `os`, `require`, `load` and coroutines do not exist.

**Mistakes.** A script that fails or exceeds a limit is switched off with a message. What it did before stays done. A
mistake in the text of a script is reported with its line. A mistake while running is reported with the line where the
event's function begins, not the line that failed; use `print` to narrow it down.

## Playing without a window

```sh
millionfold run-script docs/first_town.lua --days 60
millionfold run-script test.lua --mods mods --scenario tidewater:own_feet --days 365 --every 30
```

The exit status is 0 if all went well, 1 if a script or a mod failed, and 2 for a wrong command line. `assert` in a script
therefore makes a test. The last line ends with a fingerprint of the city, the same for every run that went the same way.
`millionfold run-script` without a file lists the options.
