# Fishing Difficulty Benchmark

Generated at: 2026-06-21 16:43:26

## Assumptions

- Each row runs 80 simulated minigames with the real fish difficulty, behavior profile, rod level, fishing level, and tackle bonuses.
- The controller is a deterministic average-player model with reaction delay, small aim noise, and tap rhythm. It is a tuning yardstick, not a proof of real player skill.
- Perfect rate means the fish never leaves the catch bar before success.
- Legendary fish are included for feel testing, but should not be counted in stable daily income.

## Summary

| Fish | Type | Price | Behavior | Difficulty | Profile | Success % | Perfect % | Avg Time | Feel Note |
| --- | --- | ---: | --- | ---: | --- | ---: | ---: | ---: | --- |
| Pond Minnow (Beginner Lv0 Rod1) | Common | 14 | smooth | 0.75 | spd 0.65 / pause 0.66 / burst 0.00 | 86.3 | 17.5 | 5.6s | Healthy |
| Pond Minnow (Mid Lv4 Rod2) | Common | 14 | smooth | 0.75 | spd 0.65 / pause 0.66 / burst 0.00 | 100.0 | 61.3 | 2.6s | Healthy |
| Pond Minnow (Late Lv7 Rod3) | Common | 14 | smooth | 0.75 | spd 0.65 / pause 0.66 / burst 0.00 | 100.0 | 76.3 | 2.3s | May be too easy |
| Bluegill (Beginner Lv0 Rod1) | Common | 26 | smooth | 0.82 | spd 0.86 / pause 0.43 / burst 0.09 | 92.5 | 22.5 | 4.8s | Healthy |
| Bluegill (Mid Lv4 Rod2) | Common | 26 | smooth | 0.75 | spd 0.86 / pause 0.43 / burst 0.09 | 100.0 | 80.0 | 2.4s | May be too easy |
| Bluegill (Late Lv7 Rod3) | Common | 26 | smooth | 0.75 | spd 0.86 / pause 0.43 / burst 0.09 | 100.0 | 82.5 | 2.3s | May be too easy |
| Carp (Beginner Lv0 Rod1) | Common | 22 | sink | 0.86 | spd 0.80 / pause 0.47 / burst 0.07 | 82.5 | 26.3 | 4.1s | Healthy |
| Carp (Mid Lv4 Rod2) | Common | 22 | sink | 0.75 | spd 0.80 / pause 0.47 / burst 0.07 | 100.0 | 75.0 | 2.5s | May be too easy |
| Carp (Late Lv7 Rod3) | Common | 22 | sink | 0.75 | spd 0.80 / pause 0.47 / burst 0.07 | 100.0 | 78.8 | 2.4s | May be too easy |
| Anchovy (Beginner Lv0 Rod1) | Common | 18 | smooth | 0.75 | spd 0.65 / pause 0.68 / burst 0.00 | 90.0 | 13.8 | 5.3s | Healthy |
| Anchovy (Mid Lv4 Rod2) | Common | 18 | smooth | 0.75 | spd 0.65 / pause 0.68 / burst 0.00 | 100.0 | 66.3 | 2.6s | May be too easy |
| Anchovy (Late Lv7 Rod3) | Common | 18 | smooth | 0.75 | spd 0.65 / pause 0.68 / burst 0.00 | 100.0 | 78.8 | 2.3s | May be too easy |
| Lake Bass (Beginner Lv0 Rod1) | Seasonal | 54 | dart | 1.12 | spd 1.02 / pause 0.36 / burst 0.20 | 8.8 | 0.0 | 5.9s | Very punishing |
| Lake Bass (Mid Lv4 Rod2) | Seasonal | 54 | dart | 0.95 | spd 1.02 / pause 0.36 / burst 0.20 | 82.5 | 5.0 | 4.9s | Stable catch, low perfect |
| Lake Bass (Late Lv7 Rod3) | Seasonal | 54 | dart | 0.80 | spd 1.02 / pause 0.36 / burst 0.20 | 100.0 | 23.8 | 3.1s | Healthy |
| Rain Trout (Beginner Lv0 Rod1) | Weather | 58 | dart | 1.23 | spd 0.98 / pause 0.34 / burst 0.16 | 1.3 | 0.0 | 2.9s | Very punishing |
| Rain Trout (Mid Lv4 Rod2) | Weather | 58 | dart | 1.06 | spd 0.98 / pause 0.34 / burst 0.16 | 76.3 | 2.5 | 6.1s | Stable catch, low perfect |
| Rain Trout (Late Lv7 Rod3) | Weather | 58 | dart | 0.91 | spd 0.98 / pause 0.34 / burst 0.16 | 100.0 | 10.0 | 3.9s | Healthy |
| Tide Flounder (Beginner Lv0 Rod1) | Seasonal | 58 | sink | 1.24 | spd 0.94 / pause 0.42 / burst 0.12 | 52.5 | 0.0 | 5.5s | Hard but learnable |
| Tide Flounder (Mid Lv4 Rod2) | Seasonal | 58 | sink | 1.07 | spd 0.94 / pause 0.42 / burst 0.12 | 100.0 | 11.3 | 4.0s | Healthy |
| Tide Flounder (Late Lv7 Rod3) | Seasonal | 58 | sink | 0.92 | spd 0.94 / pause 0.42 / burst 0.12 | 100.0 | 21.3 | 3.3s | Healthy |
| River Salmon (Beginner Lv0 Rod1) | Rare | 98 | dart | 1.49 | spd 1.20 / pause 0.20 / burst 0.34 | 0.0 | 0.0 | 0.0s | Very punishing |
| River Salmon (Mid Lv4 Rod2) | Rare | 98 | dart | 1.32 | spd 1.20 / pause 0.20 / burst 0.34 | 0.0 | 0.0 | 0.0s | Very punishing |
| River Salmon (Late Lv7 Rod3) | Rare | 98 | dart | 1.16 | spd 1.20 / pause 0.20 / burst 0.34 | 1.3 | 0.0 | 9.6s | Very punishing |
| Coral Snapper (Beginner Lv0 Rod1) | Rare | 102 | dart | 1.53 | spd 1.21 / pause 0.18 / burst 0.34 | 0.0 | 0.0 | 0.0s | Very punishing |
| Coral Snapper (Mid Lv4 Rod2) | Rare | 102 | dart | 1.36 | spd 1.21 / pause 0.18 / burst 0.34 | 0.0 | 0.0 | 0.0s | Very punishing |
| Coral Snapper (Late Lv7 Rod3) | Rare | 102 | dart | 1.21 | spd 1.21 / pause 0.18 / burst 0.34 | 1.3 | 0.0 | 8.9s | Very punishing |
| Obsidian Eel (Beginner Lv0 Rod1) | Rare | 125 | sink | 1.80 | spd 1.32 / pause 0.11 / burst 0.45 | 0.0 | 0.0 | 0.0s | Very punishing |
| Obsidian Eel (Mid Lv4 Rod2) | Rare | 125 | sink | 1.66 | spd 1.32 / pause 0.11 / burst 0.45 | 1.3 | 0.0 | 8.3s | Very punishing |
| Obsidian Eel (Late Lv7 Rod3) | Rare | 125 | sink | 1.50 | spd 1.32 / pause 0.11 / burst 0.45 | 36.3 | 0.0 | 6.9s | Very punishing |
| Thunder King (Beginner Lv0 Rod1) | Legend | 260 | current | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Thunder King (Mid Lv4 Rod2) | Legend | 260 | current | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Thunder King (Late Lv7 Rod3) | Legend | 260 | current | 1.77 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Sunset Marlin (Beginner Lv0 Rod1) | Legend | 300 | current | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Sunset Marlin (Mid Lv4 Rod2) | Legend | 300 | current | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Sunset Marlin (Late Lv7 Rod3) | Legend | 300 | current | 1.78 | spd 1.07 / pause 0.22 / burst 0.24 | 0.0 | 0.0 | 0.0s | Very punishing |
| Cave Ghostfish (Beginner Lv0 Rod1) | Legend | 280 | sink | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 18.8 | 0.0 | 6.8s | Very punishing |
| Cave Ghostfish (Mid Lv4 Rod2) | Legend | 280 | sink | 1.80 | spd 1.07 / pause 0.22 / burst 0.24 | 47.5 | 2.5 | 5.2s | Hard but learnable |
| Cave Ghostfish (Late Lv7 Rod3) | Legend | 280 | sink | 1.72 | spd 1.07 / pause 0.22 / burst 0.24 | 60.0 | 1.3 | 5.7s | Hard but learnable |

## Tuning Warnings

- Common fish should stay near full success for beginners, but their perfect rate should not be automatic.
- Mid-value fish should become comfortable after rod or fishing-level growth.
- Rare fish can have lower beginner success, but should become learnable with upgraded rods and tackle.
- Legendary fish may remain punishing; their value is collection pressure, not stable income.
