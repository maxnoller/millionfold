# A city as a text

`assets/cities/velmouth.play` is the city that the start screen offers under "Visit a city". It is a text: one order of
the player on each line, from the first river of its map to the last bench, with days passing in between. The game carries
it out on the first visit, keeps the finished city in the player's folder under `visits`, and loads that from then on.

    millionfold playbook FILE OUTPUT.city [DAYS]

carries out a text without a window, names every order that was refused with its line, lives on for some days, prints what
the city lacks and what each kind of line cost, and saves it. `millionfold shot OUTPUT.city PREFIX x,z,turn,tilt,dist,hour
--hidden` takes pictures of it (angles in radians).

Every order is a command the player could give as well (`App.enact`, `App.arranged`, `App.ruled`), and is refused where the
player would be refused: nothing is put into the city behind the rules. Until `level` ends it, the city has the switches of
a new city set to "Build freely": all land, everything unlocked, unlimited money.

## How a line is read

- Words, numbers and `name=value` in any order; what follows `:` is a text, what follows `#` a remark.
- Places are pairs of numbers in tiles of 16 m, `X` to the east and `Z` to the south. Angles are degrees; 0 is east, 90 south.
- `origin X Z ANGLE` counts the places after it from there, turned by that much. `origin 0 0` ends it.
- A line nobody can read ends the work. One that is refused is noted, and the next one follows.

## The land, before the city is founded

| Line | What it does |
| --- | --- |
| `raise` or `lower X Z RADIUS metres=` | a hill or a hollow, so high in the middle |
| `smooth`, `level`, `plant`, `clear X Z RADIUS strength= times= height=` | the other brushes; `plant` and `clear` also later |
| `rough X Z RADIUS by= seed=` | small hills |
| `river X Z X Z ... width= depth=` | a river from its source on |
| `lake X Z RADIUS depth= seed= fed` | a lake; `fed` joins it to the river |
| `sea south DEEP depth= seed=` | the sea along an edge |
| `woods cover= clump= seed=` | trees everywhere by a rule |
| `bury soil\|ore\|oil\|stone X Z RADIUS times=` | what lies in the ground |
| `climate warmth= swing= wet= windy=` | the weather of the years |
| `way-out` or `ships-in SIDE AT DEEP` | a motorway to the edge, a way in for ships |

`found` makes a city of the map (`found left`: one where traffic keeps left), `city : NAME` and `about : TEXT` name it.

## Roads

| Line | What it does |
| --- | --- |
| `road KIND X Z X Z ...` | straight from place to place; `KIND` is `Lane`, `Street`, `Avenue` or `Highway` |
| `path KIND ...` | the same |
| `curve KIND X Z X Z ...` | one smooth line; from the end of a road it goes on in that road's direction |
| `ring KIND X Z ...` | a closed one |
| `arc KIND X Z RADIUS FROM TO` | part of a circle |
| `spokes KIND X Z INNER OUTER FIRST STEP COUNT` | from ring to ring |
| `comb KIND X Z LENGTH ANGLE STEP COUNT` | side by side, each `STEP` to the right of the one before |
| `pier X Z X Z` | a pier on posts, from the shore nearest to one place out over the water to the other |
| `promenade X Z X Z` | a walk along the water, from the shore nearest to one place to that nearest to the other |
| `stamp roundabout\|circle\|diamond\|cloverleaf X Z DX DZ [OX OZ] radius= spread= main= cross= ramps onto` | a ready junction |
| `control signals\|stop\|give-way\|roundabout\|auto X Z` | who waits at a crossing |
| `one-way`, `cycle`, `tunnel X Z X Z` | along what is there |
| `limit SPEED X Z X Z ...` | a speed limit along what is there, in km/h: 20, 30, 40, 50, 60, 80, 100 or 120; with one place on the whole street; 0 takes the signs away |
| `verges X Z X Z ... trees` | sides of roads that are there |

Options: `one-way clear foot over free`, `lift=` metres of the places in between and `from= to=` of the ends for a bridge,
`snap=` how far an end looks for a road (3), sides `trees tracks bus-lane cycle parking wide-walk walkers walls`, `bare`
for a road without building land, which makes a one-way lane the ramp of a motorway, and
`zone= reach=` to zone along the new road.

## What stands there

| Line | What it does |
| --- | --- |
| `zone ZONE X Z X Z ... reach=` | pulls the zone brush along |
| `block ZONE X Z ...` | clicks into blocks |
| `area ZONE X0 Z0 X1 Z1` | goes to and fro in a frame; `area None` takes zones away |
| `band ZONE X Z RADIUS FROM TO reach=` | along part of a circle |
| `place KIND X Z ... within=` | a service, on the nearest good ground |
| `landmark N X Z` | one of the landmarks |
| `district X Z X Z ... style= rules=1,2 limit= : NAME` | frames that make a quarter; before the zones if its style is to count |
| `fields farming\|forestry\|mining\|drilling\|quarrying X Z X Z` | raw materials |
| `copy NAME X Z X Z`, `paste NAME X Z ANGLE` | the copy tool; a town that keeps the other side gets it mirrored |
| `raze X Z X Z` | takes away |
| `care`, `care off` | looks once a day where most people lack a service and places one there, as a watchful player would |

## Rails, ships, mains and lines

`station X Z ANGLE tracks= freight within=`, `rail X Z X Z ... bridge\|tunnel\|one-way`, `trains COUNT X Z ... towns=1,2
freight`, `harbour X Z ANGLE berths= freight within=`, `ships COUNT X Z town=`, `airport X Z ANGLE size=field\|strip\|hub`,
`planes COUNT X Z town= freight`, `towns` (tells which towns lie around), `transformer X Z size=`, `wire X Z X Z ...
buried\|trunk`, `knot X Z sewer tower\|pump`, `pipe X Z X Z ... sewer wide\|tunnel`, and
`line Bus\|Tram\|Metro\|Ferry VEHICLES X Z X Z ... ring colour=RRGGBB` with its stops; without a colour each gets the next of eight.

## Gardens and names

`thing KIND X Z ... turn= scale= lift=`, `row KIND X Z X Z ... every= aside= both closed straight` (metres; `aside` to the
right), `fence KIND X Z ... closed`, `pave slabs\|cobbles\|gravel\|planks\|lawn\|soil\|sand\|water X Z X Z X Z ...` or `pave
SURFACE X Z RADIUS round`, `scatter` or `bed KIND KIND ... X Z X Z X Z ... every=`, `paint grass\|sand\|rock\|soil\|gravel\|paving
X Z ... area radius= soft=`, `name place\|building\|street X Z : TEXT`.

## City hall, time and the flight

`taxes HOMES SHOPS WORKS OFFICES` in percent, `purse MONEY` in hand from now on, `budget SERVICE PERCENT`, `rule N`, `style N`, `disasters off\|rare\|normal\|often`,
`level Gentle\|Fair\|Harsh free open wide`, `days N`, and `stop X Z TURN TILT DISTANCE seconds=` for each stop of the flight
that shows the city; the first is also where the visitor stands at the end.

## Advice

- Lay rails and squares before the houses, and districts before the zones.
- Put the bends of a curve on dry land; between them it may cross water.
- Two motorways that cross need loops of radius 7. Ramps should leave a road at 30 degrees or more.
- Grow the city in steps of about 25 days, with power and water ahead of each. Run it for 60 days more before you believe it.
