# theme_project.R -- the design system for the federal privacy (SORN) portfolio.
# Usage: source("theme_project.R"), then build charts with the palettes below
# and finish each one with + theme_project(). Needs ggplot2 and scales; the
# rule, data and label helpers below also use dplyr, forcats, stringr, tibble
# and purrr (all in the tidyverse), and stacking uses cowplot. The packages a
# helper calls by name (forcats::, purrr::, cowplot::) must be installed.

# Loaded here, not left to the caller, so every helper works from a clean session.
suppressPackageStartupMessages({
  library(ggplot2)
  library(scales)
  library(dplyr)
  library(stringr)
  library(tibble)
})


# ---- Typography --------------------------------------------------------------

# Public Sans ships with the project, so every figure is set in it on any machine,
# whether or not the typeface is installed there. The files are in fonts/ beside this
# script for the static figures and in www/fonts for a Shiny app; whichever folder
# exists is registered before the typeface is chosen. (Added for the final project:
# until then a machine without Public Sans fell back to Helvetica.)
register_project_fonts <- function(folders = c("fonts", "www/fonts")) {
  if (!requireNamespace("systemfonts", quietly = TRUE)) return(invisible())
  files <- list.files(folders[dir.exists(folders)], pattern = "\\.ttf$", full.names = TRUE)
  if (length(files) > 0) systemfonts::add_fonts(files)
  invisible()
}

register_project_fonts()

# Public Sans -> Helvetica -> Arial -> sans: the first one available wins.
project_font <- function() {
  if (!requireNamespace("systemfonts", quietly = TRUE)) return("sans")
  installed <- systemfonts::system_fonts()$family
  # detect() returns the first typeface on the list that is installed, or "sans".
  purrr::detect(c("Public Sans", "Helvetica", "Arial"), ~ .x %in% installed, .default = "sans")
}

# The typeface every chart is set in.
project_font_family <- project_font()


# ---- Colors ------------------------------------------------------------------

# Core roles (the site's tokens).
project_colors <- c(
  ink        = "#1A1A1A",   # text
  background = "#FAFBFC",   # figure background
  navy       = "#162E51",   # rules and dividers
  blue       = "#00738F",   # default data color
  blue_light = "#4CB2CF",   # comparison series
  blue_pale  = "#A9D3E0",   # a baseline or earlier state beside cerulean (added Exercise 2)
  gray       = "#63666A",   # captions, de-emphasised series
  gray_light = "#DDE2E8",   # reference rows, "everyone else"
  highlight  = "#F2C14E",   # the one accent, never red
  missing    = "#94A3B8"    # no data
)

# Recipient categories, keyed by the export's codes. Same hues as the site, except
# two the site draws in red-orange and rose, recolored here because the brief
# forbids red: Do Not Pay is deep purple and commercial firms are deep teal.
recipient_colors <- c(
  courts = "#7C3AED", federal_agency = "#2563EB", law_enforcement = "#B4531F",
  contractor = "#DB2777", congress = "#4F46E5", state_local = "#0E9384",
  records_management = "#64748B", commercial = "#134E4A", foreign = "#6A6FB0",
  oversight = "#EAB308", individual = "#059669", inspector_general = "#A16207",
  do_not_pay = "#3B0764", gao = "#CA8A04", other = "#94A3B8"
)

# The same recipient categories as they are written on a chart.
recipient_labels <- c(
  courts = "Courts", federal_agency = "Federal agencies", law_enforcement = "Law enforcement",
  contractor = "Contractors", congress = "Congress", state_local = "State & local",
  records_management = "National Archives", commercial = "Commercial firms",
  foreign = "Foreign governments", oversight = "Oversight bodies",
  individual = "The person themselves", inspector_general = "Inspectors general",
  do_not_pay = "Do Not Pay", gao = "GAO", other = "Not classified"
)

# Status sets: dark = in force, light = not, gray = silent.
status_colors    <- c(active = "#00738F", rescinded = "#63666A", unknown = "#94A3B8")
# Exemptions: "claimed" is split in two for Exercise 4, because a strong (j) exemption
# removes access to a record and a limited (k) one only narrows it. The four steps keep
# the same reading, darkest for the strongest claim and gray for a notice that is silent,
# and use only colors already in the palette. "None claimed" moves from light cerulean
# to pale cerulean to make room.
exemption_colors <- c(strong = "#00738F", limited = "#4CB2CF", none_claimed = "#A9D3E0", absent = "#DDE2E8")

# Sequential (prevalence) and diverging (change from a reference).
heatmap_colors   <- c(low = "#E7F2F6", high = "#00738F")
diverging_colors <- c(below = "#8A4B0F", mid = "#DDE2E8", above = "#00738F")

# Sequential, for a chart whose marks touch and fill the whole panel, such as a
# treemap (added for the final project). The heatmap ramp starts near white, which on
# such a chart leaves the figure looking empty, so this one starts at pale cerulean,
# reaches cerulean most of the way up and ends at navy. All three are palette colors.
filled_colors <- c(low = "#A9D3E0", mid = "#00738F", high = "#162E51")


# ---- Theme -------------------------------------------------------------------

theme_project <- function(base_size = 10) {
  ink <- project_colors[["ink"]]
  theme_minimal(base_size = base_size, base_family = project_font_family) +
    theme(
      plot.title         = element_text(size = 16, face = "bold", colour = ink, margin = margin(b = 5)),
      plot.subtitle      = element_text(size = 12, colour = ink, margin = margin(b = 12)),
      axis.title         = element_text(size = 10.5, face = "bold", colour = ink),
      axis.text          = element_text(size = 9.5, colour = ink),
      legend.title       = element_text(size = 10, face = "bold", colour = ink),
      legend.text        = element_text(size = 9, colour = ink),
      legend.position    = "bottom",
      plot.caption       = element_text(size = 8.5, colour = project_colors[["gray"]],
                                        hjust = 0, margin = margin(t = 10)),
      panel.grid.minor   = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(colour = project_colors[["gray_light"]]),
      plot.background    = element_rect(fill = project_colors[["background"]], colour = NA),
      plot.title.position   = "plot",
      plot.caption.position = "plot",
      plot.margin        = margin(15, 15, 15, 15)
    )
}


# ---- Chart conventions -------------------------------------------------------
# One section per rule in the brief. save_project_plot() runs every check.


# ---- Rule 1. Departments are ordered, never colored --------------------------
# Forbids: assigning different colors to departments.

# Turns the department column into a factor ordered by `by` (for example the
# number of systems), so the axis order comes from the data, never by hand.
order_departments <- function(department, by) {
  forcats::fct_reorder(department, by)
}

# Stops if any layer maps a department column to fill or colour, whatever its
# capitalization ("Department", "department").
check_department_colors <- function(plot) {
  # The column names mapped to fill or colour, in ggplot() and in every layer.
  # Mappings are unevaluated expressions (quosures); as_label() turns each into
  # the name it points at.
  color_columns <- c(list(plot$mapping), purrr::map(plot$layers, "mapping")) %>%
    purrr::map(~ list(.x$fill, .x$colour)) %>%
    purrr::list_flatten() %>%
    purrr::compact() %>%
    purrr::map_chr(rlang::as_label)

  if (any(str_detect(color_columns, regex("department", ignore_case = TRUE)))) {
    stop("Departments cannot be mapped to colors.")
  }

  invisible(plot)
}

# ---- Rule 2. Heatmaps scale within each column on the shared ramp -----------
# Rescale values from 0 to 1 within each column, excluding reference rows.

# Returns a vector the same length as `value`: 0 for the smallest value in
# each column, 1 for the largest. Rows flagged `reference` are left out of the
# range and get NA, so a reference row never competes for the darkest shade.
within_column_position <- function(value, column, reference = FALSE) {
  # tibble() repeats a single FALSE down every row, so the caller can pass one value
  # or a full-length vector.
  tibble(value, column, reference) %>%
    group_by(column) %>%
    mutate(
      # `from` sets the range to rescale from: this column's non-reference rows.
      position = scales::rescale(value, from = range(value[!reference], na.rm = TRUE)),
      position = if_else(reference, NA_real_, position)
    ) %>%
    pull(position)
}


# ---- Rule 3. Percentages compare practices, counts compare size -------------
# Forbids: ranking departments by the raw count.

# The share of a department's systems that have a practice. Use this, not `n`,
# whenever departments are compared on what they do.
share_of_systems <- function(n, n_systems) {
  n / n_systems
}


# ---- Rule 4. Preserve the federal hierarchy ---------------------------------
# Forbids: comparing departments and bureaus as peers.

# `units` are the names on a chart's axis; `depth` is a named vector from the
# agency registry (0 = executive department, 1 = bureau, ...) indexed by name.
check_one_level <- function(units, depth) {
  # The distinct hierarchy depths the plotted units sit at.
  levels <- depth[units] %>% na.omit() %>% unique()

  if (length(levels) > 1) {
    stop("Cannot compare departments and bureaus as peers.")
  }
}

# The all-department reference row for a heatmap: gray tiles that sit outside
# every column's scale, with a navy rule under them to set the row apart from
# the departments it summarizes. `data` is the reference row's rows only.
layer_reference_row <- function(data, width = 0.84) {
  list(
    geom_tile(data = data, width = width, height = 1,
              fill = project_colors[["gray_light"]],
              colour = project_colors[["background"]], linewidth = 0.4),
    # The reference row is the top factor level, so the rule goes half a row
    # below it: between the last level and the one before.
    geom_hline(yintercept = nlevels(data$row) - 0.5, linewidth = 0.8,
               colour = project_colors[["navy"]])
  )
}


# ---- Rule 5. Emphasis is gold, never red, and every highlight is explained ----
# Use the predefined palettes, which exclude red.
# Explain gold highlights in the subtitle or caption.

check_emphasis <- function(plot) {
  # Builds the plot, then collects every fill and colour value each layer
  # actually draws (hex strings), across all layers.
  colors <- ggplot_build(plot)$data %>%
    purrr::map(~ c(.x$fill, .x$colour)) %>%
    unlist()
  # get_labs() needs ggplot2 4.0 or later.
  labels <- ggplot2::get_labs(plot)

  if (any(colors == project_colors[["highlight"]], na.rm = TRUE) &&
      !any(nzchar(c(labels$subtitle, labels$caption)))) {
    stop("Gold highlights must be explained.")
  }

  invisible(plot)
}

# ---- Departments -------------------------------------------------------------

# The 15 executive (cabinet) departments, by name, from the platform's agency
# registry export. Runs the Rule 4 check, so a chart built on this list can
# never mix departments with their bureaus.
get_executive_departments <- function(agencies) {
  departments <- agencies %>%
    filter(`Type (curated)` == "executive_department", Depth == 0) %>%
    pull(Agency)
  # deframe() turns the two columns into a named vector: each agency's depth, by name.
  check_one_level(departments, depth = agencies %>% select(Agency, Depth) %>% deframe())
  departments
}

# The executive department each agency sits under, matched by the agency's slug
# rather than its name: bureau names such as "Office of Inspector General"
# repeat across departments, slugs never do. NA for an agency outside the 15.
executive_department_of <- function(agency_slug, agencies) {
  # Each agency's slug beside the slug of the department above it.
  parents <- agencies %>%
    select(Slug, department_slug = `Department (registry)`)

  # The 15 departments' slugs beside their names.
  departments <- agencies %>%
    filter(`Type (curated)` == "executive_department", Depth == 0) %>%
    select(department_slug = Slug, department = Agency)

  tibble(Slug = agency_slug) %>%
    left_join(parents, by = "Slug") %>%
    left_join(departments, by = "department_slug") %>%
    pull(department)
}

# Department names as they appear on a chart: "Justice Department" becomes
# "Justice". The one name too long for an axis is shortened by hand.
short_department_name <- function(department) {
  department %>%
    str_remove(" Department$") %>%
    recode("Housing and Urban Development" = "Housing & Urban Dev.")
}


# ---- Counting over time ------------------------------------------------------

# A running count for a step chart: one row per date on which something was
# added, with the total so far. Dates before `from` count on `from`, so a chart
# that opens partway through starts at the right height, and the last total is
# carried to `to` so the line reaches the chart's right edge.
running_total <- function(dates, from, to) {
  tibble(date = pmax(dates, from)) %>%
    count(date, name = "added") %>%
    bind_rows(tibble(date = to, added = 0L)) %>%
    arrange(date) %>%
    mutate(total = cumsum(added))
}


# ---- Labels ------------------------------------------------------------------

# A date as it is written in prose and on charts: "December 1, 2025".
long_date <- function(date) {
  # %e pads single-digit days with a space; str_squish() removes it.
  format(date, "%B %e, %Y") %>% str_squish()
}

# The source line every figure carries, citing the platform and how current
# the data are.
source_caption <- function(through) {
  str_glue("Source: Massive Data Institute, Georgetown University, Federal Data Sharing Watch: ",
           "notices published through {long_date(through)}.")
}

# A bold label just above the end of a line, in the line's color, in place of a
# legend.
label_line_end <- function(x, y, label, colour = project_colors[["blue"]]) {
  annotate("text", x = x, y = y, label = label, hjust = 1, vjust = -0.7, size = 3.4,
           fontface = "bold", family = project_font_family, colour = colour)
}

# The value printed just past the end of each bar. `data` has one row per bar.
label_bar_ends <- function(data, x, y, label) {
  geom_text(data = data, aes(x = {{ x }}, y = {{ y }}, label = {{ label }}),
            inherit.aes = FALSE, hjust = -0.3, size = 3.1,
            family = project_font_family, colour = project_colors[["ink"]])
}

# Added after theme_project() on a horizontal bar chart: gridlines run down the
# bars' length instead of across them, and any key sits above the bars at the
# figure's left edge.
theme_horizontal_bars <- function() {
  theme(panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(colour = project_colors[["gray_light"]]),
        legend.position = "top", legend.justification = "left", legend.location = "plot")
}


# ---- Stacking ----------------------------------------------------------------

# Stacks charts top to bottom into one figure (needs the cowplot package). The
# convention checks read one ggplot at a time, so each chart is checked here,
# before it disappears inside the stack.
stack_project_plots <- function(..., heights = NULL) {
  plots <- list(...)
  purrr::walk(plots, check_department_colors)
  purrr::walk(plots, check_emphasis)
  cowplot::plot_grid(plotlist = plots, ncol = 1, rel_heights = heights %||% 1)
}


# ---- Saving ------------------------------------------------------------------

# Runs the convention checks, then saves. ragg renders Public Sans when installed.
save_project_plot <- function(plot, path, width = 10, height = 6, dpi = 200) {
  check_department_colors(plot)
  check_emphasis(plot)
  device <- if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png"
  ggsave(path, plot, width = width, height = height, dpi = dpi,
         bg = project_colors[["background"]], device = device)
  invisible(path)
}


# ---- Fill scales --------------------------------------------------------------

# The fill scale for a share: the shared ramp (pale to cerulean), with slate for a
# missing value. Labels are percentages unless the caller passes its own `breaks` and
# `labels` (a within-column position reads "lowest" to "highest", not 0 to 100%).
scale_fill_project_share <- function(name, limits = NULL, breaks = waiver(),
                                     labels = scales::label_percent(accuracy = 1)) {
  scale_fill_gradient(
    name = name, limits = limits, breaks = breaks, labels = labels,
    low = heatmap_colors[["low"]], high = heatmap_colors[["high"]],
    na.value = project_colors[["missing"]],
    guide = guide_colourbar(barwidth = unit(16, "lines"), barheight = unit(0.6, "lines"),
                            title.position = "top", order = 1)
  )
}

# The fill scale for a share, from 0% to 100%, on a chart whose marks fill the whole
# panel: the filled ramp above. Cerulean sits at `mid_at`, well past halfway, so the
# lower shares, where most marks fall, stay light enough for ink labels.
scale_fill_project_filled_share <- function(name, mid_at = 0.7) {
  scale_fill_gradientn(
    name = name, colours = unname(filled_colors), values = c(0, mid_at, 1),
    limits = c(0, 1), labels = scales::label_percent(accuracy = 1),
    guide = guide_colourbar(barwidth = unit(16, "lines"), barheight = unit(0.6, "lines"),
                            title.position = "top")
  )
}
