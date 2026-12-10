# figures/1_systems_by_department.R
# Treemap of the active systems of records in the 15 executive departments, by
# department and bureau, shaded by the share claiming a Privacy Act exemption.
# Run from the project root; builds the figure as `systems_by_department`.

library(tidyverse)
library(treemapify)
source("theme_project.R")


# ---- 1. Load ------------------------------------------------------------------

systems  <- read_csv("data/FDSW/systems_2026-10-06.csv", show_col_types = FALSE) %>%
  select(Agency, `Agency slug`, Status, `Exemption status`)
agencies <- read_csv("data/FDSW/agency-registry_2026-10-06.csv", show_col_types = FALSE)

systems_through <- as.Date("2026-10-06")


# ---- 2. Systems per bureau, inside each department ---------------------------

executive_departments <- get_executive_departments(agencies)

# One row per bureau: its department, its active systems, and the share claiming
# an exemption (strong or limited).
bureaus <- systems %>%
  filter(Status == "active") %>%
  mutate(department_name = executive_department_of(`Agency slug`, agencies),
         exempt = `Exemption status` %in% c("general", "specific_only")) %>%
  filter(department_name %in% executive_departments) %>%
  group_by(department_name, bureau = Agency) %>%
  summarise(systems = n(), exempt_systems = sum(exempt), .groups = "drop") %>%
  mutate(
    exempt_share = share_of_systems(exempt_systems, systems),
    department = short_department_name(department_name)
  )

# One row per department, with its label. The no-break spaces ( ) keep the
# count and the share on one line when the label wraps.
departments <- bureaus %>%
  group_by(department) %>%
  summarise(bureaus = n(),
            exempt_share = share_of_systems(sum(exempt_systems), sum(systems)),
            systems = sum(systems)) %>%
  arrange(desc(systems)) %>%
  mutate(department_label = str_glue("{department}\n{comma(systems)} · {percent(exempt_share, 1)}"))

# Only departments are labeled, inside their largest bureau's box. Every other box
# gets an empty label, not a missing one, so the labels stay on their boxes.
bureaus <- bureaus %>%
  left_join(departments %>% select(department, department_label), by = "department") %>%
  group_by(department) %>%
  mutate(box_label = if_else(row_number(desc(systems)) == 1, department_label, "")) %>%
  ungroup()

# The figures quoted in the subtitle.
total_systems <- sum(departments$systems)
largest       <- departments %>% slice(1)
highest       <- departments %>% slice_max(exempt_share, n = 1)


# ---- 3. The figure ------------------------------------------------------------

# All three treemap layers use the same layout, so each box, its border and its
# label land in the same place.
systems_by_department <- ggplot(bureaus, aes(area = systems, subgroup = department)) +
  geom_treemap(aes(fill = exempt_share), colour = project_colors[["background"]], size = 0.8,
               layout = "squarified", start = "topleft") +
  geom_treemap_subgroup_border(colour = project_colors[["background"]], size = 6,
                               layout = "squarified", start = "topleft") +
  geom_treemap_text(aes(label = box_label), place = "topleft",
                    size = 12, min.size = 7, reflow = TRUE, fontface = "bold",
                    lineheight = 0.95, family = project_font_family,
                    colour = project_colors[["ink"]],
                    padding.x = grid::unit(2, "mm"), padding.y = grid::unit(2, "mm"),
                    layout = "squarified", start = "topleft") +
  scale_fill_project_filled_share("Share of each bureau's systems that claim a Privacy Act exemption") +
  labs(
    title = "Systems of records kept by each executive department and bureau, and how often they claim an exemption",
    subtitle = str_wrap(str_glue(
      "The largest record keepers are not the ones that most often claim exemptions: ",
      "{largest$department} keeps the most systems but claims one on only {percent(largest$exempt_share, 1)}; ",
      "{highest$department} claims one on {percent(highest$exempt_share, 1)}. ",
      "Each block is an executive department and each box one of its bureaus, sized by its active ",
      "systems of records and shaded by the share claiming a Privacy Act exemption."
    ), width = 150),
    caption = caption_paragraphs(
      str_c("Each label is for the whole department, not the box it sits in: the department's number of ",
            "active systems and the share of them claiming an exemption, which limits a person's access to ",
            "their own record. Bureau boxes are not named; the interactive application lists every bureau ",
            "and its systems."),
      "The smallest boxes are bureaus with only a few systems, so their shades rest on very little.",
      "A system of records is a set of federal records retrieved by a person's name or other identifier.",
      source_caption(systems_through),
      width = 150)
  ) +
  theme_project() +
  theme(panel.grid.major.y = element_blank(),
        legend.justification = "left", legend.location = "plot",
        legend.box.spacing = unit(4, "pt"), legend.margin = margin(t = 2))

# The subtitle's claim must hold in the data.
stopifnot(largest$department != highest$department)
