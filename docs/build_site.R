# docs/build_site.R
# Builds the website copy of the report, which GitHub Pages serves from this folder at
# https://gchickering21.github.io/privacy-act-dataviz/. Run from the project folder (the
# one that holds Final_Project.Rmd), not from docs/:
#
#   Rscript docs/build_site.R        (needs pandoc; RStudio includes it)
#
# It writes docs/index.html with its images, fonts and scripts as separate files, so the
# text shows at once and each image loads as the reader reaches it. Everything in docs/
# except this script is rebuilt on each run; do not edit it by hand.

stopifnot(file.exists("Final_Project.Rmd"))

unlink(c("docs/index_files", "docs/fonts", "docs/screenshots"), recursive = TRUE)
rmarkdown::render("Final_Project.Rmd", output_file = "index.html", output_dir = "docs",
                  output_options = list(self_contained = FALSE), quiet = TRUE)

# The page asks for its typeface and the application screenshots by relative path, so
# the website needs its own copy of each beside index.html.
file.copy(c("fonts", "screenshots"), "docs", recursive = TRUE)

# R Markdown copies whole libraries beside the page (every Bootstrap theme and font).
# Keep only the files the page loads, its figures, and Bootstrap's icon font.
page  <- paste(readLines("docs/index.html", warn = FALSE), collapse = "\n")
used  <- unique(regmatches(page, gregexpr("index_files/[^\"']+", page))[[1]])
files <- list.files("docs/index_files", recursive = TRUE, full.names = TRUE)
keep  <- files %in% file.path("docs", used) |
  grepl("/figure-html/|/bootstrap-3.3.5/fonts/", files)
unlink(files[!keep])

# Tells GitHub Pages to serve the folder as it is.
file.create("docs/.nojekyll")
