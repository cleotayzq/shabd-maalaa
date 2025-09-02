# ui.R
library(shiny)

ui <- fluidPage(
  
  tags$head(
    tags$link(
      rel = "stylesheet",
      href = "https://code.jquery.com/ui/1.13.2/themes/base/jquery-ui.css"
    ),
    tags$script(src = "https://code.jquery.com/ui/1.13.2/jquery-ui.min.js"),
    tags$script(src = "https://cdn.jsdelivr.net/npm/html2canvas@1.4.1/dist/html2canvas.min.js"),
    tags$link(rel = "stylesheet", type = "text/css", href = "style.css"),
    tags$script(src = "app.js")
  ),
  
  titlePanel("शब्द माला (Shabd-Maalaa)"),
  tags$p("Click 'More words' to add a batch. Tiles above the dashed line are cleared; tiles below stay."),
  
  sidebarLayout(
    
    sidebarPanel(
      checkboxGroupInput(
        "cats",
        "Choose categories",
        choices = c("Any" = "any", setNames(categories, categories)),
        selected = "any"
      ),
      actionButton("more", "More words"), # class = "btn-success"),
      tags$hr(),
      actionButton("save_png", "Save board"),
      actionButton("clear_all", "Clear all"),
      width = 3
    ),
    mainPanel(
      div(id = "board",
          div(class = "clear-line"),
          uiOutput("tiles_ui")
      ),
      tags$p("built by cleo | last updated sept 2025",
             style = "text-align:right;"),
      width = 9
    )
  )
)