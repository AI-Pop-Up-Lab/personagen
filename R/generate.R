#' Build one persona or one per sampled row
#'
#' Each row starts a fresh sequence. Duplicate cells remain distinct.
#' Dependencies are checked before the first paid request. With multiple
#' workers, rows run on socket workers while steps within a row run in order.
#' The same seed gives the same local draws regardless of worker count.
#' Model responses can still vary.
#'
#' @param cell A single-row data frame with human-readable labels.
#' @param cells Data frame of sampled cells, one row per individual.
#' @param modules Ordered list of modules from [persona_module()] or
#'   [jonaitis2026()].
#' @param date Simulation date as a Date or ISO string.
#' @param client Function of module, prompt, system and documents. Returns
#'   one character string. Only called for model-generated modules.
#' @param workers Number of concurrent individuals.
#' @param seed Optional integer seed for local R draws.
#' @param checkpoint Optional directory dedicated to this run. Reuse only
#'   with unchanged inputs, modules and client. Supply an explicit seed.
#' @return A persona or an ordered list of personae. Each holds the input
#'   cell, date, module results, generation settings and system prompt.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' cells <- data.frame(id = 1:2, work = c("gardener", "cook"))
#' work <- persona_module("work", function(p) paste("I am a", p$cell$work),
#'                        include = TRUE)
#' people <- generate_personas(cells, list(work), seed = 42)
#' as_system_prompt(people[[1]])
#' @export
generate_persona <- function(cell, modules, date = Sys.Date(),
                             client = azure_client(), seed = NULL) {
  stopifnot(is.data.frame(cell), nrow(cell) == 1L)
  generate_personas(cell, modules, date, client, seed = seed)[[1]]
}

#' @rdname generate_persona
#' @export
generate_personas <- function(cells, modules, date = Sys.Date(),
                              client = azure_client(), workers = 1L,
                              seed = NULL, checkpoint = NULL) {
  date <- as.Date(date)
  stopifnot(is.data.frame(cells), nrow(cells) > 0L, length(date) == 1L,
            !is.na(date), is.function(client), is.list(modules), length(modules) > 0L)
  check_count(workers, .Machine$integer.max)
  stopifnot(workers > 0)
  fields <- c("cell", "date", "settings", "system_prompt", "id", "event_ids")
  demographics <- event_selection <- NULL
  for (step in modules) {
    stopifnot(inherits(step, "persona_module"))
    if (step$name %in% fields) stop("Duplicate or reserved field: ", step$name)
    missing <- setdiff(step$requires, fields)
    if (length(missing)) stop(step$name, " requires an earlier ", paste(missing, collapse = ", "))
    if (step$name == "salient_events") event_selection <- step$event_selection
    if (step$name == "profile") demographics <- step$demographics
    fields <- c(fields, step$name)
  }

  if (!is.null(checkpoint)) {
    if (is.null(seed)) stop("Supply seed when checkpointing.")
    dir.create(checkpoint, recursive = TRUE, showWarnings = FALSE)
    checkpoint <- normalizePath(checkpoint, mustWork = TRUE)
  }
  if (!is.null(seed)) {
    check_count(seed, .Machine$integer.max)
    old <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
    on.exit({
      if (is.null(old)) rm(".Random.seed", envir = globalenv())
      else assign(".Random.seed", old, envir = globalenv())
    }, add = TRUE)
    set.seed(seed)
  }
  seeds <- sample.int(.Machine$integer.max, nrow(cells))
  job <- list(cells = cells, demographics = demographics, event_selection = event_selection,
              date = date, modules = modules, client = client,
              checkpoint = checkpoint, seeds = seeds)
  rows <- seq_len(nrow(cells))
  if (workers == 1L) return(lapply(rows, build_row, job = job))

  cluster <- parallel::makeCluster(min(workers, length(rows)))
  on.exit(parallel::stopCluster(cluster), add = TRUE)
  # Send one batch at a time so an error prevents further requests.
  parallel::clusterExport(cluster, "job", envir = environment())
  results <- vector("list", length(rows))
  for (start in seq.int(1L, length(rows), by = workers)) {
    batch <- start:min(start + workers - 1, length(rows))
    results[batch] <- parallel::clusterApply(cluster, batch, worker_row)
  }
  results
}

worker_row <- function(i) build_row(i, get("job", envir = globalenv()))

build_row <- function(i, job) {
  cell <- job$cells[i, , drop = FALSE]
  settings <- list(seed = job$seeds[i], client = attr(job$client, "settings"),
                   event_selection = job$event_selection,
                   demographics = job$demographics,
                   modules = vapply(job$modules, function(m) m$name, character(1)))
  p <- list(id = i, cell = cell, date = job$date, settings = settings,
            system_prompt = "")
  if (!is.null(job$checkpoint)) {
    path <- file.path(job$checkpoint, paste0(i, ".rds"))
    if (file.exists(path)) {
      saved <- readRDS(path)
      if (!identical(saved$cell, cell) || !identical(saved$date, job$date) ||
          !identical(saved$settings, settings)) {
        stop("Checkpoint inputs changed for row ", i, ". Use a new directory.")
      }
      if (identical(saved[["news"]]$status, "no_match")) {
        stop("Row ", i, ": no_match in checkpoint. Review the inventory and use a new directory.")
      }
      return(saved)
    }
  }

  set.seed(settings$seed)
  for (step in job$modules) {
    tryCatch({
      value <- step$run(p)
      if (inherits(value, "event_selection")) {
        p$event_ids <- value$ids
        value <- value$memory
        if (!length(p$event_ids)) {
          # No evidence means no model request and no addition to the prompt.
          p[[step$name]] <- ""
          next
        }
      }
      if (inherits(value, "persona_request")) {
        reply <- job$client(step$name, value$prompt, value$system, value$documents)
        check_text(reply)
        value <- value$parse(reply)
      }
      if (is.null(value)) stop("Module returned NULL.")
      p[[step$name]] <- value
      if (step$include) {
        check_text(value)
        parts <- c(p$system_prompt, value)
        p$system_prompt <- paste(parts[nzchar(parts)], collapse = "\n\n")
      }
    }, error = function(e) {
      stop("Row ", i, ", ", step$name, ": ", conditionMessage(e), call. = FALSE)
    })
  }
  class(p) <- "persona"
  if (!is.null(job$checkpoint)) {
    saveRDS(p, paste0(path, ".tmp"))
    if (!file.rename(paste0(path, ".tmp"), path)) stop("Cannot save ", path)
  }
  p
}

check_text <- function(x) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    stop("Expected one non-empty text response.")
  }
}

#' Combine the included text fields into a system prompt
#'
#' @param x A persona.
#' @return Text from included modules in execution order, separated by blank
#'   lines. News and media diet remain separate by default.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' p <- generate_persona(data.frame(id = 5), list(bio("I run a bakery.")))
#' as_system_prompt(p)
#' @export
as_system_prompt <- function(x) {
  stopifnot(inherits(x, "persona"))
  x$system_prompt
}

#' @export
print.persona <- function(x, ...) {
  cat("Persona", x$id, "on", format(x$date), "\n",
      paste(x$settings$modules, collapse = ", "), "\n")
  invisible(x)
}
