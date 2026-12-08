# dataviz4_6/exemptions_by_department.R
# The share of each executive department's systems of records that claim a Privacy Act
# exemption: the static version of the opening view of the application's "Exemptions by
# department" tab, with no recipient filter.
# Run from the project root; builds the figure as `exemptions_by_department`.
# The shares and the chart repeat the app's server_scripts/server_helpers.R and
# server_scripts/exemptions_tab/overview/server_overview_dumbbell.R. Change them together.

library(tidyverse)
source("theme_project.R")


# ---- 1. Load ------------------------------------------------------------------

# The file the application reads: one row per active system of records in the 15
# executive departments.
exemption_systems <- read_csv("dataviz4_6/app/data/systems_exemptions.csv", show_col_types = FALSE) %>%
  mutate(exempt = exemption %in% c("strong", "limited"))

systems_through <- as.Date("2026-10-06")


# ---- 2. Shares by department --------------------------------------------------

# Rule 3: departments are compared on a share, with the count beside it.
exemption_rates <- function(data) {
  data %>%
    group_by(department) %>%
    summarise(
      systems     = n(),
      strong_rate = share_of_systems(sum(exemption == "strong"), systems),
      any_rate    = share_of_systems(sum(exempt), systems)
    )
}

# Rule 4: the row that combines all 15 departments sits apart, above a rule.
all_departments <- "All 15 departments"

department_rates <- exemption_rates(exemption_systems)
all_rates        <- exemption_rates(exemption_systems %>% mutate(department = all_departments))

# Rule 1: departments are ordered by their share, lowest at the bottom, never colored.
department_levels <- levels(order_departments(department_rates$department, department_rates$any_rate))

# The department with the highest share, for the subtitle.
top_department <- department_rates %>% slice_max(any_rate, n = 1)

rows <- bind_rows(department_rates, all_rates) %>%
  mutate(
    is_reference = department == all_departments,
    # Every row spells out both of its dots: the strong share is the one the chart is
    # read for, so it is printed and not left to be read off the axis.
    label = str_glue("{percent(strong_rate, 1)} strong · {percent(any_rate, 1)} any · {comma(systems)} systems")
  )

# The app fades a department that a recipient filter leaves with fewer than 20 systems
# (min_systems in its global_exemptions.R). With no filter, no department is that small.
stopifnot(all(department_rates$systems >= 20))

# The two dots on each row, and their colors: the stronger claim takes cerulean.
dot_names  <- c(strong_rate = "Strong exemption: no access to your record",
                any_rate    = "Any exemption (strong or limited)")
dot_colors <- unname(exemption_colors[c("strong", "limited")])

dots <- rows %>%
  pivot_longer(c(strong_rate, any_rate), names_to = "measure", values_to = "rate") %>%
  mutate(name = factor(dot_names[measure], levels = dot_names))


# ---- 3. The figure ------------------------------------------------------------

exemptions_by_department <- ggplot(rows, aes(y = department)) +
  # A dashed line down from each of the reference row's dots, in that dot's color.
  geom_segment(data = dots %>% filter(is_reference),
               aes(x = rate, xend = rate, y = 0.5, yend = length(department_levels) + 1, colour = name),
               linetype = "dashed", linewidth = 0.5, show.legend = FALSE) +
  geom_hline(yintercept = length(department_levels) + 0.5, linewidth = 0.8,
             colour = project_colors[["navy"]]) +
  geom_segment(aes(x = strong_rate, xend = any_rate, yend = department),
               colour = project_colors[["gray_light"]], linewidth = 1.6) +
  geom_point(data = dots, aes(x = rate, colour = name), size = 3.6) +
  # Labels sit on a patch of the background, so the lines pass behind the words.
  geom_label(aes(x = any_rate, label = label), hjust = 0, nudge_x = 0.015, size = 3.3,
             family = project_font_family, colour = project_colors[["ink"]],
             fill = project_colors[["background"]], border.colour = NA,
             label.padding = unit(0.18, "lines")) +
  scale_y_discrete(limits = c(department_levels, all_departments),
                   expand = expansion(add = c(0.6, 0.6))) +
  scale_colour_manual(values = dot_colors, name = NULL) +
  scale_x_continuous(limits = c(0, 1.3), breaks = seq(0, 1, 0.1),
                     labels = label_percent(accuracy = 1), expand = expansion(c(0.01, 0)),
                     position = "top") +
  labs(
    title = "Privacy Act exemptions claimed by the systems of records of the 15 executive departments",
    subtitle = str_wrap(str_glue(
      "{top_department$department} is highest: {percent(top_department$any_rate, 1)} of its ",
      "{comma(top_department$systems)} systems claim an exemption, against ",
      "{percent(all_rates$any_rate, 1)} across all 15 departments. The top row and the two dashed ",
      "lines show all 15 departments together."
    ), width = 130),
    x = "Share of the department's systems of records", y = NULL,
    caption = caption_paragraphs(
      str_c("A strong exemption removes a person's access to their own record; a limited one narrows it. ",
            "These are the exemptions each notice claims, not a record of any request that was refused."),
      source_caption(systems_through),
      width = 140)
  ) +
  theme_project() +
  theme_horizontal_bars() +
  theme(axis.title.x.top = element_text(hjust = 0, margin = margin(b = 8)))
