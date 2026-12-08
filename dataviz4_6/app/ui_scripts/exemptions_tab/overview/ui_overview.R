# ===== PANEL: OVERVIEW (ALL 15 DEPARTMENTS) =====
ui_overview_panel <- tagList(

  # ---- How to read the chart, and what a click does ----
  # The key at the right shows the gray band a row gets under the pointer.
  div(class = "hintrow",
      div(class = "hint",
          "The top row and the two dashed lines show all 15 departments together.",
          uiOutput("overview_small_note", inline = TRUE)),
      div(class = "rowkey",
          span(class = "rowkey-swatch"),
          "Hover over a department's row and click to see its systems ›")),

  # ---- Dumbbell chart ----
  # The frame is the outline that sets the chart apart from the page.
  div(class = "chartframe",
    div(class = "scrollx",
      div(class = "plotwrap",
          plotOutput("overview", height = "640px"),
          # The band over the row under the pointer: its figures, then what a click
          # does.
          div(id = "overview_band", class = "rowband",
              span(class = "rowband-text",
                   span(class = "rowband-figures"),
                   span(class = "rowband-action"))))
    )
  )
)
