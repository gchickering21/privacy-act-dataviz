# global_scripts/records_tab/global_flow.R
# Settings for the "What the records hold" tab only. Sourced by app.R after global.R.

# The day the platform's reading of what each system holds was exported.
contents_through <- as.Date("2026-11-15")

### The three questions of the flow chart
# The chart shows two of them at a time, one as each column.
content_labels <- c(
  criminal       = "Criminal history",
  biometric      = "Biometrics, photos, location",
  immigration    = "Immigration",
  clearance      = "Security clearance",
  medical        = "Medical",
  financial      = "Financial",
  contact        = "Contact details and identifiers"
)
content_not_classified <- "not_classified"
# The recipients a system can be counted under, in the order they are checked: a system
# is counted under the first one its notice names.
flow_recipient_labels <- c(
  "Foreign government", "Law enforcement", "State or local agency",
  "Company or contractor", "Congress", "Courts", "Another federal agency"
)
access_labels <- c(
  strong       = "Strong exemption",
  limited      = "Limited exemption",
  none_claimed = "No exemption claimed",
  absent       = "Not stated"
)
stopifnot(setequal(names(access_labels), names(exemption_colors)),
          setequal(c(names(content_labels), content_not_classified), systems$content),
          !anyDuplicated(c(content_labels, flow_recipient_labels, access_labels)))

systems <- systems %>%
  mutate(
    flow_content   = factor(content_labels[content], content_labels),
    # A system that can go to a foreign government is counted there whether or not it
    # can also go to anyone further down the list.
    flow_recipient = factor(case_when(
      foreign                 ~ "Foreign government",
      law_enforcement         ~ "Law enforcement",
      state_local             ~ "State or local agency",
      commercial | contractor ~ "Company or contractor",
      congress                ~ "Congress",
      courts                  ~ "Courts",
      federal_agency          ~ "Another federal agency",
      # A system that names none of these recipients has no block (NA), and is left out
      # of this tab (flow_all_systems, below).
      TRUE                    ~ NA_character_
    ), flow_recipient_labels),
    flow_access    = factor(access_labels[exemption], access_labels)
  )

# The systems this tab shows: those the platform has classified, and whose notice names
# at least one of the recipients above.
flow_all_systems <- systems %>%
  filter(content != content_not_classified, !is.na(flow_recipient))

# The three questions: the data column behind each, the title over its column in the
# chart, and how it reads in the two selectors that choose the columns.
flow_questions <- tribble(
  ~column,          ~title,                            ~choice,
  "flow_content",   "What the records hold",           "What the records hold",
  "flow_recipient", "Can be disclosed to",             "Who they can be disclosed to",
  "flow_access",    "Can the person see the record?",  "Whether the person can see them"
)

flow_titles   <- flow_questions %>% select(column, title) %>% deframe()
access_groups <- set_names(names(access_labels), access_labels)

flow_opening_pair <- c("flow_content", "flow_access")

# What one column's selector offers: every question but the one the other column shows
# (`without`, a data column), so the same question cannot be chosen twice.
flow_choices <- function(without) {
  deframe(flow_questions %>% filter(column != without) %>% select(choice, column))
}
