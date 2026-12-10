# Mapping the Federal Data Ecosystem

Final project for PPOL 5202 (Data Visualization for Data Science), Fall 2026, by Graham Chickering. A portfolio of figures and one interactive application on what federal System of Records Notices permit agencies to do with personal records, built in R on one shared design system.

**Read the report online: <https://gchickering21.github.io/privacy-act-dataviz/>** (interactive application: <https://gc1007.shinyapps.io/Privacy_Act_Visuals/>)

`Final_Project.html` is the finished report in one self-contained file. Everything else in this folder is what is needed to rebuild it and the application from scratch.

## Reproduce everything

1. Install the packages (once):

   ```r
   install.packages(c("tidyverse", "cowplot", "ragg", "treemapify",
                      "systemfonts", "shiny", "rmarkdown"))
   ```

   The code needs ggplot2 4.0 or later (it was built with R 4.5.3 and ggplot2 4.0.2); run `update.packages("ggplot2")` if yours is older. Knitting also needs pandoc, which RStudio includes.

2. Knit `Final_Project.Rmd` from this folder (in RStudio, open the file and click Knit). It builds every static figure and writes `Final_Project.html`. Three figures are built from the raw files in `data/`; the exemptions and records flow figures, which are static versions of the application's two tabs, read the application's prepared file, `app/data/systems_exemptions.csv`, which is itself built from those raw files.

3. Run the interactive application: set `app/` as the working directory and run `shiny::runApp()`.

Nothing else needs to be run first. The figures are set in Public Sans, which ships in `fonts/` and is registered by `theme_project.R`, so it does not need to be installed; the application ships with its own copy.

## Where things are

| File or folder | What it holds |
|---|---|
| `Final_Project.Rmd`, `Final_Project.html` | The final report and its rendered copy. The report sources one figure script per section and prints its figure. |
| `theme_project.R` | The design system from the Design Brief: palette, typeface, `theme_project()` and the checks that enforce the chart conventions. Every figure script sources this one file. |
| `fonts/` | Public Sans, the design system's typeface. |
| `screenshots/` | Four screenshots of the interactive application's click-through views, shown in the report's Shiny section. They are captures of the running application (December 1 and 2, 2026), not built by the knit. |
| `data/` | Every data file the static figures read, in `data/FDSW/` (Federal Data Sharing Watch). See below. |
| `figures/` | One script per static figure, numbered in the order the report shows them. |
| &nbsp;&nbsp;`1_systems_by_department.R` | The treemap of systems of records by department and bureau. |
| &nbsp;&nbsp;`2_department_heatmap.R` | The department-by-recipient heatmap (Visualization Exercise 1, restyled in the Design Brief). |
| &nbsp;&nbsp;`3_do_not_pay_growth.R` | The growth of Do Not Pay routine uses (Visualization Exercise 2). |
| &nbsp;&nbsp;`4_exemptions_by_department.R` | The ranked chart of exemption shares by department. The static version of the application's first tab. |
| &nbsp;&nbsp;`5_records_flow.R` | The records flow figure: what systems hold, who can receive them, and the exemption claimed. The static version of the application's second tab. |
| `app/` | The interactive Shiny application (Visualization Exercise 4, with the records flow as a second tab), as deployed at the address above. `app.R` starts it; `global.R` loads the data and the settings both tabs share; `global_scripts/`, `ui_scripts/`, `server_scripts/` and `www/` each keep what is shared at their top level and the rest in one folder per tab (`exemptions_tab/`, `records_tab/`), with a subfolder per graphic; `data/` holds its one prepared data file. |
| `docs/` | The website copy of the report, which GitHub Pages serves at the address above. It is in the repository but not in the course submission. See "The website and the submission zip" below. |

## How the pieces fit

- **Every figure script runs from this folder.** Sourcing one builds its figure as an object (for example `department_heatmap`) without saving or printing it; the report prints it.
- **One theme.** Change a color or a rule in `theme_project.R` and every static figure follows.
- **The application is self-contained.** `app/` holds its own copy of `theme_project.R` and its own prepared data file, so the folder can be published as it is. Its copy of the theme has the same palette, typeface and rule checks as the one in this folder but keeps the Design Brief's smaller gray captions, which suit charts shown at full size on a web page; the report's copy sets captions larger because its wide figures are scaled down to the page. A change to one copy is not made to the other. To rebuild its data file from the raw exports, run `prepare_data.R` from inside `app/`.

## Data

| File (in `data/`) | Source | Used by |
|---|---|---|
| `FDSW/systems_2026-10-06.csv` | Federal Data Sharing Watch (Massive Data Institute, Georgetown University): one row per system of records. Exported October 6, 2026. | Treemap, heatmap, the application's data |
| `FDSW/agency-registry_2026-10-06.csv` | Federal Data Sharing Watch: one row per agency, with its place in the federal hierarchy. Exported October 6, 2026. | Treemap, heatmap, Do Not Pay, the application's data |
| `FDSW/routine-uses-full-list_2026-10-06.csv` | Federal Data Sharing Watch: one row per routine use in force, with the kind of recipient it names. Exported October 6, 2026. About 50 MB. | Heatmap, the application's data |
| `FDSW/do-not-pay-systems_2026-10-26.csv` | Federal Data Sharing Watch: one row per system with a Do Not Pay routine use and the date it was first published. Extracted October 26, 2026 with the query in `do-not-pay-systems_2026-10-26.sql`. | Do Not Pay |
| `FDSW/system-profiles_2026-11-15.csv` | Federal Data Sharing Watch: one row per system of records, with the platform's reading of what its records hold. Exported November 15, 2026. | The application's data |
| `app/data/systems_exemptions.csv` | Built by `app/prepare_data.R` from the files above. | The application, the exemptions figure and the records flow figure |

## The website and the submission zip

- **Website.** `Rscript docs/build_site.R`, run from this folder, knits both `Final_Project.html` and the website in `docs/` (the same report with its images, fonts and scripts as separate files, so the page loads quickly). Run it after any change to the report, then commit and push to update the site. Everything in `docs/` except that script is rebuilt each time and is not edited by hand.
- **Submission zip.** `git archive --format=zip --prefix=Final_Submission/ -o ../Final_Submission.zip HEAD` writes a zip of the committed files to the folder above this one. It leaves out the repository's own files and `docs/` (listed in `.gitattributes`), so it holds exactly what is needed to reproduce the report and the application.
