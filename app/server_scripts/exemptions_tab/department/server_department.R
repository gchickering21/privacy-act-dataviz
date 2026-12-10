# ============================================================
# ==== SERVER: ONE DEPARTMENT (MAIN GLUE) ====================
# ============================================================

# ---- SHARED REACTIVES: the chosen department's systems ------
# Every system in the department for the chosen recipient, whatever its bureau.
all_department_systems <- reactive({
  req(selected_department())
  filtered() %>% filter(department == selected_department())
})

selected_bureau <- reactive(input$bureau %||% all_bureaus)

# The systems the grid shows: the department's, narrowed to one bureau when one is
# chosen.
department_systems <- reactive({
  members <- all_department_systems()
  if (selected_bureau() != all_bureaus) members <- members %>% filter(agency_slug == selected_bureau())
  members %>% arrange(desc(last_revised), system_number)
})

# ---- Bureau selector: the chosen department's bureaus -------
# Refilled when the department or the recipient changes, largest bureau first, each with
# its number of systems.
observe({
  bureaus <- all_department_systems() %>% count(agency, agency_slug, sort = TRUE)
  choices <- bureau_choices(bureaus)

  still_listed <- isolate(selected_bureau()) %in% choices

  updateSelectInput(session, "bureau", choices = choices,
                    selected = if (still_listed) isolate(selected_bureau()) else all_bureaus)
})

# ---- Heading: department (and bureau) name and counts -------
output$department_heading <- renderUI({
  members <- department_systems()
  bureau_name <- if (selected_bureau() == all_bureaus) "" else str_glue(", {first(members$agency)}")

  tagList(
    h2(str_glue("{selected_department()}{bureau_name}: {comma(nrow(members))} systems of records{recipient_phrase()}")),
    div(class = "note",
        str_glue("{comma(sum(members$exempt))} claim an exemption and {comma(sum(!members$exempt))} do not. ",
                 "Click a square for that system's record."))
  )
})

# ---- The way back -------------------------------------------
observeEvent(input$back, close_department())

# ---- Keep the selection valid when a filter changes ---------
# A change of recipient or bureau can remove the selected system from the grid.
observeEvent(department_systems(), {
  if (!is.null(selected_system()) && !selected_system() %in% department_systems()$system_id) {
    selected_system(NULL)
  }
})

# ============================================================
# ---- SOURCE VIEW-SPECIFIC FILES ----------------------------
# ============================================================

source("server_scripts/exemptions_tab/department/server_department_grid.R",   local = TRUE)
source("server_scripts/exemptions_tab/department/server_department_record.R", local = TRUE)
