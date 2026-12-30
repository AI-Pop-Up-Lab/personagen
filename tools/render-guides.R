# Run from the repository root after installing the current package.
for (input in list.files("vignettes", pattern = "[.]Rmd$", full.names = TRUE)) {
  rmarkdown::render(input, output_format = rmarkdown::github_document(html_preview = FALSE),
                    envir = new.env(parent = globalenv()), quiet = TRUE)
}
