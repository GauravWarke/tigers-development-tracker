"""Step 5: young-player tracker (Python).

Plain words:
  For every Richmond player under 23 who played 5+ games in 2026:
    - work out his output per full game (adjusted for time on ground)
    - compare it with all under-23 players in the league (percentile)
    - check whether he held his level across the season (first half vs second half)
Input:  data/clean/player_match.csv
Output: outputs/young_tracker_2026.csv, outputs/young_tracker_by_game_2026.csv
"""
import pandas as pd

MIN_GAMES = 5          # need at least 5 games to say anything
MIN_TOG = 20           # games under 20% time on ground (mostly subs) are left out
METRICS = {            # column -> label used in the brief
    "pressure_acts": "Pressure acts",
    "contested_poss": "Contested possessions",
    "disposals": "Disposals",
    "score_involvements": "Score involvements",
    "intercepts": "Intercepts",
}

p = pd.read_csv("data/clean/player_match.csv")
p = p[(p["season"] == 2026) & (~p["is_final"]) & (p["tog_pct"] >= MIN_TOG)].copy()

# per full game = raw count / share of the game played (e.g. 10 at 80% TOG -> 12.5)
for m in METRICS:
    p[f"{m}_pfg"] = p[m] / (p["tog_pct"] / 100)

young = p[p["is_young"]]
season = young.groupby(["player_id", "player_name", "team"]).agg(
    games=("match_id", "nunique"), age=("age_at_season_start", "first"),
    avg_tog=("tog_pct", "mean"),
    **{f"{m}_pfg": (f"{m}_pfg", "mean") for m in METRICS}).reset_index()
season = season[season["games"] >= MIN_GAMES]

# percentile vs every under-23 player in the league with 5+ games (0 = lowest, 100 = highest)
for m in METRICS:
    season[f"{m}_pctile"] = (season[f"{m}_pfg"].rank(pct=True) * 100).round(0)

# trend: average of his second half of games minus first half (his own games, in order)
young = young.sort_values(["player_id", "round_number"])
young["game_no"] = young.groupby("player_id").cumcount() + 1
young["n_games"] = young.groupby("player_id")["game_no"].transform("max")
young["half"] = (young["game_no"] > young["n_games"] / 2).map({False: "first", True: "second"})
halves = young.pivot_table(index="player_id", columns="half", values=[f"{m}_pfg" for m in METRICS], aggfunc="mean")
for m in METRICS:
    season = season.merge((halves[(f"{m}_pfg", "second")] - halves[(f"{m}_pfg", "first")]).rename(f"{m}_change").reset_index(),
                          on="player_id", how="left")

ric = season[season["team"] == "Richmond"].round(1).sort_values("pressure_acts_pctile", ascending=False)
ric.to_csv("outputs/young_tracker_2026.csv", index=False)
young[young["team"] == "Richmond"][["player_name", "round_number", "game_no", "tog_pct"] + list(METRICS) +
      [f"{m}_pfg" for m in METRICS]].round(1).to_csv("outputs/young_tracker_by_game_2026.csv", index=False)

print("league under-23 players with 5+ games:", len(season), "| Richmond:", len(ric))
cols = ["player_name", "games", "age", "avg_tog"] + [f"{m}_pctile" for m in METRICS] + ["pressure_acts_change", "disposals_change", "contested_poss_change"]
print(ric[cols].to_string(index=False))
