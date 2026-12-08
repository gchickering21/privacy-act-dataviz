# prepare_data.R
# Builds data/systems_exemptions.csv, the one data file the app reads, from the Federal
# Data Sharing Watch exports in ../../data/FDSW: one row per active system of records in
# the 15 executive departments. Run from this folder: Rscript prepare_data.R

library(tidyverse)
source("theme_project.R")

# The Federal Data Sharing Watch exports, in the project's shared data folder two levels
# up from this one.
raw_dir <- "../../data/FDSW"

systems  <- read_csv(file.path(raw_dir, "systems_2026-10-06.csv"), show_col_types = FALSE)
agencies <- read_csv(file.path(raw_dir, "agency-registry_2026-10-06.csv"), show_col_types = FALSE)

routine_uses <- read_csv(
  file.path(raw_dir, "routine-uses-full-list_2026-10-06.csv"),
  col_select = c(Agency, `System number`, `Recipient category`),
  show_col_types = FALSE
)

# What each system's records hold, as the platform classified them from the notice's
# "categories of records" section.
profiles <- read_csv(
  file.path(raw_dir, "system-profiles_2026-11-15.csv"),
  col_select = c(Identifier = `System identifier`, records = `Records (derived)`),
  show_col_types = FALSE
)

# TRUE where a system's classified contents include any of `kinds`.
holds <- function(records, kinds) {
  str_detect(records, str_c("\\b(", str_c(kinds, collapse = "|"), ")\\b"))
}

# One row per system, with a TRUE/FALSE column for every kind of recipient: TRUE when at
# least one of the system's routine uses names that kind.
recipient_flags <- routine_uses %>%
  distinct(Agency, `System number`, `Recipient category`) %>%
  mutate(named = TRUE) %>%
  pivot_wider(names_from = `Recipient category`, values_from = named, values_fill = FALSE)

recipient_columns <- setdiff(names(recipient_flags), c("Agency", "System number"))

# Rule 4: the 15 executive departments, checked to sit at one level of the hierarchy.
executive_departments <- get_executive_departments(agencies)

prepared <- systems %>%
  filter(Status == "active") %>%
  mutate(department = executive_department_of(`Agency slug`, agencies)) %>%
  filter(department %in% executive_departments) %>%
  left_join(recipient_flags, by = c("Agency", "System number")) %>%
  left_join(profiles, by = "Identifier") %>%
  # A system with no routine uses at all names no recipient.
  mutate(across(all_of(recipient_columns), ~ replace_na(.x, FALSE))) %>%
  transmute(
    department        = short_department_name(department),
    agency            = Agency,
    agency_slug       = `Agency slug`,
    system_number     = `System number`,
    system_name       = coalesce(`Short name`, Name),
    # The four steps of the brief's exemption palette.
    exemption         = case_when(
      `Exemption status` == "general"       ~ "strong",
      `Exemption status` == "specific_only" ~ "limited",
      `Exemption status` == "none_claimed"  ~ "none_claimed",
      TRUE                                  ~ "absent"
    ),
    exemptions_claimed = `Exemptions claimed`,
    first_published   = as.integer(str_sub(`First published`, 1, 4)),
    last_revised      = as.integer(str_sub(`Last revised`, 1, 4)),
    # The kind of record the system holds, for the "what the records hold" tab.
    content           = case_when(
      is.na(records)                                           ~ "not_classified",
      holds(records, "criminal")                               ~ "criminal",
      holds(records, c("biometric", "photograph", "location")) ~ "biometric",
      holds(records, "immigration")                            ~ "immigration",
      holds(records, "security_clearance")                     ~ "clearance",
      holds(records, "medical")                                ~ "medical",
      holds(records, "financial")                              ~ "financial",
      TRUE                                                     ~ "contact"
    ),
    across(all_of(recipient_columns))
  ) %>%
  arrange(department, agency, system_number)

write_csv(prepared, "data/systems_exemptions.csv")

message(nrow(prepared), " systems in ", n_distinct(prepared$department), " departments written.")
