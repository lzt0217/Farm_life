# Seasonal Content Benchmark

Generated at: 2026-07-20 17:17:58

This baseline checks that seasons change playable content, not only map tint.

| Season | Outdoor Crops | Seasonal Fish | Signature Forage | Festival | Submission Focus | NPC Lines |
| --- | --- | ---: | --- | --- | --- | ---: |
| Spring | turnip, potato, strawberry | 14 | beach_shell, coral, driftwood, forest_mushroom, rain_mushroom, spring_flower, wild_berry, wild_herb | Spring Bud Market | inventory_turnips | 5/5 |
| Summer | potato, strawberry, tomato | 18 | beach_shell, coral, driftwood, forest_mushroom, rain_mushroom, wild_berry, wild_herb | Summer Night Gathering | inventory_tomatoes | 5/5 |
| Fall | turnip, pumpkin | 16 | autumn_chestnut, beach_shell, coral, driftwood, forest_mushroom, rain_mushroom, wild_berry, wild_herb | Harvest Swap Day | inventory_pumpkins | 5/5 |
| Winter | snow_yam | 5 | beach_shell, coral, driftwood, forest_mushroom, rain_mushroom, wild_berry, wild_herb, winter_sea_glass | Winter Lantern Evening | inventory_snow_yams | 5/5 |

## Guardrails

- Every season must retain at least one outdoor crop and two season-sensitive fish.
- Spring flower, summer coral, fall chestnut, and winter sea glass act as route signatures.
- Every season must have one formal festival with a submission target.
- Crop tables, fish tables, and Mira's seasonal planning line must differ across all four seasons.
- Current thresholds pass.
