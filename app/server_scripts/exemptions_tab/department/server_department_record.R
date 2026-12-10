# ============================================================
# ==== DEPARTMENT: THE SELECTED SYSTEM'S RECORD ==============
# ============================================================

output$record <- renderUI({

  # ---- Nothing selected yet ----
  if (is.null(selected_system())) {
    return(
      div(class = "record",
          div(class = "empty",
              "Click a square to see that system's record and a link to it on Federal Data Sharing Watch."))
    )
  }

  record <- department_systems() %>% filter(system_id == selected_system())
  req(nrow(record) == 1)

  # ---- The record ----
  # The gold edge (class "selected") ties this record to the square outlined in gold.
  div(class = "record selected",
    h3(record$system_name),
    div(class = "id", str_glue("{record$system_number} · {record$agency}")),
    tags$dl(
      tags$dt("Exemption"),           tags$dd(exemption_labels[[record$exemption]]),
      tags$dt("Subsections claimed"), tags$dd(if (is.na(record$exemptions_claimed)) "None" else record$exemptions_claimed),
      tags$dt("First published"),     tags$dd(record$first_published),
      tags$dt("Last revised"),        tags$dd(record$last_revised)
    ),

    # ---- Link to the system on Federal Data Sharing Watch ----
    tags$a(class = "open", target = "_blank", rel = "noopener",
           href = fdsw_system_url(record$agency_slug, record$system_number),
           "Learn more about this system on Federal Data Sharing Watch →")
  )
})
