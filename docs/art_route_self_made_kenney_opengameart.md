# Art Route: Self-made Atlas + Kenney + OpenGameArt

Last updated: 2026-07-04

This is the active art route after the Cozyland / Bloomseed downloads proved unreliable from the current environment.

## Route decision

Do not depend on a single itch.io package as the main art source.

Use:
- **Self-made generated pixel atlases as the primary style.**
- **Kenney Tiny Town as CC0 filler** for signs, props, utility objects, icons, and small town/building details.
- **OpenGameArt CC0 / CC-BY packages only after license review** for farm/nature gaps that are not worth drawing by hand.

Keep Cozyland / Bloomseed as optional future upgrades only if manually downloaded from the official author pages.

## Why this route

The project already has a working 32x32 pixel art generation pipeline:

```text
scripts/tools/generate_pixel_art_tiles.gd
scripts/art/pixel_art_spec.gd
assets/tiles/farm_tiles.png
assets/tiles/outdoor_tiles.png
assets/tiles/interior_tiles.png
```

This means the fastest reliable improvement is not replacing the entire art stack. It is turning the generated atlases from "placeholder" into a consistent house style.

## First visual target

The target is a warm 32x32 top-down farm-life style:
- 1 px warm dark outline for objects.
- No outline or very soft outline for ground tiles.
- Right/down shadow bias.
- Low-noise grass, readable paths, clearer water edges.
- Buildings with stronger silhouettes and warmer roofs.
- Interactive items with slightly higher contrast than terrain.

## Current external source status

| Source | Status | Role |
|---|---|---|
| Kenney Tiny Town | Downloaded, extracted, and used in generated atlas filler slots | CC0 filler props and utility art |
| Cozyland Exterior Tilesets | Not imported; official-page download timed out | Optional future source only |
| Bloomseed Free Pixel Art Asset Pack | Not imported; official-page download timed out | Optional future source only |
| OpenGameArt | Not imported yet | Candidate source for CC0 / CC-BY gaps |

## Implementation plan

### Phase 1: Generator art polish

Improve these functions in `scripts/tools/generate_pixel_art_tiles.gd`:

| Area | Functions | Goal |
|---|---|---|
| Ground | `_paint_grass_tile`, `_paint_soil_tile`, `_paint_path_tile`, transition painters | Softer base texture, better broken edges, less grid-like repetition |
| Water | `_paint_water_tile`, `_paint_sea_tile`, shoreline painters | Stronger water identity and cleaner shoreline readability |
| Nature props | `_paint_tree_tile`, `_paint_rock_tile`, forage painters | More memorable forest/beach silhouettes |
| Buildings | `_paint_house_*`, `_paint_coop_tile`, `_paint_barn_tile`, `_paint_greenhouse_*` | Stronger building identity at 1-tile and multi-tile facade levels |
| Signs / utility | `_paint_fishing_sign_tile`, `_paint_board_tile`, `_paint_chest_tile`, `_paint_sell_box_tile` | Optionally use Kenney reference / imported pixels |

Status:
- First pass completed.
- Grass, soil, paths, water, sand, trees, rocks, house pieces, animal buildings, and small utility props were polished.
- Kenney Tiny Town is now used as a fallback/import source for selected signs, fences, boxes, supply props, and crab-pot-like utility tiles.
- `farm_tiles.png` and `outdoor_tiles.png` were regenerated.
- Godot load, data regression, and UI smoke tests passed.

### Phase 2: Kenney filler sheet

Create a small contact sheet from Kenney Tiny Town:

```text
assets/third_party/kenney_tiny_town/source/Tiles/
```

Pick candidates for:
- signs
- crates / chests
- small buildings
- rocks / stones
- path / town details
- decorative props

Do not force Kenney terrain as the main farm terrain unless screenshots show it blends with the self-made style.

### Phase 3: OpenGameArt shortlist

Only consider packages that are:
- CC0 or CC-BY.
- Clearly downloadable without account / interactive payment flow.
- Compatible with top-down 16x16 or 32x32 pixel art.
- Not obviously derivative of a commercial game.

Avoid CC-BY-SA / GPL art for core atlas replacement unless the release strategy accepts copyleft obligations.

### Phase 4: Atlas regeneration and visual check

Run:

```powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
godot --headless --path . -s res://scripts/tools/data_regression_test.gd
godot --headless --path . -s res://scripts/tools/ui_smoke_test.gd
```

Then inspect farm / forest / beach / town screenshots.

## Acceptance criteria

The first pass succeeds when:
- Farm, forest, and beach look intentionally styled rather than purely placeholder.
- Ground transitions feel natural enough for daily-route play.
- Buildings and signs are readable at a glance.
- Existing gameplay tests pass.
- No external asset with uncertain license is imported.

## First-pass verification

Completed on 2026-07-04:

```powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
godot --headless --path . --quit
godot --headless --path . -s res://scripts/tools/data_regression_test.gd
godot --headless --path . -s res://scripts/tools/ui_smoke_test.gd
```

Known noise:
- `data_regression_test.gd` intentionally triggers an existing settings repair path that prints `settings.cfg Unexpected EOF`; the final result still reports `Data regression test passed.`
