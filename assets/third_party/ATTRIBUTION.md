# Third-party art attribution

This project currently uses placeholder / generated art. The entries below are the selected external art route for future imports. Do not copy asset files into this repository until each downloaded package has been checked against its current license text.

Last reviewed: 2026-07-04

## Selected art route

Primary route:
- Self-made generated 32x32 pixel atlases for core terrain, buildings, and map identity.
- Kenney Tiny Town as CC0 filler for props, signs, icons, and small town details.
- OpenGameArt CC0 / CC-BY packages may be added after per-package license review.
- Cozyland / Bloomseed remain optional future upgrades only if manually downloaded from official author pages.

## Candidate package records

### Cozyland Exterior Tilesets

Asset: Cozyland Exterior Tilesets
Author: RoleyMoth
Source: https://roleymoth.itch.io/farm-assets-c
Planned local folder: `assets/third_party/cozyland_exterior/`
Primary use:
- Farm / forest / beach / town outdoor terrain.
- Seasonal ground variants.
- Trees, rocks, flowers, beach objects, building exteriors.
License notes to verify at import time:
- Free / name your own price.
- Page states commercial and non-commercial use is allowed.
- Page states redistribution of original or modified assets is not allowed.
- Attribution is appreciated.
- Page lists extra restrictions such as no NFT, no AI training, and no physical merchandise use.
Project policy:
- Treat as allowed for game use after local license text is saved.
- Include attribution even if not strictly required.
- Do not redistribute raw source sprites outside the game project.

### Bloomseed Free Pixel Art Asset Pack

Asset: Bloomseed Free Pixel Art Asset Pack
Author: Cocophany
Source: https://cocophany.itch.io/bloomseed
Planned local folder: `assets/third_party/bloomseed/`
Primary use:
- NPC / player-like character silhouettes.
- Tool action frames.
- Small and large animal animation reference or replacement art.
License notes to verify at import time:
- Page states commercial and non-commercial use is allowed.
- Attribution is required.
- Free pack scope may differ from paid / expanded content.
Project policy:
- Attribution required in this file and any credits screen.
- Use mainly for living actors, animals, and motion.
- Keep style harmonized with Cozyland before wide import.

### Kenney Tiny Town

Asset: Tiny Town
Author: Kenney
Source: https://kenney.nl/assets/tiny-town
Planned local folder: `assets/third_party/kenney_tiny_town/`
Primary use:
- CC0 fallback objects.
- Small town props, simple buildings, icons, and map filler.
License notes to verify at import time:
- Kenney assets are generally CC0.
- No attribution required, but credit is appreciated.
Project policy:
- Safe filler source for items not covered by Cozyland / Bloomseed.
- Still record source URL and downloaded package version/date.

### Kenney Isometric Miniature Farm

Asset: Isometric Miniature Farm
Author: Kenney
Source: https://kenney-assets.itch.io/isometric-miniature-farm
Planned local folder: `assets/third_party/kenney_isometric_miniature_farm/`
Primary use:
- Reference / filler only, because the view angle may not match the current top-down map.
License notes to verify at import time:
- Kenney assets are generally CC0.
Project policy:
- Do not use as main tileset unless visual tests confirm it fits the top-down maps.

## Import checklist

For every downloaded package:

1. Save the original downloaded archive outside `assets/third_party/` or under an ignored `downloads/` folder.
2. Copy only the files selected for import into the planned local folder.
3. Save a local copy or screenshot/text export of the license page as `LICENSE_SOURCE.txt` inside that package folder.
4. Add imported file paths to the package record above.
5. Confirm whether attribution is required.
6. Confirm whether raw redistribution is forbidden.
7. Confirm whether commercial use is allowed.
8. Run Godot import once and check `.import` metadata.

Current import status:
- Cozyland Exterior Tilesets: license notes recorded; automatic official-page download retried and blocked by HTTPS timeout; source archive not imported yet.
- Bloomseed Free Pixel Art Asset Pack: license notes recorded; automatic official-page download retried and blocked by HTTPS timeout; source archive not imported yet.
- Kenney Tiny Town: downloaded from Kenney official site, extracted to `assets/third_party/kenney_tiny_town/source/`, exact package license is stored at `source/License.txt`.
- Kenney Tiny Town selected tiles are used by `scripts/tools/generate_pixel_art_tiles.gd` as CC0 filler for signs, fences, boxes, supply props, and utility objects.
- Kenney Isometric Miniature Farm: folder prepared; optional only, exact package license text still needs download-time verification.

## Credits text draft

Art assets:
- Cozyland Exterior Tilesets by RoleyMoth.
- Bloomseed Free Pixel Art Asset Pack by Cocophany.
- Selected CC0 assets by Kenney.
