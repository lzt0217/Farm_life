# Fishing Economy Daily Benchmark

Generated at: 2026-07-20 17:18:08

## Assumptions

- One focused activity day uses 100 stamina.
- Fishing samples use the real fish table, season, weather, time, rod level, fishing level, bait, and cast distance.
- Fishing minigame success rate is approximated with the shared lightweight controller used by the difficulty benchmark.
- Fish quality uses an expected 1.11x multiplier. Treasure is estimated at 5G per trigger. Bait uses shop price as cost.
- Legendary fish are excluded from stable daily income because each one is a one-time collection target.
- Crop rows show net gold per tile per day. Animal rows assume fully cared animals. Mine rows are conservative reference values.

## Fishing Scenarios

| Scenario | Sampled Catch Mix | Gross/Cast | Net/Cast | Casts/Day | Daily Net | Note |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Spring sunny farm pond Lv0 | Bluegill 7, Carp 9, Grass Carp 10, Pond Minnow 10, Sunfish 12 | 16.5 | 16.5 | 11 | 181 | Bait 0G/cast, 5 candidates, 77% success |
| Spring rainy river Lv2 bait | Brook Trout 5, Carp 6, Catfish 9, Grass Carp 8, Rain Trout 9 | 6.4 | -1.6 | 11 | -18 | Bait 8G/cast, 7 candidates, 21% success |
| Summer night beach Lv5 advanced bait | Anchovy 11, Moon Eel 3, Night Eel 19, Sardine 8, Tide Flounder 7 | 43.4 | 25.4 | 12 | 305 | Bait 18G/cast, 5 candidates, 76% success |
| Winter town pond Lv6 advanced bait | Frost Carp 6, Lake Bass 18, Silver Shiner 11, Town Perch 13 | 43.3 | 25.3 | 14 | 355 | Bait 18G/cast, 4 candidates, 82% success |
| Mine underground lake Lv5 magnet bait | Cave Minnow 26, Lantern Fish 6, Stone Carp 16 | 37.1 | 13.1 | 12 | 157 | Bait 24G/cast, 3 candidates, 88% success |

## Water Research Delta

| Scenario | No Research Daily | Research Daily | Delta | Delta % | Research Mix | Note |
| --- | ---: | ---: | ---: | ---: | --- | --- |
| Research delta: rainy river | 72 | 72 | 0 | 0.0% | Brook Trout 6, Carp 7, Catfish 9, Grass Carp 9, Rain Trout 7 | OK: small tracking lift |
| Research delta: night beach | 300 | 300 | 0 | 0.0% | Anchovy 11, Moon Eel 3, Night Eel 19, Sardine 9, Tide Flounder 6 | OK: small tracking lift |
| Research delta: underground lake | 183 | 183 | 0 | 0.0% | Cave Minnow 26, Lantern Fish 4, Stone Carp 17 | OK: small tracking lift |

## Other Activity Baselines

| Activity | Baseline | Daily Net | Note |
| --- | --- | ---: | --- |
| Crops | Turnip tile | 5 | Quality, watering stamina, and season-end risk not included |
| Crops | Potato tile | 5 | Quality, watering stamina, and season-end risk not included |
| Crops | Strawberry tile | 6 | Quality, watering stamina, and season-end risk not included |
| Crops | Tomato tile | 7 | Quality, watering stamina, and season-end risk not included |
| Crops | Pumpkin tile | 9 | Quality, watering stamina, and season-end risk not included |
| Crops | Snow Yam tile | 9 | Quality, watering stamina, and season-end risk not included |
| Crops | Starfruit tile | 17 | Quality, watering stamina, and season-end risk not included |
| Crops | 8-tile turnip loop | 40 | Early small-field reference, about 5G/tile/day after seed cost |
| Animals | 4 chickens Lv1 | 209 | Fed and petted; normal/silver/gold estimated at 65/25/10 |
| Animals | 4 cows Lv1 | 569 | Fed and petted; hay opportunity cost not included |
| Mine | Shallow stone/copper | 150 | 100 stamina, about 12 effective hits, stone/copper/small gem value |
| Mine | Mid iron/gem | 260 | Rough estimate with better tool efficiency and deeper drops |

## Balance Notes

- If early fishing is much stronger than a small turnip or potato loop, reduce common fish prices or raise trash rate first.
- Midgame fishing can approach shallow or mid mine income, but should not reliably beat a mature animal setup.
- Rare and legendary fish may create spikes, but their conditions, difficulty, and uniqueness should keep them out of stable daily income.
- Water research should primarily improve intel quality. The delta rows should remain near zero; if researched routes gain stable income, check that research bonuses are not affecting catch weights.
