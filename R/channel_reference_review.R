# Read-only presentation of the evidence already retained by the Study worker.
# No extraction, routing, request identity or acceptance state is changed here.
channel_reference_review_cases <- function(result) {
  cases <- list()
  labels <- stats::setNames(result$coverage$stream_name,result$coverage$stream_id)
  stream_name <- function(id) {
    label <- unname(labels[id]); if(!length(label) || is.na(label))id else label
  }
  reach_name <- function(id,index) {
    setting <- result$settings[[id]][[index]]
    core <- result$core_support
    label <- core$reach_name[match(setting$reach_id,core$reach_id)]
    if(!length(label) || is.na(label))paste("Reach",index) else as.character(label)
  }
  for(id in names(result$reach_evidence)) {
    seams <- result$reach_evidence[[id]]$seams
    for(i in seq_along(seams)) {
      seam <- seams[[i]]
      if(is.null(seam$original) || is.null(seam$reconciled))next
      key <- paste("seam",id,i,sep="-")
      cases[[key]] <- list(id=key,kind="Reach seam",
        label=paste(stream_name(id),paste(reach_name(id,i),reach_name(id,i+1L),sep=" / ")),
        stage="Reach assembly, before tributary reconciliation. These are the saved inputs and output of this seam operation, not the final Study ownership partition.",
        original=seam$original,reconciled=seam$reconciled,shared=seam$overlap,
        transition=seam$transition,node=seam$boundary,source_boundary=seam$source_boundary,
        alternatives=seam$attachment_alternatives,diagnostics=seam$diagnostics,
        settings=result$settings[[id]][c(i,i+1L)])
    }
  }
  for(id in names(result$topology$junctions)) {
    junction <- result$topology$junctions[[id]]
    key <- paste("junction",id,sep="-")
    cases[[key]] <- list(id=key,kind="Tributary junction",
      label=paste(stream_name(id),"joins",stream_name(junction$parent_id)),
      stage="Stream connection. Before includes the tributary's downstream processing context. After keeps the parent continuous and starts tributary ownership at the exact junction. Later operations may adjust other, nonoverlapping parent neighborhoods.",
      original=junction$original,reconciled=junction$reconciled,
      shared=junction$shared_channel,transition=junction$arms,node=junction$junction,
      source_boundary=NULL,alternatives=NULL,diagnostics=junction$diagnostics,
      settings=c(result$settings[[junction$parent_id]],result$settings[[id]]))
  }
  cases
}

channel_reference_review_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::div(id=ns("review"),
    shiny::h4("Junction-by-junction centerline review"),
    shiny::p("Compare every retained Reach seam and tributary junction before advancing the analysis. These controls only display the saved candidate."),
    shiny::uiOutput(ns("selection")),
    shiny::fluidRow(shiny::column(4,shiny::actionButton(ns("previous"),"Previous connection")),
      shiny::column(4,shiny::actionButton(ns("next_connection"),"Next connection")),
      shiny::column(4,shiny::actionButton(ns("reset"),"Reset both maps"))),
    shiny::actionButton(ns("focus_node"),"Focus shared cut or junction"),
    shiny::uiOutput(ns("description")),
    shiny::fluidRow(shiny::column(6,shiny::h5("Before adjustment"),leaflet::leafletOutput(ns("before"),height=390)),
      shiny::column(6,shiny::h5("After adjustment (review candidate)"),leaflet::leafletOutput(ns("after"),height=390))),
    shiny::p(class="small","Both maps start at the same extent. Green: downstream Reach or parent; orange: upstream Reach or tributary. Teal: shared channel polygon. Magenta: transition/arms and shared cut or junction. Black ring: saved construction boundary. The After map offers original-line and alternative overlays in Layers. Reset both maps restores a common extent after independent pan/zoom."),
    shiny::tags$details(shiny::tags$summary("What to inspect and what these numbers mean"),
      shiny::tags$ul(shiny::tags$li("Follow both original lines into the shared polygon. Is the intended channel branch represented?"),
        shiny::tags$li("Follow the replacement transition. Check for hooks, abrupt direction changes, unsupported shortcuts and an implausible shared cut."),
        shiny::tags$li("At a tributary, check that the parent remains continuous, the tributary ends at one exact junction, and the removed downstream tail belongs to the parent."),
        shiny::tags$li("Inspect retained equal-cost alternatives. A reproducible displayed route is not scientific acceptance.")),
      shiny::p("Geometry checks demonstrate continuity, containment and length accounting. They do not establish hydraulic suitability, bankfull interpretation, terminal trend sufficiency or an accepted frame. Save draft saves cross sections, not alignment approval."),
      shiny::p("Full diagnostics below describe this operation's complete inputs, which may contain processing context. Replaced-tail length and discarded context are not equivalent to lost owned channel."),
      shiny::tableOutput(ns("diagnostics")),shiny::h5("Recorded channel settings"),shiny::tableOutput(ns("settings"))),
    shiny::uiOutput(ns("alternatives")))
}

channel_reference_review_server <- function(id,result) {
  shiny::moduleServer(id,function(input,output,session) {
    cases <- shiny::reactive(channel_reference_review_cases(result()))
    output$selection <- shiny::renderUI({
      items <- cases(); if(!length(items))return(shiny::p("No retained connection geometry is available in this report."))
      choices <- stats::setNames(names(items),vapply(seq_along(items),function(i)
        paste0(i," / ",length(items)," - ",items[[i]]$kind," - ",items[[i]]$label),character(1)))
      selected <- shiny::isolate(input$connection)
      if(is.null(selected) || !selected %in% names(items))selected <- names(items)[1]
      shiny::selectInput(session$ns("connection"),"Connection to inspect",choices,selected=selected)
    })
    move <- function(offset) {
      ids <- names(cases()); if(!length(ids))return()
      i <- match(input$connection,ids);if(is.na(i))i<-1L
      shiny::updateSelectInput(session,"connection",selected=ids[max(1L,min(length(ids),i+offset))])
    }
    shiny::observeEvent(input$previous,move(-1L))
    shiny::observeEvent(input$next_connection,move(1L))
    selected <- shiny::reactive({shiny::req(input$connection);cases()[[input$connection]]})
    output$description <- shiny::renderUI({
      item<-selected();shiny::req(item)
      tied<-isTRUE(item$diagnostics$equal_cost_review_required)
      shiny::tagList(shiny::p(shiny::strong(paste(item$kind,item$label,sep=": "))),
        shiny::p(item$stage),shiny::p(class=if(tied)"text-warning" else "small",
          if(tied)"Equal-cost ambiguity: both alternatives remain retained and require review. Neither route is approved." else
            "Saved geometry candidate. No alignment acceptance has been recorded by this viewer."))
    })
    output$diagnostics <- shiny::renderTable({
      item<-selected();shiny::req(item)
      data.frame(Diagnostic=names(item$diagnostics),Value=vapply(item$diagnostics,function(x)
        paste(format(x,digits=9,trim=TRUE),collapse=", "),character(1)))
    },striped=TRUE,rownames=FALSE)
    output$settings <- shiny::renderTable({
      item<-selected();shiny::req(item)
      do.call(rbind,lapply(item$settings,function(x)data.frame(
        `Reach ID`=x$reach_id,`Channel REM level (ft)`=x$settings$channel,
        `Boundary sampling (m)`=x$settings$centerline_spacing_m,
        `Smoothing passes`=x$settings$smoothing_refinements,Origin=x$origin,check.names=FALSE)))
    },striped=TRUE,rownames=FALSE)
    output$alternatives <- shiny::renderUI({
      item<-selected();shiny::req(item)
      if(!is.null(item$alternatives) && nrow(item$alternatives))shiny::tagList(
        shiny::p(class="text-warning","The two routes can coincide at this scale. Use Zoom to differing alternatives, then Layers on the After map to toggle alternatives individually."),
        shiny::actionButton(session$ns("zoom_alternatives"),"Zoom to differing alternatives"))
    })
    # This is display clipping only. Original stored geometry and lengths remain intact.
    view <- shiny::reactive({
      item<-selected();shiny::req(item)
      margin<-units::set_units(30,"m")
      area<-sf::st_buffer(sf::st_union(sf::st_geometry(item$shared)),margin)
      clip<-function(x) {
        if(is.null(x) || !nrow(x))return(NULL)
        out<-suppressWarnings(sf::st_intersection(x,area))
        if(!nrow(out))return(NULL)
        sf::st_transform(out,4326)
      }
      list(item=item,shared=sf::st_transform(item$shared,4326),
        before=clip(item$original),after=clip(item$reconciled),transition=clip(item$transition),
        node=clip(item$node),boundary=clip(item$source_boundary),
        alternatives=clip(item$alternatives),bounds=sf::st_bbox(sf::st_transform(area,4326)))
    })
    paint <- function(after=FALSE) {
      v<-view();b<-v$bounds
      map<-leaflet::leaflet(options=leaflet::leafletOptions(preferCanvas=FALSE))
      map<-leaflet::addProviderTiles(map,leaflet::providers$Esri.WorldImagery)
      map<-leaflet::addPolygons(map,data=v$shared,color="#158093",weight=2,fillOpacity=.12,group="Shared channel")
      lines<-if(after)v$after else v$before
      if(!is.null(lines))map<-leaflet::addPolylines(map,data=lines,
        color=c("#168143","#d27500"),weight=4,group="Incident references")
      overlays<-c("Shared channel","Incident references")
      if(after) {
        if(!is.null(v$before))map<-leaflet::addPolylines(map,data=v$before,color="#555555",weight=3,
          dashArray="5 5",group="Original references")
        if(!is.null(v$transition))map<-leaflet::addPolylines(map,data=v$transition,color="#b000a8",weight=3,group="Transition or junction arms")
        if(!is.null(v$node))map<-leaflet::addCircleMarkers(map,data=v$node,color="#b000a8",radius=6,group="Shared cut or junction")
        overlays<-c(overlays,"Original references","Transition or junction arms","Shared cut or junction")
        if(!is.null(v$alternatives))for(i in seq_len(nrow(v$alternatives))) {
          name<-paste("Alternative",v$alternatives$alternative[i])
          map<-leaflet::addPolylines(map,data=v$alternatives[i,,drop=FALSE],group=name,
            color=c("#e48010","#8833bb")[(i-1L)%%2L+1L],weight=4,dashArray=if(i%%2L)NULL else "6 6")
          overlays<-c(overlays,name)
        }
        map<-leaflet::hideGroup(map,"Original references")
      }
      if(!is.null(v$boundary)) {
        map<-leaflet::addCircleMarkers(map,data=v$boundary,color="black",fill=FALSE,radius=7,group="Construction boundary")
        overlays<-c(overlays,"Construction boundary")
      }
      map<-leaflet::addLayersControl(map,overlayGroups=overlays,options=leaflet::layersControlOptions(collapsed=TRUE))
      leaflet::fitBounds(map,b[["xmin"]],b[["ymin"]],b[["xmax"]],b[["ymax"]])
    }
    output$before<-leaflet::renderLeaflet(paint(FALSE))
    output$after<-leaflet::renderLeaflet(paint(TRUE))
    fit<-function(bounds)for(map in c("before","after"))
      leaflet::fitBounds(leaflet::leafletProxy(map,session),bounds[["xmin"]],bounds[["ymin"]],bounds[["xmax"]],bounds[["ymax"]])
    shiny::observeEvent(input$reset,fit(view()$bounds))
    shiny::observeEvent(input$focus_node,{
      node<-selected()$node;shiny::req(node)
      fit(sf::st_bbox(sf::st_transform(sf::st_buffer(node,units::set_units(50,"m")),4326)))
    })
    shiny::observeEvent(input$zoom_alternatives,{
      a<-selected()$alternatives;shiny::req(!is.null(a),nrow(a)>1L)
      other<-sf::st_union(sf::st_geometry(a[-1,,drop=FALSE]))
      differing<-suppressWarnings(sf::st_sym_difference(sf::st_geometry(a[1,,drop=FALSE]),other))
      if(all(sf::st_is_empty(differing)))return()
      fit(sf::st_bbox(sf::st_transform(sf::st_buffer(differing,units::set_units(5,"m")),4326)))
    })
  })
}
