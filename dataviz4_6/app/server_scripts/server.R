# The app's server: what the reader has chosen so far, then one script per view.
server <- function(input, output, session) {

  # --------------------------------------------------------
  # 1. SHARED STATE
  # --------------------------------------------------------
  # What the reader has chosen so far.
  selected_department <- reactiveVal(NULL)
  selected_system     <- reactiveVal(NULL)
  # The capped groups the reader has opened in full (none to begin with).
  expanded_groups     <- reactiveVal(character())
  # The flow chosen on the "what the records hold" tab: the names of the two blocks it
  # runs between, left then right.
  selected_flow       <- reactiveVal(NULL)

  # The two moves between panels. Every change of panel goes through one of these, so
  # the state and the panel on screen cannot fall out of step.
  open_department <- function(department) {
    selected_department(department)
    selected_system(NULL)
    expanded_groups(character())
    updateTabsetPanel(session, "view", selected = "department")
  }

  close_department <- function() {
    selected_department(NULL)
    selected_system(NULL)
    # The bureau is cleared on the way out, not on the way in, so the browser has
    # reported "all bureaus" back before the next department opens.
    updateSelectInput(session, "bureau", selected = all_bureaus)
    updateTabsetPanel(session, "view", selected = "overview")
  }

  # --------------------------------------------------------
  # 2. LOAD SERVER MODULES
  # --------------------------------------------------------
  source("server_scripts/server_helpers.R",               local = TRUE)
  source("server_scripts/exemptions_tab/overview/server_overview.R",     local = TRUE)
  source("server_scripts/exemptions_tab/department/server_department.R", local = TRUE)
  source("server_scripts/records_tab/flow/server_flow.R",             local = TRUE)

}
