# ============================================================
# ==== DEPARTMENT: GRID OF SYSTEMS ===========================
# ============================================================

# Layout of the grid. One square, with the gap around it, is one unit wide and tall.
grid_columns        <- 30     # squares per row
square_size         <- 0.86   # how much of its unit a square fills; the rest is gap
outline_size        <- 0.96   # the gold outline, a little larger than the square
grid_caption_height <- 34     # room under the squares for the caption, in pixels

# The groups that open in part until the reader asks for all of them, and how many of
# each group's squares show before then (two rows).
capped_groups  <- c("none_claimed", "absent")
capped_squares <- grid_columns * 2

# Where each square and each group heading sits.
make_department_grid_layout <- function(department_systems, expanded) {

  # ---- One row per exemption group that has systems, in the palette's order ----
  headings <- department_systems %>%
    count(group = factor(exemption, names(exemption_labels)), name = "total") %>%
    mutate(
      group = as.character(group),
      # A capped group shows only its first squares until the reader opens it.
      capped = group %in% capped_groups & !group %in% expanded,
      shown  = if_else(capped, pmin(total, capped_squares), total),
      square_rows = ceiling(shown / grid_columns),
      # Each group takes its heading row, its rows of squares and one empty row, so a
      # heading sits one row below everything the groups before it take.
      row   = 1 + lag(cumsum(square_rows + 2), default = 0),
      label = if_else(shown < total,
                      str_glue("{exemption_labels[group]} · {comma(total)} (first {shown} shown)"),
                      str_glue("{exemption_labels[group]} · {comma(total)}"))
    )

  # ---- One row per system shown: its column and its row ----
  squares <- department_systems %>%
    inner_join(headings %>% select(exemption = group, heading_row = row, shown), by = "exemption") %>%
    group_by(exemption) %>%
    filter(row_number() <= shown) %>%
    mutate(col = (row_number() - 1) %% grid_columns + 1,
           row = heading_row + (row_number() - 1) %/% grid_columns + 1) %>%
    ungroup() %>%
    arrange(heading_row) %>%
    select(-heading_row, -shown)

  list(squares = squares, headings = headings, rows = sum(headings$square_rows + 2) - 1)
}

# The squares, filled from the brief's exemption palette.
make_department_grid_plot <- function(layout, selected_id) {
  selected <- layout$squares %>% filter(system_id %in% selected_id)

  ggplot(layout$squares, aes(x = col, y = -row)) +
    geom_tile(aes(fill = exemption), width = square_size, height = square_size) +
    geom_tile(data = selected, fill = NA, colour = project_colors[["highlight"]],
              linewidth = 1.6, width = outline_size, height = outline_size) +
    chart_text(geom_text, data = layout$headings, aes(x = 0.55, label = label),
               hjust = 0, size = 3.7, fontface = "bold") +
    scale_fill_manual(values = exemption_colors, guide = "none") +
    # The panel is exactly grid_columns wide and layout$rows tall, so the page can size
    # the image to keep every square square, and a click maps straight to a cell.
    scale_x_continuous(limits = c(0.5, grid_columns + 0.5), expand = expansion(0)) +
    scale_y_continuous(limits = c(-(layout$rows + 0.5), -0.5), expand = expansion(0)) +
    labs(caption = "Each square is one system of records. Gold outlines the system selected.") +
    theme_project() +
    theme(axis.text = element_blank(), axis.title = element_blank(),
          panel.grid.major.x = element_blank(), panel.grid.major.y = element_blank(),
          plot.background = element_rect(fill = chart_background, colour = NA),
          plot.margin = margin(0, 0, 4, 0))
}

# The square under the pointer, or no rows when the pointer is between squares or off
# the chart.
square_at <- function(layout, pointer) {
  if (is.null(pointer)) return(layout$squares %>% head(0))
  layout$squares %>% filter(col == round(pointer$x), row == round(-pointer$y))
}

# ---- reactives: the layout, then the chart drawn from it ----
department_grid_layout <- reactive({
  make_department_grid_layout(department_systems(), expanded_groups())
})

department_grid_plot <- reactive({
  req(nrow(department_grid_layout()$squares) > 0)
  make_department_grid_plot(
    layout      = department_grid_layout(),
    selected_id = selected_system()
  )
})

output$grid <- renderPlot({
  check_against_brief(department_grid_plot())
}, res = 96, height = function() {
  width <- session$clientData$output_grid_width
  if (is.null(width) || is.null(selected_department())) return(200)
  width * department_grid_layout()$rows / grid_columns + grid_caption_height
})

# ---- "Show all" on each group that is shown in part ---------
# A button at the right end of the group's heading line, placed over the image.
output$group_toggles <- renderUI({
  width <- session$clientData$output_grid_width
  req(width)
  row_height <- width / grid_columns   # one grid row, in page pixels

  department_grid_layout()$headings %>%
    filter(group %in% capped_groups, total > capped_squares) %>%
    pmap(function(group, row, total, shown, ...) {
      actionLink(
        inputId = str_glue("toggle_{group}"),
        label   = if (shown < total) str_glue("Show all {comma(total)}") else str_glue("Show first {capped_squares}"),
        class   = "group-toggle",
        style   = str_glue("top: {(row - 1) * row_height}px; height: {row_height}px;")
      )
    })
})

# One observer per capped group: a click opens the group, or closes it again.
walk(capped_groups, function(group) {
  observeEvent(input[[str_glue("toggle_{group}")]], {
    opened <- expanded_groups()
    expanded_groups(if (group %in% opened) setdiff(opened, group) else c(opened, group))
  })
})

# ---- Hover: the name of the square under the pointer --------
output$grid_tip <- renderUI({
  hover  <- input$grid_hover
  square <- square_at(department_grid_layout(), hover)
  if (nrow(square) == 0) return(NULL)

  div(class = "tip",
      style = str_glue("left: {hover$coords_css$x + 14}px; top: {hover$coords_css$y + 14}px;"),
      strong(square$system_number), br(), square$system_name)
})

# ---- INTERACTION 3: a click on a square selects that system ----
observeEvent(input$grid_click, {
  square <- square_at(department_grid_layout(), input$grid_click)
  if (nrow(square) == 1) selected_system(square$system_id)
})
