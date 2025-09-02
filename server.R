# server.R
library(shiny)
library(dplyr)
library(tibble)

server <- function(input, output, session) {
  
  # Current tiles on the board
  tiles <- reactiveVal(
    tibble::tibble(
      id = character(), word = character(), category = character(),
      left = numeric(), top = numeric(),
      orig_left = numeric(), orig_top = numeric(),
      moved = logical(),
      english = character(),
      romanagari = character()
    )
  )
  
  # Make "Any" mutually exclusive with specific categories
  # Behavior:
  # - If user selects "any" while others are selected → keep only "any"
  # - If user selects a specific category while "any" is selected → drop "any"
  # - If user deselects everything → fall back to "any"
  prev_sel <- reactiveVal(c("any"))  # start from your UI default
  
  observeEvent(input$cats, ignoreInit = TRUE, {
    sel  <- input$cats %||% character(0)
    prev <- prev_sel()
    
    # If both "any" and others are present, decide based on what changed:
    if ("any" %in% sel && length(sel) > 1) {
      if ("any" %in% prev && length(prev) == 1) {
        # Previously only "any" → user clicked a specific category now → drop "any"
        new_sel <- setdiff(sel, "any")
        updateCheckboxGroupInput(session, "cats", selected = new_sel)
        prev_sel(new_sel)
        return()
      } else {
        # Previously some categories → user clicked "any" now → keep only "any"
        updateCheckboxGroupInput(session, "cats", selected = "any")
        prev_sel("any")
        return()
      }
    }
    
    # If nothing selected, default back to "any"
    if (length(sel) == 0) {
      updateCheckboxGroupInput(session, "cats", selected = "any")
      prev_sel("any")
      return()
    }
    
    # Otherwise, store the clean selection
    prev_sel(sel)
  })
  
  # Candidate pool based on category selection
  candidates <- reactive({
    if (!is.null(input$cats) && "any" %in% input$cats) {
      word_bank
    } else {
      sel <- input$cats %||% character(0)
      if (length(sel) == 0) return(word_bank[0, ])
      word_bank |> filter(category %in% sel)
    }
  })
  
  observeEvent(input$more, {
    current <- tiles()
    
    # Live board size from JS
    board_w <- if (!is.null(input$board_size$width))  input$board_size$width  else 900
    board_h <- if (!is.null(input$board_size$height)) input$board_size$height else 600
    
    # 25% cutoff line (pixels from top)
    cutoff <- floor(0.25 * board_h)
    
    # Keep tiles at or below the line, clear those above it
    kept <- dplyr::filter(current, top >= cutoff)
    
    # Candidate pool based on selected categories
    pool <- candidates()
    if (nrow(pool) == 0) {
      showNotification("No words available in the selected categories.", type = "message")
      tiles(kept)
      return()
    }
    
    # Your spacing params should match place_batch defaults
    margin <- 5
    col_width <- 100
    row_height <- 40
    
    # How many tiles fit in the region above the line
    cols     <- max(1, floor((board_w - 2 * margin) / col_width))
    rows_fit <- max(1, floor((cutoff - margin) / row_height))
    capacity <- max(1, cols * rows_fit)
    
    # Sample WITH replacement so duplicates are allowed, and order is shuffled
    pick <- dplyr::slice_sample(pool, n = capacity, replace = TRUE)
    
    new_tiles <- place_batch(
      pick$word,
      board_width = board_w,
      margin = margin, col_width = col_width, row_height = row_height
    ) |>
      dplyr::mutate(
        category   = pick$category,
        english    = pick$english,
        romanagari = pick$romanagari
      )
    
    tiles(dplyr::bind_rows(kept, new_tiles))
  })
  
  # Clear all tiles
  observeEvent(input$clear_all, {
    tiles(tibble(
      id = character(), word = character(), category = character(),
      left = numeric(), top = numeric(),
      orig_left = numeric(), orig_top = numeric(),
      moved = logical()
    ))
  })
  
  # Receive drag stop events from client and update positions
  observeEvent(input$drag_event, {
    evt <- input$drag_event
    if (is.null(evt$id) || is.null(evt$left) || is.null(evt$top)) return()
    df <- tiles()
    idx <- match(evt$id, df$id)
    if (is.na(idx)) return()
    df$left[idx] <- as.numeric(evt$left)
    df$top[idx]  <- as.numeric(evt$top)
    df$moved[idx] <- df$moved[idx] ||
      (abs(df$left[idx] - df$orig_left[idx]) > 1 || abs(df$top[idx] - df$orig_top[idx]) > 1)
    tiles(df)
  })
  
  # Optional: notify on save errors from JS
  observeEvent(input$save_error, {
    showNotification("Could not save image. Please try again.", type = "error")
  })
  
  # Render tiles
  output$tiles_ui <- renderUI({
    df <- tiles()
    shiny::tagList(lapply(seq_len(nrow(df)), function(i) {
      ttl <- if (!is.na(df$english[i]) && nzchar(df$english[i])) {
        paste0(df$romanagari[i], " | ", df$english[i])
      } else {
        df$romanagari[i]
      }
      
      div(
        id = df$id[i],
        class = paste("tile", if (!df$moved[i]) "bank", df$category[i]),
        title = ttl,
        style = paste0("left:", df$left[i], "px; top:", df$top[i], "px;"),
        df$word[i]   # still display Devanagari on the tile itself
      )
    }))
  })
}
