test_that("nested objects are flattened and nulls become NA", {
  out <- sw_tibble(
    list(
      list(a = 1L, player = list(id = 7L, name = "A")),
      list(a = NULL, player = NULL)
    ),
    c(a = "int", player_id = "int", player_name = "chr")
  )
  expect_equal(
    out,
    tibble::tibble(a = c(1L, NA), player_id = c(7L, NA), player_name = c("A", NA))
  )
})

test_that("empty input keeps known columns and their types", {
  cols <- c(i = "int", d = "dbl", s = "chr", l = "lgl", t = "dttm", x = "list")
  for (empty in list(NULL, list())) {
    out <- sw_tibble(empty, cols)
    expect_equal(nrow(out), 0)
    expect_named(out, names(cols))
    expect_type(out$i, "integer")
    expect_type(out$d, "double")
    expect_type(out$s, "character")
    expect_type(out$l, "logical")
    expect_s3_class(out$t, "POSIXct")
    expect_type(out$x, "list")
  }
})

test_that("unknown fields are kept after the known ones", {
  out <- sw_tibble(
    list(list(new = 1.5, a = 1L), list(a = 2L, mixed = "x"), list(a = 3L, mixed = 1L)),
    c(a = "int")
  )
  expect_named(out, c("a", "new", "mixed"))
  expect_equal(out$new, c(1.5, NA, NA))
  # Types that cannot be combined stay as a list rather than failing.
  expect_type(out$mixed, "list")
})

test_that("arrays of objects become tibbles", {
  out <- sw_tibble(list(list(xs = list(list(id = 1L), list(id = 2L))), list()), c(xs = "list"))
  expect_equal(out$xs[[1]], tibble::tibble(id = 1:2))
  expect_equal(nrow(out$xs[[2]]), 0)
})

test_that("date-times are parsed as UTC whatever their format", {
  expected <- as.POSIXct("2026-04-01 23:00:00", tz = "UTC")
  expect_equal(
    sw_datetime(c(
      "2026-04-01T23:00:00+00:00", "2026-04-01T23:00:00Z",
      "2026-04-01T23:00:00.123Z", "2026-04-01T23:00:00",
      "2026-04-01T19:00:00-04:00", NA
    )),
    expected[c(1, 1, 1, 1, 1, NA)]
  )
})
