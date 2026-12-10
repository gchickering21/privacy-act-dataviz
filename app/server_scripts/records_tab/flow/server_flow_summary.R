# ============================================================
# ==== FLOW: THE SELECTED FLOW'S SYSTEMS =====================
# ============================================================

# How many of the flow's systems are listed until the reader asks for all of them.
systems_listed <- 12

# TRUE once the reader has asked for every system in the chosen flow.
show_all_systems <- reactiveVal(FALSE)
observeEvent(selected_flow(), show_all_systems(FALSE), ignoreNULL = FALSE)
observeEvent(input$flow_show_all, show_all_systems(TRUE))

# ---- The line above the chart --------------------------------
# What a click does, until a flow is chosen; then that flow's two blocks, where its
# systems are listed, and the way back.
output$flow_readout <- renderUI({
  if (is.null(selected_flow())) {
    return(div(class = "hint",
               "Hover over a block or a ribbon for its figures. Click a ribbon to list its systems under the chart ›"))
  }

  members <- flow_selected_systems()
  req(nrow(members) > 0)

  div(class = "hint readout",
      span(class = "readout-block", str_glue("{selected_flow()[1]} → {selected_flow()[2]}")),
      str_glue("{comma(nrow(members))} systems · listed under the chart ↓"),
      actionLink("flow_clear", "Clear selection ×", class = "clear"))
})

# ---- The panel under the chart -------------------------------
# Nothing until a flow is chosen.
output$flow_summary <- renderUI({
  flow <- selected_flow()
  if (is.null(flow)) return(NULL)

  members <- flow_selected_systems()
  req(nrow(members) > 0)
  titles <- unname(flow_titles[flow_pair()])

  listed <- members %>% arrange(desc(last_revised), system_number)
  if (!show_all_systems()) listed <- listed %>% head(systems_listed)

  flow_end <- function(question, block) {
    div(span(class = "flowend-question", question), span(class = "flowend-block", block))
  }

  # The gold edge (class "selected") ties this panel to the flow outlined in gold.
  div(class = "record selected",
    div(class = "flowends",
        flow_end(titles[1], flow[1]),
        span(class = "arrow", "→"),
        flow_end(titles[2], flow[2])),
    div(class = "id", str_glue("{comma(nrow(members))} systems of records")),

    # ---- Its systems, each linked to Federal Data Sharing Watch ----
    tags$table(class = "flowtable",
      tags$thead(tags$tr(tags$th("System"), tags$th("Number"), tags$th("Bureau"),
                         tags$th("Exemption"))),
      tags$tbody(
        pmap(listed, function(agency_slug, system_number, system_name, agency, exemption, ...) {
          tags$tr(
            tags$td(tags$a(target = "_blank", rel = "noopener",
                           href = fdsw_system_url(agency_slug, system_number), system_name)),
            tags$td(class = "number", system_number),
            tags$td(agency),
            # The system's exemption group, with the swatch the color key and the
            # ribbons use for it.
            tags$td(class = "exemption",
                    span(class = "flowkey-item",
                         span(class = "flowkey-swatch",
                              style = str_glue("background: {exemption_colors[[exemption]]};")),
                         access_labels[[exemption]])))
        })
      )
    ),

    # ---- The rest of them, when there are more than the short list ----
    if (nrow(members) > nrow(listed)) {
      actionLink("flow_show_all",
                 str_glue("Showing the {systems_listed} most recently revised. Show all {comma(nrow(members))} ›"))
    }
  )
})

# ---- The way back: let the chosen flow go ----
observeEvent(input$flow_clear, selected_flow(NULL))
