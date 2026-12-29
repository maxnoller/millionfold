# The first hour in the map editor

Played by mouse alone, by somebody who had never opened the editor and looked nothing up. `src/ui_shot_first.blood` plays
the same hour again and takes the pictures: `./millionfold ui-shot PREFIX 1280 720 first-start,first-form,… en --hidden`.

## What happened

1. **Start screen, “Map editor”.** A form asks for a kind of land. I leave it as it is and press “Begin the map”.
2. **Hills.** “Raise land” is already in hand. I hold the button and draw a range on each side of where I want my river.
3. **Water, “Draw a river”.** Its line says “Drag from its spring to the water”, so I do. The river is there when I let go.
4. **Resources.** Soil along the river, ore further off. A map of what lies in the ground appears by itself.
5. **Roads, “Road out of the map”.** An orange line shows where the highway would run and how long it is. One click builds it.
6. **Climate, “Rainy coast”.** The sliders follow, and a sentence says what summers and winters will be like.
7. **“Save the map”.** I type “Brook” and press “Keep the map”.
8. **Menu, “To the start screen”, “New city”.** Brook stands in the list below the maps of the game, with a picture and with
   words on how hard it is. I choose it and found a city. The highway, the ore and the climate are there.

It works without a manual from the first click to the first street.

## The worst three stumbling stones

1. **My river looked dammed up every few hundred metres.** The land was right, the picture was not: from far away the ground
   was drawn with corners 128 m apart, and a river of 96 m fell between them. This was so for every narrow river in the game.
   Patches with a bank in them now keep fine corners from any distance (`terrain.select`, `Land.shores`).
2. **I could not raise a hill.** The brush was made for building sites in a city: a long stroke on a map of 16 km lifted the
   ground by three metres. The editor now begins with a brush of 1,440 m and goes up to 5 km. So broad a brush lifts more, and
   it leaves rivers and lakes their beds: the first version of it dammed my river, which then ran over half the map.
3. **My lake stayed a dry hollow.** Water only comes from the sea and over the edge of the map, which nobody can know. A lake
   that no water reaches now gets a small stream to the nearest water. “Fill lakes by a stream” on the same page turns that off.

## Smaller ones

- The line below “Farm soil” was cut off; it is shorter now.
- Painted ground shone through snow with hard edges; it now lies under it.
- Resources can be painted under water, where nobody can dig for them. The map of resources shows it, but nothing says so.
- After “Road out of the map” has built its road, its orange line stays under the pointer for the next one.
