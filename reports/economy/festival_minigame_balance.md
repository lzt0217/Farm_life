# Festival Minigame Balance Benchmark

Generated at: 2026-07-20 17:18:00

## Assumptions

- 2400 deterministic trials are run for each game and player profile.
- New, Normal, and Skilled profiles vary catch/aim/decision accuracy and reaction time; these are modeled baselines, not telemetry from real players.
- Spring excludes petals spawned too late to reach the basket. Summer includes aim time plus the real ring flight duration. Autumn and Winter use their real item/lantern counts and scoring rules.
- Reward value uses seed shop prices, tackle shop bait prices, and conservative crafting-material values: Fiber 4G and Quality Fertilizer 10G.

## Results

| Game | Profile | Score Mean | Score P20-P80 | Time Mean | Time P80 | Complete | Tier 1 | High Tier | Reward Mean | Reward P20-P80 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Spring Petal Catch | New | 8.1 | 5-11 | 18.0s | 18.0s | 100% | 54% | 1% | 35.7G | 15-53G |
| Spring Petal Catch | Normal | 12.7 | 9-16 | 18.0s | 18.0s | 100% | 92% | 11% | 62.0G | 47-68G |
| Spring Petal Catch | Skilled | 19.3 | 15-23 | 18.0s | 18.0s | 100% | 100% | 63% | 108.2G | 65-139G |
| Summer Ring Toss | New | 6.7 | 4-9 | 22.6s | 22.6s | 100% | 50% | 0% | 24.1G | 12-35G |
| Summer Ring Toss | Normal | 10.9 | 8-14 | 18.2s | 18.2s | 100% | 92% | 8% | 43.0G | 32-50G |
| Summer Ring Toss | Skilled | 15.4 | 13-18 | 12.8s | 12.8s | 100% | 100% | 50% | 72.4G | 47-98G |
| Harvest Sorting | New | 8.9 | 4-13 | 24.6s | 24.6s | 100% | 45% | 0% | 31.1G | 12-49G |
| Harvest Sorting | Normal | 14.9 | 10-20 | 16.2s | 16.2s | 100% | 84% | 1% | 54.2G | 40-70G |
| Harvest Sorting | Skilled | 22.7 | 20-28 | 10.2s | 10.2s | 100% | 100% | 25% | 97.9G | 70-174G |
| Winter Lantern Order | New | 6.2 | 2-11 | 25.2s | 26.0s | 19% | 34% | 1% | 21.7G | 6-41G |
| Winter Lantern Order | Normal | 12.8 | 11-15 | 18.7s | 24.4s | 84% | 90% | 7% | 50.3G | 41-53G |
| Winter Lantern Order | Skilled | 16.5 | 15-18 | 8.6s | 10.8s | 100% | 100% | 47% | 87.9G | 53-127G |

## Guardrails

- Normal-player mean duration spread: at most 10s.
- Normal-player expected reward spread: at most 30G.
- Skilled-player expected reward spread: at most 50G.
- Normal-player completion rate must stay at or above 75%, first-tier reward access at or above 65%, and high-tier access at or below 60%.
- Current thresholds pass.

## Real Playtest Calibration

Source log: `user://festival_minigame_playtest_log.csv`

No real festival minigame samples found yet. Finish or cancel festival minigames in a normal game session, then rerun this benchmark.
