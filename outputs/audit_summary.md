# Data audit

Made by `python/02_clean_and_audit.py`. Field-by-field counts are in `audit_coverage.csv`.

| Check | Result |
| --- | --- |
| player-match rows | 19964 |
| duplicate player-match rows | 0 |
| matches 2025 / 2026 | 216 / 218 |
| players per team per match (min-max) | 23-23 |
| team-match rows missing a score | 0 |
| team-match rows missing quarter scores | 0 |
| quarter scores add up to final score (share of rows) | 1.0 |
| home margin + away margin = 0 in every match | True |
| time on ground unit | percent of match, 0-100 (not minutes) |
| 2026 players with no date of birth | 0 |
| 2025 players with no date of birth (not on a 2026 list) | 71 |
| Richmond 2026 matches | 23 |
| Richmond 2026 wins-losses | 3-20 |
| Richmond 2026 losses by 40+ points | 12 |
| Richmond 2026 players used | 41 |
| Richmond 2026 players under 23 | 21 |
| Richmond 2026 players under 23 with 5+ games | 16 |
| rows where a player started as substitute | 432 |

## Missing values

No field used in this project has a missing value in either season.

Zero means the player played and did not record that stat. Missing means no value was recorded. They are counted separately.
