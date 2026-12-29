# Curved roads: what there is, and how the city moves onto them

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
| `roadcity.blood` | Everything a `World` needs on the day of the switch |
| `roadaudit.blood`, `roadview.blood`, `roadbench.blood` | Invariants, SVG pictures, timings |

Conventions: a point is (x, z) in tiles, heights are metres. `Lot.turn` points from the lot to its road, (sin, cos) in (x, z).
Side 1 is right of the segment's direction. `Lot.building` is the index plus one, `Edit.displaced` holds plain indices.
After writing `joints`, `segments` or `lots` by hand, add one to `rev` and call `refresh`; commands do so themselves, queries do not.

## The idea of the switch
`World.roads` becomes the truth. `World.road` and `World.zone` become its shadow, which `roadcity` redraws in the boxes an edit
touched (`Edit.areas`). **Everything that reads tiles goes on working; everything that writes them must change on that day.**
The shadow leaves out bridges, tunnels and footpaths, and `World.plot` follows lots instead of squares.

## Steps, in order
1. **Traffic.** Done: `travel.refresh`, `travel.restore` and `foresight` ask `roadcity.net(mut w, rules)`, which builds from curves as soon as
   the world has any, through `Graph.net` and `Net.weave`. `curved_travel_tests.blood` runs days, lines, footpaths, turn rules and saves on
   curves. What remains with the writers: after `convert` in a running city call `turns.forget_all(mut c)`, and after every command
   `turns.forget(mut c, edit.segments)`.
2. **Loading, new maps, undo.** At the end of `save` loading and after `maps` has drawn its highways: `if !roadcity.is_curved(w)
   { roadcity.convert(mut w) } else { roadcity.restore(mut w) }`. The save already holds every field of the network, `rise_b` and
   `rise_c` included. A save holds the traffic by the numbers of the segments and builds the `Net` anew, so nothing need be dropped. After `undo.roads` call `roadcity.restore`.
3. **Writers** (table below), and `roadtool`: `preview` returns `roadcity.sketch(w, order)`, `commit` calls `roadcity.lay`.
4. **Growth and siting.** `City.grow` draws a random lot instead of a random tile: skip it unless alive, free and zoned; then
   `roadcity.raise(mut w, lot, building)`. `World.place` calls `Roads.claim` with the footprint, then writes the building and
   `roadcity.occupy`. `World.bulldoze` calls `roadcity.raze` for a building and `roadcity.remove` for `Roads.under(p).road`.
5. **Upkeep**: `roadcity.upkeep(w)` instead of the loop over tiles.
6. **Drawing** (road meshes, `roadmesh`). `World.height` stays the natural ground; `Graded.height` is the ground with cuttings and banks.
   - At the start: `Works.new(N)`, `Graded.new(w.height, N, chunks)`, then one update as below.
   - After every road command, undo or loading: `let chunks = works.update(w.roads)`, `let tiles = graded.update(works, w.roads, w.height, chunks)`,
     then `works.build_all(...)` for the chunks into the renderer's store, and the land drawn anew at `tiles`. `Works.update` finds the
     changes by itself, so it is enough to watch `w.roads.rev`; several commands in one frame need one update.
   - After terraforming: `works.touch(box)` first, then the same with the chunks it answers.
   - Natural ground: planning roads (`roadcity.ground`), terraforming, water, saves. Graded ground: everything that is drawn or stands on the
     land, such as buildings, plants, lamps, cars beside roads, and the pointer.
   - Heights on a road come from `Roads.height_at` only (cubic, with `rise_b` and `rise_c`; settled, do not change), and near a
     junction from the flat plate of the mesh, whose length `roadlayout` knows.
   - Buildings: `Lot.at` and `Lot.turn`. Until all this is in, the shadow is drawn, blocky but right.
7. Delete `World.lay_road`, `lay_line`, `paint_zone`, `near_road`, `tiles.build` and `tiles.blood`, one reader after another.

Steps 1 to 5 belong into one commit: after the first `convert`, any tile written by old code vanishes with the next edit beside it.

### Writers of road and zone tiles
| Caller | On the day of the switch |
|---|---|
| `rules`, `script`, `progress`, `steward`, `stress`: `lay_line` | `roadcity.lay_line`, same arguments and refusals |
| the same: `paint_zone` | `roadcity.paint_zone`, same arguments; counts lots, not tiles |
| `bench`, `synth`, `shot`, `travel_bench`, `economy_bench`, `maps.across`: tile by tile | leave them, then one `roadcity.convert` at the end |
| `app`: razing and zoning | `roadcity.raze`, `remove`, `paint_zone`; `Roads.fill_block` for blocks, then `shade` |
| `undo`: `w.road[i] = …`, `w.zone[i] = …` | leave them, `roadcity.restore` afterwards |
| `siting`, `terraform`: `w.zone[i] = .None` | also `Roads.paint_box(box, .None)`, or the zone returns with the next edit |
| `tiles.set_oneway`, `set_twoway`, `upgrade` | `Roads.street` + `roadcity.upgrade`; `Roads.reverse` turns a street round |
| `tiles.set_control` | `Roads.govern(joint, …)`; `Joint.control` replaces `Rules.control` |
| `tiles.set_cycle` | `roadcity.equip` with `SIDE_CYCLE` on both sides |
| `tiles.dig`, `fill_in` | an `Order` with negative `lift`; `roadcity.remove` |

### Readers of road tiles
| Caller | Works on the shadow? |
|---|---|
| Economy `covered`, `ledger` | Yes for land use. The ledger's cost of roads: `roadcity.upkeep` |
| Economy: capacity by tile (`economy.blood`, `w.road[i].capacity()`) | Yes, a little less because bridges are missing |
| `World.near_road`, `can_place`, `siting`, `steward`, `ground` | Yes |
| `terraform` mask | Yes, and it already looks at `w.roads` itself |
| `rail` over roads | Yes: level crossings only where the road lies on the ground. `level_crossings` takes `Segment.curve` |
| `regional`: road at the map's edge | Yes for a road on the ground; exact: `Node.outside` |
| `City.door`, noise and smoke by `edge_of`, traffic overlay | Yes, through `Graph.net`. Exact: `Graph.node_of[Roads.door(lot)]` |
| `foresight` | Done: it calls `roadcity.net` |
| `app.way` (walks from tile to tile) | Only without bridges: use `roadcity.way(graph, from, to)` |
| `streets.course` (cars straight from node to node) | No: drive along `Way.curve` |
| `streets.walk`, `land` (road surface), `models.facing` | Until curved meshes and `Lot.turn` replace them |
| `flora`, `panels`, small map, `console`, `scene` textures, script `tile()` | Yes |
| `stress`: "a road runs through building" | No longer true tile by tile; use `Roads.audit`, which checks the real shapes |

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
are used again, so turn rules and closed crossings whose `key / 2` is in `Edit.segments` of a command must be forgotten: `turns.forget`.
