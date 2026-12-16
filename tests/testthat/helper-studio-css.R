# tests/testthat/helper-studio-css.R
#
# Reads 1 @media block out of a page's style sheet, so a test can check that a
# phone rule sits inside the phone block and not at every width.

# The body of the first @media block in `src` that opens with `head`, such as
# "@media (max-width: 599px) {", up to its closing brace. NA when there is
# none.
studio_css_media_block <- function(src, head) {
  start <- regexpr(head, src, fixed = TRUE)
  if (start < 0) return(NA_character_)
  chars <- strsplit(substring(src, start + nchar(head)), "", fixed = TRUE)[[1]]
  depth <- 1L
  for (i in seq_along(chars)) {
    if (chars[i] == "{") depth <- depth + 1L
    if (chars[i] == "}") depth <- depth - 1L
    if (depth == 0L) return(paste(chars[seq_len(i - 1L)], collapse = ""))
  }
  NA_character_
}
