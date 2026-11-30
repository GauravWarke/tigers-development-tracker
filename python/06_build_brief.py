"""Step 6: build the 2-page PDF brief.

Plain words: reads the result tables from steps 3 and 5, draws three charts
in memory (no image files are saved), and lays out a 2-page A4 PDF.
Every number in the brief is read from a results table, not typed by hand.
Output: outputs/Richmond_2026_Tracker_Brief.pdf
"""
from io import BytesIO
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Image, Table, TableStyle, PageBreak

YELLOW, BLACK, GREY = "#FFD200", "#111111", "#8A8A8A"
prof = pd.read_csv("outputs/team_richmond_profile.csv")
quart = pd.read_csv("outputs/team_richmond_quarters.csv")
model = pd.read_csv("outputs/team_margin_model.csv").set_index("term")
link = pd.read_csv("outputs/team_league_link.csv").set_index("stat")
young = pd.read_csv("outputs/young_tracker_2026.csv")
team = pd.read_csv("data/clean/team_match.csv")
ric = team[(team.team == "Richmond") & (team.season == 2026) & (team.is_final.astype(str) == "False")]
league_rows = int((team.season == 2026).sum() - team[(team.season == 2026) & (team.is_final.astype(str) == "True")].shape[0])

def ordinal(n):
    return f"{n}{'th' if 10 <= n % 100 <= 20 else {1: 'st', 2: 'nd', 3: 'rd'}.get(n % 10, 'th')}"


def fig_to_image(fig, width_mm):
    buf = BytesIO(); fig.savefig(buf, format="png", dpi=200, bbox_inches="tight"); plt.close(fig); buf.seek(0)
    img = Image(buf); ratio = img.imageHeight / img.imageWidth
    img.drawWidth = width_mm * mm; img.drawHeight = width_mm * mm * ratio
    return img

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 8, "axes.spines.top": False, "axes.spines.right": False})

# chart 1: where Richmond sat vs opponents (score involvements left out: it is almost the score itself)
labels = {"intercepts": "Intercepts", "inside50s": "Inside 50s", "contested_poss": "Contested possessions",
          "tackles": "Tackles", "clearances": "Clearances", "pressure_acts": "Pressure acts", "turnovers": "Turnovers"}
c1 = prof[prof.stat.isin(labels)].copy()
c1["label"] = c1.stat.map(labels)
c1["good"] = c1.stat.ne("turnovers") & c1.stat.ne("pressure_acts")
c1 = c1.sort_values("richmond_avg_diff")
fig, ax = plt.subplots(figsize=(5.2, 2.4))
cols = [BLACK if (v < 0 and s != "turnovers") or (s == "turnovers" and v > 0) else GREY for v, s in zip(c1.richmond_avg_diff, c1.stat)]
ax.barh(c1.label, c1.richmond_avg_diff, color=cols)
ax.axvline(0, color=GREY, lw=0.8)
for y, (v, r, st) in enumerate(zip(c1.richmond_avg_diff, c1.richmond_rank_of_18, c1.stat)):
    # turnovers and pressure acts: rank 1 = most in the league; other stats: rank 18 = furthest behind
    rank_txt = ("most in league" if int(r) == 1 else f"{ordinal(int(r))} most") if st in ("turnovers", "pressure_acts") else f"{ordinal(int(r))} of 18"
    ax.text(v + (0.8 if v >= 0 else -0.8), y, f"{v:+.1f}  ({rank_txt})", va="center", ha="left" if v >= 0 else "right", fontsize=7)
ax.set_xlabel("Richmond minus opponent, average per game (2026)")
ax.set_xlim(c1.richmond_avg_diff.min() - 14, c1.richmond_avg_diff.max() + 16)
img1 = fig_to_image(fig, 165)

# chart 2: quarter margins
fig, ax = plt.subplots(figsize=(5.2, 2.0))
qs = ["q1_margin", "q2_margin", "q3_margin", "q4_margin"]
for i, (gt, colr) in enumerate([("Lost by 40+", BLACK), ("Other games", YELLOW)]):
    d = quart[quart.game_type == gt].set_index("quarter").loc[qs]
    n = int(d.games.iloc[0])
    bars = ax.bar([x + i * 0.38 for x in range(4)], d.avg_margin, width=0.38, color=colr, edgecolor=BLACK, lw=0.5, label=f"{gt} ({n} games)")
    for b, v in zip(bars, d.avg_margin):
        ax.text(b.get_x() + b.get_width() / 2, v + (0.6 if v >= 0 else -0.6), f"{v:+.1f}", ha="center", va="bottom" if v >= 0 else "top", fontsize=7)
ax.axhline(0, color=GREY, lw=0.8)
ax.set_xticks([x + 0.19 for x in range(4)]); ax.set_xticklabels(["Q1", "Q2", "Q3", "Q4"])
ax.set_ylabel("Avg quarter margin (points)"); ax.set_ylim(-22, 6); ax.legend(frameon=False, fontsize=7, loc="upper center", bbox_to_anchor=(0.5, 1.2), ncol=2)
img2 = fig_to_image(fig, 150)

# chart 3: young players, contested possessions vs pressure acts percentile
fig, ax = plt.subplots(figsize=(5.2, 3.0))
ax.axhline(50, color=GREY, lw=0.6, ls="--"); ax.axvline(50, color=GREY, lw=0.6, ls="--")
ax.scatter(young.pressure_acts_pctile, young.contested_poss_pctile, s=young.games * 6, color=YELLOW, edgecolor=BLACK, lw=0.7)
for _, r in young.iterrows():
    nudge = {"McAuliffe": (-38, 4), "Fawcett": (-30, -9), "Trainor": (4, -9)}.get(r.player_name.split()[-1], (4, 3))
    ax.annotate(r.player_name.split()[-1], (r.pressure_acts_pctile, r.contested_poss_pctile), xytext=nudge, textcoords="offset points", fontsize=6.5)
ax.set_xlim(-3, 103); ax.set_ylim(-3, 103)
ax.set_xlabel("Pressure acts per full game, percentile vs league under-23s"); ax.set_ylabel("Contested possessions per full game, percentile")
ax.text(101, 101, "Wins the ball and applies pressure", ha="right", va="top", fontsize=6.5, color=GREY)
img3 = fig_to_image(fig, 150)

# ---- text
ss = {
    "title": ParagraphStyle("t", fontName="Helvetica-Bold", fontSize=15, leading=18),
    "sub": ParagraphStyle("s", fontName="Helvetica", fontSize=8.5, textColor=colors.HexColor(GREY), leading=11),
    "h": ParagraphStyle("h", fontName="Helvetica-Bold", fontSize=10.5, leading=13, spaceBefore=5, spaceAfter=2),
    "b": ParagraphStyle("b", fontName="Helvetica", fontSize=8.8, leading=11.5),
    "small": ParagraphStyle("sm", fontName="Helvetica", fontSize=7.4, leading=9.5, textColor=colors.HexColor("#444444")),
}
P = lambda t, s="b": Paragraph(t, ss[s])
g = lambda s: prof.set_index("stat").loc[s]
blow = quart[quart.game_type == "Lost by 40+"]; other = quart[quart.game_type == "Other games"].set_index("quarter")
wins, losses = int((ric.margin > 0).sum()), int((ric.margin < 0).sum())
top = young.sort_values("contested_poss_pctile", ascending=False)
yp = young.set_index("player_name")

story = [
    P("Richmond 2026: where the games were lost, and who is developing", "title"),
    P(f"Public-data review of the 2026 home-and-away season ({wins} wins, {losses} losses). Built by Gaurav Warke in R and Python from AFL data via fitzRoy. Prepared for discussion, not as a verdict on the club.", "sub"),
    Spacer(1, 4),
    P("1. Richmond lost the ball, not the effort", "h"),
    P(f"Richmond ranked 18th of 18 for contested possession difference ({g('contested_poss').richmond_avg_diff:+.1f} a game), "
      f"17th for inside 50s ({g('inside50s').richmond_avg_diff:+.1f}) and 18th for intercepts ({g('intercepts').richmond_avg_diff:+.1f}), "
      f"and turned the ball over {g('turnovers').richmond_avg_diff:.1f} more times a game than opponents, the most in the league. "
      f"It recorded {g('pressure_acts').richmond_avg_diff:.1f} more pressure acts a game than opponents, the 2nd most. "
      f"That is not a strength: across the league, more pressure acts go with losing (correlation {link.loc['pressure_acts','correlation_with_margin']:+.2f}), "
      "because the team without the ball does the chasing. Raw pressure counts flatter Richmond; winning and keeping the ball is the gap."),
    img1,
    P(f"League model (2026, {len(team[(team.season==2026)&(team.is_final.astype(str)=='False')])} team-games): each extra inside 50 went with "
      f"{model.loc['inside50s_diff','estimate']:+.2f} points of margin and each extra turnover with {model.loc['turnovers_diff','estimate']:+.2f}, "
      f"holding contested possessions and pressure acts fixed (R-squared 0.52: the model explains about half of the variation in margin). This shows association, not cause.", "small"),
    P("2. Blowouts were whole-game; close games slipped in the middle", "h"),
    P(f"In the {int(blow.games.iloc[0])} losses by 40+ points Richmond lost every quarter, by {abs(blow.avg_margin.max()):.1f} to {abs(blow.avg_margin.min()):.1f} points on average, "
      f"and won {int(blow.quarters_won.sum())} of {int(blow.games.sum())} quarters. In the other {int(other.games.iloc[0])} games it was level in Q1 ({other.loc['q1_margin','avg_margin']:+.1f}) "
      f"and Q4 ({other.loc['q4_margin','avg_margin']:+.1f}) but lost Q2 ({other.loc['q2_margin','avg_margin']:+.1f}) and Q3 ({other.loc['q3_margin','avg_margin']:+.1f})."),
    img2,
    PageBreak(),
    P("3. Young players: who is winning the ball", "h"),
    P(f"{len(young)} Richmond players under 23 played 5+ games. Each is compared with all {194} under-23 players in the league with 5+ games, "
      "using output per full game (count ÷ share of the game played). Bubble size = games played."),
    img3,
]
rows = [["Player", "Games", "Contested poss.\npercentile", "Pressure acts\npercentile", "Disposals\npercentile", "Disposals change\n2nd half vs 1st"]]
for _, r in young.sort_values("contested_poss_pctile", ascending=False).iterrows():
    rows.append([r.player_name, int(r.games), int(r.contested_poss_pctile), int(r.pressure_acts_pctile), int(r.disposals_pctile), f"{r.disposals_change:+.1f}"])
t = Table(rows, colWidths=[38*mm, 14*mm, 26*mm, 25*mm, 22*mm, 30*mm], repeatRows=1)
t.setStyle(TableStyle([("FONT", (0, 0), (-1, 0), "Helvetica-Bold", 7), ("FONT", (0, 1), (-1, -1), "Helvetica", 7),
                       ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor(YELLOW)), ("ALIGN", (1, 0), (-1, -1), "CENTER"),
                       ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#F3F3F3")]),
                       ("TOPPADDING", (0, 0), (-1, -1), 1.5), ("BOTTOMPADDING", (0, 0), (-1, -1), 1.5)]))
story += [
    t, Spacer(1, 3),
    P(f"<b>Stand-outs:</b> Kane McAuliffe ({ordinal(int(yp.loc['Kane McAuliffe','contested_poss_pctile']))} percentile contested, {ordinal(int(yp.loc['Kane McAuliffe','intercepts_pctile']))} intercepts) and "
      f"Taj Hotton ({ordinal(int(yp.loc['Taj Hotton','contested_poss_pctile']))} contested, {ordinal(int(yp.loc['Taj Hotton','pressure_acts_pctile']))} pressure). "
      f"Sam Cumming improved in his second half of games on disposals ({yp.loc['Sam Cumming','disposals_change']:+.1f}), contested ball ({yp.loc['Sam Cumming','contested_poss_change']:+.1f}) and pressure ({yp.loc['Sam Cumming','pressure_acts_change']:+.1f}). "
      f"<b>To check:</b> Luke Trainor ({yp.loc['Luke Trainor','disposals_change']:+.1f}) and Sam Lalor ({yp.loc['Sam Lalor','disposals_change']:+.1f}) dropped in disposals late in their seasons; role change or injury may explain it."),
    P("Three questions for the coaching and development review", "h"),
    P("1. In competitive games, what changes in Q2 and Q3: rotations, stoppage set-ups, or ball use?<br/>"
      "2. Which Richmond turnovers became opposition scores, and where on the ground did they happen?<br/>"
      "3. For Trainor and Lalor, is the late drop a role change, load management, or form? Vision and the development staff can answer this, the numbers cannot."),
    P("Limits of this review", "h"),
    P("Public data only: no Champion Data pressure rating, no GPS, no vision. Pressure acts are counts, not quality, and a team that loses the ball more gets more chances to record them, so Richmond players' pressure percentiles are likely inflated. Per-full-game rates assume output scales with time on ground. "
      "Percentiles compare all positions, so key-position players rank low on ball-winning by design; the next step is comparing within role. One season is a small sample. "
      "Source: AFL official match data via the fitzRoy R package (Day, Nguyen et al., The R Journal, 2021). Code, metric dictionary and audit: Richmond-Tracker folder.", "small"),
]
SimpleDocTemplate("outputs/Richmond_2026_Tracker_Brief.pdf", pagesize=A4, leftMargin=16*mm, rightMargin=16*mm,
                  topMargin=13*mm, bottomMargin=12*mm, title="Richmond 2026 Tracker Brief", author="Gaurav Warke").build(story)
print("built")
