# The help pages list every column by hand. These tests fail when a returned
# column is missing from them, or a documented column no longer exists.

read_rd <- function(topic) {
  file <- paste0(topic, ".Rd")
  source <- test_path("..", "..", "man", file)
  rd <- if (file.exists(source)) {
    tools::parse_Rd(source)
  } else {
    tools::Rd_db("slotworkR")[[file]]
  }
  paste(as.character(rd), collapse = "")
}

# Names at the start of each bullet in one section: "\item \code{a}, \code{b} (".
documented <- function(rd, section) {
  sections <- strsplit(rd, "\\section{", fixed = TRUE)[[1]]
  text <- sections[startsWith(sections, paste0(section, "}"))]
  stopifnot(length(text) == 1)
  heads <- regmatches(text, gregexpr("\\\\item\\s+(\\\\code\\{\\w+\\}[,\\s]*)+", text, perl = TRUE))[[1]]
  codes <- unlist(regmatches(heads, gregexpr("(?<=\\\\code\\{)\\w+", heads, perl = TRUE)))
  codes
}

test_that("every schedule column is documented", {
  games <- sw_parse_games(fixture("games"))
  expect_setequal(documented(read_rd("slotwork_games"), "Variables"), names(games))
})

test_that("every recap column is documented", {
  rd <- read_rd("slotwork_recap_variables")
  recap <- sw_parse_recap(fixture("recap-final"))
  tables <- purrr::keep(unclass(recap), is.data.frame)

  for (table in names(tables)) {
    expect_setequal(documented(!!rd, !!paste("The", table, "table")), names(tables[[table]]))
  }
  expect_setequal(documented(rd, "Players"), names(recap$lines$players[[1]]))
})
