# Curved roads: what there is, and what remains to be done

## The parts
| File | Holds |
|---|---|
| `roads.blood` | Types, curve and lot geometry, `Spec` of each kind, `Land` (the ground a command sees) |
| `roadindex.blood` | Spatial index, `refresh`, `nearest_*`, `under`, `*_in`, `arms`, `frontage`, `door` |
| `roadplan.blood` | `Order`, `Why`, `Refused`, `Roads.plan`: the preview, which changes nothing |
| `roadwork.blood` | `build`, `remove`, `join`, `cut`, `reverse`, `govern`, `equip`, `upgrade`, `street` |
| `roadshape.blood`, `roadsnap.blood` | Strokes (`ruler`, `elbow`, `sweep`, `beside`, `lattice_paths`), `Roads.snap`, `Pen` |
| `roadstamp.blood` | `plan_stamp`, `stamp`: roundabout, turning circle, diamond, cloverleaf |
| `lots.blood` | Dividing land, `paint*`, `fill_block`, `plan_site`, `claim`, `occupy`, `vacate` |
| `roadgraph.blood`, `roadnet.blood` | `Roads.graph` (nodes and ways), `Graph.net` (today's `traffic.Net`), `Roads.shade` |
| `roadtiles.blood` | `from_tiles` |
| `roadalong.blood` | `overlay` and `quote`: a road along what is there already; taking out a short piece |
| `roadcity.blood` | The network in a `World`: orders, shadow, buildings on lots, conversion |
| `roadaudit.blood`, `roadview.blood`, `roadbench.blood` | Invariants, SVG pictures, timings |

Conventions: a point is (x, z) in tiles, heights are metres. `Lot.turn` points from the lot to its road, (sin, cos) in (x, z).
Side 1 is right of the segment's direction. `Lot.building` is the index plus one, `Edit.displaced` holds plain indices.
After writing `joints`, `segments` or `lots` by hand, add one to `rev` and call `refresh`; commands do so themselves, queries do not.

## How the city runs on them
`World.roads` is the truth as soon as `Roads.live` is set, and `World.road` and `World.zone` are its shadow, which `roadcity` redraws in
the boxes an edit touched (`Edit.areas`). **Everything that reads tiles goes on working; whoever writes them must go through `World` or
`roadcity`.** The shadow leaves out bridges, tunnels and footpaths. `World.plot` still holds the square a building covers.

- A new `World` is not live: `World.lay_road` sketches tiles there, for generators and old saves. The first order for a road or zone
  (`roadcity.ensure`), the first day (`travel.refresh`) and saving call `roadcity.adopt`, which converts the tiles with their signs, cycle
  lanes, one-way streets and tunnels, and says in `Losses` what found no place.
- On a live world `lay_line` lays the whole line or nothing, upgrades what already lies along it, fills only the gaps and joins pieces
  laid bit by bit. `roadcity.preview_line` answers the same price and the same refusal without changing anything.
- **Growth goes by lots.** `City.grow` draws one of the open lots (`ground.vacancies`), and `Roads.parcel` makes land for a building of it: with
  the free neighbours along the street up to the width the zone allows, or with a part of it when it is far too wide. `ground.wider_plot` does the
  same around a house that makes way for a larger one. `roadcity.raise_on` merges the lots and puts up the building.
- A building stands at the front of its lot, about as deep as it is wide (`Lot.footprint`); behind it lies its garden. Only the footprint counts in
  `World.plot`. Gardens give way: to the player's buildings, to new and wider roads (`Roads.shorten`). The house stays.
- The player's buildings stand on squares of tiles where roads run with the grid of the map. Beside a bend or a slanting road,
  `roadcity.beside` finds the place at the edge of the road, and `can_place`, `raise` and the preview all use it.
- `World.raise` puts up a building and gives it a lot (`roadcity.house`); `World.place` does so for the player's. A building whose road
  goes stays and stands free (`Edit.stranded`, `Roads.stand_free`), and gets an address again when a road comes near. Roads keep off
  buildings that stand free unless the order says `clear`.
- Along straight roads parallel to the grid, lots are cut on whole tiles (`to_grid` in `lots.blood`), three deep, so that squares of tiles fill
  them. A wide road takes a strip of `BITE` from the tiles beside it; their lots, and houses set on them (`Lot.trimmed`), are that much
  smaller. Behind houses without a garden, as old cities have them, the land is kept as back lots of one tile.
- Zoning takes whole lots, so a strip one tile deep zones land three deep. `paint_zone` answers how many tiles that was.
- Undo holds segments and lots, not tiles, and redraws the shadow. Roads that hang together come back together or not at all
  (`Roads.fits`). `index.gone` tells the traffic which numbers of segments went, so that turn rules and crossings are forgotten.
- Loading an old save converts it. A city of a million: 0.35 s, and 2 of 60,882 buildings end up without a lot; they stay and work.
- Upkeep comes from `roadcity.upkeep`.

## What remains
The ground, its shader, the draft of the network, the time-lapse and new maps know no road tiles any more: founding, loading and old recordings
convert. `tiles.build` and the signs for tiles stay for old saves, `World.lay_road` for sketches. Street life still has a branch for tiles
(`Town.lay`, the stage's `.Tiles`), which only runs for a world that is not live. The readers in the table work on the shadow.

## How it is drawn
- `World.height` stays the natural ground: planning roads (`roadcity.ground`), terraforming, water, saves. `Land.graded.height` is the ground with
  cuttings and banks: everything that is drawn or stands on the land. Tests: `land_tests.blood`.
- `Land.step` follows `w.roads.rev` by itself at the start of each sweep (`Land.carve`): `Works.update` finds the changed chunks, `Graded.update`
  their ground, and `Land.follow` takes in and sends only the corners around it; all of the map only where shores have moved.
  `Works.shifted` names the chunks whose land may differ, `Works.nudged` those where only plots changed: `Land.patch` cuts a few of these a
  frame. Roads that wear get new meshes and no new land. An edit in a city of a million costs about 1 ms to find.
- The pointer meets roads as they lie, on bridges and in cuttings (`Lens.ground`, `Roads.deck_at`).
- The time-lapse keeps joints, segments and the lots of buildings as rows of numbers (`timelapse.blood`).
- `Scene.roads` (`roadstock.Feed`) models chunks, the nearest first, at most `ROADS` a frame. `Scene.signal` lights the signals.
- Buildings stand as `roadcity.stance` says: upright on their square where the lot is one, otherwise turned on a lot of its own shape.
- Heights on a road come from `Roads.height_at` only (cubic, with `rise_b` and `rise_c`; settled, do not change), and near a junction from the
  flat plate of the mesh, whose length `roadlayout` knows.
- To look at: `millionfold shot bends PREFIX "x,z,turn,tilt,dist,hour[,overlay=1]" --hidden` (`roadstage.town`: bends, roundabout, bridges, tunnel).
- To measure: `millionfold.roadbench.main -- edit 1000000`, and `millionfold shot mega PREFIX time 2 roads --hidden`.

## The tools
- `roadkit.blood` holds the kits: roads (straight, bend, arc, freehand, grid; height, one way, a second road beside), junctions, and
  rebuilding. Their state is `App.pencil`. Orders leave as `Command.Net(Deed)`.
- `roaddeed.blood`: a `Deed` is one order; `rehearse` answers the preview and `perform` carries it out, with the same price and refusal.
- A grid leaves out stretches along which a road runs already (`Roads.missing`).
- To look at: `millionfold ui-shot PREFIX 1280 720 road-bend|road-hand|road-grid|road-ring|road-verges en|de --hidden`.
- Street life has numbers of its own for segments (`Town.known`), because the network gives those of roads that are gone to new ones.

### Readers of road tiles
| Caller | Works on the shadow? |
|---|---|
| Economy `covered` | Yes |
| Economy: capacity by tile (`economy.blood`, `w.road[i].capacity()`) | Yes, a little less because bridges are missing |
| `World.near_road`, `can_place`, `siting`, `steward` | Yes |
| `terraform` mask | Yes, and it already looks at `w.roads` itself |
| `rail` over roads | Yes: level crossings only where the road lies on the ground. `level_crossings` takes `Segment.curve` |
| `regional`: road at the map's edge | Yes for a road on the ground; exact: `Node.outside` |
| `City.door`, noise and smoke by `edge_of`, traffic overlay | Yes, through `Graph.net`. Exact: `Graph.node_of[Roads.door(lot)]` |
| `flora`, `panels`, small map, `console`, `scene` textures, script `tile()` | Yes |
| `stress.broken` | Yes, and it asks `Roads.audit` as well |

### From `Roads.graph()` to `Net.weave`
```
let g = r.graph()
let spots = [Spot { at: n.at, key: n.key, control: n.control, outside: n.outside } for n in g.nodes]
let ways = [Way {
    from: w.from, to: w.to, key: w.key, curve: w.curve, tiles: w.tiles, road: w.road, speed: w.speed
    capacity: std.f32.max(w.capacity, 1.0), barred: w.barred, under: w.under, walk: w.foot || w.road != .Highway
    cycle: if w.foot { .Path } else if (w.side & SIDE_CYCLE) != 0 { .Lane } else if w.road == .Highway || w.under { .None } else { .Mixed }
} for w in g.ways]
let net = Net.weave(move spots, ways)
```
`Graph.net` does this and then fills `nodes`, `node_of` and `edge_of`. Ways that are barred in both directions (footpaths, streets for walkers)
carry walkers and cyclists only: they join no pieces, make no junction, and `Net.nearest_road` passes over them. The numbers of removed segments
are used again. `Roads.index.gone` therefore logs, in order, what each segment became (`Passing`), and `turns.settle` lets turn rules and
closed crossings follow their road when it is cut, joined or turned round, and forget those of roads that went. `travel.catch_up` and `undo` call it.
