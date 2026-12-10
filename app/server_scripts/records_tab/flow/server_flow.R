# ============================================================
# ==== SERVER: WHAT THE RECORDS HOLD (MAIN GLUE) =============
# ============================================================

# ---- SHARED REACTIVES: the chosen department's and bureau's systems ------
# Every system this tab shows, or one department's, whatever its bureau.
flow_department_systems <- reactive({
  if (input$flow_department == all_departments) return(flow_all_systems)
  flow_all_systems %>% filter(department == input$flow_department)
})

# The chosen department's bureaus, largest first, each with its number of systems (no
# rows while all 15 departments are shown).
flow_bureaus <- reactive({
  if (input$flow_department == all_departments) return(tibble(agency = character(), agency_slug = character(), n = integer()))
  flow_department_systems() %>% count(agency, agency_slug, sort = TRUE)
})

flow_bureau <- reactive({
  bureau <- input$flow_bureau %||% all_bureaus
  if (bureau %in% flow_bureaus()$agency_slug) bureau else all_bureaus
})

# The systems the chart shows: the department's, narrowed to one bureau when one is
# chosen.
flow_systems <- reactive({
  members <- flow_department_systems()
  if (flow_bureau() != all_bureaus) members <- members %>% filter(agency_slug == flow_bureau())
  members
})

# ---- The two questions shown, as data columns, left then right ----
flow_pair <- reactive({
  pair <- c(input$flow_left, input$flow_right)
  req(length(pair) == 2, pair[1] != pair[2])
  pair
})

# Each selector offers every question but the one the other column shows, so the same
# question cannot be chosen twice.
observeEvent(input$flow_left, {
  updateSelectInput(session, "flow_right", choices = flow_choices(without = input$flow_left),
                    selected = input$flow_right)
})
observeEvent(input$flow_right, {
  updateSelectInput(session, "flow_left", choices = flow_choices(without = input$flow_right),
                    selected = input$flow_left)
})

# ---- Bureau selector: shown only when there is a choice to make ----
# TRUE once a department with more than one bureau is chosen.
output$flow_has_bureaus <- reactive(nrow(flow_bureaus()) > 1)
outputOptions(output, "flow_has_bureaus", suspendWhenHidden = FALSE)

# Refilled when the department changes, and set back to all of its bureaus.
observe({
  updateSelectInput(session, "flow_bureau", choices = bureau_choices(flow_bureaus()),
                    selected = all_bureaus)
})

# The chosen flow's systems: those in both of its blocks (no rows when no flow is
# chosen).
flow_selected_systems <- reactive({
  flow <- selected_flow()
  if (is.null(flow)) return(flow_systems() %>% head(0))
  pair <- flow_pair()
  flow_systems() %>% filter(.data[[pair[1]]] == flow[1], .data[[pair[2]]] == flow[2])
})

# ---- SUBTITLE (under the tab's title) ------------------------
output$flow_subtitle <- renderUI({
  where <- if (input$flow_department == all_departments) {
    "the 15 executive departments"
  } else if (flow_bureau() == all_bureaus) {
    input$flow_department
  } else {
    str_glue("{input$flow_department}, {first(flow_systems()$agency)}")
  }
  div(class = "sub",
      str_glue("The {comma(nrow(flow_systems()))} active systems of records of {where} whose contents ",
               "Federal Data Sharing Watch has classified and whose notice names a recipient shown here, ",
               "{percent(share_of_systems(sum(flow_systems()$exempt), nrow(flow_systems())), 1)} ",
               "of which claim an exemption."))
})

# ---- Keep the selection valid when the columns, department or bureau change ----
# A flow runs between two blocks of the questions shown, so it is let go when either
# question changes.
observeEvent(flow_pair(), selected_flow(NULL))
observeEvent(flow_systems(), {
  if (!is.null(selected_flow()) && nrow(flow_selected_systems()) == 0) selected_flow(NULL)
})

# ============================================================
# ---- SOURCE VIEW-SPECIFIC FILES ----------------------------
# ============================================================

source("server_scripts/records_tab/flow/server_flow_chart.R",   local = TRUE)
source("server_scripts/records_tab/flow/server_flow_summary.R", local = TRUE)
