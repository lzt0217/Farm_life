# Art Import Replacement Plan

Last updated: 2026-07-04

Selected route:
- Main outdoor style: self-made generated 32x32 pixel atlases.
- Filler and utility props: Kenney Tiny Town.
- Optional future sources: OpenGameArt CC0 / CC-BY packages after license review.
- Cozyland / Bloomseed are no longer blockers; keep them as optional future upgrades only if manually downloaded from official author pages.

## Why this route

The current project uses 32x32 generated atlases and several procedural overlays. The fastest safe upgrade is to keep current atlas dimensions and tile coordinates stable, then improve the generated art and selectively import CC0 filler props.

This avoids a large rewrite of:
- `scripts/world/farm_ground.gd`
- `scripts/world/outdoor_map.gd`
- `scripts/world/town_map.gd`
- `scripts/world/interior_map.gd`
- existing collision and interaction rectangles

## Import folders

Planned folders:

```text
assets/third_party/
  ATTRIBUTION.md
  cozyland_exterior/
    LICENSE_SOURCE.txt
    source/
    imported/
  bloomseed/
    LICENSE_SOURCE.txt
    source/
    imported/
  kenney_tiny_town/
    LICENSE_SOURCE.txt
    source/
    imported/
```

`source/` should preserve original selected PNGs. `imported/` should contain cropped, scaled, or repacked files used by Godot.

## Current project atlas targets

| Atlas | Size | Tile size | Main script | First-pass strategy |
|---|---:|---:|---|---|
| `assets/tiles/farm_tiles.png` | 8x9 | 32x32 | `scripts/world/farm_ground.gd` | Replace high-frequency farm terrain, crops, buildings, animal buildings, greenhouse, signs |
| `assets/tiles/outdoor_tiles.png` | 80x1 | 32x32 | `scripts/world/outdoor_map.gd` | Replace forest / beach / route landmark tiles, forage objects, and directional outdoor transition edges |
| `assets/tiles/interior_tiles.png` | 8x5 | 32x32 | `scripts/world/interior_map.gd` | Home, shop, community hall, and barn/coop interior life props |
| `assets/characters/player_placeholder.png` | actor frames | 32x48 target | `assets/characters/player_sprite_frames.tres` | Later pass: Bloomseed actor frames adapted to current frame layout |

## First replacement pass

Goal: make the farm, forest, and beach read as one cohesive pixel-art world without changing gameplay.

### Farm atlas slots

Replace these first:

| Existing slot | Current meaning | Proposed source |
|---|---|---|
| `TILE_GRASS_A`, `TILE_GRASS_B` | farm grass variants | Cozyland grass, 2 variants |
| `TILE_SOIL`, `TILE_SOIL_DARK` | soil / dirt | Cozyland dirt / farm soil |
| `TILE_PATH` | farm path | Cozyland path |
| `TILE_WATER`, `TILE_WATER_EDGE`, `TILE_WATER_GRASS_CORNER` | pond water and edge | Cozyland water / shoreline |
| `TILE_FENCE` | fence | Cozyland or Kenney fence |
| `TILE_HOUSE_WALL`, `TILE_HOUSE_ROOF`, `TILE_HOUSE_DOOR` | farmhouse exterior pieces | Cozyland building parts |
| `TILE_COOP`, `TILE_BARN` | animal buildings | Cozyland building parts; keep one-slot fallback until multi-tile facade is mapped |
| `TILE_GREENHOUSE_*` | greenhouse | Cozyland building/glass adapted to current slots |
| `TILE_PASTURE_GRASS_*` | pasture density | Cozyland grass tufts / Bloomseed pasture reference |
| `TILE_WILD_FLOWER_PATCH`, `TILE_POND_STONE` | detail props | Cozyland / Kenney props |

### Outdoor atlas slots

Replace these first:

| Area | Existing meaning | Proposed source |
|---|---|---|
| Forest ground | grass, dark grass, path, old trail | Cozyland forest / path tiles |
| Forest objects | tree, stump, rocks, bridge sign, lookout marker | Cozyland trees / landmarks, Kenney fallback |
| Forest forage | berry, mushroom, herb, spring flower, chestnut, rain mushroom | Cozyland / Bloomseed small item crops |
| Beach ground | sand, wet sand, shell line, tidepool | Cozyland beach tiles |
| Beach water | sea water / waves | Cozyland water / shoreline |
| Beach forage | shell, coral, driftwood, sea glass | Cozyland / Kenney props |
| Route rewards | old bridge herb, lookout glint, tide-end shell/glass | Cozyland props with existing overlay animation retained |

## Scale and filtering rules

Most selected packs use 16x16 art. The project target is 32x32.

Rules:
- Scale 16x16 to 32x32 using nearest-neighbor only.
- Disable filtering for imported textures.
- Disable mipmaps for pixel art.
- Keep transparent background where possible.
- Do not stretch 8x8 Kenney / Tiny Ranch style art directly into main assets unless it is intentionally used as tiny icons.

Suggested Godot import settings:

```text
Filter: Off / Nearest
Mipmaps: Off
Repeat: Disabled unless used for terrain
Compression: Lossless or VRAM uncompressed for crisp pixel art
```

## Style harmonization

Before wide replacement, make a small contact sheet with:
- 3 grass variants
- 2 dirt/path variants
- 2 water variants
- 1 tree
- 1 rock
- 1 farmhouse door/wall/roof sample
- 1 chicken/cow/NPC sample

Check:
- outline thickness
- saturation
- shadow direction
- object scale
- contrast against UI / player

If Cozyland and Bloomseed clash, keep Cozyland as terrain truth and adjust Bloomseed-derived actors with a small palette pass.

## Implementation phases

### Phase 1: Route lock and license hygiene

Deliverables:
- `assets/third_party/ATTRIBUTION.md` updated with exact license text notes for imported assets.
- Kenney Tiny Town available as CC0 filler.
- Cozyland / Bloomseed tracked as optional, not blockers.
- No uncertain third-party art imported.

Current status:
- `assets/third_party/ATTRIBUTION.md` exists.
- Package folders and `LICENSE_SOURCE.txt` notes exist.
- Kenney Tiny Town was downloaded from the official Kenney page and extracted.
- Cozyland / Bloomseed automatic download attempts timed out from the current environment; they are optional future sources only.
- Active replacement route moved to `docs/art_route_self_made_kenney_opengameart.md`.

### Phase 2: Atlas mapping sheet

Deliverables:
- `docs/art_atlas_mapping_farm.md`
- `docs/art_atlas_mapping_outdoor.md`
- One row per current tile constant, with selected source file, source rect, scale, and notes.

Current status:
- Mapping plan files exist.
- Exact source file and source rect columns should be filled after the source archives are manually downloaded into `assets/third_party/`.

### Phase 3: Repack prototype atlases

Deliverables:
- Repacked `farm_tiles.png` and `outdoor_tiles.png` prototypes.
- Original generated atlases backed up or reproducible through `scripts/tools/generate_pixel_art_tiles.gd`.
- Godot import metadata refreshed.

### Phase 4: Visual smoke pass

Deliverables:
- Headless load test.
- Screenshot pass for farm, forest, beach, town.
- Check collisions, entrances, forage visibility, route reward glints, fishing signs, and building readability.

### Phase 5: NPC / animal identity pass

Deliverables:
- Adapt Bloomseed character/animal frames.
- Replace placeholder NPC silhouettes first.
- Add simple portrait style guide before doing many faces.

## Acceptance criteria for first pass

The first pass is successful when:

- The farm, forest, and beach no longer look primarily procedural.
- Existing tests still pass.
- Tile atlas coordinates remain stable.
- No raw asset redistribution rule is violated.
- Credits / attribution text is ready.
- At least one desktop screenshot and one smaller viewport screenshot show no obvious scale mismatch.

## Useful commands

Current generated placeholder pipeline:

```powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
godot --headless --path . -s res://scripts/tools/data_regression_test.gd
godot --headless --path . -s res://scripts/tools/ui_smoke_test.gd
```

When imported art replaces generated art, keep the generator as a fallback tool, not as the final source of truth.
