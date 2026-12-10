# global.R
# What both tabs use: the packages, the typeface and theme, the systems of records, and
# the settings shared across views. Each tab's own settings are in global_scripts/.
library(shiny)
library(tidyverse)

# Public Sans, the brief's typeface, ships with the app in www/fonts so the charts are
# set in it on any machine, including a server that does not have it installed. It is
# registered before the theme script runs, because the script picks the first of Public
# Sans, Helvetica and Arial that it finds.
systemfonts::add_fonts(list.files("www/fonts", pattern = "\\.ttf$", full.names = TRUE))

# The design brief's script: every color, typeface and rule check the app uses.
source("theme_project.R")


### Systems of records
# One row per active system of records in the 15 executive departments.
systems <- read_csv("data/systems_exemptions.csv", show_col_types = FALSE) %>%
  mutate(exempt = exemption %in% c("strong", "limited"))

# The day the data were exported, and the site each system's record links to.
data_through <- as.Date("2026-10-06")
fdsw_site    <- "https://fdsw-web-1019677347949.us-central1.run.app"

### Chart background
# The charts sit on white inside their outline, so they stand apart from the page's
# off-white (project_colors["background"]).
chart_background <- "#FFFFFF"

### Departments
# The 15 departments, so a department keeps its row when a recipient leaves it no
# systems.
department_names <- sort(unique(systems$department))

# The row that combines all 15 departments (Rule 4: a reference row, set apart).
all_departments <- "All 15 departments"

### Bureaus
# The bureau selector's first choice, which keeps every bureau in the department.
all_bureaus <- "all"
