# Third-party art import area

This folder is reserved for externally sourced art packages selected for the art refresh.

Selected route:
- `cozyland_exterior/`: primary outdoor tiles, seasons, beach, landmarks, and building exteriors.
- `bloomseed/`: actors, animals, tool animation, and living motion.
- `kenney_tiny_town/`: CC0 filler props and small town objects.
- `kenney_isometric_miniature_farm/`: optional CC0 reference / filler, only if the view angle fits.

Do not place unreviewed asset files here. First update `ATTRIBUTION.md`, save the license notes, and only import files that are actually used by the project.

Project art target:
- Runtime tile size: 32x32.
- External 16x16 pixel art should be scaled 2x with nearest-neighbor sampling.
- Keep current atlas coordinates stable during the first replacement pass.
- Replace visuals before changing map logic.

