# global.R
library(shiny)
library(readr)
library(dplyr)
library(tibble)

# Arrange a batch into a left-justified grid inside a container of known width
place_batch <- function(words_vec,
                        board_width = 900,
                        margin = 5,
                        col_width = 100,   # reduce for tighter spacing
                        row_height = 30) { # reduce for tighter spacing
  n <- length(words_vec)
  if (n == 0) {
    return(tibble(
      id = character(), word = character(), category = character(),
      left = numeric(), top = numeric(),
      orig_left = numeric(), orig_top = numeric(),
      moved = logical()
    ))
  }
  cols <- max(1, floor((board_width - 2 * margin) / col_width))
  idx <- seq_len(n) - 1
  col_idx <- idx %% cols
  row_idx <- idx %/% cols
  left <- margin + col_idx * col_width
  top  <- margin + row_idx * row_height
  tibble(
    id = paste0("tile_", as.integer(Sys.time()), "_", seq_len(n)),
    word = words_vec,
    left = left, top = top,
    orig_left = left, orig_top = top,
    moved = FALSE
  )
}

# Load word bank from CSV in app directory
# Columns expected: word,category[,pos,english]
word_bank <- read_csv("word_bank.csv", show_col_types = FALSE) |>
  filter(!is.na(word), nzchar(trimws(word)))

categories <- sort(unique(word_bank$category))