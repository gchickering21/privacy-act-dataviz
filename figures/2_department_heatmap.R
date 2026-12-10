# figures/2_department_heatmap.R
# Visualization Exercise 1, as restyled in the design brief: the share of each
# executive department's systems of records that allow sharing with each kind
# of recipient. Run from the project root. Sourcing this file builds the chart
# as `department_heatmap`; it does not save or print it.

library(tidyverse)
source("theme_project.R")


# ---- 1. Load ------------------------------------------------------------------

systems <- read_csv("data/FDSW/systems_2026-10-06.csv", show_col_types = FALSE) %>%
  select(Agency, `Agency slug`, `System number`, Status)

# One row per agency, with its place in the federal hierarchy.
agencies <- read_csv("data/FDSW/agency-registry_2026-10-06.csv", show_col_types = FALSE)

# The routine-use export is about 50 MB, so only the three columns used are read.
routine_uses <- read_csv(
  "data/FDSW/routine-uses-full-list_2026-10-06.csv",
  col_select = c(Agency, `System number`, `Recipient category`),
  show_col_types = FALSE
)


# ---- 2. The 15 executive departments, active systems only --------------------

# Rule 4: the list is checked to sit at one level of the hierarchy.
executive_departments <- get_executive_departments(agencies)

# One row per system in force today in the 15 departments, with its department. This is
# the same set of systems the treemap, the exemptions chart and the application count,
# so every figure divides by the same number.
active_systems <- systems %>%
  filter(Status == "active") %>%
  mutate(Department = executive_department_of(`Agency slug`, agencies)) %>%
  filter(Department %in% executive_departments) %>%
  transmute(Department = short_department_name(Department), Agency, `System number`)

# The top row, which combines all 15 departments.
all_executive_departments <- "All executive departments"

# Every system appears a second time under that top row's name, so the top row is
# counted the same way as a department.
active_systems <- bind_rows(
  active_systems,
  active_systems %>% mutate(Department = all_executive_departments)
)


# ---- 3. Share of each department's systems allowing each recipient type -----

# The denominator: every active system the department has, whether or not the export
# lists a routine use for it. A system with no routine use on file names no recipient.
systems_per_department <- active_systems %>%
  count(Department, name = "n_systems")

# One row per system and recipient type its routine uses name. A system allows a
# recipient type if at least one of its routine uses names it. Routine uses the platform
# could not assign ("other") are not shown.
recipients_named <- routine_uses %>%
  distinct(Agency, `System number`, `Recipient category`)

system_recipients <- active_systems %>%
  inner_join(recipients_named %>% filter(`Recipient category` != "other"),
             by = c("Agency", "System number"), relationship = "many-to-many")

# The active systems with no routine use on file at all, quoted in the caption.
systems_without_uses <- active_systems %>%
  filter(Department == all_executive_departments) %>%
  anti_join(recipients_named, by = c("Agency", "System number")) %>%
  nrow()

# One row per department and recipient type: the systems allowing it, over all the
# department's systems. complete() adds the pairs with no systems, as 0.
heatmap_data <- system_recipients %>%
  count(Department, `Recipient category`) %>%
  complete(Department = systems_per_department$Department, `Recipient category`, fill = list(n = 0)) %>%
  left_join(systems_per_department, by = "Department") %>%
  mutate(share = share_of_systems(n, n_systems))


# ---- 4. Labels, ordering and shading -----------------------------------------

# Column headings: the theme's recipient labels, broken onto two lines.
heatmap_column_labels <- c(
  courts = "Courts", federal_agency = "Federal\nagencies", law_enforcement = "Law\nenforcement",
  contractor = "Contractors", congress = "Congress", state_local = "State &\nlocal",
  records_management = "National\nArchives", commercial = "Commercial\nfirms",
  foreign = "Foreign\ngovernments", oversight = "Oversight\nbodies",
  individual = "The person\nthemselves", inspector_general = "Inspectors\ngeneral",
  do_not_pay = "Do Not\nPay", gao = "GAO"
)

# Everything the chart draws for each tile: its column and row, the number printed
# on it, its shade and the color of that number.
heatmap_data <- heatmap_data %>%
  mutate(
    label     = heatmap_column_labels[`Recipient category`],
    # Columns from the most common recipient to the least; rows by number of systems.
    column    = fct_reorder(label, share, .desc = TRUE),
    row       = order_departments(Department, n_systems),
    tile_text = percent(share, accuracy = 1),
    reference = Department == all_executive_departments,
    # Rule 2: each column is shaded on its own scale, the reference row left out.
    position  = within_column_position(share, `Recipient category`, reference),
    # White numbers on the dark tiles, ink everywhere else.
    text_color = if_else(!reference & position >= 0.6,
                         project_colors[["background"]], project_colors[["ink"]])
  )


# ---- 5. The chart -------------------------------------------------------------

department_heatmap <- ggplot(heatmap_data, aes(x = column, y = row)) +
  # Tiles touch within a column and leave a gutter between columns, so each
  # column reads as one strip.
  geom_tile(aes(fill = position), width = 0.84, height = 1,
            colour = project_colors[["background"]], linewidth = 0.4) +
  layer_reference_row(filter(heatmap_data, reference)) +
  geom_text(aes(label = tile_text, colour = text_color), size = 3.3, family = project_font_family) +
  scale_colour_identity() +
  scale_x_discrete(position = "top") +
  # The theme's pale-to-cerulean ramp for a share, with its color bar. Here 0 is a
  # column's lowest department and 1 its highest.
  scale_fill_project_share(name = "Darker = higher share within the column",
                           limits = c(0, 1), breaks = c(0, 1),
                           labels = c("Lowest department", "Highest department")) +
  labs(
    title = "Share of each executive department's systems of records that allow sharing with each kind of recipient",
    # The finding on its own line, then how to read the chart.
    subtitle = str_c(
      "Courts, federal agencies, Congress and law enforcement are named most often, but departments differ widely on every recipient.\n",
      str_wrap(str_c(
        "Percent of a department's active systems of records with at least one routine use naming that ",
        "recipient. Each column is shaded on its own scale, from its lowest department to its highest, ",
        "so compare shades down a column, not across. The gray top row is the all-department reference."
      ), width = 148)
    ),
    caption = caption_paragraphs(
      str_c("A routine use is permission to share printed in a notice, not a record of sharing. ",
            "Routine uses the platform could not assign to a recipient type are not shown."),
      str_glue("Each share is out of all of a department's active systems. The {comma(systems_without_uses)} ",
               "systems with no routine use on file count as naming no recipient; some adopt ",
               "department-wide routine uses by reference, so a share can understate what is permitted."),
      "Each department row includes its bureaus; the top row combines all 15 departments.",
      source_caption(as.Date("2026-10-06")),
      width = 160)
  ) +
  theme_project() +
  # The figure is drawn narrower than its 14 columns would like, so that the report
  # shows it closer to full size; the labels are set a step larger to match.
  theme(panel.grid = element_blank(), panel.grid.major.y = element_blank(), axis.title = element_blank(),
        axis.text.y = element_text(size = 10.5),
        # Column headings stay small enough that neighbors do not touch.
        legend.justification = "left", axis.text.x.top = element_text(size = 9, margin = margin(b = 6)),
        # The two legend labels sit inside the bar's ends.
        legend.text = element_text(hjust = c(0, 1)))
