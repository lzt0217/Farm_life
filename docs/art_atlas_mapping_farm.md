# Farm Atlas Mapping Plan

Status: planned, waiting for third-party source archives.

Atlas target:
- File: `assets/tiles/farm_tiles.png`
- Script: `scripts/world/farm_ground.gd`
- Runtime tile size: 32x32
- Atlas size: 8x9
- Strategy: keep all current atlas coordinates stable and replace pixel contents slot by slot.

External source strategy:
- Cozyland Exterior Tilesets: primary source for terrain, water, buildings, greenhouse, fences, and farm props.
- Bloomseed: crops, pasture details, animal-adjacent props, and tool/living references.
- Kenney Tiny Town: fallback for signs, crates, simple utility props, and small icons.

Scale rule:
- 16x16 source tiles should be scaled to 32x32 with nearest-neighbor.
- If a building is larger than 1 tile, crop or simplify into the current one-slot fallback first; multi-tile facades remain a later pass.

## Mapping table

| Constant | Atlas coord | Current use | Preferred source | Source search terms / target art | Import notes | Priority |
|---|---:|---|---|---|---|---|
| `TILE_GRASS_A` | `(0,0)` | farm grass variant A | Cozyland | spring/summer grass base tile | Use as main grass; 2x scale | P0 |
| `TILE_GRASS_B` | `(1,0)` | farm grass variant B | Cozyland | grass with small detail / alternate grass | Keep subtle, not noisy | P0 |
| `TILE_SOIL` | `(2,0)` | soil / dirt | Cozyland or Bloomseed | farm dirt / soil tile | Match tilled dirt palette | P0 |
| `TILE_SOIL_DARK` | `(3,0)` | darker soil | Cozyland or Bloomseed | darker dirt / compact soil | Slightly darker than `TILE_SOIL` | P0 |
| `TILE_PATH` | `(4,0)` | farm path | Cozyland | dirt path / village path | Must read clearly on grass | P0 |
| `TILE_WATER` | `(5,0)` | pond water | Cozyland | pond / lake water center | Keep existing water animation overlays compatible | P0 |
| `TILE_WATER_EDGE` | `(6,0)` | pond edge | Cozyland | grass-water shoreline edge | Use most generic edge direction for one-slot fallback | P0 |
| `TILE_TILLED` | `(0,1)` | tilled crop soil | Bloomseed or Cozyland | tilled dirt, dry | Must remain distinct from plain soil | P0 |
| `TILE_WATERED` | `(1,1)` | watered crop soil | Bloomseed or Cozyland | watered tilled dirt | Darker/wetter than `TILE_TILLED` | P0 |
| `TILE_FENCE` | `(2,1)` | fence | Cozyland or Kenney | wooden fence segment | Readable as collision object | P1 |
| `TILE_HOUSE_WALL` | `(3,1)` | farmhouse wall | Cozyland | house wall / wooden wall | One-tile building facade fallback | P1 |
| `TILE_HOUSE_ROOF` | `(4,1)` | farmhouse roof | Cozyland | roof tile | Must work on occlusion layer | P1 |
| `TILE_HOUSE_DOOR` | `(5,1)` | farmhouse door | Cozyland | front door | Keep high contrast entrance cue | P1 |
| `TILE_SELL_BOX` | `(6,1)` | shipping bin / utility box | Kenney or Cozyland | crate / shipping box | Small prop readability | P1 |
| `TILE_SEED_SHOP` | `(7,1)` | seed shop marker | Cozyland or Kenney | shop sign / seed crate | Later can become multi-tile shop facade | P1 |
| `TILE_SLEEP` | `(0,2)` | sleep / bed marker | Kenney or generated fallback | bed / home marker | Interior pass may replace later | P3 |
| `TILE_TURNIP_CROP_0` | `(1,2)` | turnip stage 0 | Bloomseed | sprout / crop stage 0 | Keep 4-stage crop silhouette | P2 |
| `TILE_TURNIP_CROP_1` | `(2,2)` | turnip stage 1 | Bloomseed | turnip crop stage 1 | 2x scale and center | P2 |
| `TILE_TURNIP_CROP_2` | `(3,2)` | turnip stage 2 | Bloomseed | turnip crop stage 2 | 2x scale and center | P2 |
| `TILE_TURNIP_CROP_3` | `(4,2)` | turnip mature | Bloomseed | turnip mature crop | Mature stage must pop | P2 |
| `TILE_WITHERED_CROP` | `(5,2)` | withered crop | Bloomseed or Cozyland | dead crop / dry plant | Use low saturation | P2 |
| `TILE_MINE_ENTRANCE` | `(6,2)` | mine entrance marker | Cozyland or Kenney | cave entrance / dark doorway | Must remain readable as route entry | P2 |
| `TILE_CRAFT_WOOD_FENCE` | `(0,3)` | craft icon: fence | Kenney | fence icon / small fence | Could reuse `TILE_FENCE` art | P3 |
| `TILE_CRAFT_STONE_PATH` | `(1,3)` | craft icon: stone path | Cozyland/Kenney | stone path icon | Ensure icon distinct from terrain path | P3 |
| `TILE_CRAFT_SIMPLE_CHEST` | `(2,3)` | craft icon: chest | Kenney or Bloomseed | chest / crate | Bloomseed has chests/crates | P2 |
| `TILE_CRAFT_FIBER_DECOR` | `(3,3)` | craft icon: decor | Cozyland/Bloomseed | plant fiber / decor tuft | Low priority | P3 |
| `TILE_BULLETIN_BOARD` | `(4,3)` | bulletin board | Kenney or Cozyland | notice board | Keep yellow paper contrast | P1 |
| `TILE_BULLETIN_BOARD_DONE` | `(5,3)` | completed bulletin board | Kenney or Cozyland | notice board with check/light | Add subtle completed marker | P1 |
| `TILE_FERTILIZED` | `(6,3)` | fertilizer overlay | Bloomseed/generated | soil with fertilizer flecks | Must not hide crop | P3 |
| `TILE_QUALITY_FERTILIZED` | `(7,3)` | quality fertilizer overlay | Bloomseed/generated | soil with better fertilizer flecks | Gold/blue accent okay | P3 |
| `TILE_POTATO_CROP_0` | `(0,4)` | potato stage 0 | Bloomseed | sprout / potato stage 0 | 4-stage crop fallback if exact potato missing | P2 |
| `TILE_POTATO_CROP_1` | `(1,4)` | potato stage 1 | Bloomseed | potato crop stage 1 |  | P2 |
| `TILE_POTATO_CROP_2` | `(2,4)` | potato stage 2 | Bloomseed | potato crop stage 2 |  | P2 |
| `TILE_POTATO_CROP_3` | `(3,4)` | potato mature | Bloomseed | potato mature crop |  | P2 |
| `TILE_STRAWBERRY_CROP_0` | `(4,4)` | strawberry stage 0 | Bloomseed | berry crop stage 0 |  | P2 |
| `TILE_STRAWBERRY_CROP_1` | `(5,4)` | strawberry stage 1 | Bloomseed | berry crop stage 1 |  | P2 |
| `TILE_STRAWBERRY_CROP_2` | `(6,4)` | strawberry stage 2 | Bloomseed | berry crop stage 2 |  | P2 |
| `TILE_STRAWBERRY_CROP_3` | `(7,4)` | strawberry mature | Bloomseed | berry crop mature | Red berries should be readable | P2 |
| `TILE_MINE_SUPPLY_CRATE` | `(0,5)` | mine supply crate / building prop | Bloomseed or Kenney | crate/barrel supply prop | Bloomseed lists crates/barrels | P2 |
| `TILE_MINE_WORKER` | `(1,5)` | mine worker icon | Bloomseed | small character / worker marker | Later replace with NPC sprite, not tile | P3 |
| `TILE_COOP` | `(2,5)` | coop marker | Cozyland | chicken coop / small barn part | One-tile fallback until multi-tile facade | P1 |
| `TILE_BARN` | `(3,5)` | barn marker | Cozyland | barn / stable part | One-tile fallback until multi-tile facade | P1 |
| `TILE_PASTURE_GRASS_LIGHT` | `(4,5)` | pasture grass light | Cozyland/Bloomseed | grass tuft light density | Keep animal food readability | P1 |
| `TILE_PASTURE_GRASS_MEDIUM` | `(5,5)` | pasture grass medium | Cozyland/Bloomseed | grass tuft medium density |  | P1 |
| `TILE_PASTURE_GRASS_DENSE` | `(6,5)` | pasture grass dense | Cozyland/Bloomseed | grass tuft dense |  | P1 |
| `TILE_FISHING_SIGN` | `(7,5)` | fishing sign | Cozyland or Kenney | wooden sign / fish sign | Reused on farm/town | P1 |
| `TILE_CRAB_POT` | `(0,6)` | crab pot | Kenney/Cozyland or custom | basket/trap/crab pot | Needs water readability | P1 |
| `TILE_GREENHOUSE_MARKER` | `(1,6)` | greenhouse marker | Cozyland | greenhouse sign / glass marker | Later use multi-tile greenhouse facade | P1 |
| `TILE_GREENHOUSE_GLASS` | `(2,6)` | greenhouse glass | Cozyland | glass pane / greenhouse wall | Bright reflection, transparent blue-green | P1 |
| `TILE_GREENHOUSE_DOOR` | `(3,6)` | greenhouse door | Cozyland | greenhouse door | Strong entrance cue | P1 |
| `TILE_GREENHOUSE_SPRINKLER` | `(4,6)` | greenhouse sprinkler | Kenney/custom | sprinkler / irrigation object | Could remain generated initially | P3 |
| `TILE_GREENHOUSE_DECOR` | `(5,6)` | greenhouse decor | Cozyland/Bloomseed | potted plant / vine | P2 |
| `TILE_WILD_FLOWER_PATCH` | `(6,6)` | flower patch | Cozyland | flower clump | Supports seasonal feel | P1 |
| `TILE_POND_STONE` | `(7,6)` | pond stone | Cozyland/Kenney | shoreline rock | P1 |
| `TILE_STARFRUIT_CROP_0` | `(0,7)` | starfruit stage 0 | Bloomseed/custom | rare crop stage 0 | May need custom recolor | P2 |
| `TILE_STARFRUIT_CROP_1` | `(1,7)` | starfruit stage 1 | Bloomseed/custom | rare crop stage 1 |  | P2 |
| `TILE_STARFRUIT_CROP_2` | `(2,7)` | starfruit stage 2 | Bloomseed/custom | rare crop stage 2 |  | P2 |
| `TILE_STARFRUIT_CROP_3` | `(3,7)` | starfruit mature | Bloomseed/custom | yellow star-like fruit crop | Likely custom edit | P2 |
| `TILE_PATH_GRASS_HALF` | `(4,7)` | path/grass half transition | Cozyland | path grass edge | Use most common horizontal/vertical edge | P0 |
| `TILE_PATH_GRASS_CORNER` | `(5,7)` | path/grass corner | Cozyland | path grass corner | P0 |
| `TILE_SOIL_GRASS_BROKEN` | `(6,7)` | soil/grass broken edge | Cozyland | broken dirt-to-grass edge | P0 |
| `TILE_SNOW_BARE_EDGE` | `(7,7)` | snow/bare edge | Cozyland | snow edge / winter bare ground | P1 |
| `TILE_WATER_GRASS_CORNER` | `(0,8)` | water/grass corner | Cozyland | water grass corner | P0 |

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

