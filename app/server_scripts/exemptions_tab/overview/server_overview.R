# ============================================================
# ==== SERVER: OVERVIEW (MAIN GLUE) ==========================
# ============================================================

# ---- SHARED REACTIVES: shares for the chosen recipient ------
rates     <- reactive(department_rates(filtered()))
reference <- reactive(reference_rates(filtered()))

# ---- SUBTITLE (under the page title, above both panels) -----
# Says what is being counted for the chosen recipient.
output$subtitle <- renderUI({
  div(class = "sub",
      str_glue("Share of each department's {comma(nrow(filtered()))} active systems",
               "{recipient_phrase()} that claim an exemption."))
})

# ---- NOTE ON FADED ROWS (beside the reading hint) -----------
# Shown only when the chosen recipient leaves some department too few systems.
output$overview_small_note <- renderUI({
  small <- rates() %>% filter(systems > 0, systems < min_systems)
  if (nrow(small) == 0) return(NULL)
  str_glue(" Faded rows have fewer than {min_systems} systems for this recipient, ",
           "so one system moves their share by more than {100 / min_systems} points.")
})

# ============================================================
# ---- SOURCE VIEW-SPECIFIC FILES ----------------------------
# ============================================================

source("server_scripts/exemptions_tab/overview/server_overview_dumbbell.R", local = TRUE)
