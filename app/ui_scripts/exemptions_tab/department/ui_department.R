# ===== PANEL: ONE DEPARTMENT'S SYSTEMS =====
ui_department_panel <- tagList(

  # The way back ("‹ All departments") sits above the recipient selector, in
  # ui_scripts/ui.R, so it is the first thing on the page once a department is open.

  # ---- Department name and counts ----
  uiOutput("department_heading"),

  # ---- Bureau selector ----
  # Its choices are the chosen department's bureaus, filled in by the server.
  div(class = "control",
      selectInput("bureau", "Bureau", choices = c("All bureaus" = all_bureaus), width = "420px")),

  fluidRow(

    # ---- Grid of squares, one per system ----
    # The frame is the outline that sets the chart apart from the page.
    column(8,
      div(class = "chartframe",
        div(class = "gridwrap",
            plotOutput("grid", height = "auto", click = "grid_click",
                       hover = hoverOpts("grid_hover", delay = 60, delayType = "throttle")),
            # A "Show all" button on the heading line of each group shown in part
            uiOutput("group_toggles"),
            uiOutput("grid_tip")))
    ),

    # ---- The selected system's record ----
    column(4, uiOutput("record"))
  )
)
