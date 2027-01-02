# Run from the repository root after installing the current package.
# The package build produces HTML separately for R's vignette browser.
sources <- list.files("vignettes", "[.]Rmd$", full.names = TRUE)
for (source in sources) {
  message("Rendering ", source)
  output <- rmarkdown::render(
    source, output_format = rmarkdown::github_document(html_preview = FALSE),
    envir = new.env(), quiet = TRUE
  )
  # Remove padding left by R's printed tables at the ends of lines.
  lines <- readLines(output, encoding = "UTF-8")
  writeLines(trimws(lines, which = "right"), output, useBytes = TRUE)
}
