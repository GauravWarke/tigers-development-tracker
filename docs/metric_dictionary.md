# Metric dictionary - Richmond 2026 tracker

**Source for every metric:** AFL official match data (Champion Data counts published on afl.com.au), downloaded with the fitzRoy R package (`fetch_player_stats`, `fetch_results`, `fetch_player_details`). Season: 2026 home-and-away (finals left out). Reference: Day, Nguyen et al., *fitzRoy - An R Package to Encourage Reproducible Sports Analysis*, The R Journal (2021). Stat definitions: [AFL stats glossary](https://www.afl.com.au/news/144837/stats-glossary-every-stat-explained/), [Champion Data glossary](https://www.championdata.com/glossary/afl/).

## Team metrics (R/03_team_analysis.R)

| Metric | Formula | Unit | Comparison group | Exclusions | What it means for the club |
| --- | --- | --- | --- | --- | --- |
| Differential (any stat) | Richmond total in a match minus opponent total, averaged over matches | count per game | All 18 clubs, 2026 | Finals | Positive = Richmond won that part of the game. The basic language of match review. |
| Rank of 18 | Clubs ordered by average differential, highest first | 1-18 | All 18 clubs | Finals | For most stats 18th = furthest behind. For turnovers and pressure acts, 1st = most recorded. |
| Gap in SD | Richmond average differential ÷ league standard deviation of that differential | standard deviations | All team-games 2026 | Finals | Puts stats with different sizes on one scale, so -0.7 SD is a big gap whatever the stat. |
| Correlation with margin | Pearson correlation between a differential and the final margin | -1 to 1 | 414 team-games, 2026 | Finals | How closely winning that stat goes with winning the game. Score involvements are left out of findings because they are almost the score itself. |
| Margin model | Linear regression: margin ~ contested possession, inside 50, pressure act and turnover differentials | points per unit of each differential; R-squared 0-1 | 414 team-games | Finals | Each coefficient is the margin linked to one more of that stat, holding the others fixed. Association, not cause. |
| Quarter margin | Richmond quarter score minus opponent quarter score | points | Richmond 2026 games, split into losses by 40+ and other games | Finals | Shows whether games were lost all game or in one stretch. |

## Player metrics (python/05_young_player_tracker.py)

| Metric | Formula | Unit | Comparison group | Exclusions | What it means for the club |
| --- | --- | --- | --- | --- | --- |
| Young player | Age at 2026 season start (5 Mar 2026) under 23, from date of birth | yes/no | n/a | Players with no date of birth (none in 2026) | The development group the tracker follows. |
| Per full game | Match count ÷ (time on ground % ÷ 100), averaged over games | count per full game | n/a | Games under 20% time on ground (mostly substitutes) | Fair comparison between a player who played 70% and one who played 90%. Assumes output scales with time on ground. |
| Percentile | Share of comparison players with a lower per-full-game value × 100 | 0-100 | All 194 under-23 players in the league with 5+ games | Players under 5 games | 90 = better than 90% of young players in the league on that stat. All positions are compared together. |
| Change, 2nd half vs 1st | Average per-full-game value in the player's later half of games minus his earlier half | count per full game | The player himself | as above | Did he hold, grow or drop his level through the season? A flag to check with vision and the development staff, not a verdict. |
| Pressure acts | Champion Data count of chasing, closing, corralling and physical pressure on the ball carrier | count | as above | as above | Defensive effort. Counts only, no quality rating; inflated for teams that lose the ball often. |
| Contested possessions | Possessions won while the ball is in dispute | count | as above | as above | Ball-winning in the contest, the area Richmond was furthest behind. |

## Data checks (python/02_clean_and_audit.py, outputs/audit_summary.md)
19,964 player-match rows, 0 duplicates, 0 missing values in any field used, quarter scores add to final scores in every match, home and away margins cancel in every match. Zero (played, no stat) and missing (no value) are counted separately.

## Match demand metrics (R/06_match_demands.R)

Purpose: the match side of a training-versus-match comparison. These are the numbers a training drill can be compared against. Training data is not public, so the training side is left for club data.

| Metric | Formula | Unit | Comparison group | Exclusions | What it means for the club |
| --- | --- | --- | --- | --- | --- |
| Position group | Player's most common named position in 2026: C, WL, WR, R, RR = Midfielders; RK = Rucks; FF, CHF, HFFL, HFFR, FPL, FPR = Forwards; FB, CHB, HBFL, HBFR, BPL, BPR = Backs | group | n/a | Bench names (INT, SUB, EMERG) are not used to set a group | Compares like with like: a midfielder's demands are different from a key back's. |
| Per full game (match demand) | Average over player-games of count ÷ (time on ground % ÷ 100), for contested possessions, pressure acts, tackles and disposals | count per full game | Richmond; top four; whole league; same position group | Finals; games under 20% time on ground | What one full game asks of a player in that role. A drill can be coded for the same stats and compared. |
| Top four | The four clubs with the most 2026 home-and-away wins, ties split by percentage: Fremantle, Sydney, Brisbane, Geelong | list | All 18 clubs | Finals | The standard Richmond is aiming for. |
| Gap to top four | Richmond per full game minus top four per full game; the chart shows it as a % of the top four value | count, or % | Same position group | as above | Below zero = Richmond players in that role did less than players at the best clubs. |

## Club comparisons (R/07_team_comparisons.R)

The same metrics as above, worked out for every club, so the dashboard can put Richmond next to any club picked from a dropdown.

| Comparison | Formula | Where it appears |
| --- | --- | --- |
| Match demands vs a club | Per full game by position group, as in R/06, for the chosen club (or the top four together). Gap % = (Richmond − club) ÷ club × 100 | Page 07 |
| Average quarter margin vs a club | Each club's quarter score minus its opponent's, averaged over its 23 home-and-away games | Page 03, lower chart |
| Match by match vs a club | Each game's team number minus its opponent's number that day (margin, contested possessions, inside 50s, clearances, turnovers, pressure acts, tackles), by round | Page 02, lower chart |

Note: in the match-by-match chart the two clubs played different opponents each round, so a single round is not a head-to-head. Read the season averages and the overall pattern.
