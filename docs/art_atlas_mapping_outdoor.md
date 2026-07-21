# Outdoor Atlas Mapping Plan

Status: planned, waiting for third-party source archives.

Atlas target:
- File: `assets/tiles/outdoor_tiles.png`
- Script: `scripts/world/outdoor_map.gd`
- Runtime tile size: 32x32
- Atlas size: 80x1
- Strategy: keep all current atlas coordinates stable, append new transition slots at the end, and replace pixel contents slot by slot.

External source strategy:
- Cozyland Exterior Tilesets: primary source for forest, beach, water, seasonal outdoor tiles, landmarks, signs, and props.
- Bloomseed: forage-like items, small plants, and living object references.
- Kenney Tiny Town: fallback for readable signs, stones, props, and simple icons.

Scale rule:
- 16x16 source tiles should be scaled to 32x32 with nearest-neighbor.
- 2-tile landmarks should be built from adjacent 32x32 slots when possible.

## Mapping table

| Constant | Atlas coord | Current use | Preferred source | Source search terms / target art | Import notes | Priority |
|---|---:|---|---|---|---|---|
| `TILE_GRASS` | `(0,0)` | outdoor grass | Cozyland | forest/field grass | Base forest tile | P0 |
| `TILE_PATH` | `(1,0)` | outdoor path | Cozyland | dirt path / trail | Route readability | P0 |
| `TILE_WATER` | `(2,0)` | forest water | Cozyland | stream/lake water | Must work with river/lake fishing | P0 |
| `TILE_TREE` | `(3,0)` | tree | Cozyland | tree top/down single tile or cropped tree | One-slot fallback; multi-tile trees later | P0 |
| `TILE_ROCK` | `(4,0)` | rock | Cozyland/Kenney | rock / boulder | Must read as obstacle/detail | P1 |
| `TILE_SIGN` | `(5,0)` | generic sign | Cozyland/Kenney | wooden sign | Used for route markers | P1 |
| `TILE_SAND` | `(6,0)` | beach sand | Cozyland | sand base | P0 |
| `TILE_SEA` | `(7,0)` | beach sea water | Cozyland | sea water | P0 |
| `TILE_SHELL` | `(8,0)` | shell forage | Cozyland/Kenney | shell | Keep small item centered | P1 |
| `TILE_FLOWER` | `(9,0)` | flower forage/detail | Cozyland/Bloomseed | wild flower | P1 |
| `TILE_BERRY` | `(10,0)` | wild berry | Bloomseed/Cozyland | berry bush / berries | P1 |
| `TILE_MUSHROOM` | `(11,0)` | mushroom | Bloomseed/Cozyland | mushroom | P1 |
| `TILE_HERB` | `(12,0)` | herb | Bloomseed/Cozyland | herb sprig | P1 |
| `TILE_SPRING_FLOWER` | `(13,0)` | spring flower | Cozyland/Bloomseed | spring flower | P1 |
| `TILE_CHESTNUT` | `(14,0)` | chestnut | Bloomseed/custom | nut / acorn / chestnut | May need small custom edit | P2 |
| `TILE_CORAL` | `(15,0)` | coral | Cozyland/Kenney | coral / sea object | P1 |
| `TILE_DRIFTWOOD` | `(16,0)` | driftwood | Cozyland/Kenney | driftwood / log | P1 |
| `TILE_SEA_GLASS` | `(17,0)` | sea glass | custom/Kenney | blue/green glass shard | Likely custom edit | P1 |
| `TILE_GRASS_DARK` | `(18,0)` | dark forest grass | Cozyland | forest dark grass | P0 |
| `TILE_GRASS_FLOWER` | `(19,0)` | flowered grass | Cozyland | flower grass / meadow tile | Seasonal detail | P1 |
| `TILE_SHORE` | `(20,0)` | shoreline | Cozyland | water shore edge | Generic one-slot edge | P0 |
| `TILE_SEA_DEEP` | `(21,0)` | deep sea | Cozyland | deep water | P0 |
| `TILE_TIDEPOOL` | `(22,0)` | tidepool | Cozyland/custom | tidepool water / wet rock | P1 |
| `TILE_TREE_DARK` | `(23,0)` | dark tree | Cozyland | darker tree / pine | P1 |
| `TILE_OLD_STUMP_L` | `(24,0)` | old stump left | Cozyland/custom | large stump left half | 2-tile landmark | P1 |
| `TILE_OLD_STUMP_R` | `(25,0)` | old stump right | Cozyland/custom | large stump right half | 2-tile landmark | P1 |
| `TILE_OLD_TRAIL_SIGN_L` | `(26,0)` | old trail sign left | Cozyland/Kenney | old sign left half | 2-tile landmark | P2 |
| `TILE_OLD_TRAIL_SIGN_R` | `(27,0)` | old trail sign right | Cozyland/Kenney | old sign right half | 2-tile landmark | P2 |
| `TILE_FOREST_CLEARING_L` | `(28,0)` | forest clearing left | Cozyland | clearing flowers / meadow left | 2-tile landmark | P1 |
| `TILE_FOREST_CLEARING_R` | `(29,0)` | forest clearing right | Cozyland | clearing flowers / meadow right | 2-tile landmark | P1 |
| `TILE_TIDEPOOL_L` | `(30,0)` | tidepool left | Cozyland/custom | tidepool left half | 2-tile landmark | P1 |
| `TILE_TIDEPOOL_R` | `(31,0)` | tidepool right | Cozyland/custom | tidepool right half | 2-tile landmark | P1 |
| `TILE_DRIFTWOOD_PILE_L` | `(32,0)` | driftwood pile left | Cozyland/Kenney | driftwood pile left | 2-tile landmark | P2 |
| `TILE_DRIFTWOOD_PILE_R` | `(33,0)` | driftwood pile right | Cozyland/Kenney | driftwood pile right | 2-tile landmark | P2 |
| `TILE_MOUNTAIN_STELE_L` | `(34,0)` | mountain stele left | Cozyland/Kenney/custom | stone marker left | 2-tile landmark | P2 |
| `TILE_MOUNTAIN_STELE_R` | `(35,0)` | mountain stele right | Cozyland/Kenney/custom | stone marker right | 2-tile landmark | P2 |
| `TILE_LEAF_GRASS` | `(36,0)` | leafy grass | Cozyland | leaf scatter grass | Seasonal/forest transition | P1 |
| `TILE_MOSS_GRASS` | `(37,0)` | moss grass | Cozyland | mossy grass | Forest depth | P1 |
| `TILE_WET_SAND` | `(38,0)` | wet sand | Cozyland | wet sand | P0 |
| `TILE_SHELL_LINE_GROUND` | `(39,0)` | shell line ground | Cozyland | sand with shells | P1 |
| `TILE_PEBBLE_PATH` | `(40,0)` | pebble path | Cozyland/Kenney | pebble path / rocky ground | P1 |
| `TILE_ROCKY_SAND` | `(41,0)` | rocky sand | Cozyland/Kenney | sand + rocks | P1 |
| `TILE_PATH_GRASS_EDGE` | `(42,0)` | path/grass edge | Cozyland | path grass edge | P0 |
| `TILE_PATH_SAND_EDGE` | `(43,0)` | path/sand edge | Cozyland | path sand edge | P0 |
| `TILE_WATER_GRASS_EDGE` | `(44,0)` | water/grass edge | Cozyland | water grass edge | P0 |
| `TILE_WATER_SAND_EDGE` | `(45,0)` | water/sand edge | Cozyland | water sand edge | P0 |
| `TILE_WAVE_WET_SAND` | `(46,0)` | wave/wet sand | Cozyland | foam / wave edge | P0 |
| `TILE_ROCK_GRASS_EDGE` | `(47,0)` | rock/grass edge | Cozyland/Kenney | rocky grass transition | P1 |
| `TILE_ROCK_SAND_EDGE` | `(48,0)` | rock/sand edge | Cozyland/Kenney | rocky sand transition | P1 |
| `TILE_REED_WATER_EDGE` | `(49,0)` | reed water edge | Cozyland | reeds / water plants | P1 |
| `TILE_PATH_GRASS_HALF_L` | `(50,0)` | path/grass half left | Cozyland | path grass half edge | P0 |
| `TILE_PATH_GRASS_HALF_R` | `(51,0)` | path/grass half right | Cozyland | path grass half edge | P0 |
| `TILE_PATH_GRASS_CORNER` | `(52,0)` | path/grass corner | Cozyland | path grass corner | P0 |
| `TILE_WATER_GRASS_CORNER` | `(53,0)` | water/grass corner | Cozyland | water grass corner | P0 |
| `TILE_WATER_GRASS_BROKEN` | `(54,0)` | broken water/grass | Cozyland | broken shoreline | P0 |
| `TILE_WATER_SAND_HALF_L` | `(55,0)` | water/sand half | Cozyland | shoreline sand half | P0 |
| `TILE_WATER_SAND_CORNER` | `(56,0)` | water/sand corner | Cozyland | shoreline sand corner | P0 |
| `TILE_WET_SAND_BROKEN` | `(57,0)` | wet sand broken edge | Cozyland | broken wet sand | P1 |
| `TILE_DARK_GRASS_HALF_L` | `(58,0)` | dark grass half | Cozyland | dark grass edge | P1 |
| `TILE_DARK_GRASS_CORNER` | `(59,0)` | dark grass corner | Cozyland | dark grass corner | P1 |
| `TILE_ROCK_PATH_BROKEN` | `(60,0)` | rock/path broken edge | Cozyland/Kenney | rocky path broken edge | P1 |
| `TILE_ROCK_SAND_BROKEN` | `(61,0)` | rock/sand broken edge | Cozyland/Kenney | rocky sand broken edge | P1 |
| `TILE_SNOW_BARE_HALF_L` | `(62,0)` | snow/bare half | Cozyland | snow bare ground half | P1 |
| `TILE_SNOW_BARE_BROKEN` | `(63,0)` | snow/bare broken | Cozyland | broken snow edge | P1 |
| `TILE_SEA_VARIANT_A` | `(64,0)` | sea surface variant | self-made/Cozyland | sea water subtle wave variant | Breaks repeated sea stripes | P0 |
| `TILE_SEA_VARIANT_B` | `(65,0)` | sea surface variant | self-made/Cozyland | sea water alternate wave variant | Coordinate-mixed ocean surface | P0 |
| `TILE_SEA_DEEP_VARIANT_A` | `(66,0)` | deep sea variant | self-made/Cozyland | deep water subtle wave variant | Breaks repeated deep water bands | P0 |
| `TILE_SEA_DEEP_VARIANT_B` | `(67,0)` | deep sea variant | self-made/Cozyland | deep water alternate wave variant | Coordinate-mixed deep ocean | P0 |
| `TILE_DARK_GRASS_BROKEN` | `(68,0)` | broken dark grass edge | self-made/Cozyland | dark forest grass broken edge | Softens forest dark grass patches | P0 |
| `TILE_WET_SAND_HALF_R` | `(69,0)` | wet sand / water half right | self-made/Cozyland | wet sand shoreline half edge | Softens beach waterline | P0 |
| `TILE_PEBBLE_PATH_HALF` | `(70,0)` | pebble path / grass half | self-made/Kenney | rocky path half edge | Softens mountain and beach routes | P0 |
| `TILE_SNOW_BARE_CORNER` | `(71,0)` | snow / bare ground corner | self-made/Cozyland | snow edge corner | Softens winter snow-to-earth transition | P0 |
| `TILE_WATER_GRASS_HALF_L` | `(72,0)` | water/grass half left | self-made/Cozyland | shoreline side edge | Directional forest water edge | P0 |
| `TILE_WATER_GRASS_HALF_R` | `(73,0)` | water/grass half right | self-made/Cozyland | shoreline side edge | Directional forest water edge | P0 |
| `TILE_WATER_GRASS_EDGE_TOP` | `(74,0)` | water/grass top edge | self-made/Cozyland | shoreline top edge | Directional stream/lake edge | P0 |
| `TILE_WATER_SAND_EDGE_TOP` | `(75,0)` | water/sand top edge | self-made/Cozyland | beach water top edge | Directional tide edge | P0 |
| `TILE_PATH_GRASS_EDGE_TOP` | `(76,0)` | path/grass top edge | self-made/Cozyland | trail top edge | Directional forest path edge | P0 |
| `TILE_PATH_GRASS_EDGE_BOTTOM` | `(77,0)` | path/grass bottom edge | self-made/Cozyland | trail bottom edge | Directional forest path edge | P0 |
| `TILE_PATH_SAND_EDGE_TOP` | `(78,0)` | path/sand top edge | self-made/Cozyland | beach path top edge | Directional beach path edge | P0 |
| `TILE_PATH_SAND_EDGE_BOTTOM` | `(79,0)` | path/sand bottom edge | self-made/Cozyland | beach path bottom edge | Directional beach path edge | P0 |

## Next fill-in columns after download

After the source archives are placed in `assets/third_party/`, add these columns or notes:

```text
Source file:
Source rect:
Scale:
Palette adjustment:
Imported by:
Verified screenshot:
```
