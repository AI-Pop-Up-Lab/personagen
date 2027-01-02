#' Ask the configured model for a custom module's result
#'
#' Return this request from a [persona_module()] function. The generator
#' supplies the same client used by the built-in modules. No network request
#' is made until the step runs.
#'
#' @param prompt User message.
#' @param system Optional system message, for example the persona so far.
#' @param documents Optional list of lists with title and text. Supplying
#'   documents selects the grounded event deployment in [azure_client()].
#' @param parse Function converting the reply to a module value.
#' @return A deferred model request.
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' hobby <- persona_module("hobby", function(p) {
#'   request_text("Name one hobby in a short sentence.", p$system_prompt)
#' }, requires = "bio", include = TRUE)
#' mock <- function(...) "I grow tomatoes."
#' generate_persona(data.frame(id = 1), list(bio("I garden."), hobby),
#'                  client = mock)
#' @export
request_text <- function(prompt, system = NULL, documents = NULL, parse = identity) {
  structure(list(prompt = prompt, system = system, documents = documents,
                 parse = parse), class = "persona_request")
}

#' Send persona prompts to Azure deployments
#'
#' Use full HTTPS scoring URLs. The chat endpoint must accept OpenAI-style
#' messages and an api-key header. The event endpoint must accept Cohere
#' v2 chat bodies with messages and documents and a bearer key.
#' Keys are read from the environment at request time.
#'
#' @param chat_url,event_url Full POST URLs, including any API version.
#' @param chat_model,event_model Deployment names for the two request types.
#' @param chat_params,event_params Named lists of additional generation
#'   settings. Empty lists leave provider defaults in effect.
#' @return Function taking module, prompt, system and documents, returning
#'   a single string. Used by [generate_persona()].
#' @inheritSection personagen-package Temporary event selection
#' @examples
#' client <- azure_client(chat_params = list(temperature = 0.7))
#' @export
azure_client <- function(chat_url = Sys.getenv("AZURE_CHAT_URL"),
                         event_url = Sys.getenv("AZURE_EVENT_URL"),
                         chat_model = "gpt-oss-120b",
                         event_model = "command-r-plus-08-2024",
                         chat_params = list(temperature = 0.7), event_params = list()) {
  models <- c(chat = chat_model, event = event_model)
  params <- list(chat = chat_params, event = event_params)
  for (settings in params) {
    if (!is.list(settings) || (length(settings) &&
        (is.null(names(settings)) || any(!nzchar(names(settings))) ||
         anyDuplicated(names(settings)) ||
         any(names(settings) %in% c("model", "messages", "message", "documents", "preamble"))))) {
      stop("Use unique named generation settings only.")
    }
  }

  send <- function(module, prompt, system, documents) {
    grounded <- !is.null(documents)
    route <- if (grounded) "event" else "chat"
    url <- if (grounded) event_url else chat_url
    key <- if (grounded) {
      Sys.getenv("AZURE_EVENT_KEY")
    } else {
      Sys.getenv("AZURE_OPENAI_API_KEY", unset = Sys.getenv("AZURE_CHAT_KEY"))
    }
    if (!startsWith(url, "https://") || !nzchar(key)) {
      stop("Set the Azure ", route, " HTTPS URL and key before generating ", module)
    }

    req <- httr2::request(url)
    messages <- list(list(role = "user", content = prompt))
    if (!is.null(system)) {
      messages <- c(list(list(role = "system", content = system)), messages)
    }
    body <- list(messages = messages)
    if (grounded) {
      body$documents <- lapply(documents, function(doc) {
        list(id = doc$id, data = list(title = doc$title, snippet = doc$text))
      })
      req <- httr2::req_auth_bearer_token(req, key)
    } else {
      req <- httr2::req_headers(req, "api-key" = key, .redact = "api-key")
    }
    body <- c(list(model = models[[route]]), body, params[[route]])
    result <- req |>
      httr2::req_body_json(body) |>
      httr2::req_timeout(180) |>
      httr2::req_retry(max_tries = 4) |>
      httr2::req_perform() |>
      httr2::resp_body_json()
    if (grounded) result$message$content[[1]]$text else result$choices[[1]]$message$content
  }
  attr(send, "settings") <- list(models = as.list(models), parameters = params)
  send
}
