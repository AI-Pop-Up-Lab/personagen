# Prepare the shared evidence once, before workers start generating biographies.
prepare_events <- function(events, country_code) {
  if (is.list(events) && !is.data.frame(events)) events <- events[["events"]]
  if (is.character(events) && length(events) == 1L) {
    input <- file(events, "rb")
    on.exit(close(input))
    events <- jsonlite::stream_in(input, verbose = FALSE)
  }
  if (!is.data.frame(events)) stop("Supply an event table or a NewsDragger JSON Lines file.")
  check_columns(events, "text")
  if ("country" %in% names(events)) {
    check_text(country_code)
    check_columns(events, c("country", "event_id"))
    if (!all(c("region", "date", "end_date") %in% names(events))) {
      stop("NewsDragger events need region, date and end_date.")
    }
    events <- events[events$country == country_code, , drop = FALSE]
    if ("precision" %in% names(events)) {
      events <- events[events$precision %in% c("day", "range"), , drop = FALSE]
    }
    events <- events[!duplicated(events$event_id), , drop = FALSE]
  } else {
    check_columns(events, c("date", "state"))
    events$region <- as.character(events$state)
    events$region[events$region == country_code] <- NA_character_
    events$end_date <- events$date
    events$event_id <- seq_len(nrow(events))
  }
  events$date <- as.Date(as.character(events$date))
  events$end_date <- as.Date(as.character(events$end_date))
  events
}

# Prefer explicit ISO subdivision codes. Also accept US names and abbreviations.
local_region <- function(cell, country_code, region_field) {
  region <- as.character(cell[[region_field]])
  if (!length(region)) return(character())
  if (country_code == "US") {
    index <- match(region, datasets::state.name)
    if (!is.na(index)) region <- datasets::state.abb[index]
    if (region %in% c(datasets::state.abb, "DC")) region <- paste0("US-", region)
  }
  region
}

# Temporary baseline. Replace this function with a validated retrieval model.
# Draw the size first so zero and the full catalogue are equally likely.
select_events <- function(rows) {
  n <- length(rows)
  if (!n) return(integer())
  size <- sample.int(n + 1L, 1L) - 1L
  rows[sample.int(n, size)]
}
