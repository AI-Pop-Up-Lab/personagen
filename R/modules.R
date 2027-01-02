#' Define a step in persona construction
#'
#' Steps run in list order. A step sees the original cell, simulation date,
#' and results from earlier steps. It returns one JSON-serialisable value.
#' Include a text result in the system prompt with `include = TRUE`.
#'
#' @param name Unique field name, for example "occupation".
#' @param run Function of one partially built persona.
#' @param requires Names of earlier fields needed by this step.
#' @param include Append this step's text to the system prompt?
#' @return A module for [generate_persona()].
#' @examples
#' job <- persona_module("job", function(p) p$cell$occupation,
#'                       include = TRUE)
#' generate_persona(data.frame(occupation = "Teacher"), list(job))
#' @export
persona_module <- function(name, run, requires = character(), include = FALSE) {
  stopifnot(is.character(name), length(name) == 1L, !is.na(name),
            grepl("^[A-Za-z][A-Za-z0-9_]*$", name), is.function(run),
            is.character(requires), is.logical(include), length(include) == 1L,
            !is.na(include))
  structure(list(name = name, run = run, requires = requires, include = include),
            class = "persona_module")
}

template <- function(name) {
  path <- system.file("prompts", paste0(name, ".txt"), package = "personagen",
                      mustWork = TRUE)
  paste(readLines(path, encoding = "UTF-8"), collapse = "\n")
}

profile_prompt <- function(cell, country, fields) {
  if (is.null(fields)) fields <- names(cell)
  stopifnot(is.character(fields), length(fields) > 0L, !anyDuplicated(fields))
  check_columns(cell, fields)
  labels <- names(fields)
  if (is.null(labels)) labels <- rep("", length(fields))
  defaults <- gsub("_", " ", fields)
  if (country == "United States") {
    defaults[fields == "past_vote"] <- "House of Representatives vote on November 5th 2024"
    country <- "the United States"
  }
  labels[labels == ""] <- defaults[labels == ""]
  values <- vapply(fields, function(field) as.character(cell[[field]]), character(1))
  paste0("You are a respondent from a survey panel recruited via random-digit dialing (RDD). You live in ", country, ".\n",
         "You have the following socio-demographic characteristics:\n\n",
         paste(labels, values, sep = ": ", collapse = "\n"))
}

check_columns <- function(x, fields) {
  missing <- setdiff(fields, names(x))
  if (length(missing)) stop("Missing columns: ", paste(missing, collapse = ", "))
  for (field in fields) {
    if (anyNA(x[[field]]) || any(!nzchar(trimws(as.character(x[[field]]))))) {
      stop("Missing value in ", field)
    }
  }
}

#' Build a persona using modules adapted from Jonaitis et al. (2026)
#'
#' Jonaitis mode, `jonaitis2026()`, currently supports US studies only.
#' For other countries, assemble the individual modules in a list and
#' set the profile country, event geography and publisher domains separately.
#'
#' The prompts are based on Figures A.1 to A.3. A supplied value
#' replaces the corresponding model call. Generated diets are checked against
#' the specified outlets. Every row in the full workflow gets a media diet.
#'
#' @section Event selection in salient_events():
#' Random assignment is temporary. Replace it with a validated retrieval
#' method before studying recall. See `vignette("v04-event-selection", package = "personagen")`.
#'
#' For each persona, draw a uniform count from zero through the eligible
#' catalogue size, then sample that many events without replacement.
#' An empty selection skips the request for event memories and leaves the text blank.
#' Supplying an event memory directly bypasses selection.
#'
#' @param country Profile country. Jonaitis mode requires `"United States"`.
#' @param fields Character vector of socio-demographic column names. Optional names
#'   supply display labels. Defaults to all columns. Only selected fields
#'   appear in the generated profile. All input columns remain in the JSON Lines record.
#' @param country_code Two-letter country code for event selection.
#'   Jonaitis mode requires `"US"`.
#' @param region_field Cell column containing a subdivision code. By default
#'   use region if present, otherwise state. Missing regions get national events.
#' @param cutoff Last day excluded from the start of the evidence window.
#' @param publishers Vector of at least five distinct domains for generated diets.
#'   Defaults to the ten domains in the bundled prompt.
#' @param value Text for a profile, biography or event memory, or a character
#'   vector of publisher domains for a diet. NULL requests generation.
#' @param events NewsDragger event table, collection result or JSON Lines path.
#'     Alternatively supply date, state (US or the cell label) and text.
#' @param articles Dated pool from [news_pool()] or an equivalent data frame.
#' @param count Function converting daily minutes and number of eligible
#'   articles to an integer draw size. See [news_exposure()].
#' @return A module, or an ordered list of modules for `jonaitis2026()`.
#' @examples
#' steps <- list(bio("I work nights."), media_diet("cnn.com"))
#' generate_persona(data.frame(id = 1), steps)
#' @export
stratification_cell <- function(value = NULL, country = "United States", fields = NULL) {
  step <- persona_module("profile", function(p) {
    if (!is.null(value)) return(value)
    profile_prompt(p$cell, country, fields)
  }, include = TRUE)
  # Keep the application settings with the profile so later steps use the same fields.
  step$demographics <- list(country = country, fields = fields, supplied = !is.null(value))
  step
}

#' @rdname stratification_cell
#' @export
bio <- function(value = NULL) {
  persona_module("bio", function(p) {
    if (!is.null(value)) return(value)
    instructions <- template("bio")
    # Use the election supplement only when the application includes that vote.
    profile <- p$settings$demographics
    selected <- if (is.null(profile$fields)) names(p$cell) else profile$fields
    if (identical(profile$country, "United States") && !profile$supplied &&
        "past_vote" %in% selected) {
      vote <- trimws(as.character(p$cell$past_vote))
      sentence <- if (tolower(vote) == "did not vote") {
        "You did not vote in the House of Representatives election on November 5th 2024."
      } else {
        sprintf("You voted %s in the House of Representatives election on November 5th 2024.", vote)
      }
      supplement <- sub("{vote_sentence}", sentence, template("us_vote"), fixed = TRUE)
      instructions <- paste(instructions, supplement, sep = "\n\n")
    }
    request_text(paste(p$profile, instructions, sep = "\n\n"))
  }, if (is.null(value)) "profile" else character(), include = TRUE)
}

background <- function(p) paste(p$profile, p$bio, sep = "\n\n")

#' @rdname stratification_cell
#' @export
salient_events <- function(events = NULL, value = NULL, country_code = "US",
                           region_field = NULL, cutoff = "2024-06-30") {
  if (is.null(value)) {
    events <- prepare_events(events, country_code)
    cutoff <- as.Date(cutoff)
    stopifnot(length(cutoff) == 1L, !is.na(cutoff))
  }
  step <- persona_module("salient_events", function(p) {
    if (!is.null(value)) return(value)
    field <- region_field
    if (is.null(field)) field <- if ("region" %in% names(p$cell)) "region" else "state"
    if (!is.null(region_field)) check_columns(p$cell, field)
    region <- local_region(p$cell, country_code, field)
    scope <- as.character(events$region)
    local <- is.na(scope) | scope %in% c(region, as.character(p$cell[[field]]))
    # A range that extends beyond the simulation could reveal future outcomes.
    rows <- which(local & events$date > cutoff & events$end_date >= events$date &
                    events$end_date <= p$date)
    rows <- select_events(rows)
    # Keep the evidence IDs separate from the model's account of what it recalls.
    selection <- list(ids = as.character(events$event_id[rows]), memory = "")
    class(selection) <- "event_selection"
    if (!length(rows)) return(selection)
    scope[is.na(scope)] <- country_code
    documents <- lapply(rows, function(i) {
      list(id = as.character(events$event_id[i]), title = paste(events$date[i], scope[i]),
           text = as.character(events$text[i]))
    })
    prompt <- sub("{date}", as.character(p$date), template("salient_events"),
                  fixed = TRUE)
    selection$memory <- request_text(prompt, background(p), documents)
    selection
  }, if (is.null(value)) c("profile", "bio") else character(), include = TRUE)
  step$event_selection <- if (is.null(value)) "temporary_random_v1" else "supplied"
  step
}

default_publishers <- function() {
  lines <- strsplit(template("media_diet"), "\n", fixed = TRUE)[[1]]
  substring(grep("^- ", lines, value = TRUE), 3)
}

parse_diet <- function(answer, pool) {
  # Accept older single-quoted lists without evaluating model output.
  diet <- jsonlite::fromJSON(gsub("'", '"', answer, fixed = TRUE))
  if (!is.character(diet) || !is.null(dim(diet)) || length(diet) != 5L ||
      anyDuplicated(diet) || !all(diet %in% pool)) {
    stop("Expected five distinct domains from the supplied publishers.")
  }
  diet
}

#' @rdname stratification_cell
#' @export
media_diet <- function(value = NULL, publishers = default_publishers()) {
  if (is.null(value)) {
    publishers <- unique(publishers)
    stopifnot(is.character(publishers), length(publishers) >= 5L,
              !anyNA(publishers), all(nzchar(trimws(publishers))))
    instruction <- strsplit(template("media_diet"), "\n", fixed = TRUE)[[1]][1]
    prompt <- paste(c(instruction, "", paste("-", publishers)), collapse = "\n")
  }
  persona_module("media_diet", function(p) {
    if (!is.null(value)) {
      stopifnot(is.character(value), length(value) > 0L, !anyNA(value), all(nzchar(value)))
      return(value)
    }
    request_text(prompt, background(p), parse = function(answer) parse_diet(answer, publishers))
  }, if (is.null(value)) c("profile", "bio") else character())
}

#' @rdname stratification_cell
#' @export
jonaitis2026 <- function(events, articles, count = weekly_count,
                         country = "United States", fields = NULL,
                         country_code = "US",
                         region_field = NULL, cutoff = "2024-06-30",
                         publishers = default_publishers()) {
  if (!identical(country, "United States") || !identical(country_code, "US")) {
    stop("Jonaitis mode currently supports US studies only. ",
         "For other countries, use a list of individual modules.")
  }
  list(stratification_cell(country = country, fields = fields),
       bio(),
       media_diet(publishers = publishers),
       salient_events(events, country_code = country_code,
                      region_field = region_field, cutoff = cutoff),
       news_exposure(articles, count))
}
