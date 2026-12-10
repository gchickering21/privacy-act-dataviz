# global_scripts/exemptions_tab/global_exemptions.R
# Settings for the "Exemptions by department" tab only. Sourced by app.R after global.R.

### Systems
# A system number can repeat across bureaus, so a system is identified by both.
systems <- systems %>%
  mutate(system_id = str_c(agency_slug, system_number, sep = "|"))

### Recipients
# The one list of recipients the selector offers.
recipients <- tribble(
  ~key,              ~label,                    ~phrase,
  "any",             "Any recipient",           "",
  "law_enforcement", "Law enforcement",         " that can be disclosed to law enforcement",
  "foreign",         "Foreign governments",     " that can be disclosed to a foreign government",
  "contractor",      "Contractors",             " that can be disclosed to a contractor",
  "commercial",      "Commercial firms",        " that can be disclosed to a commercial firm",
  "state_local",     "State & local agencies",  " that can be disclosed to a state or local agency"
)
stopifnot(all(setdiff(recipients$key, "any") %in% names(systems)))

### Exemption groups
# Named as in the brief's exemption palette (exemption_colors in theme_project.R) and
# drawn in this order.
exemption_labels <- c(
  strong       = "Strong exemption: no access to your record",
  limited      = "Limited exemption",
  none_claimed = "No exemption claimed",
  absent       = "Not stated in the notice"
)
stopifnot(setequal(names(exemption_labels), names(exemption_colors)))

### Small groups
# A recipient can leave a department only a handful of systems, and a share of a handful
# moves a long way with one system. A department with fewer systems than this keeps its
# row on the overview, drawn faded.
min_systems <- 20
