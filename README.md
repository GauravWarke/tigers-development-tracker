# Richmond 2026: where the games were lost, and who is developing

**What:** a public-data review of Richmond's 2026 season. It answers two questions: which parts of the game Richmond lost most heavily, and which under-23 players held or grew their output.
**Why:** Richmond is rebuilding around young draftees, so tracking development each week matters as much as results.
**Who it is for:** the football analysis and development staff, as a starting point for review with vision.
**When to use it:** end-of-season review, and as a template that could run weekly in season.
**Stack:** R (data export, team analysis, Shiny dashboard), Python (cleaning, player tracker, PDF).

## Run order (from this folder)
1. `R/01_export_richmond_simple.R` - downloads the data (AFL website first, AFL Tables as backup).
2. `python/02_clean_and_audit.py` - checks the data, builds clean tables, writes `outputs/audit_summary.md`.
3. `R/03_team_analysis.R` - differentials, league model, quarter margins.
4. `R/04_five_season_summary.R` - Richmond results 2022-2026.
5. `python/05_young_player_tracker.py` - under-23 tracker.
6. `python/06_build_brief.py` - builds `outputs/Richmond_2026_Tracker_Brief.pdf`.
7. `R/06_match_demands.R` - match demands by position group (Richmond, top four, league): the match side of a training-versus-match comparison.
8. `R/07_team_comparisons.R` - the same numbers for every club, so the dashboard can compare Richmond with any club picked from a dropdown.
9. `R/05_prepare_app_data.R` - copies the result tables into `app/data`, so the dashboard folder is self-contained.
10. `app/app.R` - the Shiny dashboard. Run `shiny::runApp("app")` from the project folder. The `app` folder runs on its own, so it can be deployed to shinyapps.io as it is.

The raw `data` folder is not in this repo: run step 1 to download it again from the AFL website.

## Main outputs
- `outputs/Richmond_2026_Tracker_Brief.pdf` - the 2-page brief.
- `outputs/*.csv` - every number in the brief.
- `docs/metric_dictionary.md` - source, formula, unit, comparison group, exclusions and meaning of every metric.

## Limits
Public data only: no Champion Data pressure rating, GPS or vision. One season. Association, not cause.

## Worked example: Sam Cumming
Raw rows: `outputs/young_tracker_by_game_2026.csv` (filter player_name = Sam Cumming): one row per game with time on ground and counts. Each count is divided by time on ground ÷ 100, those values are averaged to give his per-full-game rate, which is ranked against 194 league under-23s to give his percentile in `outputs/young_tracker_2026.csv`.


---

## Copyright

© 2026 Gaurav Warke. All rights reserved. This project is shared for viewing only. Copying, reusing, reverse engineering or using it to train AI is not permitted without written permission. See [LICENSE](LICENSE). To ask for permission, contact me on [LinkedIn](https://www.linkedin.com/in/gaurav-warke-b5493b394).
