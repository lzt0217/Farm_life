# Outdoor NPC Schedule Benchmark

Generated at: 2026-07-20 17:18:04

## Assumptions

- Samples one full 112-day year with generated weather.
- Checks Lina at 12:00, Orin at 11:00, and Finn at 15:00, matching their outdoor visit windows.
- Route tips should appear only on the same days as real outdoor visits.
- A single NPC should stay at or below 10 outdoor clue days per season; all route tips combined should stay at or below 14 per season.

## Visit And Tip Frequency

| Season | NPC | Visit Days | Route Tip Days | Location Counts | Dialogue Labels | Notes |
| --- | --- | ---: | ---: | --- | --- | --- |
| Spring | Lina | 6, 9, 12, 15, 18, 27 | 6, 9, 12, 15, 18, 27 | forest x6 | Lina: noting herbs by the old stump x6 | ok |
| Spring | Orin | - | - | - | - | ok |
| Spring | Finn | - | - | - | - | ok |
| Summer | Lina | - | - | - | - | ok |
| Summer | Orin | - | - | - | - | ok |
| Summer | Finn | 3, 7, 19, 23, 27 | 3, 7, 19, 23, 27 | beach x5 | Finn: reading the tidepool line x5 | ok |
| Fall | Lina | - | - | - | - | ok |
| Fall | Orin | 11, 15, 19 | 11, 15, 19 | forest x3 | Orin: checking the old trail marker x3 | ok |
| Fall | Finn | - | - | - | - | ok |
| Winter | Lina | - | - | - | - | ok |
| Winter | Orin | - | - | - | - | ok |
| Winter | Finn | - | - | - | - | ok |

## Reading

- Lina, Orin, and Finn now act as occasional route hooks rather than daily chores.
- Empty seasons are expected when an NPC has no outdoor clue role there.
- Rain, festivals, and birthdays suppress outdoor clue visits so town life can take priority.
- Current thresholds pass.
