# How every chart is calculated

Plain-English notes for each chart and table in the brief (PDF) and the dashboard. For each one: the question it answers, where the numbers come from, the calculation, and how to read it.

**Data source for everything:** AFL official match data (Champion Data counts published on afl.com.au), downloaded with the fitzRoy R package. Season 2026, home-and-away games only (finals left out), unless a chart says otherwise.

**Two ideas used again and again**
- **Differential** = Richmond's number minus the opponent's number in the same match.
- **Per full game** = a player's count ÷ (time on ground % ÷ 100). Example: 10 tackles at 80% time on ground = 10 ÷ 0.8 = 12.5 per full game. Games under 20% time on ground are left out.

---

## Dashboard page 01: Overview

### Four headline numbers
| Number | Calculation | File |
| --- | --- | --- |
| -9.7 contested possession difference | Average over Richmond's 23 games of (Richmond contested possessions − opponent contested possessions) | `outputs/team_richmond_profile.csv` |
| +5.8 extra turnovers | Same calculation for turnovers | same |
| 3 quarters won (of 48) | In the 12 losses by 40+ points, count the quarters where Richmond's quarter score beat the opponent's | `outputs/team_richmond_quarters.csv` |
| 16 under-23 players | Richmond players aged under 23 on 5 March 2026 with 5+ games | `outputs/young_tracker_2026.csv` |

---

## Dashboard page 02: Team (and brief chart 1)

**Question:** which parts of the game did Richmond lose most heavily?

**Calculation (R/03_team_analysis.R)**
1. For every 2026 match, add up each team's player stats to get team totals.
2. Differential = Richmond total − opponent total, for each stat.
3. Average the differential over Richmond's 23 games.
4. Rank: do the same for all 18 clubs and sort. For most stats, 18th = furthest behind. For turnovers and pressure acts, 1st = recorded the most.

**How to read it:** a minus number means opponents did more of that than Richmond. Turnovers work the other way: +5.8 means Richmond turned the ball over more.

**Why pressure acts are not a strength:** across all 414 team-games, the correlation between pressure act differential and margin is -0.45. Teams that lose the ball more get more chances to record pressure acts.

**League model (the note under the rows):** a linear regression in R (`lm()`):

```
margin = 0.49 × contested possession diff + 1.25 × inside 50 diff − 0.15 × pressure act diff − 1.13 × turnover diff
```

Each number is the change in margin for one more of that stat, holding the other three fixed. R-squared 0.52 = these four explain about half of the variation in margin. Association, not cause.

---

## Dashboard page 03: Quarters (and brief chart 2)

### Average quarter margin (bar chart)
**Question:** were games lost all game, or in one part of the game?

**Calculation**
1. Quarter margin = Richmond's score in that quarter − opponent's score in that quarter (from the official quarter scores).
2. Split games into two groups using the slider (default: lost by 40+ points, and all other games).
3. Average the quarter margin for each quarter, in each group.

**Result at the default setting:** heavy losses lost every quarter by 14 to 18 points; other games were level in Q1 (+1.1) and Q4 (+0.1) but lost Q2 (-6.2) and Q3 (-7.9).

**Sliders:** the heavy-loss line (20 to 80 points) and the round range change which games go in each group. The averages are recalculated live.

### Match by match (bar chart)
Each bar is one game's final margin (Richmond score − opponent score). Yellow = win, sky blue = other loss, coral = heavy loss (using the slider's line).

---

## Dashboard page 04: Players (and brief chart 3)

### Ball-winning vs pressure (scatter)
**Question:** which young Richmond players win the ball and apply pressure, compared with young players across the league?

**Calculation (python/05_young_player_tracker.py)**
1. Take every player under 23 at the start of 2026 with 5+ games (194 players league-wide, 16 at Richmond).
2. For each game, work out contested possessions and pressure acts per full game. Average over his games.
3. Percentile = the share of those 194 players with a lower value × 100 (ties count half).
4. Plot pressure acts percentile (across) against contested possessions percentile (up). Dot size = games played.

**How to read it:** top right = wins the ball and applies pressure better than most young players. The dashed lines mark the 50th percentile (the middle).

**Watch out:** all positions are compared together, so tall defenders and forwards sit low on ball-winning by design. Pressure percentiles are likely inflated for Richmond, because a side that loses the ball does more chasing.

### Game by game (line chart)
Each point is one of the chosen player's games, in order. The value is the chosen stat per full game. The blue dashed line is his average for the season.

### Player card
Games, age at season start, average time on ground, three percentiles, and "disposals change, 2nd half vs 1st": split his games in half by order, average disposals per full game in each half, then later half minus earlier half.

---

## Dashboard page 05: Five seasons

### Average points a game (line chart)
**Calculation (R/04_five_season_summary.R):** for each season 2022 to 2026, home-and-away only:
- Points for = average of Richmond's final score per game.
- Points against = average of the opponent's final score per game.

### Record by season (table)
- W–L–D = wins, losses and draws, counted from final scores.
- Percentage = total points for ÷ total points against × 100. This is the AFL ladder tiebreaker. Above 100% means Richmond scored more than it conceded.
- Bar: length = percentage as a share of the best season (121.6%). Yellow = 100% or more, coral = below 100%.

---

## Dashboard page 07: Match demands

### Richmond vs the top four (bar chart)
**Question:** what does a real game ask of each type of player, and how does Richmond compare with the best clubs? These are the match targets a training drill can be compared against.

**Calculation (R/06_match_demands.R)**
1. Position group = the player's most common named position in 2026 (midfield, ruck, forward or back positions; bench names are ignored).
2. Top four = the four clubs with the most 2026 wins, ties split by percentage: Fremantle, Sydney, Brisbane, Geelong.
3. For each group, average per full game for contested possessions, pressure acts, tackles and disposals, separately for Richmond, the top four and the whole league.
4. % gap = (Richmond − top four) ÷ top four × 100.

**How to read it:** a coral bar going left means Richmond players in that role did less than players at the top four clubs. The label shows the % gap and both values.

### Gap to the top four (table)
All four position groups and all four stats: Richmond, top four, league, and the gap (Richmond − top four). Coral = below the top four, yellow = level or above.

**Limit:** match data only. Training data would complete the comparison.

---

## Brief (PDF) table

The table on page 2 of the brief lists every Richmond under-23 with 5+ games: games, contested possessions percentile, pressure acts percentile, disposals percentile, and disposals change (2nd half vs 1st). The calculations are the same as page 04 above.
