# figures/3_do_not_pay_growth.R
# Visualization Exercise 2: the growth of Do Not Pay routine uses in the 15
# executive departments, and which departments added them. Run from the project
# root. Sourcing this file builds the figure as `do_not_pay_chart`; it does not
# save or print it. Needs the cowplot package for stacking.

library(tidyverse)
source("theme_project.R")


# ---- 1. Load ------------------------------------------------------------------

# One row per system with a Do Not Pay routine use and the day it was first
# published, then one row per agency with its place in the federal hierarchy.
do_not_pay <- read_csv("data/FDSW/do-not-pay-systems_2026-10-26.csv", show_col_types = FALSE)
agencies   <- read_csv("data/FDSW/agency-registry_2026-10-06.csv", show_col_types = FALSE)


# ---- 2. Prepare ---------------------------------------------------------------

# The chart opens on March 25, 2025, the day Executive Order 14249 was signed, and ends on
# the day the data were extracted.
chart_start <- as.Date("2025-03-25")
chart_end   <- as.Date("2026-10-26")

# The 15 executive departments
executive_departments <- get_executive_departments(agencies)

# One row per executive-department system: its department and
# the day its first Do Not Pay routine use was published.
first_added <- do_not_pay %>%
  mutate(department = executive_department_of(agency_slug, agencies)) %>%
  filter(!is.na(department)) %>%
  transmute(department = short_department_name(department), added_on = first_added_on)


# ---- 3. Top chart: the running total -----------------------------------------

# The running count of systems, from the chart's first day to its last.
growth <- running_total(first_added$added_on, from = chart_start, to = chart_end)

# The count on the day of the order and on the last day, quoted in the subtitle and label.
start_total <- first(growth$total)
final_total <- last(growth$total)

# Ticks every three months, plus one at the order date so the axis names where it starts.
date_ticks <- c(chart_start, seq(as.Date("2025-06-01"), chart_end, by = "3 months"))

# The y-axis runs to the next hundred above the total, so a later, larger count is never cut off.
y_max <- ceiling(final_total / 100) * 100

# A step line: the count rises on each day a system was added and is flat between.
growth_chart <- ggplot(growth, aes(x = date, y = total)) +
  geom_step(colour = project_colors[["blue"]], linewidth = 1.1) +
  label_line_end(chart_end, final_total, str_glue("{final_total} systems")) +
  scale_x_date(breaks = date_ticks, date_labels = "%b %Y", expand = expansion(0)) +
  scale_y_continuous(limits = c(0, y_max), expand = expansion(0)) +
  labs(
    title = "The growth of Do Not Pay routine uses in the executive departments",
    # The subtitle carries the key interpretation; the caption below carries the definitions.
    # str_glue() fills each {name} with that value.
    subtitle = str_glue(
      "For eight months after Executive Order 14249 ({long_date(chart_start)}) the 15 executive departments ",
      "added almost none;\nthen, from late November 2025, the count climbed from {start_total} ",
      "systems at the order to {final_total}, most of it by May 2026."
    ),
    x = NULL,
    y = "Systems of records"
  ) +
  theme_project() +
  # Room between the axis title and the tick labels beside it.
  theme(axis.title.y = element_text(margin = margin(r = 8)))


# ---- 4. Bottom chart: by department ------------------------------------------

# For each department, the systems it had when the chart opens and those added since.
# complete() adds the departments with none, so all fifteen appear.
periods <- c(str_glue("On {long_date(chart_start)}"), "Added since")

# Pale for the systems already there, cerulean for those added since.
period_colors <- set_names(c(project_colors[["blue_pale"]], project_colors[["blue"]]), periods)

# One row per department and period, with the department's total today beside it.
by_department <- first_added %>%
  mutate(period = if_else(added_on < chart_start, periods[1], periods[2])) %>%
  count(department, period, name = "systems") %>%
  complete(department = short_department_name(executive_departments), period = periods,
           fill = list(systems = 0L)) %>%
  group_by(department) %>%
  mutate(today = sum(systems)) %>%
  ungroup() %>%
  # Rule 1: departments are ordered by their count, never colored by name.
  mutate(department = order_departments(department, today),
         # The earlier systems sit at the left of each bar, nearest the axis.
         period = factor(period, levels = rev(periods)))

# One row per department, for the total printed at the end of its bar.
department_totals <- by_department %>%
  distinct(department, today)

# One bar per department, split into the systems it already had and those added since.
department_chart <- ggplot(by_department, aes(x = systems, y = department, fill = period)) +
  geom_col(width = 0.7) +
  label_bar_ends(department_totals, x = today, y = department, label = today) +
  scale_fill_manual(values = period_colors, breaks = periods, name = NULL) +
  scale_x_continuous(expand = expansion(c(0, 0.08))) +
  labs(
    title = "Systems with a Do Not Pay routine use, by department",
    x = "Systems of records",
    y = NULL,
    # Definitions of the figure's terms, then the source, wrapped to the figure's width.
    caption = caption_paragraphs(
      str_c("A system of records is a set of federal records retrieved by a person's name or other identifier. ",
            "A routine use is a disclosure its Privacy Act notice permits without the person's consent."),
      "Do Not Pay is a Treasury service that screens federal payments for fraud and error.",
      source_caption(chart_end),
      width = 135)
  ) +
  theme_project() +
  theme_horizontal_bars() +
  # The second chart's title is one step smaller than the figure's main title, and
  # the two entries of its key sit apart so each label reads with its own swatch.
  theme(plot.title = element_text(size = 12.5, face = "bold"),
        legend.key.spacing.x = unit(14, "pt"))


# ---- 5. The figure ------------------------------------------------------------

# The two charts stacked into one figure; the theme script checks each against the brief.
do_not_pay_chart <- stack_project_plots(growth_chart, department_chart, heights = c(1, 1.15))
