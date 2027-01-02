06 · Weekly news exposure and article retrieval
================

## Does news exposure use a prompt?

No. In this example the media diet is supplied, R samples the articles,
and a local lookup returns the text. The client below stops execution if
any step tries to request a model response. When a model chooses the
diet upstream, its prompt appears in guide 03. PersonaGen exports the
selected stories for downstream cognition.

## Assemble a week from daily inventories

NewsDragger builds one inventory per day. For a live inventory,
`news_pool(day - 0:6, publishers = "city.example")` would combine seven
daily inventories and deduplicate URLs. Substitute a real domain for a
live study. Use `news_pool(day)` for that day alone. This guide uses
local invented rows so it makes no downloads.

``` r
library(personagen)
day <- as.Date("2025-03-15")
pool <- data.frame(date = day + c(-7, -6, -2, 0, 1, 0),
                   publisher = c(rep("city.example", 5), "other.example"),
                   url = paste0("https://city.example/", 1:6))
pool$url[6] <- "https://other.example/6"
steps <- list(media_diet("city.example"), news_exposure(pool, minutes = 12))
no_request <- function(...) stop("Unexpected model request")
people <- generate_personas(data.frame(id = 1:2), steps, day,
                            client = no_request, seed = 12)
draw <- people[[1]]$news
draw$articles[order(draw$articles$date), ]
```

    ##         date    publisher                    url
    ## 2 2025-03-09 city.example https://city.example/2
    ## 3 2025-03-13 city.example https://city.example/3
    ## 4 2025-03-15 city.example https://city.example/4

``` r
stopifnot(draw$eligible == 3, setequal(draw$articles$date, day - c(6, 2, 0)))
```

The window includes today and six previous days. The table excludes the
day before the window, tomorrow and the other publisher. By default each
reader draws 0–120 daily minutes. Five days at 12 minutes per day allow
three 20-minute stories. The default rounds ties to even, enforces at
least one story and caps the count at availability. Sampling is uniform
over distinct eligible URLs. A week can contain several stories from one
day and none from another.

## Fetch the selected stories once

Without a text column, use `fetch_news()` before export. With two
readers and three shared URLs, our local backend should receive three
requests for text in one batch.

``` r
lookup <- function(urls) {
  stopifnot(length(urls) == 3, !anyDuplicated(urls))
  paste("Local report", basename(urls))
}
people <- fetch_news(people, backend = lookup)
people[[1]]$news$articles[c("date", "text")]
```

    ##         date           text
    ## 4 2025-03-15 Local report 4
    ## 2 2025-03-09 Local report 2
    ## 3 2025-03-13 Local report 3

``` r
stopifnot(all(vapply(people, function(p) !anyNA(p$news$articles$text), logical(1))))
```

If the pool already contains a text column, blank or missing stories are
excluded before sampling. A diet with no eligible stories stops
generation. Check publisher coverage and dates. GDELT timestamps
describe observation time. For historical studies use archived pages to
avoid later edits.

> **Temporary event selection.** Replace random event assignment with a
> validated retrieval method before using PersonaGen to study recall.
