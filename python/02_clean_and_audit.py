"""Step 2: clean the exported data and audit it.

Plain words:
  - Reads the CSV files made by the R export.
  - Checks them (missing values, zeros, duplicates, coverage by season).
  - Builds two clean tables used by every later step:
      data/clean/team_match.csv    one row per team per match, with opponent numbers
      data/clean/player_match.csv  one row per player per match, tidy column names
  - Writes the audit to outputs/audit_coverage.csv and outputs/audit_summary.md

Run from the project folder:  python python/02_clean_and_audit.py
"""
import pandas as pd

SEASON_START = {2025: "2025-03-06", 2026: "2026-03-05"}   # used for player age
YOUNG_AGE = 23                                             # "young" = under 23 at season start

# raw column name -> short name used in this project
STATS = {
    "disposals": "disposals",
    "contestedPossessions": "contested_poss",
    "uncontestedPossessions": "uncontested_poss",
    "clearances.totalClearances": "clearances",
    "clearances.centreClearances": "centre_clearances",
    "inside50s": "inside50s",
    "tackles": "tackles",
    "tacklesInside50": "tackles_inside50",
    "extendedStats.pressureActs": "pressure_acts",
    "extendedStats.defHalfPressureActs": "def_half_pressure_acts",
    "turnovers": "turnovers",
    "intercepts": "intercepts",
    "scoreInvolvements": "score_involvements",
    "metresGained": "metres_gained",
    "marksInside50": "marks_inside50",
    "extendedStats.centreBounceAttendances": "cba",
}

pm = pd.read_csv("data/player_match_2025_2026.csv", low_memory=False)
rs = pd.read_csv("data/results_2025_2026.csv")
details = pd.read_csv("data/player_details_2026.csv")
quarters = pd.read_csv("data/quarter_scores_2025_2026.csv")

# ------------------------------------------------------------------ 1. audit
audit = []
for season, g in pm.groupby("season"):
    for raw, short in {**STATS, "timeOnGroundPercentage": "tog_pct"}.items():
        audit.append({
            "season": season, "field": short, "raw_column": raw, "rows": len(g),
            "missing": int(g[raw].isna().sum()),      # no value recorded
            "zero": int((g[raw] == 0).sum()),         # a real zero (played, did not get one)
        })
audit = pd.DataFrame(audit)
audit.to_csv("outputs/audit_coverage.csv", index=False)

dup_rows = int(pm.duplicated(["providerId", "player.playerId"]).sum())
matches = pm.groupby("season")["providerId"].nunique()
players_per_team_match = pm.groupby(["providerId", "team.name"]).size()

# ------------------------------------------------------------------ 2. clean player table
p = pm.rename(columns=STATS).rename(columns={
    "providerId": "match_id", "team.name": "team", "player.playerId": "player_id",
    "timeOnGroundPercentage": "tog_pct", "player.player.position": "named_position",
    "round.roundNumber": "round_number", "round.name": "round_name",
    "utcStartTime": "start_time_utc",
})
p["player_name"] = pm["player.givenName"] + " " + pm["player.surname"]
p["is_final"] = ~p["round_name"].str.match(r"^(Round|Opening Round)")   # finals are flagged, not deleted
p["started_as_sub"] = p["named_position"].eq("SUB")
p["opponent"] = p["home.team.name"].where(p["teamStatus"].eq("away"), p["away.team.name"])

# age at season start, from date of birth
dob = details.set_index("providerId")["dateOfBirth"]
p["date_of_birth"] = pd.to_datetime(p["player_id"].map(dob))
p["age_at_season_start"] = (pd.to_datetime(p["season"].map(SEASON_START)) - p["date_of_birth"]).dt.days / 365.25
p["is_young"] = p["age_at_season_start"] < YOUNG_AGE

keep = ["season", "match_id", "round_number", "round_name", "is_final", "start_time_utc", "team", "opponent",
        "teamStatus", "player_id", "player_name", "named_position", "started_as_sub", "tog_pct",
        "date_of_birth", "age_at_season_start", "is_young"] + list(STATS.values())
p = p[keep]
p.to_csv("data/clean/player_match.csv", index=False)

# ------------------------------------------------------------------ 3. team-match table
stat_cols = list(STATS.values())
team = p.groupby(["season", "match_id", "round_number", "round_name", "is_final", "team", "opponent"],
                 as_index=False)[stat_cols].sum()

# scores: one row per team per match
home = rs.rename(columns={"match.matchId": "match_id", "match.homeTeam.name": "team",
                          "homeTeamScore.matchScore.totalScore": "score",
                          "awayTeamScore.matchScore.totalScore": "opp_score"})[["match_id", "team", "score", "opp_score"]]
away = rs.rename(columns={"match.matchId": "match_id", "match.awayTeam.name": "team",
                          "awayTeamScore.matchScore.totalScore": "score",
                          "homeTeamScore.matchScore.totalScore": "opp_score"})[["match_id", "team", "score", "opp_score"]]
scores = pd.concat([home.assign(side="home"), away.assign(side="away")])
team = team.merge(scores, on=["match_id", "team"], how="left", validate="one_to_one")
team["margin"] = team["score"] - team["opp_score"]

# quarter scores, wide: q1..q4 for the team and for the opponent
q = quarters.rename(columns={"match.matchId": "match_id", "periodNumber": "quarter", "score.totalScore": "q_score"})
q = q[q["quarter"] <= 4].pivot_table(index=["match_id", "side"], columns="quarter", values="q_score").add_prefix("q").reset_index()
team = team.merge(q, on=["match_id", "side"], how="left")
opp_side = team["side"].map({"home": "away", "away": "home"})
opp_q = q.rename(columns={f"q{i}": f"opp_q{i}" for i in range(1, 5)}).rename(columns={"side": "opp_side"})
team = team.assign(opp_side=opp_side).merge(opp_q, on=["match_id", "opp_side"], how="left").drop(columns="opp_side")
for i in range(1, 5):
    team[f"q{i}_margin"] = team[f"q{i}"] - team[f"opp_q{i}"]

# opponent totals and differentials (team minus opponent) for every stat
opp = team[["match_id", "team"] + stat_cols].rename(columns={"team": "opponent", **{c: f"opp_{c}" for c in stat_cols}})
team = team.merge(opp, on=["match_id", "opponent"], how="left", validate="one_to_one")
for c in stat_cols:
    team[f"{c}_diff"] = team[c] - team[f"opp_{c}"]
team.to_csv("data/clean/team_match.csv", index=False)

# ------------------------------------------------------------------ 4. checks + summary
ric = team[(team["team"] == "Richmond") & (team["season"] == 2026)]
ric_p = p[(p["team"] == "Richmond") & (p["season"] == 2026)]
young = ric_p[ric_p["is_young"]].groupby("player_name")["match_id"].nunique()
checks = {
    "player-match rows": len(pm),
    "duplicate player-match rows": dup_rows,
    "matches 2025 / 2026": f"{matches[2025]} / {matches[2026]}",
    "players per team per match (min-max)": f"{players_per_team_match.min()}-{players_per_team_match.max()}",
    "team-match rows missing a score": int(team["score"].isna().sum()),
    "team-match rows missing quarter scores": int(team["q1"].isna().sum()),
    "quarter scores add up to final score (share of rows)": round(float((team[["q1", "q2", "q3", "q4"]].sum(axis=1) == team["score"]).mean()), 3),
    "home margin + away margin = 0 in every match": bool((team.groupby("match_id")["margin"].sum() == 0).all()),
    "time on ground unit": f"percent of match, {pm['timeOnGroundPercentage'].min()}-{pm['timeOnGroundPercentage'].max()} (not minutes)",
    "2026 players with no date of birth": int(p[(p.season == 2026)].drop_duplicates("player_id")["date_of_birth"].isna().sum()),
    "2025 players with no date of birth (not on a 2026 list)": int(p[(p.season == 2025)].drop_duplicates("player_id")["date_of_birth"].isna().sum()),
    "Richmond 2026 matches": len(ric),
    "Richmond 2026 wins-losses": f"{int((ric.margin > 0).sum())}-{int((ric.margin < 0).sum())}",
    "Richmond 2026 losses by 40+ points": int((ric.margin <= -40).sum()),
    "Richmond 2026 players used": int(ric_p["player_id"].nunique()),
    "Richmond 2026 players under 23": int(young.size),
    "Richmond 2026 players under 23 with 5+ games": int((young >= 5).sum()),
    "rows where a player started as substitute": int(p["started_as_sub"].sum()),
}
lines = ["# Data audit", "", "Made by `python/02_clean_and_audit.py`. Field-by-field counts are in `audit_coverage.csv`.", "",
         "| Check | Result |", "| --- | --- |"] + [f"| {k} | {v} |" for k, v in checks.items()]
missing_any = audit[audit["missing"] > 0]
lines += ["", "## Missing values", "",
          "No field used in this project has a missing value in either season." if missing_any.empty
          else missing_any.to_markdown(index=False),
          "", "Zero means the player played and did not record that stat. Missing means no value was recorded. They are counted separately."]
open("outputs/audit_summary.md", "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
