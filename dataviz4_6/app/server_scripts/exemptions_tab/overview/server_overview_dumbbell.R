# ============================================================
# ==== OVERVIEW: DUMBBELL CHART ==============================
# ============================================================

# The two shares drawn on each row.
dumbbell_measures <- tribble(
  ~measure,      ~name,
  "strong_rate", "Strong exemption: no access to your record",
  "any_rate",    "Any exemption (strong or limited)"
)

# The two dot colors, in the same order: the stronger claim takes cerulean and the wider
# one the lighter comparison cerulean.
dumbbell_colors <- unname(exemption_colors[c("strong", "limited")])

# Layout, in the x-axis's units (a share, so 0.01 is one percentage point).
axis_max    <- 1       # the axis runs the full 0% to 100%, the same for every recipient
label_gap   <- 0.015   # between a row's right-hand dot and its label
right_room  <- 0.3     # right of 100%: room for the labels and the "opens" mark

# One row per department: a dot at its strong-exemption share, a dot at its share with
# any exemption, and a line between them.
make_overview_dumbbell_plot <- function(rates, reference) {
  ordered <- department_order(rates)

  rows <- bind_rows(rates, reference) %>%
    mutate(
      is_reference = department == all_departments,
      # Too few systems for the share to be steady: the row is drawn faded.
      is_small     = !is_reference & systems > 0 & systems < min_systems,
      # Every row spells out both of its dots: the strong share is the one the chart
      # is read for, so it is printed and not left to be read off the axis.
      label = if_else(
        systems == 0,
        "No systems for this recipient",
        str_glue("{percent(strong_rate, 1)} strong · {percent(any_rate, 1)} any · {comma(systems)} systems"))
    )

  drawn <- rows %>% filter(systems > 0)
  dots  <- drawn %>%
    pivot_longer(all_of(dumbbell_measures$measure), names_to = "measure", values_to = "rate") %>%
    left_join(dumbbell_measures, by = "measure") %>%
    mutate(name = factor(name, levels = dumbbell_measures$name))

  # The reference row's two dots: each gets a dashed line down the chart.
  reference_lines <- dots %>% filter(is_reference)

  ggplot(rows, aes(y = department)) +
    geom_segment(data = reference_lines,
                 aes(x = rate, xend = rate, y = 0.5, yend = length(ordered) + 1,
                     colour = name),
                 linetype = "dashed", linewidth = 0.5, show.legend = FALSE) +
    geom_hline(yintercept = length(ordered) + 0.5, linewidth = 0.8,
               colour = project_colors[["navy"]]) +
    geom_segment(data = drawn, aes(x = strong_rate, xend = any_rate, yend = department,
                                   alpha = is_small),
                 colour = project_colors[["gray_light"]], linewidth = 1.6) +
    geom_point(data = dots, aes(x = rate, colour = name, alpha = is_small), size = 3.6) +
    # Each label sits on a patch of the chart's background color, so the dashed lines
    # and the gridlines pass behind the words and not through them. A faded row's label
    # is gray, like its dots.
    chart_text(geom_label, data = rows %>% filter(!is_small),
               aes(x = coalesce(any_rate, 0), label = label),
               hjust = 0, nudge_x = label_gap, size = 3.3,
               fill = chart_background, border.colour = NA,
               label.padding = unit(0.18, "lines")) +
    chart_text(geom_label, data = rows %>% filter(is_small),
               aes(x = any_rate, label = label),
               hjust = 0, nudge_x = label_gap, size = 3.3,
               fill = chart_background, border.colour = NA,
               label.padding = unit(0.18, "lines"),
               colour = project_colors[["gray"]]) +
    chart_text(geom_text, data = drawn %>% filter(!is_reference),
               aes(x = axis_max + right_room - 0.01, label = "›"), size = 5.5,
               colour = project_colors[["gray"]]) +
    # The rows in a fixed order, bottom to top: a department with no dots to draw would
    # otherwise be moved to the end, above the reference row.
    scale_y_discrete(limits = c(ordered, all_departments),
                     expand = expansion(add = c(0.6, 0.6))) +
    scale_colour_manual(values = dumbbell_colors, name = NULL) +
    scale_alpha_manual(values = c(`FALSE` = 1, `TRUE` = 0.35), guide = "none") +
    scale_x_continuous(limits = c(0, axis_max + right_room), breaks = seq(0, axis_max, 0.1),
                       labels = label_percent(accuracy = 1), expand = expansion(c(0.01, 0)),
                       position = "top") +
    labs(x = "Share of the department's systems of records", y = NULL) +
    theme_project() +
    theme_horizontal_bars() +
    theme(axis.title.x.top = element_text(hjust = 0, margin = margin(b = 8)),
          plot.background  = element_rect(fill = chart_background, colour = NA))
}

# ---- make a reactive so the chart is built once per change ----
overview_dumbbell_plot <- reactive({
  make_overview_dumbbell_plot(
    rates     = rates(),
    reference = reference()
  )
})

output$overview <- renderPlot({
  check_against_brief(overview_dumbbell_plot())
}, res = 96) %>%
  bindCache(input$recipient)

# ---- Hover and click: what the browser needs to know about each row ----
# The hover band is moved by overview_hover.js (www/exemptions_tab/overview), in the browser, so it follows the
# pointer with no round trip to the server, and the same script reports a click on a
# row.
observe({
  ordered <- department_order(rates())

  hover_rows <- rates() %>%
    arrange(match(department, ordered)) %>%
    transmute(
      department,
      figures = str_glue("{percent(strong_rate, 1)} strong · {percent(any_rate, 1)} any"),
      opens   = systems > 0
    )

  session$sendCustomMessage("overview_rows", as.list(hover_rows))
})

# ---- INTERACTION 2: a click on a department's row opens it ----
# overview_hover.js sends the name of the department whose row was clicked, wherever
# on the row the click lands.
observeEvent(input$overview_open, {
  opens <- rates() %>% filter(systems > 0) %>% pull(department)
  if (input$overview_open %in% opens) open_department(input$overview_open)
})
