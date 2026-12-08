# ============================================================
# ==== FLOW: THE TWO-COLUMN CHART ============================
# ============================================================

# Layout, in the x-axis's units (the two columns sit at 1 and 2).
block_width  <- 0.035  # how wide each block is
label_gap    <- 0.02   # between a block and the label beside it
faded        <- 0.12   # how solid the ribbons outside the chosen flow are drawn
flow_x_range <- c(0.4, 2.6)   # the room either side of the columns holds the labels
block_gap    <- 0.05
ribbon_steps <- 40

ribbon_left  <- 1 + block_width / 2
ribbon_right <- 2 - block_width / 2

# How far a ribbon has moved from its left height to its right height, at each share `t`
# of the way across: flat where it leaves and arrives, steepest in the middle.
ribbon_ease <- function(t) 3 * t^2 - 2 * t^3

# The fill of each block. The exemption groups take their exemption color and every
# other block is navy.
flow_fill_colors <- c(exemption_colors, block = project_colors[["navy"]])

# Where each block sits: its side (1 is the left column, 2 the right) and its span up
# the y-axis, which counts systems plus the space between blocks.
make_flow_blocks <- function(members, pair) {
  total <- nrow(members)
  gap   <- block_gap * total

  blocks <- imap_dfr(pair, function(column, side) {
    members %>%
      group_by(block = .data[[column]]) %>%
      summarise(systems = n(), exempt = sum(exempt)) %>%
      mutate(block = as.character(block), column = column, side = side)
  })

  most_blocks <- blocks %>% count(side) %>% pull(n) %>% max()
  height      <- total + (most_blocks - 1) * gap

  blocks %>%
    group_by(side) %>%
    mutate(space  = if (n() > 1) min((height - total) / (n() - 1), 2 * gap) else 0,
           top    = height - (height - total - space * (n() - 1)) / 2 -
                    lag(cumsum(systems), default = 0) - space * (row_number() - 1),
           bottom = top - systems,
           middle = (top + bottom) / 2) %>%
    ungroup() %>%
    # Rule 3: each block is labeled with its count (its size) and the share of its
    # systems that claim an exemption (the practice being compared).
    mutate(figures = if_else(
      column == "flow_access",
      str_glue("{comma(systems)} · {percent(share_of_systems(systems, total), 1)} of systems"),
      str_glue("{comma(systems)} · {percent(share_of_systems(exempt, systems), 1)} exempt")))
}

# One row per ribbon: the systems in one left block and one right block that claim one
# exemption group, with the height each end starts from.
make_flow_ribbons <- function(members, pair, blocks) {
  tops <- deframe(blocks %>% select(block, top))

  members %>%
    count(from = .data[[pair[1]]], to = .data[[pair[2]]],
          exemption = factor(exemption, names(access_labels)), name = "systems") %>%
    arrange(from, to, exemption) %>%
    group_by(from) %>%
    mutate(from_top = unname(tops[as.character(from)]) - lag(cumsum(systems), default = 0)) %>%
    arrange(to, from, exemption) %>%
    group_by(to) %>%
    mutate(to_top = unname(tops[as.character(to)]) - lag(cumsum(systems), default = 0)) %>%
    ungroup() %>%
    mutate(from = as.character(from), to = as.character(to), ribbon = row_number())
}

# The outline of each ribbon, as the points of a polygon: along its upper edge from left
# to right, then back along its lower edge.
ribbon_outlines <- function(ribbons) {
  t      <- seq(0, 1, length.out = ribbon_steps)
  across <- ribbon_left + t * (ribbon_right - ribbon_left)

  ribbons %>%
    reframe(x = c(across, rev(across)),
            y = c(from_top + (to_top - from_top) * ribbon_ease(t),
                  rev(from_top - systems + (to_top - from_top) * ribbon_ease(t))),
            .by = ribbon)
}

# The chart. `selected` is the chosen flow, as the names of its left and right blocks,
# or NULL.
make_flow_plot <- function(blocks, ribbons, pair, selected) {

  # ---- Blocks: each one's fill, and where its label sits ----
  blocks <- blocks %>%
    mutate(
      fill_key = if_else(column == "flow_access", unname(access_groups[block]), "block"),
      label_x = if_else(side == 1, 1 - block_width / 2 - label_gap, 2 + block_width / 2 + label_gap),
      hjust   = if_else(side == 1, 1, 0)
    )

  # ---- Ribbons: which ones are in the chosen flow (all of them when none is chosen) ----
  if (is.null(selected)) {
    ribbons <- ribbons %>% mutate(chosen = TRUE)
  } else {
    ribbons <- ribbons %>% mutate(chosen = from == selected[1] & to == selected[2])
  }

  ribbon_shapes <- ribbon_outlines(ribbons) %>%
    left_join(ribbons %>% select(ribbon, exemption, chosen), by = "ribbon")

  # ---- The gold outline around the chosen flow ----
  # The flow's ribbons sit side by side at both ends, so together they are one shape
  # that runs from the top of the first to the bottom of the last.
  gold_outline <- NULL
  if (!is.null(selected) && any(ribbons$chosen)) {
    whole_flow <- ribbons %>%
      filter(chosen) %>%
      summarise(ribbon = 0, from_top = max(from_top), to_top = max(to_top), systems = sum(systems))
    gold_outline <- geom_polygon(data = ribbon_outlines(whole_flow), aes(x = x, y = y),
                                 fill = NA, colour = project_colors[["highlight"]], linewidth = 1.4)
  }

  ggplot() +
    geom_polygon(data = ribbon_shapes,
                 aes(x = x, y = y, group = ribbon, fill = exemption, alpha = chosen),
                 colour = chart_background, linewidth = 0.15) +
    gold_outline +
    geom_rect(data = blocks,
              aes(xmin = side - block_width / 2, xmax = side + block_width / 2,
                  ymin = bottom, ymax = top, fill = fill_key),
              colour = project_colors[["navy"]], linewidth = 0.3) +
    chart_text(geom_text, data = blocks, aes(x = label_x, y = middle, label = block, hjust = hjust),
               vjust = -0.25, size = 3.4, fontface = "bold") +
    chart_text(geom_text, data = blocks, aes(x = label_x, y = middle, label = figures, hjust = hjust),
               vjust = 1.35, size = 3.2, colour = project_colors[["gray"]]) +
    scale_alpha_manual(values = c(`TRUE` = 0.9, `FALSE` = faded), guide = "none") +
    scale_fill_manual(values = flow_fill_colors, guide = "none") +
    scale_x_continuous(breaks = 1:2, labels = unname(flow_titles[pair]),
                       position = "top", limits = flow_x_range, expand = expansion(0)) +
    scale_y_continuous(expand = expansion(0.015)) +
    labs(caption = str_c("Each ribbon is a group of systems of records, in the color of the exemption ",
                         "they claim. Gold outlines the flow selected.")) +
    theme_project() +
    theme(axis.text.y = element_blank(), axis.title = element_blank(),
          panel.grid.major.y = element_blank(),
          axis.text.x.top = element_text(size = 11, face = "bold", margin = margin(b = 6)),
          plot.background = element_rect(fill = chart_background, colour = NA),
          plot.margin = margin(4, 0, 4, 0))
}

# The flow under the pointer, as the names of its left and right blocks, or NULL
# anywhere but on a ribbon.
flow_at <- function(ribbons, pointer) {
  if (is.null(pointer)) return(NULL)
  t <- (pointer$x - ribbon_left) / (ribbon_right - ribbon_left)
  if (t <= 0 || t >= 1) return(NULL)
  under <- ribbons %>%
    mutate(top = from_top + (to_top - from_top) * ribbon_ease(t)) %>%
    filter(pointer$y <= top, pointer$y >= top - systems) %>%
    slice_max(ribbon, n = 1)
  if (nrow(under) == 1) c(under$from, under$to) else NULL
}

# ---- reactives: the blocks, the ribbons between them, then the chart drawn from both ----
flow_blocks <- reactive({
  req(nrow(flow_systems()) > 0)
  make_flow_blocks(flow_systems(), flow_pair())
})

flow_ribbons <- reactive(make_flow_ribbons(flow_systems(), flow_pair(), flow_blocks()))

flow_plot <- reactive({
  make_flow_plot(
    blocks   = flow_blocks(),
    ribbons  = flow_ribbons(),
    pair     = flow_pair(),
    selected = selected_flow()
  )
})

output$flow <- renderPlot({
  check_against_brief(flow_plot())
}, res = 96)

# ---- INTERACTION: a click on a ribbon chooses its flow ----
# The flow is every ribbon between the same two blocks.
observeEvent(input$flow_click, {
  flow <- flow_at(flow_ribbons(), input$flow_click)
  if (is.null(flow)) return()
  selected_flow(if (identical(flow, selected_flow())) NULL else flow)
})

# ---- INTERACTION: the figures of whatever is under the pointer ----
# The browser works out what the pointer is over, so the note follows the pointer at
# once (flow_hover.js in www/records_tab/flow).
observe({
  blocks  <- flow_blocks()
  pair    <- flow_pair()
  ribbons <- flow_ribbons()
  sizes   <- deframe(blocks %>% select(block, systems))

  # A ribbon with an exemption group at one end is described by its share of the block
  # at its other end; any other ribbon by the exemption group it is.
  ribbons <- ribbons %>%
    mutate(title = str_glue("{from} → {to}"),
           other = if (pair[1] == "flow_access") to else from,
           text  = if ("flow_access" %in% pair) {
             str_glue("{comma(systems)} systems · ",
                      "{percent(share_of_systems(systems, sizes[other]), 1)} of the systems in {other} · ",
                      "click to list them")
           } else {
             str_glue("{comma(systems)} systems · {access_labels[as.character(exemption)]} · ",
                      "click to list the systems in this flow")
           })

  session$sendCustomMessage("flow_shapes", list(
    left  = ribbon_left,
    right = ribbon_right,
    label_room = block_gap * nrow(flow_systems()),
    blocks = blocks %>%
      transmute(side, middle, systems, title = block, text = figures),
    ribbons = ribbons %>% select(from_top, to_top, systems, title, text)
  ))
})
