# Feature checklist

What a player expects from a modern city-builder, and how to tell whether Millionfold has it. State of the research: 29 December 2026. Written against commit `e890f0c`.

## How to read this

- **Test** is what must be seen in Millionfold before the box is ticked. ☐ is open; replace it with ☑ once the test has passed.
- **Priority**: *core* means a player would call the game unfinished within the first hours; *important* means they would miss it in a longer game; *extra* means nice to have.
- **Basis** says where the ability comes from. `S1` and so on are the sources at the end, where the reference game is described as having it. `J` means that no source I read shows it, and I added it by judgement.
- **Verified**: that the sources describe these abilities. I read the pages; I did not play the reference game.
- **Judgement**: every priority, ranking, test, number in a test, and suggestion. None is taken from another game.
- **Covered by** means that the agent's written brief asks for it, read on 29 December 2026. It does not mean that it is built or works. *GAP* means that no brief asks for it; *part* names agents whose brief touches it.
- The **reference machine** in the tests is the one named in the graphics brief: a GTX 1080 at 1600x900, with 12 threads.
- Paid and branded content is left out. Where only a paid expansion of the reference game has something, the entry says so.

| | Core | Important | Extra | Total |
|---|---|---|---|---|
| Gaps | 5 | 25 | 14 | 44 |
| Covered | 39 | 43 | 5 | 87 |
| All | 44 | 68 | 19 | 131 |

## 1. Gaps, ranked by how much a player would miss them

| | Area | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|---|
| ☐ G1 | Interface | operate every system from the game window: transit lines, districts and policies, loans, unlock tree, terraforming, saves, scenarios and guide, mods, photo mode | A system exists in the code but no button, panel or shortcut leads to it. | From a new city, with mouse and keyboard only, one scripted run opens each of these panels, issues one command in each, and the state changes. `ui-shot` saves one picture of each. | core | GAP; part: app and interface (tables only; its brief forbids stubs) | J |
| ☐ G2 | Feedback | ask why: open any mood, demand, land value, building level or profit and see the causes with their amounts | A number falls and the player can only guess. | For 100 random residents and 100 random buildings, the listed causes add up to the shown value. Closing the only clinic changes the health cause of its neighbours within one day. | core | GAP; part: tutorial, scenarios, languages (advisor), app and interface (inspectors) | [S12](#s12), [S6](#s6), [S36](#s36) |
| ☐ G3 | Region, graphics | see rail tracks, stations, trains, trams, ships, aircraft, harbours, airports and pylons in the world | Lines carry passengers in the statistics, but nothing moves on the map. | Build one link of each type and save a picture of each. The vehicle is on its track, lane or runway, and moves between two frames. | core | GAP; part: rail, harbours, airports, grids (positions only), street life (boats, buses) | [S3](#s3), [S7](#s7) |
| ☐ G4 | Interface, graphics | switch to an underground view showing tunnels, metro lines, pipes and cables | Tunnels and metro cannot be checked, joined or removed after building. | Build a tunnel, a metro line and a water main under a street. In this view all three are visible and selectable; in the normal view none covers the street. | core | GAP | [S3](#s3), [S7](#s7) |
| ☐ G5 | Roads | change what a street carries without rebuilding it: bus lane, tram track, cycle lane, trees, wide pavement, noise wall | Every street of one kind is alike, and a bus line cannot be protected from jams. | Add a bus lane to a jammed street: bus time falls, car capacity falls. Add a noise wall: noise behind it falls. Buildings and zones on the street stay. | core | GAP; part: curved roads and lots (upgrades), traffic and city transit (bus and tram lines) | [S1](#s1) |
| ☐ G6 | Services | extend a service building with add-ons for capacity, vehicles or cleaner running | The only answer to a full school is another school. | Add a wing to a full school: places, running cost and staff rise by the shown amounts, the model changes, and removing it reverses all of this. | important | GAP | [S6](#s6), [S18](#s18), [S35](#s35) |
| ☐ G7 | Zoning | see useful overlays while building: suitability when zoning, reach when placing a service, expected output for wind and water plants | The player places blind and learns of the mistake days later. | Holding a clinic shows its reach before the click. The predicted number of people reached equals the number after placing. | important | GAP; part: app and interface (footprint preview, overlays) | [S4](#s4), [S7](#s7) |
| ☐ G8 | Roads | control turns: ban a turn, assign lanes to directions, add or remove a crossing | One bad junction blocks a district and the player has no tool for it. | Ban a left turn: no trip and no visible car uses it, and trips are re-routed. Removing a crossing sends walkers to the next one. | important | GAP; part: traffic and city transit (junction control), road meshes (crossings, arrows) | [S1](#s1) |
| ☐ G9 | Roads | build footpaths, streets for walkers only and footbridges | Parks and waterfronts have no way in, and walkers must follow every road. | Join two dead ends by a path: walking trips between them get shorter, some car trips become walks, and people are visible on the path. | important | GAP; part: curved roads and lots (geometry), traffic and city transit (walking as a mode) | [S1](#s1), [S5](#s5) |
| ☐ G10 | Zoning | zone by brush and by filling a block as well as by rectangle, change a zone directly, and clear with the other mouse button | Zoning a curved district takes hundreds of drags. | Fill zones all free lots of a block with one click and stops at roads. The other button clears the same set. | important | GAP; part: app and interface (rectangle), curved roads and lots (zones on lots) | [S4](#s4) |
| ☐ G11 | Zoning | zone mixed blocks (shops below homes), terraced houses and low-cost flats | Centres look and work like separate estates. | A mixed building holds residents and jobs at once, meets both demands, and its shop customers can walk down from upstairs. | important | GAP; part: city life, services, weather (housing choice) | [S4](#s4) |
| ☐ G12 | Services | move a service building, or switch it off for a while | One wrong click costs the full price, and an unneeded plant keeps costing money. | Moving keeps add-ons and staff and charges the shown fee. Switched off, the building gives no service and costs less; switched on, it recovers. | important | GAP | [S6](#s6), [S18](#s18), [S36](#s36) |
| ☐ G13 | Progression | buy land in pieces, seeing price, buildable area and resources first | The whole map is open at once, so expansion is no decision. | Building outside owned land is refused with that reason. Buying a piece charges the shown price and the refusal goes away. | important | GAP | [S8](#s8), [S19](#s19) |
| ☐ G14 | Traffic feedback | click a road, building or vehicle and see where its traffic comes from and goes to | The player sees a jam but not whose trips cause it. | For a clicked road, the trips drawn add up to the flow shown for that road. | important | GAP; part: traffic and city transit (flows, one sampled route) | [S20](#s20) |
| ☐ G15 | Graphics | see disasters happen: rising water, storm damage, collapsed buildings | A flood is a line of text. | During a scripted flood, pictures an hour apart show the water edge moving, and every building reported as damaged looks damaged. | important | GAP; part: city life, services, weather (rules), architecture (burnt and derelict states), graphics (rain, snow, smoke) | [S9](#s9) |
| ☐ G16 | Roads | give cyclists their own lanes, paths and parking | Cycling is a line in a chart that the player cannot influence. | Build a cycle path along a jammed road: the share of cycling between its ends rises and car flow falls. | important | GAP; part: traffic and city transit (cycling as a mode), street life (cyclists) | [S23](#s23), [S24](#s24) |
| ☐ G17 | Traffic | build car parks and garages, set their price, and see how full they are | Parking pressure rises and the player can only watch. | With a full centre, a new garage fills up and the time spent looking for a space falls. A higher price moves trips to transit. | important | GAP; part: traffic and city transit (parking pressure), economy, districts, progression (parking fees) | [S1](#s1), [S2](#s2) |
| ☐ G18 | Services | keep roads in repair, and clear snow and accidents, from depots | Roads never age and winter costs nothing. | Without a depot, road condition and speed fall over a year. With one they hold. Snow slows roads until a plough has passed. | important | GAP; part: city life, services, weather (snow on roads), traffic and city transit (accidents) | [S1](#s1), [S2](#s2), [S9](#s9) |
| ☐ G19 | Power | choose between power sources with real trade-offs: fuel deliveries, river dams, ground heat, waste burning, nuclear | Three plants cover the whole game. | Stopping deliveries to a fuel plant cuts its output after the stock runs out. Dam output follows river flow. | important | GAP; part: city life, services, weather (wind, sun, storage), rail, harbours, airports, grids (grid) | [S7](#s7), [S5](#s5) |
| ☐ G20 | Decoration | place benches, fences, hedges, paved areas and rows of trees freely | Corners between buildings stay bare, and players who build for looks have nothing to do. | Place a row of trees along a curve with chosen spacing, a fence around a plot and a paved polygon. All survive save and load, and one undo removes each. | important | GAP; part: saves, terraforming, maps, undo, sound (planting), architecture (gardens on lots) | [S20](#s20), [S32](#s32) |
| ☐ G21 | Interface | read street and district names on the map, and rename streets, buildings and residents | Nobody can say where a problem is. | Names appear at suitable zoom without overlapping. A renamed street shows its new name in messages and after loading. | important | GAP; part: tutorial, scenarios, languages (name generators), economy, districts, progression (district names) | [S4](#s4), [S6](#s6), [S31](#s31) |
| ☐ G22 | Feedback | follow several residents and read their life story | People are dots without a past. | Follow a child: school, first job, move and family appear with dates, and each entry matches the state on that day. | important | GAP; part: app and interface (follow), economy, districts, progression (messages) | [S12](#s12) |
| ☐ G23 | Setup | choose how hard the game is, with free money and other sandbox rules apart from it | Beginners go broke and experts are bored. | The same scripted play ends with clearly different balances on each level. Saves keep the level. | important | GAP; part: economy, districts, progression (everything unlocked), tutorial, scenarios, languages (scenarios) | [S21](#s21) |
| ☐ G24 | Interface | change any key, and set mouse speed and direction | Keyboards other than QWERTY and left-handed players are shut out. | Move the camera keys on a German layout, restart, and they work. A key used twice gives a warning. | important | GAP; part: app and interface (key list) | [S15](#s15) |
| ☐ G25 | Interface | search the building menu, and look up any system in a built-in handbook | The player remembers a building but not its tab. | Typing three letters lists the matching tools and one press picks the first. Every building, zone and overlay has a handbook page. | important | GAP; part: app and interface (help), tutorial, scenarios, languages (texts, advisor) | [S15](#s15), [S32](#s32) |
| ☐ G26 | Interface | set window size, full screen, picture quality and a frame limit | The game runs badly and nothing can be done about it. | Each quality step lowers the measured frame time, and changes apply without a restart. | important | GAP; part: app and interface (settings menu), photo mode, time lapse, map editor (quality levels) | [S27](#s27) |
| ☐ G27 | Accessibility | read every overlay without telling red from green, and scale the interface | Good and bad look the same to some players. | Simulated for the three common kinds of colour blindness, the ends of each scale differ clearly. Text scales from 80 to 200 percent without clipping. | important | GAP; part: app and interface (readable up to 1440 lines), tutorial, scenarios, languages (sharp text) | J |
| ☐ G28 | Environment | reckon with ground pollution, groundwater stocks and smoke that drifts with the wind | It does not matter where industry stands. | With steady west wind, smoke is higher east of a plant than west. Pumping more than flows in lowers a groundwater stock; polluted ground spoils it. | important | GAP; part: city life, services, weather (sewage, water pollution, wind) | [S5](#s5), [S7](#s7) |
| ☐ G29 | Traffic | let residents call taxis | Late trips and arrivals without a car have no answer. | With a depot, trips without a car or transit are served up to its capacity, and waiting time is shown. | important | GAP | [S3](#s3) |
| ☐ G30 | Roads | drop ready-made interchanges, roundabouts of several sizes and turning circles onto the network | A motorway junction takes half an hour of fiddly work. | Place an interchange where two motorways cross: all directions are connected, and the preview shows the price and any refusal. | important | GAP; part: curved roads and lots (joints), traffic and city transit and road meshes (roundabouts) | [S1](#s1), [S20](#s20) |
| ☐ G31 | City life | see who has no home, and help them | Poverty has no face and no remedy. | Raise rents far above wages: the count of homeless people rises and their places are shown. Cheap homes and a welfare office lower it. | extra | GAP; part: city life, services, weather (rent), economy, districts, progression (rent support) | [S10](#s10), [S5](#s5), [S21](#s21) |
| ☐ G32 | Services | limit a service building to chosen districts | Fire engines cross the city while the next street burns. | A station limited to one district answers no call outside it, and an unlimited one still does. | extra | GAP; part: economy, districts, progression (districts), city life, services, weather (service vehicles) | [S6](#s6), [S32](#s32) |
| ☐ G33 | Services | call in ambulances, fire engines and refuse lorries from neighbouring towns for a fee | A small town without a fire station simply burns. | With the contract on, calls are answered slowly and charged. Off, they are not answered. | extra | GAP; part: rail, harbours, airports, grids (contracts for power, water, waste) | [S6](#s6), [S17](#s17) |
| ☐ G34 | Architecture | choose the building style for a district or a zone | The three families are mixed by chance. | Two districts with different styles grow buildings only from their own family. | extra | GAP; part: architecture (three families by seed) | [S4](#s4), [S8](#s8) |
| ☐ G35 | Transit | run passenger ferries inside the city | The river is only an obstacle. | A ferry between two banks far from a bridge attracts riders and shortens their trips. | extra | GAP; part: rail, harbours, airports, grids (harbours, shipping lanes), traffic and city transit (lines) | [S3](#s3), [S25](#s25) |
| ☐ G36 | Decoration | recolour buildings, vehicles and lines | Every city has the same palette. | Set a colour on a building: it stays after loading and after the building is upgraded. | extra | GAP; part: traffic and city transit (line colours) | [S26](#s26), [S32](#s32) |
| ☐ G37 | Terrain | paint the ground: sand, rock, soil, grass | Beaches and quarries cannot be shaped by hand. | A painted strip is visible, survives save and load, and is undone in one step. | extra | GAP; part: saves, terraforming, maps, undo, sound (shape and trees) | [S28](#s28), [S29](#s29) |
| ☐ G38 | Terrain | line the water with embankment walls, promenades and piers | City shores are muddy slopes. | A promenade follows the shoreline, holds its height, and people walk on it. | extra | GAP; part: rail, harbours, airports, grids (harbour quays), road meshes (retaining walls) | [S22](#s22) |
| ☐ G39 | Interface | switch contour lines, zones and district borders on and off while building | Slopes are guesswork, or borders hide the view. | Each switch works in every tool and is remembered. | extra | GAP; part: app and interface (overlays), curved roads and lots (guide lines) | [S29](#s29), [S32](#s32) |
| ☐ G40 | Traffic | see through traffic between neighbours use the city's roads | The motorway is empty until the city fills it. | On an empty map the motorway carries cars. A shorter route between two edges draws some of them. | extra | GAP; part: traffic and city transit (outside connections), rail, harbours, airports, grids (neighbours) | [S2](#s2) |
| ☐ G41 | Sound | choose between kinds of music, and hear the news when something serious happens | The same music plays for hours, and a disaster is silent. | Two choices differ measurably in tempo and instruments. A disaster lowers the music and plays a signal. | extra | GAP; part: saves, terraforming, maps, undo, sound (score by time of day) | [S13](#s13) |
| ☐ G42 | Sharing | give a city, map or mod to a friend as one file | Players mail folders around. | Export and import on a second data directory gives the same city. A missing mod is named. | extra | GAP; part: saves, terraforming, maps, undo, sound (saves), mods (folders), photo mode, time lapse, map editor (height maps) | [S16](#s16) |
| ☐ G43 | Setup | choose traffic on the left when starting a city | Players from many countries drive on the wrong side. | With the setting on, no visible car is on the right-hand side, and roundabouts turn the other way. | extra | GAP | [S8](#s8) |
| ☐ G44 | Interface | play with a game controller | Players on a sofa cannot join. | A town of 100 residents can be founded with a controller alone. | extra | GAP | [S15](#s15) |

### Suggestions for the gaps

1. **G1, interface:** One integration task after the merges: a panel per system, wired to the functions the other agents report.
2. **G2, feedback:** Let each formula return its terms (a small fixed array), and print them in the inspectors.
3. **G3, region, graphics:** Give meshes and drawing to street life or road meshes once positions exist.
4. **G4, interface, graphics:** A view flag that fades the ground and draws below-ground segments as flat ribbons.
5. **G5, roads:** One defaulted bit set per side on `Segment`, read by routing, noise and meshes.
6. **G6, services:** A bit set per building and a table of add-ons per kind.
7. **G7, zoning:** Reuse the overlays, computed once with the building under the pointer added.
8. **G8, roads:** A mask of allowed turns per arm, read by the routing graph and street life. A free lane editor is only announced for the reference game ([S33](#s33)).
9. **G9, roads:** Add a path kind to the network with walking speed and no cars.
10. **G10, zoning:** Flood fill over neighbouring lots, using the spatial index.
11. **G11, zoning:** Add zones at the end of `Zone`, and a second capacity on `Building`.
12. **G12, services:** A flag for `off`, and a move command built from remove and place with one undo step.
13. **G13, progression:** One byte per square of about 1 km. Keep the edge reachable so outside links stay possible.
14. **G14, traffic feedback:** On request, rerun the last assignment for the destinations that use the edge.
15. **G15, graphics:** Draw the simulated flood depth as water. The visuals are my extension; the source describes the effects.
16. **G16, roads:** Follows from road options and footpaths; add a comfort bonus for separate paths.
17. **G17, traffic:** A building kind with spaces, joined to the nearest node.
18. **G18, services:** A condition value per segment that falls with flow and snow, and rises with depot capacity in reach.
19. **G19, power:** Start with one fuelled plant and waste burning, since goods and garbage already have amounts.
20. **G20, decoration:** One list of small items with position, turn and tint, drawn as instances.
21. **G21, interface:** Labels along the curve of the longest segment, and a small table of changed names. Better street names are among the most requested features ([S31](#s31)).
22. **G22, feedback:** Log events only for followed residents, at most a few dozen.
23. **G23, setup:** Three sets of a few factors. `World.unlimited` exists already.
24. **G24, interface:** An action table instead of fixed key checks, saved with the settings.
25. **G25, interface:** The text table already has keys: add one longer text per item and a filter.
26. **G26, interface:** Four presets over shadow size, draw distance, crowd size and effects. The source mentions quality settings matched to the hardware; window size, full screen and frame limit are my judgement.
27. **G27, accessibility:** Scales that change in brightness as well as hue, and one scale factor in the interface code.
28. **G28, environment:** A wind offset in the `spread` step, and one coarse grid for groundwater.
29. **G29, traffic:** One more mode with a fleet limit; no lines needed.
30. **G30, roads:** Stamps made of ordinary segments, checked by the same preview code.
31. **G31, city life:** A state for households without a home, counted and shown.
32. **G32, services:** A district list of up to four per building.
33. **G33, services:** Reuse the contracts, with a long response time.
34. **G34, architecture:** A family number per district, passed to the choice function.
35. **G35, transit:** Let a transit line use a water link. Harbour lines within a city are in the base game; small ferries are in a paid expansion.
36. **G36, decoration:** The instance format has a tint: store the changed ones.
37. **G37, terrain:** One byte per tile, blended in the terrain shader.
38. **G38, terrain:** A path or road option with a wall on the water side.
39. **G39, interface:** Contour lines need only a few lines in the terrain shader.
40. **G40, traffic:** A few fixed trips per day between edge nodes.
41. **G41, sound:** A second set of parameters for the generator, and a signal tied to the notices.
42. **G42, sharing:** One export command. No online service needed.
43. **G43, setup:** Mirror at the edges: meshes, street life and turn costs. Note that `Segment` says traffic keeps right.
44. **G44, interface:** Read Linux input events and map them to the action table. Do this last.

## 2. Covered by an agent

### Roads

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F1 | draw straight roads, curves and long chains, with length, slope and price shown before the click | Roads only run along a grid. | The preview succeeds exactly when the command does, over 10,000 random attempts. | core | curved roads and lots | [S1](#s1) |
| ☐ F2 | snap to roads, right angles, tangents and guide lines, and switch each kind off | Roads almost meet but do not join. | Ending near a road within the snap distance always creates one joint; with snapping off it never does. | core | curved roads and lots | [S1](#s1) |
| ☐ F3 | cross existing roads and get a working junction | Crossing roads are refused, or cars drive through each other. | Drawing across three roads makes three joints, and trips can turn at each. | core | curved roads and lots | [S1](#s1) |
| ☐ F4 | lay a street grid at any angle, and parallel roads at a chosen distance | Every block is laid by hand. | Three clicks give a closed grid with no overlapping lots. A parallel pair keeps its distance through a curve. | important | curved roads and lots | [S1](#s1) |
| ☐ F5 | replace a road by another kind, one-way roads and uneven lane counts included, and reverse its direction | A busier street means demolishing the block. | Upgrading keeps the buildings that still fit, charges the difference and changes capacity on the same day. | core | curved roads and lots; traffic and city transit | [S1](#s1), [S20](#s20), [S32](#s32) |
| ☐ F6 | build bridges, tunnels, cuttings and stacked roads | Rivers and hills end the city. | A road over a river and over another road keeps clearance, and cars, buses and people use it at deck height. | core | curved roads and lots; road meshes | [S1](#s1) |
| ☐ F7 | see clean junctions, markings, crossings, signs and lamps | Junctions show gaps, flicker or overlapping lines. | Pictures of junctions with three to six arms at odd angles show no holes and no flicker at three distances. | core | road meshes | [S1](#s1), [S32](#s32) |
| ☐ F8 | build on lots that follow curved roads | Curved streets leave gaps or overlapping houses. | No two lots overlap after 1,000 random edits, and houses face their road. | core | curved roads and lots | [S1](#s1), [S4](#s4) |

### Zoning and buildings

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F9 | zone homes, shops, industry and offices at several densities and watch them grow | Nothing grows, or everything looks alike. | Each zone type grows within ten days when wanted and served. Buildings face a road. | core | city life, services, weather; app and interface | [S4](#s4) |
| ☐ F10 | read demand for each zone type and act on it | The player does not know what to zone next. | Adding jobs raises demand for homes; adding empty homes lowers it. | core | city life, services, weather; economy, districts, progression; app and interface | [S4](#s4), [S17](#s17) |
| ☐ F11 | see buildings improve or decay through five levels as conditions change | A rich and a poor street look the same. | Good services raise levels within a year. Cutting power leads to abandoned buildings, and repair brings people back. | core | city life, services, weather; architecture | [S4](#s4), [S18](#s18) |
| ☐ F12 | see many different buildings, with gardens, yards and car parks | The same house stands ten times in a row. | In a street of 40 houses no design is used more than four times, and no two neighbours match. | important | architecture | [S4](#s4) |
| ☐ F13 | unlock and place special landmarks with a local or citywide effect | There is nothing to look forward to. | Each landmark names its condition and effect, and the effect can be measured before and after. | important | economy, districts, progression; architecture | [S4](#s4) |

### Traffic

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F14 | watch residents choose between walking, cycling, car and transit by time, cost and comfort | Everyone drives whatever the player builds. | A fast line beside a jammed road takes riders; doubling its fare loses some. | core | traffic and city transit | [S2](#s2) |
| ☐ F15 | see cars keep lanes, overtake, queue, give way and park, near the camera | Cars slide through each other or jump. | In 10,000 steps with 20,000 vehicles there is no overlap, and none leaves the road. | core | street life | [S2](#s2) |
| ☐ F16 | set junctions to signals, stop signs, give way or roundabout, or leave them automatic | Junction problems cannot be solved. | Changing the control changes delay in the direction the panel predicted. | core | traffic and city transit; road meshes | [S1](#s1), [S2](#s2) |
| ☐ F17 | view flow and volume for the city and for one road | The player cannot find the bottleneck. | The five worst roads in the overlay are the five with the highest delay in the data. | core | traffic and city transit; app and interface | [S2](#s2) |
| ☐ F18 | meet accidents that block a lane until help arrives | Nothing ever goes wrong on the road. | An accident lowers capacity until cleared, and emergency vehicles reach it sooner on a clear road. | important | traffic and city transit; street life | [S2](#s2) |
| ☐ F19 | see emergency vehicles given way to | A fire engine waits in the queue like a van. | On a busy two-lane street, a fire engine gets through faster than a normal car at the same time. | important | street life | [S2](#s2) |
| ☐ F20 | depend on lorries that bring goods to shops, works and the map edge | Industry has no effect on traffic. | Tonnes sent equal tonnes received plus tonnes on the way, each day. | core | traffic and city transit; economy, districts, progression | [S2](#s2), [S10](#s10) |

### City transit

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F21 | draw bus, tram, metro and train lines stop by stop, steer the route, and extend or remove them | Transit is a circle around a depot. | Create, bend, extend and remove a line of each type. Refusals name a reason and a place. | core | traffic and city transit | [S3](#s3) |
| ☐ F22 | set vehicles, fare, colour and running hours for each line | Every line behaves the same. | More vehicles shorten waiting; a night-only line carries nobody by day. | important | traffic and city transit | [S3](#s3), [S32](#s32) |
| ☐ F23 | compare riders, load, cost and income of all lines in one list | The player cannot see which line loses money. | The figures of all lines add up to the transit lines in the budget. | important | traffic and city transit; app and interface | [S3](#s3) |
| ☐ F24 | see people wait, board and get off at stops | Vehicles drive past empty stops. | At a busy stop, people waiting on screen and in the data agree. | important | street life; traffic and city transit | [S3](#s3) |

### Region

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F25 | connect to neighbouring towns by road, rail, water and air | The city is alone in the world. | Each connection type carries people and goods in both directions, up to its capacity. | core | rail, harbours, airports, grids; traffic and city transit | [S3](#s3), [S8](#s8) |
| ☐ F26 | lay railways with stations and freight yards, and run trains safely | Trains pass through each other. | With 50 trains for 30 days, no two are in one block and every train arrives. | important | rail, harbours, airports, grids | [S3](#s3) |
| ☐ F27 | build harbours and airports with their own space, noise and traffic | Large cities have no large projects. | An airport raises tourist arrivals and noise along its runway, and creates road traffic to it. | important | rail, harbours, airports, grids | [S3](#s3) |
| ☐ F28 | buy and sell power, water and waste treatment with neighbours | A shortage at night cannot be bridged. | During a shortage, imports cover the difference up to line capacity, and the ledger shows the price. | important | rail, harbours, airports, grids; economy, districts, progression | [S6](#s6), [S7](#s7) |

### Power, water and waste

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F29 | supply power and water along streets, with separate lines and pipes for long distances | Every pipe is laid by hand, or supply is magic. | Cutting the only link to a district blacks out exactly that district. | core | city life, services, weather; rail, harbours, airports, grids | [S7](#s7) |
| ☐ F30 | find overloaded lines and relieve them | A blackout has no visible cause. | Overload one line: the overlay names it, and a second line ends the outage. | important | rail, harbours, airports, grids; app and interface | [S7](#s7) |
| ☐ F31 | plan for wind, sun, cold and heat, with storage for bad hours | Weather does not matter to power. | On a calm night solar and wind give almost nothing, and storage bridges it if large enough. | important | city life, services, weather | [S7](#s7), [S9](#s9) |
| ☐ F32 | treat sewage, or pay for letting it into the river | Water problems do not exist. | A pump downstream of an outfall makes people ill; one upstream does not. | important | city life, services, weather | [S5](#s5), [S7](#s7) |
| ☐ F33 | collect, bury, burn and recycle garbage | Garbage is a number that never hurts. | Without collection garbage piles up and lowers health and mood. Amounts made, stored and removed balance. | core | city life, services, weather | [S5](#s5) |

### Services

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F34 | provide clinics and hospitals with limited beds and ambulances | One hospital serves everyone. | When beds are full, waiting grows and recovery slows; a new hospital reverses it. | core | city life, services, weather | [S5](#s5), [S12](#s12) |
| ☐ F35 | provide schools with limited places, and jobs that ask for education | Education is decoration. | Without places in secondary school, firms with skilled jobs run short of staff years later. | core | city life, services, weather | [S5](#s5), [S12](#s12) |
| ☐ F36 | fight crime with police presence and response | Safety never changes. | Removing police raises crime around the old station within weeks, and mood follows. | important | city life, services, weather | [S5](#s5), [S12](#s12) |
| ☐ F37 | fight fires that spread, in buildings and forests | Fires go out by themselves. | A fire with the road cut off spreads; with a road it is put out in fewer hours. | core | city life, services, weather | [S5](#s5), [S9](#s9) |
| ☐ F38 | care for the dead | Deaths have no effect. | Full cemeteries lead to a notice and lower health, and a new one resolves it. | important | city life, services, weather | [S5](#s5) |
| ☐ F39 | provide mail and telephone and data cover | City services end at the basics. | Mood and firm output rise in newly covered streets and nowhere else. | extra | city life, services, weather | [S5](#s5) |
| ☐ F40 | build parks, squares and sports grounds that people visit, depending on weather | Parks are empty lawns. | On a warm Sunday a park has visitors in the data and on screen; in rain fewer. | important | city life, services, weather; street life | [S5](#s5), [S9](#s9), [S32](#s32) |

### Residents

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F41 | click a resident and see home, work, age, health, mood and today's trip | The city is empty scenery. | For 100 random residents, home, job and trip agree with the buildings' own lists. | core | app and interface; city life, services, weather | [S12](#s12) |
| ☐ F42 | see families, singles, students and pensioners choose homes they can afford | Everyone moves into the first free flat. | After a rent rise, low earners move to denser housing before they leave the city. | important | city life, services, weather | [S4](#s4), [S12](#s12) |
| ☐ F43 | follow a visible person or car to its true destination | The person clicked disappears round the corner. | A followed commuter arrives at their own workplace, and the camera keeps up. | important | street life; photo mode, time lapse, map editor | [S12](#s12), [S14](#s14) |
| ☐ F44 | attract tourists who sleep in hotels and visit sights | Nobody ever visits. | A landmark raises visitor numbers, hotel use and shop income. | important | city life, services, weather; rail, harbours, airports, grids | [S5](#s5), [S12](#s12) |
| ☐ F45 | read short messages from residents and firms about true events | Messages repeat, or contradict the city. | Every message in a year can be traced to a state on that day, and opens the right place. | important | economy, districts, progression | [S12](#s12), [S36](#s36) |

### Economy

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F46 | set taxes by sector and by group, and watch people and firms react | Taxes are free money. | Raising one tax lowers demand of that group only, within a season. | core | economy, districts, progression | [S10](#s10) |
| ☐ F47 | see every income and cost in a budget that adds up, with history | Money comes and goes without explanation. | For 1,000 days, the sum of ledger lines equals the change in the balance, to the last unit. | core | economy, districts, progression; app and interface | [S10](#s10) |
| ☐ F48 | set the budget of each service and see quality follow | Saving has no price. | At half budget, capacity and response fall by the amount shown beforehand. | important | economy, districts, progression | [S6](#s6), [S10](#s10) |
| ☐ F49 | set fees for power, water, transit and parking | Use cannot be steered. | A higher water fee lowers use and mood, and raises income up to a point. | important | economy, districts, progression | [S6](#s6) |
| ☐ F50 | borrow, repay early, and face real trouble when broke | Debt has no meaning. | Interest follows the shown rate, and a city that stays in debt reaches the warning and then the rescue. | core | economy, districts, progression | [S10](#s10), [S17](#s17) |
| ☐ F51 | build production chains from raw material to shop, with imports for what is missing | Industry is one grey box. | Closing the only farm empties local food stocks and raises imports. Goods balance every day. | important | economy, districts, progression | [S10](#s10) |
| ☐ F52 | mark areas for farming, forestry, mining and drilling on natural deposits | Resources on the map have no use. | Output depends on the deposit under the area, and mines run dry. | important | economy, districts, progression | [S10](#s10) |
| ☐ F53 | see firms grow, shrink and fail for clear reasons | All shops live for ever. | A shop without customers closes within a year, and its panel named the reason before. | important | economy, districts, progression | [S10](#s10) |

### Districts and progression

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F54 | draw and name districts, and read their figures | The city cannot be divided. | The figures of all districts and of the rest add up to those of the city. | important | economy, districts, progression | [S6](#s6) |
| ☐ F55 | set policies for one district or for the city, each with an effect and a price | Policies are words. | For each policy, two runs with the same seed differ in the promised direction, and the cost is in the ledger. | important | economy, districts, progression | [S6](#s6), [S32](#s32) |
| ☐ F56 | rise through ranks by growing and by building well | There is no sense of progress. | A sensible scripted city passes the first ranks in the first hour. Building and demolishing in a loop earns nothing. | core | economy, districts, progression | [S11](#s11), [S37](#s37) |
| ☐ F57 | spend points in an unlock tree, in the player's own order, or unlock everything | Every city unlocks the same things at the same time. | Two scripts reach metro first and airport first. With everything unlocked, nothing is locked. | important | economy, districts, progression | [S11](#s11) |
| ☐ F58 | play scenarios with goals and earn achievements | After the first city there is no reason to start another. | Each scenario can be won and lost by a script. | extra | tutorial, scenarios, languages | J |

### Terrain, maps and weather

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F59 | raise, lower, level, smooth and slope land, with brush size and strength | The city must take the land as it is. | Each brush changes only tiles inside its circle, and land under buildings stays. | core | saves, terraforming, maps, undo, sound | [S5](#s5), [S26](#s26) |
| ☐ F60 | plant and clear trees that grow | Forests are painted on. | Trees planted young are taller after some years and lower noise beside a road. | important | saves, terraforming, maps, undo, sound; graphics | [S5](#s5), [S20](#s20) |
| ☐ F61 | see water fill, flow and flood in keeping with the ground | Digging a canal gives a dry ditch. | A channel dug to the river fills; a dam lowers the water below it. Water does not appear or vanish except at sources and edges. | important | saves, terraforming, maps, undo, sound; city life, services, weather | [S7](#s7) |
| ☐ F62 | start on several different maps, with a preview, resources and connections listed | Every city begins in the same valley. | Every map passes the same check: buildable land, fresh water and a road to the edge. | core | saves, terraforming, maps, undo, sound | [S8](#s8) |
| ☐ F63 | build on a map about 16 km across | A big city hits the wall. | A city can touch all four edges, and all tests pass with 1,024 tiles a side. | core | scale | [S8](#s8), [S34](#s34) |
| ☐ F64 | live through day, night and four seasons with rain and snow | Time passes only in the date. | Pictures at four hours and in four seasons differ clearly, and winter raises power use. | important | city life, services, weather; graphics | [S9](#s9) |
| ☐ F65 | face disasters with warning, shelters and rebuilding, or switch them off | Nothing tests the city. | With warning and shelters fewer people are hurt than without. Switched off, none happens in ten years. | important | city life, services, weather | [S5](#s5), [S9](#s9) |

### Graphics and street life

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F66 | fly from the whole city down to street level smoothly | Close views are empty or far views flicker. | A flight from high to street level shows no popping larger than a few pixels between frames. | core | graphics; photo mode, time lapse, map editor | [S27](#s27), [S36](#s36) |
| ☐ F67 | see a lit city at night | Night is black or grey. | At midnight streets, windows and headlights are readable in the picture without overlays. | important | graphics; architecture | [S9](#s9) |
| ☐ F68 | see people, dogs, birds and boats going about the city | The city looks abandoned. | Crowds follow the hour: more people outside shops at noon than at four in the morning. | important | street life | [S12](#s12), [S35](#s35) |
| ☐ F69 | see construction, fire, smoke and dereliction on buildings | Buildings pop up finished. | For each state, the picture and the inspector agree. | important | graphics; architecture | [S4](#s4), [S9](#s9) |

### Interface and guidance

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F70 | pause, choose from three speeds, and build while paused | Planning is a race. | At every speed a day has the same result. All build tools work while paused. | core | app and interface | [S9](#s9) |
| ☐ F71 | place, inspect and demolish with a preview, a price and a plain reason for refusal | Clicks do nothing and say nothing. | Every refusal in the code shows a text in both languages, at the pointer. | core | app and interface; tutorial, scenarios, languages | [S1](#s1) |
| ☐ F72 | paint the map with overlays that have a legend | Problems stay hidden. | Each overlay has a legend with units, and the value under the pointer equals the data. | core | app and interface; graphics | [S2](#s2), [S7](#s7) |
| ☐ F73 | read charts of the city over time | The player cannot tell better from worse. | Any figure can be shown over the last month, year and whole game, and agrees with the budget. | important | app and interface; photo mode, time lapse, map editor | [S21](#s21) |
| ☐ F74 | get notices with a reason and a place, which go when the problem goes | Icons blink for ever, or too late. | Cut and restore power: the notice appears within a day, jumps to the place, and disappears within a day. | core | city life, services, weather; app and interface | [S9](#s9), [S32](#s32) |
| ☐ F75 | learn by building a first town, with hints when stuck, and skip any of it | New players give up in ten minutes. | A script that does only what the guide says reaches 100 residents and a positive budget. | core | tutorial, scenarios, languages | [S15](#s15) |
| ☐ F76 | ask an advisor for the most pressing problems and their remedies | Help is a wall of text. | In five broken test cities, the first advice names the true fault, and following it helps. | important | tutorial, scenarios, languages | [S15](#s15) |
| ☐ F77 | play in English or German | Half the texts are missing or mixed. | No key is missing in either language, and no German text is cut off at 1280x720. | important | tutorial, scenarios, languages | [S42](#s42) |

### Saves, undo and sound

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F78 | save, load and continue exactly, with automatic saves | An evening's work is lost. | A run saved and loaded halfway ends with the same state as one that ran through. Killing the game while saving leaves the old save intact. | core | saves, terraforming, maps, undo, sound | [S26](#s26) |
| ☐ F79 | undo and redo building, zoning, demolition and terrain | One slip costs a district. | Random commands followed by the same number of undos give back map and money. | core | saves, terraforming, maps, undo, sound | J (terrain undo is only announced for the reference game, [S33](#s33)) |
| ☐ F80 | hear the city change with place, height, hour and weather, over music that fits | Silence, or a loop. | Recorded to a file, the street, forest, rain and night differ in spectrum, and nothing clips. | important | saves, terraforming, maps, undo, sound | [S13](#s13) |

### Studio, editor and mods

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F81 | take pictures with free camera, lens, light, weather and hour settings | Players cannot show their city. | A picture larger than the window has no seams, and the city is unchanged afterwards. | important | photo mode, time lapse, map editor | [S14](#s14) |
| ☐ F82 | make camera flights from key positions | No films of the city. | The path passes through each key at its time and never goes below ground. | extra | photo mode, time lapse, map editor | [S14](#s14) |
| ☐ F83 | replay the city's growth | The story of the city is lost. | The last frame of the replay equals the present map. | extra | photo mode, time lapse, map editor | J |
| ☐ F84 | make maps with rivers, resources, trees, climate and connections | The maps run out. | An edited map loads as a new city, and an unplayable one is refused with the reason. | important | photo mode, time lapse, map editor | [S16](#s16) |
| ☐ F85 | add buildings, rules and scripts, and switch each off | The game ends with what we ship. | A broken mod names file and line and never stops the game. A save lists the mods it needs. | important | mods | [S16](#s16), [S29](#s29) |

### Scale

| | The player can … | It is missing when … | Test | Priority | Covered by | Basis |
|---|---|---|---|---|---|---|
| ☐ F86 | grow past 1,000,000 residents without a fixed limit on people or vehicles | The city stops, or the game does. | A well-run city holds 1,000,000 for a year; a generated one with 3,000,000 passes the same checks. | core | scale; city life, services, weather | [S2](#s2) |
| ☐ F87 | measure how the game runs on their machine | Nobody can say whether an update helped. | One command prints time per phase and the slowest frames, and compares them with an earlier run. | extra | scale | [S27](#s27) |

## 3. Common complaints, and how Millionfold shows it avoids them

*Who says so* tells how strong the evidence is: *developers* means that they acknowledge it in a post or patch note; *reviews* are launch reviews from 2023; *players* are forum posts or a summary of them. Several of these have since been improved in the reference game. I found no measured data for its newest version.

| | Area | Complaint | Who says so | Test for Millionfold | Owner |
|---|---|---|---|---|---|
| ☐ P1 | Performance | The picture gets slow as the city grows, even on strong computers. | reviews, players ([S35](#s35), [S36](#s36), [S38](#s38)) | On the reference machine at 1600x900, a flight over a city of 1,000,000 has 95 percent of frames under 16.7 ms and none over 33 ms. | graphics; scale |
| ☐ P2 | Performance | Short freezes while playing and while placing large things. | reviews ([S36](#s36), [S35](#s35)) | During 10 minutes at top speed with random building, no frame exceeds 50 ms. The simulation takes at most 4 ms of a frame. | scale; app and interface |
| ☐ P3 | Performance | Game time crawls in large cities: players report slowing from about 150,000 to 200,000 residents and near standstill close to a million. | players ([S39](#s39), [S38](#s38)) | A day at top speed at 1,000,000 residents takes at most 1.25 times as long as at 10,000. | scale; traffic and city transit; city life, services, weather |
| ☐ P4 | Performance | Too much detail is drawn for things too small to see. | developers ([S27](#s27)) | At full zoom-out, triangles per frame stay under a fixed budget (proposal: 5 million) whatever the size of the city. | graphics; architecture; road meshes |
| ☐ P5 | Performance | Long waits when starting and loading. | players ([S38](#s38)) | From start to a running city of 1,000,000 in under 10 seconds. | saves, terraforming, maps, undo, sound |
| ☐ P6 | Stability | Crashes destroy hours of play. | reviews, players ([S37](#s37), [S38](#s38)) | A soak test of 1,000 days with random commands has no trap. After a forced kill, at most one autosave interval is lost. | scale; saves, terraforming, maps, undo, sound |
| ☐ P7 | Stability | Cities crash on loading when an add-on or a piece of content is missing. | patch notes ([S21](#s21), [S23](#s23)) | Saves of every released version load in the newest one. A save with a missing mod loads with placeholders and names it. | saves, terraforming, maps, undo, sound; mods |
| ☐ P8 | Traffic | Drivers crowd into one route or change lanes at the last moment, and turn round in odd places. | developers, players ([S26](#s26), [S38](#s38), [S31](#s31)) | On a road with two equal lanes, the busier one carries at most 60 percent. Lane changes end before the stop line. No U-turns except at dead ends. | street life; traffic and city transit |
| ☐ P9 | Traffic | Jams cannot be solved, because the player has no means or no information. | players, developers ([S38](#s38), [S33](#s33)) | In five prepared jams, one player action found through the overlays lowers delay by at least 30 percent. | traffic and city transit; app and interface |
| ☐ P10 | Traffic | People cross the whole city for a small errand. | developers ([S28](#s28)) | Median shopping trip under 15 minutes when shops are near. A new shop nearby shortens trips within a week. | traffic and city transit |
| ☐ P11 | Traffic | Vehicles vanish when the game cannot cope with a junction. | patch notes ([S21](#s21)) | Trips made equal trips arrived plus stranded, every day, and the stranded are shown with a place. No visible vehicle disappears within view. | traffic and city transit; street life |
| ☐ P12 | Traffic | Far too many walkers or cyclists clog the streets after a change. | developers ([S23](#s23), [S26](#s26)) | The share of each mode stays within a set band in the standard test city. A change outside it fails the check. | traffic and city transit; scale |
| ☐ P13 | Economy | Money is no challenge: hidden help keeps a badly run city alive. | developers, players, reviews ([S17](#s17), [S40](#s40), [S36](#s36)) | A city built without regard to cost goes broke within two years on normal difficulty. Every income line names who pays it. | economy, districts, progression |
| ☐ P14 | Economy | Income jumps from plus to minus without a reason. | reviews, players ([S36](#s36), [S38](#s38)) | In a city left alone, the monthly result changes by less than 5 percent from month to month. Larger changes name their main cause. | economy, districts, progression |
| ☐ P15 | Economy | Production chains run somewhere, but nothing the player does seems to matter to them. | players, developers ([S41](#s41), [S30](#s30)) | Closing one supplier visibly affects its buyers within 30 days, and the buyer's panel names the supplier. | economy, districts, progression; app and interface |
| ☐ P16 | Economy | No direct say over what is produced, stored or imported. | developers ([S30](#s30), [S31](#s31)) | A district or city setting favours one kind of goods, and its local share rises within a year. | economy, districts, progression |
| ☐ P17 | Economy | The unlocks run out early, and progress can be bought by building and demolishing. | reviews ([S35](#s35), [S37](#s37)) | The last unlock is not reached before 200,000 residents in normal play. A loop of building and demolishing earns no experience. | economy, districts, progression |
| ☐ P18 | Feedback | Warnings are wrong or never go, such as missing customers in a full shop. | reviews, developers ([S36](#s36), [S32](#s32)) | Over a year, every notice shown is true in the data that day, and is gone within a day after its cause. | city life, services, weather; economy, districts, progression; app and interface |
| ☐ P19 | Feedback | It is unclear which problem matters and what causes it. | reviews, players ([S36](#s36), [S41](#s41)) | The test of G2. In addition, a new player in a broken city finds the cause in under a minute (needs a person to test). | GAP G2; part: tutorial, scenarios, languages |
| ☐ P20 | Feedback | Resident messages repeat the same complaint endlessly. | reviews ([S36](#s36)) | No sentence appears twice within 30 days, and one cause gives at most one message a week. | economy, districts, progression |
| ☐ P21 | City life | Deaths come in waves and flood the services. | developers, patch notes ([S26](#s26), [S32](#s32)) | In a city founded all at once, the worst month has at most twice the average deaths over 100 years. Newcomers arrive with mixed ages. | city life, services, weather |
| ☐ P22 | City life | Parks, schools and fire engines show no life. | reviews ([S35](#s35), [S37](#s37)) | At a school at noon, in a park on Sunday and at a fire, people or crews are visible, and their number follows the data. | street life; architecture |
| ☐ P23 | City life | Families cannot pay the rent in ordinary houses, and warnings cover the map. | developers ([S18](#s18), [S17](#s17)) | In a balanced town, under 5 percent of households report high rent, and the notice names rent and income. | city life, services, weather |
| ☐ P24 | Building | Terrain tools ruin a site and cannot be taken back. | developers ([S26](#s26), [S33](#s33)) | The weakest setting moves ground by at most 0.1 m a second. One undo restores the whole stroke. | saves, terraforming, maps, undo, sound |
| ☐ P25 | Building | Building land beside curved roads is ragged and changes when a road is touched. | players, developers ([S31](#s31)) | An edit changes only lots that touch the edited segment. All other zones and buildings stay. | curved roads and lots |

## 4. Announced for the reference game, not there yet

The developers name these for 2027 ([S33](#s33)): stairs for walkers, toll booths, a lane connection tool, changeable traffic signs, better street names, undo for terrain, usable beaches, and more control over industry areas. Millionfold already plans terrain undo. The lane tool and street names are in G8 and G21; the others are not in the counts above.

## 5. Limits of this research

- The publisher's own website refused automated access, so I read the same official posts through Steam's public news feed.
- Steam's review feed gave no data either. Complaints therefore rest on launch reviews, forum threads, one machine-made summary from May 2025, and the developers' own posts.
- Figures for slow cities in P3 are single players' reports on different computers, not measurements.
- Feature posts from 2023 describe the plan at launch. Where a later post changed something, I used the later one if I found it.

## Sources

- <a id="s1"></a>**S1** [Developer diary: road tools](https://steamcommunity.com/games/949230/announcements/detail/3684554265889672545)
- <a id="s2"></a>**S2** [Developer diary: traffic](https://steamcommunity.com/games/949230/announcements/detail/3677800134957533092)
- <a id="s3"></a>**S3** [Developer diary: public and cargo transport](https://steamcommunity.com/games/949230/announcements/detail/3677800134979241506)
- <a id="s4"></a>**S4** [Developer diary: zones and special buildings](https://steamcommunity.com/games/949230/announcements/detail/3677800134979274435)
- <a id="s5"></a>**S5** [Developer diary: city services, part 1](https://steamcommunity.com/games/949230/announcements/detail/3659786371370692089)
- <a id="s6"></a>**S6** [Developer diary: city services, part 2 (add-ons, budgets, districts, policies)](https://steamcommunity.com/games/949230/announcements/detail/3659786371370721909)
- <a id="s7"></a>**S7** [Developer diary: electricity and water](https://steamcommunity.com/games/949230/announcements/detail/3659786371370994890)
- <a id="s8"></a>**S8** [Developer diary: maps and themes](https://steamcommunity.com/games/949230/announcements/detail/3659786371371136994)
- <a id="s9"></a>**S9** [Developer diary: climate and seasons](https://steamcommunity.com/games/949230/announcements/detail/3659786371371226780)
- <a id="s10"></a>**S10** [Developer diary: economy and production](https://steamcommunity.com/games/949230/announcements/detail/3659789541073568604)
- <a id="s11"></a>**S11** [Developer diary: progression](https://steamcommunity.com/games/949230/announcements/detail/3651909511306155324)
- <a id="s12"></a>**S12** [Developer diary: residents and their lives](https://steamcommunity.com/games/949230/announcements/detail/3654161945397660913)
- <a id="s13"></a>**S13** [Developer diary: sound and music](https://steamcommunity.com/games/949230/announcements/detail/3654161945397995332)
- <a id="s14"></a>**S14** [Developer diary: camera and photo mode](https://steamcommunity.com/games/949230/announcements/detail/3654161945416149829)
- <a id="s15"></a>**S15** [Developer diary: tutorials and advisor](https://steamcommunity.com/games/949230/announcements/detail/5613232311159921568)
- <a id="s16"></a>**S16** [Developer diary: editor](https://steamcommunity.com/games/949230/announcements/detail/5613232311156312523)
- <a id="s17"></a>**S17** [Economy rework, part 1 (2024)](https://steamcommunity.com/games/949230/announcements/detail/4145079671516362278)
- <a id="s18"></a>**S18** [Economy rework, part 2 (2024)](https://steamcommunity.com/games/949230/announcements/detail/4145079671516384053)
- <a id="s19"></a>**S19** [Running costs of land explained (2024)](https://steamcommunity.com/games/949230/announcements/detail/4244161399596475557)
- <a id="s20"></a>**S20** [Decoration and traffic-route update (December 2024)](https://steamcommunity.com/games/949230/announcements/detail/526455131140522004)
- <a id="s21"></a>**S21** [Difficulty and homelessness update (March 2025)](https://steamcommunity.com/games/949230/announcements/detail/604150552688854682)
- <a id="s22"></a>**S22** [Embankments and piers update (June 2025)](https://steamcommunity.com/games/949230/announcements/detail/542233572484844259)
- <a id="s23"></a>**S23** [Bicycle update, patch notes (November 2025)](https://steamcommunity.com/games/949230/announcements/detail/633446704518004756)
- <a id="s24"></a>**S24** [Bicycle update, developer diary](https://steamcommunity.com/games/949230/announcements/detail/617683715185706060)
- <a id="s25"></a>**S25** [Patch notes of October 2025 (free and paid parts listed apart)](https://steamcommunity.com/games/949230/announcements/detail/524231866419513833)
- <a id="s26"></a>**S26** [Developers on upcoming gameplay fixes (February 2026)](https://steamcommunity.com/games/949230/announcements/detail/527619816105705525)
- <a id="s27"></a>**S27** [Developers on performance (April 2026)](https://steamcommunity.com/games/949230/announcements/detail/532128384944178048)
- <a id="s28"></a>**S28** [Developers on terrain and long trips (June 2026)](https://steamcommunity.com/games/949230/announcements/detail/699893179027030812)
- <a id="s29"></a>**S29** [Patch notes of June 2026](https://steamcommunity.com/games/949230/announcements/detail/699893179027031260)
- <a id="s30"></a>**S30** [Developers on simulation control (September 2026)](https://steamcommunity.com/games/949230/announcements/detail/679633956871602945)
- <a id="s31"></a>**S31** [Official questions and answers (September 2026)](https://steamcommunity.com/games/949230/announcements/detail/686390624621953040)
- <a id="s32"></a>**S32** [Patch notes of December 2026, free part](https://steamcommunity.com/games/949230/announcements/detail/704412002724873323)
- <a id="s33"></a>**S33** [Developers' review of 2026 and plans for 2027](https://steamcommunity.com/games/949230/announcements/detail/430820323235987560)
- <a id="s34"></a>**S34** [Encyclopedic overview](https://en.wikipedia.org/wiki/Cities:_Skylines_II)
- <a id="s35"></a>**S35** [Review, PC Gamer (launch, 2023)](https://www.pcgamer.com/cities-skylines-2-review/)
- <a id="s36"></a>**S36** [Review, GamesRadar (launch, 2023)](https://www.gamesradar.com/cities-skylines-2-review/)
- <a id="s37"></a>**S37** [Review, Wccftech (launch, 2023)](https://wccftech.com/review/cities-skylines-ii-simcity-curse/)
- <a id="s38"></a>**S38** [Machine summary of player reviews, VaporLens (May 2025)](https://vaporlens.app/app/949230/cities_skylines_ii)
- <a id="s39"></a>**S39** [Player thread on city size and speed](https://steamcommunity.com/app/949230/discussions/0/3951406749574441422)
- <a id="s40"></a>**S40** [Player thread on missing consequences](https://steamcommunity.com/app/949230/discussions/0/3937895063004476637/)
- <a id="s41"></a>**S41** [Report on critics among well-known players, GamesRadar (2024)](https://www.gamesradar.com/frustrations-with-cities-skylines-2-are-starting-to-boil-over-among-city-builder-fans-and-content-creators-alike-its-insulting-to-have-a-game-release-that-way/)
- <a id="s42"></a>**S42** [Developers on modding tools and languages (August 2026)](https://steamcommunity.com/games/949230/announcements/detail/704401852199862743)
