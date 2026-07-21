# World Visual Review - 2026-07-04

Scope: first in-game screenshot pass for the new self-made + Kenney-supported tiles in farm, town, forest, and beach maps.

Screenshots:
- `farm_core_spring.png`
- `farm_pond_buildings_spring.png`
- `town_square_spring.png`
- `town_pond_tackle_spring.png`
- `forest_bridge_spring.png`
- `forest_old_trail_spring.png`
- `forest_lookout_spring.png`
- `beach_tidepool_spring.png`
- `beach_tide_end_spring.png`

## Overall Readability

The new tiles are readable at actual game scale. Grass, dirt, sand, rocks, signs, small props, and forage icons now have clearer pixel texture than the previous procedural placeholder look. Kenney supplement props work best on signs, tackle-stall objects, crates, barrels, and small utility objects.

## Farm

Strengths:
- Field, pond, paths, rocks, trees, coops, and barn all read clearly.
- The larger farmhouse scale works as a map anchor.

Issues:
- Large tilled fields repeat too visibly.
- The farmhouse wall is still a broad flat color block. Roof, windows, porch, wall shadow, and base details need more personality.
- Pond and shore tiles are readable, but long straight edges still feel grid-like.

## Town

Strengths:
- Multi-tile town buildings are much stronger than single-tile markers.
- The tackle stall reads well because small props give it a clear identity.

Issues:
- Buildings feel placed on top of a grass carpet. They need foundations, shadows, doorstep paths, planters, fences, lamps, and ground-wear transitions.
- NPC silhouettes are readable, but their visual detail is now behind the improved building and prop layer.
- The town map is smaller than the 1280x720 capture viewport, so screenshots show gray outside-map margins.

## Forest

Strengths:
- Forest paths, river edges, dark grass, rocks, landmark route points, and reward hints are readable.
- Route memory points are starting to work: bridge, old trail, fork, lookout.

Issues:
- Trees still read as small repeated icons instead of a layered forest canopy.
- Several route signs rely on large text labels. They are clear, but they feel more like UI labels than environmental landmarks.
- Two forest captures overlap heavily; future screenshot passes should use more separated camera points.

## Beach

Strengths:
- Sand, wet sand, tidepool, shell line, driftwood, and tide-end reward point are easy to identify.
- The beach has the clearest area identity of this pass.

Issues:
- Ocean surface lines repeat too mechanically in still screenshots.
- Shoreline transitions are good enough for play readability, but still need broken/irregular variants for a more natural look.

## Recommendation

Next priority: building exterior and surrounding environment pass.

Do this before another broad ground-edge pass:
- Add stronger identity details to farmhouse, town shops, community hall, animal buildings, greenhouse, and tackle stall.
- Add building foundations, contact shadows, porch steps, flowerbeds, fence joins, barrels, crates, signposts, lamps, and worn ground tiles.
- Improve tree scale and canopy variation near forest landmarks.

After that, do a focused terrain-edge pass:
- Add irregular tilled-field variants.
- Add broken pond/shore corners.
- Add more sand-to-wet-sand and wave edge variation.
- Reduce repeated ocean stripe rhythm.

Run note: `world_visual_regression.gd` needs a real rendering backend. Use `godot --path . -s res://scripts/tools/world_visual_regression.gd`; headless/dummy rendering cannot export viewport screenshots.
