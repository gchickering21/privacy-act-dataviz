
source("ui_scripts/exemptions_tab/overview/ui_overview.R")
source("ui_scripts/exemptions_tab/department/ui_department.R")
source("ui_scripts/records_tab/flow/ui_flow.R")

# ------------------------------------------------------------
# PALETTE FOR THE STYLESHEET
# ------------------------------------------------------------
# www/styles.css names colors by role (var(--ink), var(--blue)...).
palette_lines <- str_glue("--{str_replace_all(names(project_colors), '_', '-')}: {project_colors};")
palette_css   <- str_glue(":root {{ {str_flatten(palette_lines, ' ')} --chart-background: {chart_background}; }}")

# ============================================================
# UI
# ============================================================
ui <- fluidPage(

  # ------------------------------------------------------------
  # HEAD TAGS (GLOBAL)
  # ------------------------------------------------------------
  tags$head(
    tags$title("Privacy Act exemptions and disclosures"),
    tags$style(HTML(palette_css)),
    # The file's last-saved time is added to the address, so a browser fetches the
    # stylesheet again after every edit instead of reusing an old copy.
    tags$link(rel = "stylesheet", type = "text/css",
              href = str_glue("styles.css?v={as.integer(file.mtime('www/styles.css'))}")),
    # chart_pointer.js comes first: the two hover scripts after it both use it.
    tags$script(src = str_glue("chart_pointer.js?v={as.integer(file.mtime('www/chart_pointer.js'))}")),
    tags$script(src = str_glue("exemptions_tab/overview/overview_hover.js?v={as.integer(file.mtime('www/exemptions_tab/overview/overview_hover.js'))}")),
    tags$script(src = str_glue("records_tab/flow/flow_hover.js?v={as.integer(file.mtime('www/records_tab/flow/flow_hover.js'))}"))
  ),

  div(class = "wrap",

    # ------------------------------------------------------------
    # THE TWO TABS
    # ------------------------------------------------------------
    # The first tab is the Exercise 4 product: the departments, then one department.
    tabsetPanel(
      id = "section",
      type = "tabs",

      tabPanel("Exemptions by department", value = "departments",

    # ------------------------------------------------------------
    # TITLE AND RECIPIENT SELECTOR (ALWAYS ON SCREEN IN THIS TAB)
    # ------------------------------------------------------------
    # The title names the data and stays the same; the line under it is written by the
    # server for the chosen recipient.
    h1("Privacy Act exemptions claimed by the systems of records of the 15 executive departments"),
    uiOutput("subtitle"),
    div(class = "note",
        tags$p(
          "A Privacy Act exemption lets an agency refuse a person access to the records it keeps about them. ",
          "A strong exemption removes access; a limited one narrows it. ",
          "These are the exemptions each notice claims, not a record of any request that was refused."),
        tags$p(
          "Each notice also lists the outside recipients the agency may give a person's records to ",
          "without asking that person, called routine uses. ",
          "\"Can be disclosed to\" keeps only the systems whose notice names that kind of recipient, ",
          "so the chart can show where a record a person cannot see can still be passed on, ",
          "for example to law enforcement or a foreign government. ",
          "A notice permits a disclosure; it does not show that any record was shared. ",
          "The kind of recipient is Federal Data Sharing Watch's reading of each routine use's wording, ",
          "not a label the notice prints.")),
    # ---- The way back, shown only while a department is open ----
    # Above the recipient selector so the reader finds it first.
    conditionalPanel("input.view === 'department'",
                     actionLink("back", "‹ All departments", class = "back")),

    div(class = "control",
        selectInput("recipient", "Can be disclosed to",
                    choices = deframe(recipients %>% select(label, key)), width = "280px")),

    # ------------------------------------------------------------
    # PANELS: the overview, then one department once a row is clicked
    # ------------------------------------------------------------
    # The server switches between them (open_department() and close_department() in
    # server_scripts/server.R); there are no tabs for the reader to click.
    tabsetPanel(
      id = "view",
      type = "hidden",
      tabPanelBody("overview",   ui_overview_panel),
      tabPanelBody("department", ui_department_panel)
    )

      ),

      tabPanel("What the records hold", value = "flow", ui_flow_panel)
    ),

    # ------------------------------------------------------------
    # SOURCE NOTE
    # ------------------------------------------------------------
    div(class = "source", source_caption(data_through))
  )
)
