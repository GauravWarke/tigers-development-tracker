# Richmond 2026 Tracker - Shiny dashboard
#
# Plain words: a 5-page dashboard that shows the results already made by the
# R and Python scripts. It does no new analysis; every number is read from a CSV.
#
# Run from the project folder (Richmond-Tracker):
#   shiny::runApp("app")
#
# Design: black and Richmond yellow, a diagonal yellow "sash" band on each page
# header, big condensed headings, numbered section rail, and "finding rows"
# (a sentence + a big number + rank) for team stats.

library(shiny)
library(bslib)
library(ggplot2)
library(dplyr)
library(tidyr)
library(ggrepel)   # labels that move apart so they do not overlap

# ---- 1. Read the result tables ----------------------------------------------
# All files live in the app's own "data" folder (made by R/05_prepare_app_data.R),
# so the app runs anywhere: locally, on shinyapps.io, or after cloning the repo.
read_out <- function(f) read.csv(file.path("data", f))

profile   <- read_out("team_richmond_profile.csv")
quarters  <- read_out("team_richmond_quarters.csv")
link      <- read_out("team_league_link.csv")
model     <- read_out("team_margin_model.csv")
five      <- read_out("richmond_five_seasons.csv")
young     <- read_out("young_tracker_2026.csv")
by_game   <- read_out("young_tracker_by_game_2026.csv")
matches   <- read_out("richmond_matches_2026.csv")
demands   <- read_out("match_demands_2026.csv")
demands_by_team <- read_out("match_demands_by_team_2026.csv")   # every club, by position group
quarters_by_team <- read_out("quarters_by_team_2026.csv")        # every club's average quarter margin
team_matches <- read_out("team_matches_2026.csv")                # every club's games, round by round

# Clubs to compare Richmond with, in dropdowns (Fremantle finished on top of the ladder)
other_clubs <- sort(setdiff(unique(team_matches$team), "Richmond"))

# ---- 2. Colours and theme ---------------------------------------------------
YEL <- "#FFD200"; BLK <- "#0E0E0E"; INK <- "#1A1A1A"; MUTE <- "#B0B0B0"; PAPER <- "#F4F2EC"
# Data colours chosen to stand out on black (no greys): yellow, coral, sky blue, white
CORAL <- "#FF6B5B"; SKY <- "#5BC8FF"; WHITE <- "#FFFFFF"

theme_app <- bs_theme(
  version = 5, bg = BLK, fg = "#EDEDED", primary = YEL, secondary = MUTE,
  base_font = font_google("Inter", local = FALSE), heading_font = font_google("Oswald", local = FALSE),
  code_font = font_google("JetBrains Mono", local = FALSE), "border-radius" = "14px"
)

# ggplot style used by every chart
gg_theme <- theme_minimal(base_size = 14) +
  theme(plot.background = element_rect(fill = INK, colour = NA),
        panel.background = element_rect(fill = INK, colour = NA),
        panel.grid.minor = element_blank(),
        panel.grid.major = element_line(colour = "#2C2C2C"),
        text = element_text(colour = "#F2F2F2"), axis.text = element_text(colour = "#E0E0E0", size = 12),
        axis.title = element_text(colour = "#F2F2F2", size = 12),
        legend.position = "top", legend.title = element_blank(), legend.text = element_text(size = 14))

# ---- 3. Small building blocks -----------------------------------------------
# Page header: number + big title + one-line point, on a black band with a yellow sash
page_header <- function(num, title, point) {
  div(class = "rt-header",
      div(class = "rt-sash"),
      div(class = "rt-num", num),
      h1(class = "rt-title", title),
      p(class = "rt-point", point))
}

# One "finding row": label, sentence, big number, rank
finding_row <- function(label, sentence, value, rank_text, bad = TRUE) {
  div(class = "rt-row",
      div(class = "rt-row-label", label, div(class = "rt-row-rank", rank_text)),
      div(class = "rt-row-text", HTML(sentence)),
      div(class = paste("rt-row-value", if (bad) "bad" else "ok"), value))
}

kpi <- function(value, label) div(class = "rt-kpi", div(class = "rt-kpi-v", value), div(class = "rt-kpi-l", label))

ordinal <- function(n) paste0(n, ifelse(n %% 100 %in% 11:13, "th", c("th","st","nd","rd", rep("th", 6))[n %% 10 + 1]))
g <- function(s) profile[profile$stat == s, ]

stat_rows <- list(
  list("contested_poss", "Contested ball", "Won the ball in dispute <b>%s</b> fewer times a game than opponents.", TRUE),
  list("inside50s", "Territory", "Went inside 50 <b>%s</b> fewer times a game. Inside 50s were the strongest single link to margin in the league model.", TRUE),
  list("intercepts", "Intercepts", "Won the ball back from the opposition <b>%s</b> fewer times a game.", TRUE),
  list("turnovers", "Ball use", "Turned the ball over <b>%s</b> more times a game than opponents, the most in the league.", TRUE),
  list("clearances", "Stoppages", "Clearances were close to even: <b>%s</b> a game. Stoppages were not the main gap.", FALSE),
  list("pressure_acts", "Pressure", "Recorded <b>%s</b> more pressure acts than opponents. Across the league more pressure acts go with losing, because the side without the ball does the chasing.", FALSE)
)

# Custom styling, kept in one place (Shiny reads it as part of the R app)
app_style <- tags$style(HTML(sprintf("
  body { background:%1$s; font-size:18px; line-height:1.55; }
  .tab-content > .tab-pane { padding:0 3rem 3rem 3rem; }
  .irs--shiny .irs-bar, .irs--shiny .irs-single, .irs--shiny .irs-from, .irs--shiny .irs-to { background:%2$s; border-color:%2$s; color:%1$s; }
  .irs--shiny .irs-grid-text, .irs--shiny .irs-min, .irs--shiny .irs-max { color:#E0E0E0; font-size:.85rem; }
  .card { background:%4$s; border:1px solid #2E2E2E; }
  .navbar { background:%1$s !important; border-bottom:1px solid #222; }
  .navbar .nav-link { font-family:'Oswald'; letter-spacing:.06em; text-transform:uppercase; font-size:1rem; color:#D6D6D6 !important; }
  .navbar .nav-link.active { color:%2$s !important; border-bottom:2px solid %2$s; }
  .rt-header { position:relative; overflow:hidden; padding:2.2rem 0 1.6rem 0; margin-bottom:1rem; }
  .rt-sash { position:absolute; right:-4%%; top:-60%%; width:16%%; height:240%%; background:%2$s; transform:rotate(28deg); opacity:.92; }
  .rt-num { font-family:'JetBrains Mono'; color:%2$s; font-size:.8rem; letter-spacing:.2em; position:relative; }
  .rt-title { font-family:'Oswald'; font-weight:700; text-transform:uppercase; font-size:clamp(2.4rem,6vw,4.6rem); line-height:.95; margin:.3rem 0; position:relative; max-width:70%%; }
  .rt-point { color:#E6E6E6; font-size:1.25rem; max-width:62%%; position:relative; }
  .rt-row { display:grid; grid-template-columns:200px 1fr 130px; gap:1.4rem; align-items:center; padding:1.3rem 1.4rem; border-bottom:1px solid #333; }
  .rt-row-label { font-family:'Oswald'; text-transform:uppercase; letter-spacing:.05em; font-size:1.2rem; color:#fff; }
  .rt-row-rank { font-family:'JetBrains Mono'; font-size:.9rem; color:%3$s; margin-top:.25rem; }
  .rt-row-text { color:#F0F0F0; font-size:1.15rem; } .rt-row-text b { color:#fff; }
  .rt-row-value { font-family:'Oswald'; font-size:2.4rem; text-align:right; }
  .rt-row-value.bad { color:%2$s; } .rt-row-value.ok { color:#D0D0D0; }
  .rt-panel { background:%4$s; border-radius:18px; padding:.4rem .2rem; }
  .rt-kpi { background:%4$s; border-radius:16px; padding:1rem 1.2rem; border-left:4px solid %2$s; }
  .rt-kpi-v { font-family:'Oswald'; font-size:2.8rem; color:#fff; line-height:1; }
  .rt-kpi-l { color:#E0E0E0; font-size:1rem; margin-top:.35rem; }
  .rt-note { color:#D6D6D6; font-size:1rem; }
  .form-label, label { font-size:1.05rem; color:#fff; }
  table { font-size:1.1rem; color:#F0F0F0 !important; }
  .rt-card p, .rt-card li { font-size:1.1rem; }
  @media (max-width: 768px) {
    .rt-sash { display:none; }
    .rt-title, .rt-point { max-width:100%%; }
    .tab-content > .tab-pane { padding:0 1rem 2rem 1rem; }
    .rt-row { grid-template-columns:1fr; gap:.4rem; }
    .rt-row-value { text-align:left; }
  }
  .rt-table { width:100%%; border-collapse:collapse; font-variant-numeric:tabular-nums; caption-side:bottom; }
  .rt-table th { font-family:'JetBrains Mono'; font-size:.78rem; letter-spacing:.12em; text-transform:uppercase; color:%2$s; padding:.6rem .7rem; border-bottom:2px solid %2$s; text-align:left; }
  .rt-table td { padding:.85rem .7rem; border-bottom:1px solid #2E2E2E; color:#F2F2F2; font-size:1.1rem; vertical-align:middle; }
  .rt-table tbody tr:hover { background:#232323; }
  .rt-t-season { font-family:'Oswald'; font-size:1.35rem !important; color:#fff; }
  .rt-t-coach { color:#E0E0E0 !important; font-size:1rem !important; }
  .rt-t-num { text-align:right; white-space:nowrap; }
  .rt-t-pct { display:flex; align-items:center; gap:.7rem; }
  .rt-t-bar-wrap { flex:1; height:8px; background:#2A2A2A; border-radius:99px; overflow:hidden; min-width:60px; }
  .rt-t-bar { height:100%%; border-radius:99px; }
  .rt-table caption { color:#D6D6D6; font-size:.85rem; padding-top:.7rem; }
  .rt-card { background:%5$s; color:%1$s; border-radius:18px; padding:1.3rem; height:100%%; }
  .rt-card h4 { font-family:'Oswald'; text-transform:uppercase; }
  .rt-card .tag { display:inline-block; background:%1$s; color:%2$s; font-size:.7rem; padding:.15rem .55rem; border-radius:99px; font-family:'JetBrains Mono'; }
", BLK, YEL, MUTE, INK, PAPER)))

# ---- 4. Pages ----------------------------------------------------------------
wins <- sum(matches$margin > 0); losses <- sum(matches$margin < 0)

page_overview <- nav_panel("01 Overview",
  page_header("01 / OVERVIEW", "Lost the ball, not the effort",
              sprintf("Richmond 2026: %d wins, %d losses. Where the games went, and which young players are growing.", wins, losses)),
  layout_columns(col_widths = c(3, 3, 3, 3),
    kpi(sprintf("%+.1f", g("contested_poss")$richmond_avg_diff), "Contested possession difference a game (18th of 18)"),
    kpi(sprintf("%+.1f", g("turnovers")$richmond_avg_diff), "Extra turnovers a game vs opponents (most in league)"),
    kpi(sum(quarters$quarters_won[quarters$game_type == "Lost by 40+"]), "Quarters won in the 12 losses by 40+ (of 48)"),
    kpi(nrow(young), "Under-23 players tracked (5+ games)")),
  br(),
  layout_columns(col_widths = c(4, 4, 4),
    div(class = "rt-card", span(class = "tag", "02 TEAM"), h4("Where games were lost"), p("Team stats against opponents, ranked across all 18 clubs.")),
    div(class = "rt-card", span(class = "tag", "03 QUARTERS"), h4("When games were lost"), p("Heavy losses against closer games, quarter by quarter.")),
    div(class = "rt-card", span(class = "tag", "04 PLAYERS"), h4("Who is developing"), p("Every under-23 against the league's young players.")))
)

page_team <- nav_panel("02 Team",
  page_header("02 / TEAM", "Where the games went",
              "Richmond minus opponent, average per game. Rank is out of 18 clubs."),
  div(class = "rt-panel",
      lapply(stat_rows, function(r) {
        row <- g(r[[1]]); v <- row$richmond_avg_diff; rk <- row$richmond_rank_of_18
        rank_text <- if (r[[1]] %in% c("turnovers", "pressure_acts")) paste(ordinal(rk), "most") else paste(ordinal(rk), "of 18")
        finding_row(r[[2]], sprintf(r[[3]], format(abs(v), nsmall = 1)), sprintf("%+.1f", v), rank_text, bad = r[[4]])
      })),
  br(),
  layout_columns(col_widths = c(4, 4, 4),
    selectInput("match_club", "Compare Richmond with", choices = other_clubs, selected = "Fremantle"),
    selectInput("match_stat", "Stat, per game (team minus opponent)",
                choices = c("Final margin" = "margin", "Contested possessions" = "contested_poss_diff",
                            "Inside 50s" = "inside50s_diff", "Clearances" = "clearances_diff",
                            "Turnovers" = "turnovers_diff", "Pressure acts" = "pressure_acts_diff",
                            "Tackles" = "tackles_diff")),
    div()),
  card(full_screen = TRUE, card_header("Match by match: Richmond vs the club you picked"),
       plotOutput("match_compare_plot", height = "400px"),
       div(class = "rt-note", style = "padding:0 1rem .8rem", uiOutput("match_compare_note"))),
  br(),
  p(class = "rt-note", sprintf(
    "League model (414 team-games): each extra inside 50 went with %+.2f points of margin and each extra turnover with %+.2f, holding contested possessions and pressure acts fixed. R-squared 0.52. Association, not cause.",
    model$estimate[model$term == "inside50s_diff"], model$estimate[model$term == "turnovers_diff"]))
)

page_quarters <- nav_panel("03 Quarters",
  page_header("03 / QUARTERS", "Blowouts all game. Close games slip mid-game.",
              "Average quarter margin. Heavy losses were lost in every quarter; closer games were lost in Q2 and Q3."),
  layout_columns(col_widths = c(6, 6),
    sliderInput("blowout", "Call a loss 'heavy' when it is by this many points or more", min = 20, max = 80, value = 40, step = 5, width = "100%"),
    sliderInput("rounds", "Rounds to include", min = min(matches$round_number), max = max(matches$round_number),
                value = range(matches$round_number), step = 1, width = "100%")),
  layout_columns(col_widths = c(7, 5),
    card(full_screen = TRUE, card_header("Average quarter margin"), plotOutput("quarter_plot", height = "420px")),
    card(full_screen = TRUE, card_header("Match by match"), plotOutput("margin_plot", height = "420px"))),
  br(),
  layout_columns(col_widths = c(4, 8),
    div(selectInput("quarter_club", "Compare Richmond's quarters with", choices = other_clubs, selected = "Fremantle"),
        div(class = "rt-note", "Average margin in each quarter across the 2026 home-and-away season, for both clubs. Above zero = won that quarter on average.")),
    card(full_screen = TRUE, card_header("Average quarter margin: Richmond vs the club you picked"),
         plotOutput("quarter_compare_plot", height = "360px")))
)

page_players <- nav_panel("04 Players",
  page_header("04 / PLAYERS", "Who is winning the ball",
              "Per full game (adjusted for time on ground), as a percentile of every under-23 in the league with 5+ games."),
  layout_sidebar(
    sidebar = sidebar(bg = INK, width = 280,
      selectInput("player", "Player", choices = young$player_name, selected = young$player_name[1]),
      selectInput("metric", "Game-by-game stat",
                  choices = c("Contested possessions" = "contested_poss_pfg", "Pressure acts" = "pressure_acts_pfg",
                              "Disposals" = "disposals_pfg", "Score involvements" = "score_involvements_pfg",
                              "Intercepts" = "intercepts_pfg")),
      sliderInput("min_games", "Show players with at least this many games", min = 5, max = 20, value = 5, step = 1),
      uiOutput("player_card")),
    layout_columns(col_widths = c(6, 6),
      card(full_screen = TRUE, card_header("Ball-winning vs pressure, league percentile"), plotOutput("scatter_plot", height = "520px")),
      card(full_screen = TRUE, card_header("Game by game · blue dashed line = his season average"), plotOutput("trend_plot", height = "520px"))))
)

page_history <- nav_panel("05 Five seasons",
  page_header("05 / CONTEXT", "From finals to the rebuild",
              "Home-and-away results, 2022 to 2026. Scoring fell from 98 to about 64 points a game."),
  sliderInput("seasons", "Seasons", min = min(five$season), max = max(five$season), value = range(five$season), step = 1, sep = "", width = "50%"),
  layout_columns(col_widths = c(7, 5),
    card(full_screen = TRUE, card_header("Average points a game"), plotOutput("five_plot", height = "400px")),
    card(card_header("Record by season"), uiOutput("five_table")))
)

page_demands <- nav_panel("07 Match demands",
  page_header("07 / MATCH DEMANDS", "What a real game asks for",
              "Per full game, by position group, 2026. These are the match targets a training drill can be compared with."),
  layout_columns(col_widths = c(4, 8),
    div(
      selectInput("demand_group", "Position group", choices = c("Midfielders", "Forwards", "Backs", "Rucks")),
      selectInput("demand_club", "Compare Richmond with", choices = c("Top four", other_clubs), selected = "Top four"),
      div(class = "rt-note", HTML(paste(
        "<b style='color:#fff'>How to read it:</b> each bar is how much more or less Richmond players did per full game than players in the same position at the club you pick. \"Top four\" = Fremantle, Sydney, Brisbane and Geelong together. Coral = below, yellow = at or above. The table below has all numbers, including the league average.<br><br>",
        "<b style='color:#fff'>Use in training:</b> code the same stats in a drill and compare. A drill well below these numbers is easier than a game.<br><br>",
        "<b style='color:#fff'>Limit:</b> match data only. Richmond's training data would complete the comparison.")))),
    card(full_screen = TRUE, card_header(textOutput("demand_title", inline = TRUE)), plotOutput("demand_plot", height = "400px"))),
  br(),
  card(card_header("Gap to the top four, all position groups"), uiOutput("demand_table"))
)

page_limits <- nav_panel("08 Straight talk",
  page_header("08 / LIMITS", "What this can't tell you",
              "Public data only. These are questions to check with vision, not answers."),
  layout_columns(col_widths = c(6, 6),
    div(class = "rt-card", h4("Limits"), tags$ul(
      tags$li("No Champion Data pressure rating, GPS or vision."),
      tags$li("Pressure acts are counts, not quality, and are inflated for a side that loses the ball often."),
      tags$li("Per-full-game rates assume output scales with time on ground."),
      tags$li("Percentiles compare all positions; key-position players rank low on ball-winning by design."),
      tags$li("One season. Association, not cause."))),
    div(class = "rt-card", h4("Questions for coaches"), tags$ol(
      tags$li("In competitive games, what changes in Q2 and Q3: rotations, stoppage set-ups, or ball use?"),
      tags$li("Which turnovers became opposition scores, and where?"),
      tags$li("For players who dropped late, is it role, load management, or form?")))),
  br(),
  p(class = "rt-note", "Source: AFL official match data via the fitzRoy R package. Metric definitions: docs/metric_dictionary.md.")
)

ui <- page_navbar(
  title = span(style = "font-family:Oswald;letter-spacing:.08em", span(style = sprintf("color:%s", YEL), "TIGERS"), " DEVELOPMENT TRACKER"),
  theme = theme_app, header = app_style, fillable = FALSE,
  page_overview, page_team, page_quarters, page_players, page_history, page_demands, page_limits
)

# ---- 5. Server: draws the charts ---------------------------------------------
server <- function(input, output, session) {

  # matches inside the chosen rounds, labelled by the chosen heavy-loss line
  match_sel <- reactive({
    matches %>% filter(between(round_number, input$rounds[1], input$rounds[2])) %>%
      mutate(game_type = ifelse(margin <= -input$blowout, paste0("Lost by ", input$blowout, "+"), "Other games"))
  })

  output$quarter_plot <- renderPlot({
    match_sel() %>%
      pivot_longer(c(q1_margin, q2_margin, q3_margin, q4_margin), names_to = "quarter", values_to = "q_margin") %>%
      group_by(game_type, quarter) %>% summarise(avg_margin = mean(q_margin), games = n(), .groups = "drop") %>%
      mutate(game_type = paste0(game_type, " (", games, ")")) %>%
      mutate(q = toupper(sub("_margin", "", quarter))) %>%
      ggplot(aes(q, avg_margin, fill = game_type)) +
      geom_col(position = position_dodge(.75), width = .7) +
      geom_hline(yintercept = 0, colour = MUTE) +
      geom_text(aes(label = sprintf("%+.1f", avg_margin), vjust = ifelse(avg_margin < 0, 1.4, -.5)),
                position = position_dodge(.75), colour = "#FFFFFF", size = 5.5) +
      scale_fill_manual(values = c(CORAL, YEL)) +   # heavy losses coral, other games yellow
      scale_y_continuous(expand = expansion(mult = c(.15, .2))) +
      labs(x = NULL, y = "Average quarter margin (points)") + gg_theme
  }, bg = INK, res = 110)

  output$margin_plot <- renderPlot({
    match_sel() %>% mutate(result = ifelse(margin > 0, "Win", ifelse(margin <= -input$blowout, "Heavy loss", "Other loss"))) %>%
      ggplot(aes(round_number, margin, fill = result)) + geom_col(width = .8) +
      geom_hline(yintercept = 0, colour = MUTE) +
      scale_fill_manual(values = c("Win" = YEL, "Other loss" = SKY, "Heavy loss" = CORAL)) +
      labs(x = "Round", y = "Margin") + gg_theme
  }, bg = INK, res = 110)

  output$scatter_plot <- renderPlot({
    young %>% filter(games >= input$min_games) %>% mutate(sel = player_name == input$player) %>%
      ggplot(aes(pressure_acts_pctile, contested_poss_pctile)) +
      geom_hline(yintercept = 50, colour = "#555", linetype = "dashed") + geom_vline(xintercept = 50, colour = "#555", linetype = "dashed") +
      geom_point(aes(size = games, colour = sel), alpha = .9) +
      geom_text_repel(aes(label = sub(".* ", "", player_name), colour = sel), size = 3.4, seed = 1,
                      box.padding = .35, point.padding = .25, force = 2, max.overlaps = Inf,
                      min.segment.length = .3, segment.colour = "#555", segment.size = .3) +
      scale_colour_manual(values = c(`TRUE` = YEL, `FALSE` = SKY), guide = "none") +
      scale_size(range = c(1.8, 4.5), guide = "none") +
      coord_cartesian(xlim = c(0, 100), ylim = c(0, 105)) +
      labs(x = "Pressure acts percentile", y = "Contested possessions percentile") + gg_theme
  }, bg = INK, res = 110)

  output$trend_plot <- renderPlot({
    d <- by_game %>% filter(player_name == input$player)
    lab <- names(which(c("Contested possessions" = "contested_poss_pfg", "Pressure acts" = "pressure_acts_pfg",
                         "Disposals" = "disposals_pfg", "Score involvements" = "score_involvements_pfg",
                         "Intercepts" = "intercepts_pfg") == input$metric))
    ggplot(d, aes(game_no, .data[[input$metric]])) +
      geom_hline(yintercept = mean(d[[input$metric]]), colour = SKY, linetype = "dashed", linewidth = .9) +
      geom_line(colour = YEL, linewidth = 1) + geom_point(colour = YEL, size = 3.5) +
      scale_x_continuous(breaks = seq_len(nrow(d))) +
      labs(x = "His game number (2026)", y = paste(lab, "per full game")) + gg_theme
  }, bg = INK, res = 110)

  output$player_card <- renderUI({
    p <- young[young$player_name == input$player, ]
    div(style = "margin-top:1rem",
        kpi(p$games, sprintf("games · age %.1f at season start · %.0f%% time on ground", p$age, p$avg_tog)),
        br(),
        div(class = "rt-note", HTML(sprintf(
          "Contested %sth · Pressure %sth · Disposals %sth percentile<br>Disposals change, 2nd half vs 1st: <b style='color:#fff'>%+.1f</b>",
          p$contested_poss_pctile, p$pressure_acts_pctile, p$disposals_pctile, p$disposals_change))))
  })

  output$five_plot <- renderPlot({
    five %>% filter(between(season, input$seasons[1], input$seasons[2])) %>%
      select(season, `Points for` = avg_for, `Points against` = avg_against) %>%
      pivot_longer(-season) %>%
      ggplot(aes(season, value, colour = name)) + geom_line(linewidth = 1.2) + geom_point(size = 3) +
      scale_colour_manual(values = c("Points for" = YEL, "Points against" = CORAL)) +
      scale_x_continuous(breaks = five$season) +
      labs(x = NULL, y = "Average points a game") + gg_theme
  }, bg = INK, res = 110)

  # Record table, built as HTML so each column can be styled:
  # season, coach, W-L-D with wins in yellow, and percentage with a small bar.
  # Percentage = points for / points against x 100; 100% means scored as much as conceded.
  output$five_table <- renderUI({
    coach <- c(`2022` = "Hardwick", `2023` = "Hardwick / McQualter", `2024` = "Yze", `2025` = "Yze", `2026` = "Yze")
    d <- five %>% filter(between(season, input$seasons[1], input$seasons[2])) %>% arrange(desc(season))
    max_pct <- max(five$percentage)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      r <- d[i, ]
      bar_col <- if (r$percentage >= 100) YEL else CORAL
      tags$tr(
        tags$td(class = "rt-t-season", r$season),
        tags$td(class = "rt-t-coach", coach[as.character(r$season)]),
        tags$td(class = "rt-t-num", HTML(sprintf("<span style='color:%s'>%d</span>&ndash;%d&ndash;%d", YEL, r$wins, r$losses, r$draws))),
        tags$td(div(class = "rt-t-pct",
          div(class = "rt-t-bar-wrap",
              div(class = "rt-t-bar", style = sprintf("width:%.0f%%;background:%s", 100 * r$percentage / max_pct, bar_col))),
          span(class = "rt-t-num", sprintf("%.1f%%", r$percentage))))
      )
    })
    tags$table(class = "rt-table",
      tags$thead(tags$tr(tags$th("Season"), tags$th("Coach"), tags$th(class = "rt-t-num", "W–L–D"), tags$th("Percentage"))),
      tags$tbody(rows),
      tags$caption("Home-and-away only. Yellow bar = percentage 100% or more (scored more than conceded); coral = below 100%."))
  })
  # Match demands: dot plot for one position group
  metric_labels <- c(contested_poss = "Contested possessions", pressure_acts = "Pressure acts",
                     tackles = "Tackles", disposals = "Disposals")
  # The comparison values: top four (from the original table) or any single club
  demand_compare <- reactive({
    ric <- demands_by_team %>% filter(team == "Richmond", group == input$demand_group) %>%
      select(metric, Richmond = per_full_game)
    other <- if (input$demand_club == "Top four") {
      demands %>% filter(group == input$demand_group) %>% select(metric, Other = Top.four)
    } else {
      demands_by_team %>% filter(team == input$demand_club, group == input$demand_group) %>%
        select(metric, Other = per_full_game)
    }
    inner_join(ric, other, by = "metric")
  })
  output$demand_title <- renderText(paste("Richmond vs", input$demand_club, "-", tolower(input$demand_group)))

  output$demand_plot <- renderPlot({
    # % gap = (Richmond - other) / other x 100. Below zero = Richmond does less.
    demand_compare() %>%
      mutate(metric = factor(metric_labels[metric], levels = rev(metric_labels)),
             pct_gap = 100 * (Richmond - Other) / Other,
             side = ifelse(pct_gap >= 0, "Richmond at or above", "Richmond below"),
             label = sprintf("%+.0f%%  (%.1f vs %.1f)", pct_gap, Richmond, Other)) %>%
      ggplot(aes(pct_gap, metric, fill = side)) +
      geom_col(width = .55) +
      geom_vline(xintercept = 0, colour = WHITE, linewidth = .6) +
      geom_text(aes(label = label, hjust = ifelse(pct_gap >= 0, -0.08, 1.08)), colour = WHITE, size = 4.3) +
      scale_fill_manual(values = c("Richmond at or above" = YEL, "Richmond below" = CORAL)) +
      scale_x_continuous(limits = c(-60, 60), labels = function(x) paste0(x, "%")) +
      labs(x = paste("Richmond vs", input$demand_club, "per full game (% difference)"), y = NULL) + gg_theme
  }, bg = INK, res = 110)

  # Match demands: table of gaps to the top four
  output$demand_table <- renderUI({
    d <- demands %>% mutate(metric = metric_labels[metric]) %>% arrange(group, metric)
    rows <- lapply(seq_len(nrow(d)), function(i) {
      r <- d[i, ]
      gap_col <- if (r$gap_vs_top4 >= 0) YEL else CORAL
      tags$tr(tags$td(class = "rt-t-season", r$group), tags$td(r$metric),
              tags$td(class = "rt-t-num", sprintf("%.1f", r$Richmond)),
              tags$td(class = "rt-t-num", sprintf("%.1f", r$Top.four)),
              tags$td(class = "rt-t-num", sprintf("%.1f", r$League)),
              tags$td(class = "rt-t-num", style = sprintf("color:%s;font-weight:600", gap_col), sprintf("%+.1f", r$gap_vs_top4)))
    })
    tags$table(class = "rt-table",
      tags$thead(tags$tr(tags$th("Group"), tags$th("Stat"), tags$th(class = "rt-t-num", "Richmond"),
                         tags$th(class = "rt-t-num", "Top four"), tags$th(class = "rt-t-num", "League"),
                         tags$th(class = "rt-t-num", "Gap to top four"))),
      tags$tbody(rows),
      tags$caption("Per full game, 2026 home-and-away. Gap = Richmond minus top four: yellow = level or above, coral = below. Top four = most wins, then percentage."))
  })
  # Quarters: Richmond vs a chosen club
  output$quarter_compare_plot <- renderPlot({
    quarters_by_team %>% filter(team %in% c("Richmond", input$quarter_club)) %>%
      mutate(q = toupper(sub("_margin", "", quarter)),
             team = factor(team, levels = c("Richmond", input$quarter_club))) %>%
      ggplot(aes(q, avg_margin, fill = team)) +
      geom_col(position = position_dodge(.75), width = .7) +
      geom_hline(yintercept = 0, colour = WHITE) +
      geom_text(aes(label = sprintf("%+.1f", avg_margin), vjust = ifelse(avg_margin < 0, 1.4, -.5)),
                position = position_dodge(.75), colour = WHITE, size = 4.5) +
      scale_fill_manual(values = setNames(c(YEL, SKY), c("Richmond", input$quarter_club))) +
      scale_y_continuous(expand = expansion(mult = c(.15, .2))) +
      labs(x = NULL, y = "Average quarter margin (points)") + gg_theme
  }, bg = INK, res = 110)

  # Match by match: Richmond vs a chosen club, one line each
  stat_label <- function(x) names(which(c("Final margin" = "margin", "Contested possessions" = "contested_poss_diff",
    "Inside 50s" = "inside50s_diff", "Clearances" = "clearances_diff", "Turnovers" = "turnovers_diff",
    "Pressure acts" = "pressure_acts_diff", "Tackles" = "tackles_diff") == x))
  output$match_compare_plot <- renderPlot({
    d <- team_matches %>% filter(team %in% c("Richmond", input$match_club)) %>%
      mutate(team = factor(team, levels = c("Richmond", input$match_club)))
    ggplot(d, aes(round_number, .data[[input$match_stat]], colour = team)) +
      geom_hline(yintercept = 0, colour = WHITE, linewidth = .5) +
      geom_line(linewidth = 1.1) + geom_point(size = 2.6) +
      scale_colour_manual(values = setNames(c(YEL, SKY), c("Richmond", input$match_club))) +
      scale_x_continuous(breaks = seq(0, 24, 2)) +
      labs(x = "Round", y = paste(stat_label(input$match_stat), "(team minus opponent)")) + gg_theme
  }, bg = INK, res = 110)

  output$match_compare_note <- renderUI({
    s <- team_matches %>% filter(team %in% c("Richmond", input$match_club)) %>%
      group_by(team) %>% summarise(avg = mean(.data[[input$match_stat]]), above = sum(.data[[input$match_stat]] > 0), n = n())
    r <- s[s$team == "Richmond", ]; o <- s[s$team == input$match_club, ]
    HTML(sprintf("Season average: <b style='color:%s'>Richmond %+.1f</b> (ahead in %d of %d games) · <b style='color:%s'>%s %+.1f</b> (ahead in %d of %d). Each point is one game: the team's number minus its opponent's that day. The two clubs played different opponents each round.",
                 YEL, r$avg, r$above, r$n, SKY, input$match_club, o$avg, o$above, o$n))
  })
}

shinyApp(ui, server)
