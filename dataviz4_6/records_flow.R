# dataviz4_6/records_flow.R
# What each system of records holds, who its notice lets the records be disclosed to,
# and whether the person can see their own record: the static version of the
# application's "What the records hold" tab, drawn once from what the records hold and
# once from who can receive them.
# Run from the project root; builds the figure as `records_flow`.
# The blocks and counting rules repeat the app's global_scripts/records_tab/global_flow.R,
# and the chart's geometry repeats its server_scripts/records_tab/flow/server_flow_chart.R.
# Change them together.

library(tidyverse)
source("theme_project.R")


# ---- 1. Load ------------------------------------------------------------------

systems <- read_csv("dataviz4_6/app/data/systems_exemptions.csv", show_col_types = FALSE)

systems_through  <- as.Date("2026-10-06")
contents_through <- as.Date("2026-11-15")


# ---- 2. Each system's block under each of the three questions ----------------

# The kinds of record, in the order they are checked: a system holding several kinds is
# counted under the first of these that it holds.
content_labels <- c(
  criminal    = "Criminal history",
  biometric   = "Biometrics, photos, location",
  immigration = "Immigration",
  clearance   = "Security clearance",
  medical     = "Medical",
  financial   = "Financial",
  contact     = "Contact details and identifiers"
)
content_not_classified <- "not_classified"

# The recipients, in the order they are checked: a system is counted under the first one
# its notice names.
recipient_labels <- c(
  "Foreign government", "Law enforcement", "State or local agency",
  "Company or contractor", "Congress", "Courts", "Another federal agency"
)

access_labels <- c(
  strong       = "Strong exemption",
  limited      = "Limited exemption",
  none_claimed = "No exemption claimed",
  absent       = "Not stated"
)

systems <- systems %>%
  mutate(
    exempt         = exemption %in% c("strong", "limited"),
    flow_content   = factor(content_labels[content], content_labels),
    # A system that can go to a foreign government is counted there whether or not it
    # can also go to anyone further down the list.
    flow_recipient = factor(case_when(
      foreign                 ~ "Foreign government",
      law_enforcement         ~ "Law enforcement",
      state_local             ~ "State or local agency",
      commercial | contractor ~ "Company or contractor",
      congress                ~ "Congress",
      courts                  ~ "Courts",
      federal_agency          ~ "Another federal agency",
      TRUE                    ~ NA_character_
    ), recipient_labels),
    flow_access    = factor(access_labels[exemption], access_labels)
  )

# The systems the figure shows: those the platform has classified, and whose notice
# names at least one of the recipients above.
flow_systems <- systems %>%
  filter(content != content_not_classified, !is.na(flow_recipient))

systems_not_classified <- sum(systems$content == content_not_classified)
systems_no_recipient   <- nrow(systems) - nrow(flow_systems) - systems_not_classified


# ---- 3. The figures quoted in the subtitle and the report --------------------

# Rule 3: each block is compared on the share of its systems that claim an exemption,
# with its count beside it.
block_note <- function(data, block) {
  data %>%
    group_by(block = as.character({{ block }})) %>%
    summarise(systems = n(), exempt_share = share_of_systems(sum(exempt), n()))
}

content_notes   <- block_note(flow_systems, flow_content)
recipient_notes <- block_note(flow_systems, flow_recipient)

share_exempt <- function(notes, name) {
  notes %>% filter(block == name) %>% pull(exempt_share) %>% percent(accuracy = 1)
}

overall_exempt_share <- share_of_systems(sum(flow_systems$exempt), nrow(flow_systems))

top_content   <- content_notes %>% slice_max(exempt_share, n = 1)
top_recipient <- recipient_notes %>% slice_max(exempt_share, n = 1)


# ---- 4. The chart's geometry ---------------------------------------------------

# Layout, in the x-axis's units (the two columns sit at 1 and 2).
block_width  <- 0.035  # how wide each block is
label_gap    <- 0.02   # between a block and the label beside it
flow_x_range <- c(0.4, 2.6)   # the room either side of the columns holds the labels
block_gap    <- 0.05
ribbon_steps <- 40

ribbon_left  <- 1 + block_width / 2
ribbon_right <- 2 - block_width / 2

# How far a ribbon has moved from its left height to its right height, at each share `t`
# of the way across: flat where it leaves and arrives, steepest in the middle.
ribbon_ease <- function(t) 3 * t^2 - 2 * t^3

# Where each block sits: its side (1 is the left column, 2 the right) and its span up
# the y-axis, which counts systems plus the space between blocks.
make_flow_blocks <- function(members, pair) {
  total <- nrow(members)
  gap   <- block_gap * total

  blocks <- imap_dfr(pair, function(column, side) {
    members %>%
      group_by(block = .data[[column]]) %>%
      summarise(systems = n(), exempt = sum(exempt)) %>%
      mutate(block = as.character(block), column = column, side = side)
  })

  most_blocks <- blocks %>% count(side) %>% pull(n) %>% max()
  height      <- total + (most_blocks - 1) * gap

  blocks %>%
    group_by(side) %>%
    mutate(space  = if (n() > 1) min((height - total) / (n() - 1), 2 * gap) else 0,
           top    = height - (height - total - space * (n() - 1)) / 2 -
                    lag(cumsum(systems), default = 0) - space * (row_number() - 1),
           bottom = top - systems,
           middle = (top + bottom) / 2) %>%
    ungroup() %>%
    mutate(figures = if_else(
      column == "flow_access",
      str_glue("{comma(systems)} · {percent(share_of_systems(systems, total), 1)} of systems"),
      str_glue("{comma(systems)} · {percent(share_of_systems(exempt, systems), 1)} exempt")))
}

# One row per ribbon: the systems in one left block and one right block that claim one
# exemption group, with the height each end starts from.
make_flow_ribbons <- function(members, pair, blocks) {
  tops <- deframe(blocks %>% select(block, top))

  members %>%
    count(from = .data[[pair[1]]], to = .data[[pair[2]]],
          exemption = factor(exemption, names(access_labels)), name = "systems") %>%
    arrange(from, to, exemption) %>%
    group_by(from) %>%
    mutate(from_top = unname(tops[as.character(from)]) - lag(cumsum(systems), default = 0)) %>%
    arrange(to, from, exemption) %>%
    group_by(to) %>%
    mutate(to_top = unname(tops[as.character(to)]) - lag(cumsum(systems), default = 0)) %>%
    ungroup() %>%
    mutate(ribbon = row_number())
}

# The outline of each ribbon, as the points of a polygon: along its upper edge from left
# to right, then back along its lower edge.
ribbon_outlines <- function(ribbons) {
  t      <- seq(0, 1, length.out = ribbon_steps)
  across <- ribbon_left + t * (ribbon_right - ribbon_left)

  ribbons %>%
    reframe(x = c(across, rev(across)),
            y = c(from_top + (to_top - from_top) * ribbon_ease(t),
                  rev(from_top - systems + (to_top - from_top) * ribbon_ease(t))),
            .by = ribbon)
}

# The fill of each block. The exemption groups take their exemption color, so the right
# column is the color key and the figure needs no legend.
flow_fill_colors <- c(exemption_colors, block = project_colors[["navy"]])
access_groups    <- set_names(names(access_labels), access_labels)


# ---- 5. One chart --------------------------------------------------------------

# A two-column chart of `members`: the blocks of one question on the left, the exemption
# groups on the right, and a ribbon for each group of systems between them in the color
# of the exemption they claim.
flow_chart <- function(members, left, left_title) {
  pair    <- c(left, "flow_access")
  blocks  <- make_flow_blocks(members, pair)
  ribbons <- make_flow_ribbons(members, pair, blocks)

  blocks <- blocks %>%
    mutate(
      fill_key = if_else(column == "flow_access", unname(access_groups[block]), "block"),
      label_x = if_else(side == 1, 1 - block_width / 2 - label_gap, 2 + block_width / 2 + label_gap),
      hjust   = if_else(side == 1, 1, 0)
    )

  ribbon_shapes <- ribbon_outlines(ribbons) %>%
    left_join(ribbons %>% select(ribbon, exemption), by = "ribbon")

  ggplot() +
    geom_polygon(data = ribbon_shapes, aes(x = x, y = y, group = ribbon, fill = exemption),
                 alpha = 0.9, colour = project_colors[["background"]], linewidth = 0.15) +
    geom_rect(data = blocks,
              aes(xmin = side - block_width / 2, xmax = side + block_width / 2,
                  ymin = bottom, ymax = top, fill = fill_key),
              colour = project_colors[["navy"]], linewidth = 0.3) +
    geom_text(data = blocks, aes(x = label_x, y = middle, label = block, hjust = hjust),
              vjust = -0.25, size = 3.4, fontface = "bold",
              family = project_font_family, colour = project_colors[["ink"]]) +
    geom_text(data = blocks, aes(x = label_x, y = middle, label = figures, hjust = hjust),
              vjust = 1.35, size = 3.2,
              family = project_font_family, colour = project_colors[["gray"]]) +
    scale_fill_manual(values = flow_fill_colors, guide = "none") +
    scale_x_continuous(breaks = 1:2, labels = c(left_title, "Can the person see the record?"),
                       position = "top", limits = flow_x_range, expand = expansion(0)) +
    scale_y_continuous(expand = expansion(0.015)) +
    theme_project() +
    theme(axis.text.y = element_blank(), axis.title = element_blank(),
          panel.grid.major.y = element_blank(),
          axis.text.x.top = element_text(size = 11, face = "bold", margin = margin(b = 6)))
}


# ---- 6. The figure ------------------------------------------------------------

content_chart <- flow_chart(flow_systems, "flow_content", "What the records hold") +
  labs(
    title = "What systems of records hold, who they can be disclosed to, and whether the person can see them",
    subtitle = str_wrap(str_glue(
      "Systems holding {str_to_lower(top_content$block)} claim a Privacy Act exemption most often, at ",
      "{percent(top_content$exempt_share, 1)}, and so do systems that can be disclosed to a ",
      "{str_to_lower(top_recipient$block)}, at {percent(top_recipient$exempt_share, 1)}; across all ",
      "{comma(nrow(flow_systems))} systems shown, {percent(overall_exempt_share, 1)} claim one. ",
      "Each ribbon is a group of systems, in the color of the exemption group it ends in."
    ), width = 135)
  )

recipient_chart <- flow_chart(flow_systems, "flow_recipient", "Can be disclosed to") +
  labs(
    title = "The same systems, by who their notices allow them to be disclosed to",
    caption = caption_paragraphs(
      str_glue("Both charts show the same {comma(nrow(flow_systems))} of the {comma(nrow(systems))} active ",
               "systems of records in the 15 executive departments; \"exempt\" is a strong or a limited ",
               "exemption. Left out are {comma(systems_not_classified)} systems whose contents the platform ",
               "has not classified and {comma(systems_no_recipient)} whose notice names none of the ",
               "recipients shown."),
      str_c("A system holding several kinds of record is counted once, under the first kind it holds from ",
            "the top of the upper chart, and one that can go to several recipients under the first it names ",
            "from the top of the lower chart."),
      str_c("A notice permits a disclosure and claims an exemption; neither shows that a record was shared ",
            "or a request refused."),
      str_glue("{source_caption(systems_through)} Contents as the platform classified them on ",
               "{long_date(contents_through)}."),
      width = 150)
  ) +
  theme(plot.title = element_text(size = 12.5, face = "bold", margin = margin(b = 12)))

records_flow <- stack_project_plots(content_chart, recipient_chart, heights = c(1, 1.14))
