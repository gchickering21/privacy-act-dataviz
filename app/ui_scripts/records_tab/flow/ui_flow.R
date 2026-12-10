# ===== TAB: WHAT THE RECORDS HOLD (FLOW CHART) =====
ui_flow_panel <- tagList(

  # ---- Title, the line the server writes for the chosen department, and notes ----
  h1("What the records hold, who they can be disclosed to, and whether the person can see them"),
  uiOutput("flow_subtitle"),
  div(class = "note",
      tags$p(
        "The chart sets two questions about the same systems of records side by side; ",
        "the selectors under this note choose which two. ",
        "Each ribbon is a group of systems, running from its block on the left to its block on the right. ",
        "Whichever questions are shown, a ribbon takes the color of the Privacy Act exemption its systems claim. ",
        "A notice permits a disclosure and claims an exemption; ",
        "neither shows that a record was shared or a request refused.")),

  # ---- Department selector, then its bureaus ----
  # The bureau selector appears only once a department with more than one bureau is
  # chosen; the server fills in that department's bureaus.
  div(class = "controlrow",
      div(class = "control",
          selectInput("flow_department", "Department",
                      choices = c(all_departments, department_names), width = "280px")),
      conditionalPanel("output.flow_has_bureaus", class = "control",
          selectInput("flow_bureau", "Bureau", choices = c("All bureaus" = all_bureaus), width = "420px"))),

  # ---- The two questions the chart sets side by side ----
  # Each selector leaves out the question the other column shows, so the same question
  # cannot be chosen twice.
  div(class = "controlrow",
      div(class = "control",
          selectInput("flow_left", "Left column",
                      choices = flow_choices(without = flow_opening_pair[2]),
                      selected = flow_opening_pair[1], width = "280px")),
      div(class = "control",
          selectInput("flow_right", "Right column",
                      choices = flow_choices(without = flow_opening_pair[1]),
                      selected = flow_opening_pair[2], width = "280px"))),

  # ---- The color key ----
  # Always shown, because the ribbons are colored by exemption group even when the
  # exemption groups are not one of the two columns.
  div(class = "flowkey",
      span(class = "flowkey-title", "Ribbon color"),
      imap(access_labels, function(label, group) {
        span(class = "flowkey-item",
             span(class = "flowkey-swatch", style = str_glue("background: {exemption_colors[[group]]};")),
             label)
      })),

  # ---- What a click does, or the figures of the flow chosen ----
  # Written by the server, so the reader sees a click's result beside the chart without
  # scrolling to the list under it.
  uiOutput("flow_readout"),

  # ---- Flow chart ----
  # The frame is the outline that sets the chart apart from the page.
  div(class = "chartframe",
    div(class = "scrollx",
      div(class = "plotwrap flowwrap",
          plotOutput("flow", height = "680px", click = "flow_click"),
          # The note beside the pointer: the block or ribbon under it and its figures.
          div(id = "flow_tip", class = "tip", style = "display: none;",
              span(class = "tip-title"), span(class = "tip-text"))))
  ),

  # ---- The selected flow's systems (nothing until a flow is chosen) ----
  uiOutput("flow_summary"),

  # ---- How the systems are counted ----
  # Under the chart, so the chart itself sits higher on the page.
  div(class = "note method",
      tags$p(str_glue(
        "Each system appears in one block on each side of the chart, even when it holds several ",
        "kinds of record. It is placed under the first kind it holds on this list: ",
        "{str_flatten(str_to_lower(head(content_labels, -1)), '; ')}. ",
        "A system that holds both {str_to_lower(content_labels[['criminal']])} and ",
        "{str_to_lower(content_labels[['medical']])} records, for example, is counted under ",
        "{str_to_lower(content_labels[['criminal']])}, so each block leaves out the systems ",
        "already counted in a block above it. ",
        "Systems that hold none of these kinds are counted under ",
        "{str_to_lower(last(content_labels))}. ",
        "Recipients work the same way, in this order: ",
        "{str_flatten(flow_recipient_labels, '; ')}. ",
        "A system that can be disclosed to both a foreign government and law enforcement is ",
        "counted under foreign government. ",
        "\"Exempt\" means a strong or a limited exemption. ",
        "What a system holds is Federal Data Sharing Watch's reading of its notice as of ",
        "{long_date(contents_through)}. ",
        "This tab shows {comma(nrow(flow_all_systems))} of the {comma(nrow(systems))} systems. ",
        "It leaves out the {comma(sum(systems$content == content_not_classified))} whose contents ",
        "have not been classified, and a further ",
        "{comma(nrow(systems) - nrow(flow_all_systems) - sum(systems$content == content_not_classified))} ",
        "whose notice names none of the recipients listed here.")))
)
