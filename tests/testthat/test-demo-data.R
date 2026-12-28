# tests/testthat/test-demo-data.R
#
# data(package = "surveyframe") listed nothing, though most packages list
# their example data there. Each demo that has its own answers now has a
# dataset, written by data-raw/build_demo_data.R. The answers are kept in 2
# places, so this fails when a dataset and its demo differ.

demo_data_names <- function() {
  idx <- as.data.frame(sframe_list_demos())
  idx$name[is.na(idx$reuse) & idx$name != "collected_elsewhere"]
}
demo_dataset <- function(name) {
  env <- new.env()
  utils::data(list = paste0("demo_", name), package = "surveyframe", envir = env)
  env[[paste0("demo_", name)]]
}

test_that("each dataset holds the answers of its demo", {
  for (name in demo_data_names()) {
    d <- demo_dataset(name)
    expect_s3_class(d, "data.frame", exact = TRUE)
    # sframe_demo() adds the reading notes and the file's path.
    expect_identical(sort(names(attributes(d))), c("class", "names", "row.names"), info = name)
    demo <- as.data.frame(sframe_demo(name, preview = FALSE)$responses)
    attr(demo, "sframe_problems") <- NULL
    attr(demo, "sframe_source_file") <- NULL
    expect_equal(d, demo, info = name)
    expect_true(all(d$data_status == "Demonstration data, not collected from participants"), info = name)
  }
})

test_that("a dataset gives the results its demo gives", {
  demo <- sframe_demo("likert_scale", preview = FALSE)
  expect_equal(sframe_reliability_results(demo_dataset("likert_scale"), demo$instrument),
               sframe_reliability_results(demo$responses, demo$instrument), ignore_attr = TRUE)
})

test_that("data() lists every dataset, with a title", {
  skip_if(isTRUE(tryCatch(pkgload::is_dev_package("surveyframe"), error = function(e) FALSE)),
          "data() lists an installed package only")
  listed <- as.data.frame(utils::data(package = "surveyframe")$results)
  expect_setequal(listed$Item, paste0("demo_", demo_data_names()))
  expect_true(all(nzchar(listed$Title)))
})
