# ============================================================
# ==== SERVER HELPERS (SHARED BY BOTH PANELS) ================
# ============================================================

# ---- Filter systems by recipient ----------------------------
# The systems that can be disclosed to one kind of recipient ("any" keeps all).
systems_for <- function(recipient) {
  if (recipient == "any") systems else systems %>% filter(.data[[recipient]])
}

# ---- Exemption shares by department -------------------------
# One row per value of `department`: its systems, and the share with a strong or any
# exemption.
exemption_rates <- function(data) {
  data %>%
    group_by(department) %>%
    summarise(
      systems     = n(),
      strong_rate = share_of_systems(sum(exemption == "strong"), systems),
      any_rate    = share_of_systems(sum(exempt), systems)
    )
}

# The shares for each of the 15 departments.
department_rates <- function(data) {
  exemption_rates(data) %>%
    complete(department = department_names, fill = list(systems = 0L))
}

# The same two shares for every department together: the reference row.
reference_rates <- function(data) {
  exemption_rates(data %>% mutate(department = all_departments))
}

# The departments from the lowest share to the highest, which is bottom to top on the
# chart.
department_order <- function(rates) {
  levels(order_departments(rates$department, coalesce(rates$any_rate, -1)))
}

# ---- Choices for a bureau selector --------------------------
# What a bureau selector offers: "All bureaus" first, then each bureau with its number
# of systems.
bureau_choices <- function(bureaus) {
  c(
    set_names(all_bureaus, str_glue("All bureaus ({comma(sum(bureaus$n))} systems)")),
    set_names(bureaus$agency_slug, str_glue("{bureaus$agency} ({comma(bureaus$n)})"))
  )
}

# ---- Text drawn on a chart ----------------------------------
# A text layer in the brief's typeface and ink.
chart_text <- function(geom, ..., colour = project_colors[["ink"]]) {
  geom(..., family = project_font_family, colour = colour)
}

# ---- Design brief checks ------------------------------------
# Runs the brief's rule checks on a finished chart, as save_project_plot() does.
check_against_brief <- function(plot) {
  check_department_colors(plot)
  check_emphasis(plot)
  plot
}

# ---- Link to a system on Federal Data Sharing Watch ---------
# A system's page, by agency and system number.
fdsw_system_url <- function(agency_slug, system_number) {
  number_path <- str_split_1(system_number, "/") %>%
    map_chr(URLencode, reserved = TRUE) %>%
    str_flatten("/")
  str_glue("{fdsw_site}/fdsw/systems/by-number/{URLencode(agency_slug, reserved = TRUE)}/{number_path}")
}

# ---- SHARED REACTIVES: the chosen recipient -----------------
# Interaction 1. Both panels read these, so the department panel follows the selector.

filtered <- reactive(systems_for(input$recipient))

# The chosen recipient as it reads inside a sentence ("" for any recipient).
recipient_phrase <- reactive({
  recipients %>% filter(key == input$recipient) %>% pull(phrase)
})
