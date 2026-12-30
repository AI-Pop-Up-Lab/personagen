Sample and retrieve a week of news
================

This module samples distinct URLs in R. It makes no language model
request. The interpretation prompt in Figure A.4 belongs to the later
survey task. It depends on the question being asked.

## Inspect one draw

``` r
library(personagen)
day <- as.Date("2026-08-31")
inventory <- data.frame(
  date = day - c(0, 6, 7), publisher = "cnn.com",
  url = paste0("https://example.org/", 1:3)
)
steps <- list(media_diet("cnn.com"), pathway(value = "constructor"),
              news_exposure(inventory, minutes = 15))
reader <- generate_persona(data.frame(id = 1), steps, day, seed = 42)
reader$news
```

    ## $status
    ## [1] "selected"
    ##
    ## $minutes
    ## [1] 15
    ##
    ## $eligible
    ## [1] 2
    ##
    ## $articles
    ##         date publisher                   url
    ## 1 2026-08-31   cnn.com https://example.org/1
    ## 2 2026-08-25   cnn.com https://example.org/2

The example fixes reading time and includes both ends of the window. The
third article falls one day too early. In an ordinary run omit `minutes`
to draw it at random.

A constructor gets one integer from 0 to 120 minutes a day. The same
number applies across five reading days. Divide weekly minutes by 20
minutes per article and round to the nearest integer, ties to even. For
example, 15 minutes a day gives 3.75 stories, rounded to four. The draft
requires at least one story when possible, even at zero minutes. A
reader with two eligible stories can receive at most two.

Each distinct eligible URL has equal probability. A publisher with more
eligible URLs will appear more often. This follows NewsDragger’s
default. The Python draft instead weights URLs by GDELT activity.

## Review a failed match

A retriever’s news status is `retriever` and daily minutes are missing.
If a constructor has no eligible articles, generation stops with a
`no_match` error. The message identifies the row, dates, outlets and
reason. Workers already processing the current batch can finish. No
further batch starts. Review the inventory before retrying. Use a fresh
checkpoint directory if you change the input data.

| Reason          | What to check                                                |
|-----------------|--------------------------------------------------------------|
| empty_inventory | Did the inventory contain any URLs?                          |
| no_publisher    | Does any diet domain match a publisher exactly?              |
| outside_window  | Are the matched records dated within the seven-day window?   |
| missing_text    | Did all in-window matches lack text in a pre-extracted pool? |

A missing match and a failed page download are separate problems. Only
the latter can be retried with `fetch_news()`.

## Download only the selected URLs

This example supplies a local substitute for the downloader.

``` r
reader <- fetch_news(reader, backend = function(urls) paste("Text from", urls))
reader$news$articles$text
```

    ## [1] "Text from https://example.org/1" "Text from https://example.org/2"

For a live inventory, the following choice covers the survey date and
the six preceding UTC days. Each day requires a full set of GDELT
archives. Test a single day first. Keep the saved inventory with the
run.

``` r
inventory <- news_pool(day - 6:0, cache = "gdelt")
saveRDS(inventory, "inventory.rds")
```

The default keeps all locations for the ten domains. Set
`country = "US"` to require a US location mention. An archive timestamp
tells you when GDELT observed the URL. A publisher can revise an article
later. For strict replay, supply a pool with frozen text.

## Review retrieval failures

`fetch_news()` calls NewsDragger once per distinct pending URL across
the sample. It uses Trafilatura by default. For the alternative HTML
extractor use `backend = "xml2"`. Inspect `reader$news$articles$error`
and retry `fetch_news(reader)` if text is missing. Export requires
complete text. If a publisher permanently blocks retrieval, document
your exclusion rule and rebuild the pool before drawing. Save the
original selection to measure how the exclusion changes exposure.
