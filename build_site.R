# build_site.R
# Knits the report twice, from this folder:
#   Final_Project.html  one self-contained file, for the course submission
#   index.html          the same report for the website (GitHub Pages), with its images,
#                       fonts and scripts as separate files in index_files/, fonts/ and
#                       screenshots/, so the text shows at once and each image loads as
#                       the reader reaches it
# Run with: Rscript build_site.R  (needs pandoc; RStudio includes it)

rmarkdown::render("Final_Project.Rmd", quiet = TRUE)
rmarkdown::render("Final_Project.Rmd", output_file = "index.html",
                  output_options = list(self_contained = FALSE), quiet = TRUE)
