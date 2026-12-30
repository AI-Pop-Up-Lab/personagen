#' Define a step in persona construction
#'
#' Steps run in list order. A step sees the original cell, simulation date,
#' and results from earlier steps. It returns one JSON-serialisable value.
#' Include a text result in the constitution with `include = TRUE`.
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

profile_prompt <- function(cell, country) {
  fields <- c("age", "race", "gender", "state", "education_level", "past_vote")
  check_columns(cell, fields)
  paragraphs <- strsplit(template("bio"), "\n\n", fixed = TRUE)[[1]]
  header <- paste(paragraphs[1:2], collapse = "\n\n")
  if (identical(country, "United States")) country <- "the United States"
  prompt <- sub("{country}", country, header, fixed = TRUE)
  for (field in fields) {
    token <- sprintf("{row['%s']}", field)
    prompt <- gsub(token, as.character(cell[[field]]), prompt, fixed = TRUE)
  }
  prompt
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

#' Construct the modules described by Jonaitis et al. (2026)
#'
#' Figures A.1 to A.3 supply the published prompt text. A supplied value
#' replaces the corresponding model call. Generated diets are checked against
#' the ten listed outlets. Supplied diets can use other publisher domains.
#' The profile uses age, race, gender, state, education_level and past_vote.
#' See the workflow vignette for unresolved settings.
#'
#' @param probability Probability of assignment to construction.
#' @param country Replacement for the country placeholder in Figure A.1.
#' @param value Text for a profile, biography or memory, or a character
#'   vector of publisher domains for a diet. NULL requests generation.
#' @param events Data frame with date, state and text. Use "US" in state
#'   for national events and the cell's state label for regional events.
#' @param articles Dated pool from [news_pool()] or an equivalent data frame.
#' @param probability Probability of assignment to construction.
#' @param count Function converting daily minutes and number of eligible
#'   articles to an integer draw size. See [news_exposure()].
#' @return A module, or an ordered list of modules for `jonaitis2026()`.
#' @examples
#' steps <- list(bio("I work nights."), media_diet("cnn.com"))
#' generate_persona(data.frame(id = 1), steps)
#' @export
stratification_cell <- function(value = NULL, country = "United States") {
  persona_module("profile", function(p) {
    if (!is.null(value)) return(value)
    profile_prompt(p$cell, country)
  }, include = TRUE)
}

#' @rdname stratification_cell
#' @export
bio <- function(value = NULL) {
  persona_module("bio", function(p) {
    if (!is.null(value)) return(value)
    check_columns(p$cell, "past_vote")
    instructions <- strsplit(template("bio"), "\n\n", fixed = TRUE)[[1]]
    instructions <- paste(instructions[-c(1, 2)], collapse = "\n\n")
    vote <- trimws(as.character(p$cell$past_vote))
    sentence <- if (tolower(vote) == "did not vote") {
      "You did not vote in the 2024 House of Representatives election."
    } else {
      sprintf("You voted %s in the 2024 House of Representatives election.", vote)
    }
    instructions <- sub("{vote_sentence}", sentence, instructions, fixed = TRUE)
    request_text(paste(p$profile, instructions, sep = "\n\n"))
  }, if (is.null(value)) "profile" else character(), include = TRUE)
}

background <- function(p) paste(p$profile, p$bio, sep = "\n\n")

#' @rdname stratification_cell
#' @export
salient_events <- function(events = NULL, value = NULL) {
  persona_module("salient_events", function(p) {
    if (!is.null(value)) return(value)
    check_columns(events, c("date", "state", "text"))
    check_columns(p$cell, "state")
    day <- as.Date(as.character(events$date))
    local <- events$state %in% c("US", as.character(p$cell$state))
    rows <- which(local & day > as.Date("2024-06-30") & day <= p$date)
    if (!length(rows)) stop("No eligible event documents for this state and date.")
    documents <- lapply(rows, function(i) {
      list(id = as.character(i), title = paste(day[i], events$state[i]),
           text = as.character(events$text[i]))
    })
    prompt <- sub("{date}", as.character(p$date), template("salient_events"),
                  fixed = TRUE)
    request_text(prompt, background(p), documents)
  }, if (is.null(value)) c("profile", "bio") else character(), include = TRUE)
}

parse_diet <- function(answer) {
  # Parse a literal list without evaluating model output.
  diet <- jsonlite::fromJSON(gsub("'", '"', answer, fixed = TRUE))
  lines <- strsplit(template("media_diet"), "\n", fixed = TRUE)[[1]]
  pool <- substring(grep("^- ", lines, value = TRUE), 3)
  if (!is.character(diet) || !is.null(dim(diet)) || length(diet) != 5L ||
      anyDuplicated(diet) || !all(diet %in% pool)) {
    stop("Expected five distinct domains from Figure A.3.")
  }
  diet
}

#' @rdname stratification_cell
#' @export
media_diet <- function(value = NULL) {
  persona_module("media_diet", function(p) {
    if (!is.null(value)) {
      stopifnot(is.character(value), !anyNA(value), all(nzchar(value)))
      return(value)
    }
    request_text(template("media_diet"), background(p), parse = parse_diet)
  }, if (is.null(value)) c("profile", "bio") else character())
}

#' @rdname stratification_cell
#' @export
jonaitis2026 <- function(events, articles, count = weekly_count,
                         country = "United States", probability = 0.5) {
  check_columns(events, c("date", "state", "text"))
  list(stratification_cell(country = country), bio(), media_diet(),
       salient_events(events), pathway(probability), news_exposure(articles, count))
}
