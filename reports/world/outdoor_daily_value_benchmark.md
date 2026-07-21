# Outdoor Daily Value Benchmark

Generated at: 2026-07-20 17:18:06

## Assumptions

- Samples 28 days with current seasons and weekly rain.
- Forage uses real daily forage rolls plus the current route-memory event overrides.
- Fishing rows estimate a small optional stop at the local outdoor water table, excluding legendary fish.
- Route distance is the average forage route distance from the outdoor pacing report, used as a fatigue/readability reference rather than stamina cost.

## Daily Route Value

| Area | Route | Expected Gold | Stamina | Gold/Stamina | Route Distance | Note |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| Forest | Forage only | 191 | 0 | 0.0 | 32 | daily sweep, no stamina cost |
| Forest | Forage + 2 casts | 259 | 18 | 14.4 | 32 | small detour fishing stop |
| Forest | Forage + 4 casts | 326 | 36 | 9.1 | 32 | small detour fishing stop |
| Beach | Forage only | 128 | 0 | 0.0 | 26 | daily sweep, no stamina cost |
| Beach | Forage + 2 casts | 170 | 18 | 9.4 | 26 | small detour fishing stop |
| Beach | Forage + 4 casts | 212 | 36 | 5.9 | 26 | small detour fishing stop |

## Reference Baselines

| Activity | Stable Daily Net | Note |
| --- | ---: | --- |
| 8-tile early crop loop | 40 | After seed cost, before quality variance |
| Shallow mine run | 150 | Conservative 100 stamina reference |
| Mid mine run | 260 | Better tool/deeper drop reference |
| 4 chickens cared | 212 | Animal system estimate from existing benchmarks |

## Route Reward Hooks

| Area | Reward Days | Avg Gold/Day | Avg Gold/Active Day | Note |
| --- | ---: | ---: | ---: | --- |
| Forest | 15/28 | 28 | 52 | old bridge/lookout |
| Beach | 8/28 | 11 | 40 | tide-line end |
| Forest Cave | 10/28 | 20 | 56 | tool-gated low-frequency underground forage |

## Reading

- Forage-only should feel like a useful errand, not the best daily income by itself.
- Adding 2-4 casts can be a good route choice, but should not beat dedicated fishing or mining without spending stamina/time.
- If a row exceeds about 440G, it risks becoming a mandatory daily loop for early players.
- Route reward hooks should stay below about 55G/day and below 20 active days per 28-day sample.
- Current thresholds pass.
