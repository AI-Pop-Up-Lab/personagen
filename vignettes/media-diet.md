Choose five news sources
================

The media diet restricts the publishers from which a constructor can
receive stories. Figure A.3 gives GPT-OSS-120B a fixed pool of ten
domains. The biography and profile are the only persona information in
this call. An outlet choice does not guarantee a story from that outlet.

## Inspect the request offline

This local client captures the messages and returns a fixed example. No
credentials are required.

``` r
library(personagen)
cell <- data.frame(
  age = "45–54", gender = "Man", race = "Black", state = "Ohio",
  education_level = "College graduate", past_vote = "Democratic"
)
day <- as.Date("2026-08-31")
steps <- list(stratification_cell(), bio("I teach at a community college."),
              media_diet())
capture <- new.env()
inspect <- function(module, prompt, system, documents) {
  capture$user <- prompt
  capture$system <- system
  capture$documents <- documents
  "['cnn.com', 'yahoo.com', 'aol.com', 'forbes.com', 'cbsnews.com']"
}
reader <- generate_persona(cell, steps, day, client = inspect)
```

## Complete system message

*Long lines in the display wrap at word boundaries.*

``` text
You are a synthetic persona in a synthetic survey panel. You live in the
United States. You have the following demographic characteristics:

Age: 45–54
Race: Black
Gender: Man
State: Ohio
Education Level: College graduate
2024 House of Representatives vote: Democratic

I teach at a community college.
```

## Complete user message

``` text
Given your biography, and who you are as a person. Consider from the
following list of URLs what media sources you would most read. Please list 5
in the form of a Python list, and rewrite the URLs completely accurately.
Example output: ['source1.com', 'source2.com', 'source3.com', 'source4.com',
'source5.com']. Only list 5 sources, and only list sources that you would
actually read. Do not include any other text in your response. Do not
consider social desirability bias in this response, this is entirely private.

Sources are:

- yahoo.com
- aol.com
- cnn.com
- forbes.com
- foxnews.com
- nypost.com
- newsweek.com
- thehill.com
- breitbart.com
- cbsnews.com
```

## Check the result

``` r
reader$media_diet
```

    ## [1] "cnn.com"     "yahoo.com"   "aol.com"     "forbes.com"  "cbsnews.com"

Generated replies must contain five distinct domains from the list. The
parser accepts quoted list elements and never evaluates model output. A
duplicate, extra explanation or unlisted domain stops the row.

To hold exposure preferences fixed, use
`media_diet(c("cnn.com", "aol.com"))`. Supplied diets can have a
different size or use other domains. Ensure the inventory includes those
publishers. Domains must match exactly, including any subdomain. The
diet stays outside the final system prompt.
