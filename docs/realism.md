# Towards pictures that pass for photographs

The aim: a picture of a street, a quarter or the whole city, taken at any hour and in any weather, that somebody glancing at it
takes for a photograph. This page is the plan, the measure and the agreements between those who work on it.

## Where we stand (0.3.0)
Surfaces are plain colours with a little noise, trees are balls, asphalt is blue, corners are razor-sharp, shade has one flat
colour, glass shows a gradient, and vehicles and people are toys near the camera. Light is good at its best hour only.
What we keep: a million residents in a picture, levels of detail for everything, nothing that flickers from afar.

## How we judge
- **Reference views.** `millionfold.views` holds about sixteen fixed views (street at eye level, shopping street, garden suburb,
  towers, harbour, park, junction, countryside, whole city; morning, noon, dusk, night; rain, snow, fog). One command takes them all
  and measures the time on the card. Every pull request here shows the ones it touches, before and after.
- **Compared with photographs, not with last week.** For each view: what gives it away as computed within one second? That
  is the next thing to do: [the ranked list](realism-list.md). Look at the picture at full size, and at pieces of it.
- **Moving.** A film of forty frames in which nothing shimmers, pops, swims or leaves trails.
- **Fast.** Measured on a middle-class card of 2016 (8 GB, no ray tracing) at 1920×1080, 1,000,000 residents
  ([how, and where we stand](views.md#the-time-a-frame-may-take)):

| Level | Time on the card, at most | What it is |
|---|---|---|
| Low | as today | without a card, and for old machines: no new texture is needed to see it well |
| Middle | 7 ms | scanned surfaces, new light and trees, simple reflections |
| High | 11 ms | everything, at half resolution where that does not show |
| Best | 16 ms | everything |
| Cinema | 40 ms | new; for pictures, films and cards of today |

The times of Middle and High count with 0.8 and 0.85 of the points along each side drawn in each frame; the frames before fill in the
rest, and the player can choose another share (`Settings.sharp`). That was a step taken once, not a way to pay for new effects: the
shares stay where they are, `million` at High is also measured with all points ([the last line](views.md#the-time-a-frame-may-take)),
and that line has to fall as well. Best draws all of them.

Goals for single passes of `million`, in ms. A limit, or a goal, counts as reached when the time is 3 % under it in every round:

| Pass | Level | Goal | 2 January 2027 | What we expect |
|---|---|---|---|---|
| near meshes | Best | 7.0 | 6.74 | reached |
| the same | High | 4.5 | 4.46 | reached but for the margin; stays the goal |
| the same | Middle | 2.0 | 2.13 | open, and within reach |
| land | Middle | 1.1 | 1.00 | reached |
| far meshes and moving things | Middle | 1.0 | 0.92 | reached |
| near light, smoothing, glow and tone together | High | 0.8 | 1.40 | 1.3 at best: what was tried to make them cheaper saved less than 0.1, or flickered |
| the same four | Middle | 0.4 | 1.16 | 1.1 at best, for the same reason; the time has to come from elsewhere |

Shadows have no goal yet, and need one: at eye level (`pavement`) they take 3.9 ms at Middle, more than half of the whole limit.

Best is split up like this: shadows 2.5 ms, opaque surfaces 5.5, occlusion and indirect light 2, reflections 1, sky, clouds and air 1.5,
water and glass 1, smoothing and finishing 1.3, interface 0.3; the rest is reserve. On the card together at most 3.5 GB: surfaces 700 MB,
meshes 1 GB, shadows 300 MB, pictures of the frame 500 MB. A start takes at most two seconds longer than in 0.3.0, once the prepared
surfaces are stored.

## What may come from elsewhere
Buildings, vehicles, people, plants as models, roads, sounds, texts and layouts are our own. **Scans of surfaces** (brick, plaster, asphalt,
bark, leaves, soil …) may come from libraries that give them to the public domain (CC0: ambientCG, Poly Haven), because nobody can
invent a brick wall better than a photograph of one. Each file is listed in `assets/SOURCES.md` with its name, address, licence
and what we changed. Nothing under any other licence, nothing with a brand, a readable sign or a face on it. All of them together stay
under 60 MB in this repository.

## Agreements between the parts
**1. Units.** One tile is 16 m. Colours are linear. Light has physical proportions: sun, sky, lamps and windows are to each other as they are
outdoors, and exposure makes a picture of it, as an eye or a camera does. No surface has a colour brighter than fresh snow (0.85) or
darker than fresh asphalt (0.03). Strong colours are rare in a city: most walls have a saturation under 0.25.

**2. One way to light everything.** Whatever is drawn describes its surface and lets `shaders.LIGHT` do the rest:
```glsl
struct Surface { vec3 base; vec3 n; vec3 flat_n; float rough; float metal; float open; vec3 glow; float through; };
// base colour; normal with and without its fine relief; 0.04 mirror .. 1 chalk; 0 or 1; 0..1 how open to the sky (cracks, corners);
// own light; 0..1 how much light shines through (leaves, cloth)
Surface surface(int material, vec2 metres, vec3 n, vec3 p, float tint, float variety);   // from the library of surfaces
vec3 lit(Surface s, vec3 p);                                                            // sun, sky, lamps, reflections, air
```
`finish(…)` of today stays as a thin cover over `lit` until nobody calls it. Nobody else computes sun, sky, shadow or haze.
`surface` measures the size of a pixel, so it only works in fragment shaders; a program that wants it adds `millionfold.surfaces.SURFACES`
after `shaders.LIGHT`. `python3 tools/shaders.py` translates all shaders in seconds, without a build.

What the long programs for houses and streets pay for is their code and the numbers they hold, also at points that never use them. So look a
thing up in one place at the end instead of in each material, and work out behind the test what only few points need. Never index a constant
array by a variable, for it is written into memory for each point: pack it into a number (`shaders.dry`) or choose with `?:`
(`roadglsl.coat_of`). Smaller, about 0.1 ms: a function fills its result first and has one `return` at its end, or the driver keeps room for
it from the first line on.

**3. Vertices stay twelve floats** (`mesh.blood`): place and material, normal and glow, `u` and `v` in metres, tint, and the twelfth, which was 0:
**variety**, 0..1, a different value for each building or thing, which shifts patterns, dirt and shade so that no two are alike. In the
meshes of houses and decoration it already holds the pattern of windows and covers; there variety comes from the copy, `fract(plan.y)`. For
`LeafCard`, `u` and `v` are 0..1 within a picture of the leaf sheet, and variety picks the picture. The one exception are
carriageways, `Asphalt` and `Marking` with a tint of 1 and more: tint, glow and variety tell there which road it is, how old it is, where one
stands on it and which line is painted (`roadwear.blood`). Tangents are derived in the shader.

**4. Materials** are added to `mesh.Material`, never renumbered; the table there says who may take which numbers. The library decides which scan, size and roughness a material has.

**5. Pictures bound for all programs** (`binding`): 0 to 13 as today, but 9 becomes the table of trees. 14 surfaces, colour. 15 surfaces, relief,
roughness and openness. 16 leaves. 17 sky around the camera. 18 light of the sky from every direction, blurred by roughness. 19 air between here and
there. 20 occlusion and indirect light of the screen. 21 reflections of the screen. 22 shadow of the clouds. 23 the city as a coarse volume for indirect
light. 24 to 27 are what lay on 14 to 17 before (`district_of`, `painted_cells`, `yards`, `quarter`). 28 trees seen from many directions. 29 to 31 are
free: ask the lead.
Uniforms for all programs go into `Frame`, at its end.

**6. A frame** runs in this order: shadows, depth with normals and movement, occlusion and indirect light, opaque surfaces, sky and clouds, mirrors in wet streets, water and glass, air,
reflections, smoothing over time, glow, exposure and tone, interface. Whatever moves by itself draws with stencil 1, so that smoothing does not
mix it with what was there before (see `src/steady.blood`).

**7. Levels of detail** stay the business of whoever owns the model, and each step is measured. A thing that is smaller than a pixel must
have the average colour, roughness and brightness of the thing near by.

**8. Everything works without a card**: `Low` in software, for the tests on GitHub.

## Tried and dropped
Measured in `million` on a GTX 1080, 1920×1080, in ms a frame. Nobody needs to try these again without a new idea.

- **Cheaper smoothing over time** (four neighbours instead of eight, one look into the past instead of five): saves 0.15 at Middle and 0.2
  at High, and more than doubles the restless points (821 to 1,828 and 201 to 507).
- **Glow from a quarter of the size on** instead of half: saves 0.04 at Middle and at High.
- **One look instead of four into the sun's shadow for plants and land**: the pass "land" goes from 1.621 to 1.617 at Middle and from 1.711 to
  1.704 at High; plants change less than they do from run to run.
- **Depth first, or near before far**: drawing the depth of everything first costs 0.49 more at Best, sorting near to far 0.05 more.
- **Near shade for a quarter of the points along each side** instead of half: saves 0.08 at Middle and nothing at High. Reading depths all over the
  picture is what costs, and fewer points read just as far.
- **Near shade from a small copy of the distances**, half as wide and high: making the copy costs more than reading it saves, the pass goes
  from 0.81 to 0.86 at High.
- **Lines of near shade that turn from frame to frame**: the smoothing takes them for movement, and whole pavements flicker.
- **Rotors of wind turbines marked as things that move**: the trail behind them is seen only at four times the size.
- **Less lamplight in crowns**, three strengths of it: crowns turn into black shapes or look as before, and restless points of plants rise by
  a tenth. What is too green there is the colour of the leaves, not the lamp.
- **No look into the sun's shadow for walls that face away from the sun**: saves nothing at High nor at Middle (0.01, less than the noise).
- **A single look instead of four for the houses of a whole city**, with a shorter formula for light: 0.25 at High, nothing at Middle, and shadows get hard edges.
- **A third program for the ground**, without scans, between the full one and the lean one for far ground: saves 0.06 at Best (1.257 against 1.315
  for the pass "land", one run each), and every program costs time at the start.

What the parts of a wall cost there, each left out in turn in one and the same run, near meshes only, in ms (noise 0.06):

| Left out | High, of 6.21 | Middle, of 3.85 |
|---|---|---|
| all light | 1.57 | 1.97 |
| the pattern of the wall: windows, bricks, stains | 1.24 | 1.22 |
| shadow of the sun | 0.69 | 0.84 |
| near shade | 0.29 | 0.53 |
| what panes mirror | 0.27 | 0.46 |
| haze | 0.21 | 0.46 |
| three of the four cascades of the sun's shadow | 0.37 | 0.06 |

So no single part is the one to blame. What costs as much as any of them is code that never runs: a program that could draw windows in depth, doors and letters
but meets none near enough for them pays 0.85 of 3.06 at Middle for having them, most likely because every point then needs more registers (36 instead of 28). Programs for far things must
not contain what only near things need (`AWAY` in `arch_glsl.blood`).

## Who does what
| Field | Work |
|---|---|
| `views` | Reference views, one command for pictures and times, the honest list of what still gives each view away |
| `light` | The frame: linear light throughout, smoothing over time, sharp and soft shadows, exposure, tone. Then indirect light and reflections |
| `sky` | Air and sun by physics, clouds with volume and their shadows, haze and fog with depth, stars, moon; light of the sky for everything else |
| `surfaces` | The library: scans, preparation, loading in the background, compression, mixing near and far, dirt, wetness, snow |
| `buildings` | Walls with depth, frames, sills, gutters, rooms behind glass, roofs with their clutter, wear, calmer colours; shops with goods |
| `civic` | Service buildings, industry and stations to the same standard |
| `streets` | Asphalt with patches, cracks and tracks, worn markings, kerbs, drains, paving; masts, signs, bins, benches, fences |
| `plants` | Trees with branches and leaves, hedges, flowers, grass, crops; wind; all of them from afar |
| `traffic` | Vehicles with real proportions, paint, glass, wheels, lights; people with clothes, bodies and gaits |
| `rails` | Trains, trams, ships, aircraft, tracks, catenary, cranes |
| `land` | Ground near and far, rock, beaches, fields, banks; water with waves, depth, foam and what it mirrors |

First come `views`, `light`, `sky` and `surfaces`, because all others build on them. Models can start at once: they need only agreements 2 to 4.
