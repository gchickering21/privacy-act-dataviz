# app.R
# Final project app: which systems of records claim a Privacy Act exemption, what those
# records hold, and who they can be disclosed to. Run from this folder with shiny::runApp().
library(shiny)

# What both tabs use (data, theme, shared settings), then each tab's own settings
source("global.R")
source("global_scripts/exemptions_tab/global_exemptions.R")
source("global_scripts/records_tab/global_flow.R")

# Load UI and server
source("ui_scripts/ui.R")
source("server_scripts/server.R")

shinyApp(ui, server)
