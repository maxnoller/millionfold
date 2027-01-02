# Material of others

Everything else in this game was made for it. What is listed here comes from others, who have given it to everybody under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/): no rights reserved, for any purpose, without naming them. We name
them anyway. Nothing under another licence belongs in this folder.

`opening.jpg`, behind the page of the first start, is a picture of the game itself.

## Scanned surfaces, `surfaces/`

From [ambientCG](https://ambientcg.com). Its [licence page](https://docs.ambientcg.com/license/), read on 30 December 2026: "All
ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License."

`tools/surface.sh` turned each 2K JPEG package into two pictures. `NAME.jpg` is the colour at 1024 × 1024 pixels.
`NAME-relief.jpg` holds, in grey and one above the other, the slopes to the right and upwards, then roughness and openness, then the
height. When the game prepares them for the graphics card it splits the colour into its average and what differs from it, and takes
slow changes of brightness out of surfaces without a pattern (`src/scans.blood`).

The colour of `slabs` was changed by hand: the bands of the stone are gone, for from a few metres they looked like wood, and the joints
are darker. Grain, holes and the tone of each slab are as they were.

| File | Name there | Covers | What the pixels show |
|---|---|---|---|
| `asphalt` | [Asphalt033](https://ambientcg.com/a/Asphalt033) | 2.5 × 2.5 m | 2.4 mm |
| `asphalt-old` | [Asphalt020S](https://ambientcg.com/a/Asphalt020S) | 1.85 × 1.85 m | 1.8 mm |
| `brick` | [Bricks085](https://ambientcg.com/a/Bricks085) | 2.4 × 1.2 m | 2.3 × 1.2 mm; squeezed to a square |
| `slabs` | [PavingStones126A](https://ambientcg.com/a/PavingStones126A) | 3.5 × 3.5 m | 3.4 mm |
| `pavers` | [PavingStones108](https://ambientcg.com/a/PavingStones108) | 2.4 × 2.4 m | 2.3 mm |
| `setts` | [PavingStones151](https://ambientcg.com/a/PavingStones151) | 5.4 × 5.4 m | 5.3 mm |
| `clinker` | [PavingStones118](https://ambientcg.com/a/PavingStones118) | 1.75 × 1.75 m | 1.7 mm |
| `plaster` | [Plaster001](https://ambientcg.com/a/Plaster001) | 2.0 × 2.0 m (estimated) | 2.0 mm |
| `plaster-old` | [Plaster005](https://ambientcg.com/a/Plaster005) | 2.5 × 2.5 m (estimated) | 2.4 mm |
| `concrete` | [Concrete046](https://ambientcg.com/a/Concrete046) | 2.4 × 2.4 m | 2.3 mm |
| `boards` | [Planks023A](https://ambientcg.com/a/Planks023A) | 1.7 × 1.7 m (estimated) | 1.7 mm |
| `tiles` | [RoofingTiles014A](https://ambientcg.com/a/RoofingTiles014A) | 2.9 × 2.9 m, laid as 3.5 × 3.5 m | 3.4 mm |
| `slate` | [RoofingTiles003](https://ambientcg.com/a/RoofingTiles003) | 3.0 × 3.0 m (estimated) | 2.9 mm |
| `grass` | [Grass004](https://ambientcg.com/a/Grass004) | 1.4 × 1.4 m | 1.4 mm |
| `earth` | [Ground048](https://ambientcg.com/a/Ground048) | 1.4 × 1.4 m | 1.4 mm |
| `sand` | [Ground054](https://ambientcg.com/a/Ground054) | 3.5 × 3.5 m | 3.4 mm |
| `gravel` | [Gravel033](https://ambientcg.com/a/Gravel033) | 2.0 × 2.0 m | 2.0 mm |

Before a scan goes in, somebody looks at it at full size: no brands, no readable text, no shadows of a sun in the colour.
