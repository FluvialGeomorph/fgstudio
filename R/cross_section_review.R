# Cross-section MVP: geometry review and immutable local drafts.
cross_section_vertex_labels <- function(section) {
  count <- nrow(sf::st_coordinates(section))
  left <- section$left_bank_vertex[1];right <- section$right_bank_vertex[1]
  labels <- character(count)
  labels[c(1L,count)] <- c("Left outer endpoint","Right outer endpoint")
  labels[c(left,right)] <- c("Left bank","Right bank")
  if(left==1L)labels[left] <- "Left bank / cross section endpoint"
  if(right==count)labels[right] <- "Right bank / cross section endpoint"
  if(left>2L)labels[2:(left-1L)] <- if(left==3L)"Left floodplain bend" else paste("Left floodplain bend",seq_len(left-2L))
  if(count-right>1L)labels[(right+1L):(count-1L)] <- if(count-right==2L)"Right floodplain bend" else paste("Right floodplain bend",seq_len(count-right-1L))
  labels
}
cross_section_number_points <- function(sections) {
  geometry <- lapply(seq_len(nrow(sections)),function(i) {
    xy<-sf::st_coordinates(sections[i,])[,1:2,drop=FALSE]
    sf::st_point(colMeans(xy[sections$left_bank_vertex[i]:sections$right_bank_vertex[i],,drop=FALSE]))
  })
  sf::st_sf(Seq=sections$Seq,geometry=sf::st_sfc(geometry,crs=sf::st_crs(sections)))
}
cross_section_review_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::card(bslib::card_header("Cross Sections: layout and deconfliction"),
    shiny::p("RAS-style cross sections use the channel polygon centerline for spacing and local distance. The polygon follows the selected REM threshold; its bankfull interpretation is unverified. Flowline remains the source for REM creation. Select a Survey Event, Stream and Reach, then review the mapped extents and highlighted conflicts."),
    shiny::p(class="small","Reference distances are currently local to the selected Reach centerline. Study Area calibration and kilometer-to-mouth stationing are separate, unfinished steps."),
    # Polling briefly marks Shiny busy. Delay its fallback cue and reserve one
    # status slot so polls neither replace the phase text nor move the map.
    shiny::tags$style(shiny::HTML(paste0(
      ".fg-xs-status{position:relative;min-height:4rem}",
      ".fg-xs-loading{position:absolute;inset:0;z-index:1;background:var(--bs-body-bg,#fff);",
      "visibility:hidden;opacity:0;transition:opacity .1s,visibility 0s}",
      "html.shiny-busy .fg-xs-loading{visibility:visible;opacity:1;transition-delay:.65s}"))),
    shiny::div(class="fg-xs-status",
      shiny::div(class="fg-xs-loading",role="status",`aria-live`="polite",
      "Loading or updating this Reach...",shiny::tags$progress(style="display:block;width:100%",
        `aria-label`="Loading or updating this Reach")),
      shiny::uiOutput(ns("status"))),
    shiny::tags$details(shiny::tags$summary("Centerline method and review guide"),
      htmltools::includeHTML(system.file("guides","connected-centerlines.html",package="fgstudio"))),
    shiny::tags$details(shiny::tags$summary("Study reference support"),
      shiny::p("Inspect whole-route and terminal coverage before connecting the Study reference. This checks a support proposal without changing the saved Event. Matching supported inputs can produce an unqualified topology candidate; coverage gaps remain visible and existing section stations remain unchanged."),
      shiny::fluidRow(shiny::column(4,shiny::numericInput(ns("study_reference_context"),"Reference context to inspect (m)",400,min=1)),
        shiny::column(4,shiny::numericInput(ns("study_source_margin"),"Additional source margin to inspect (m)",200,min=1))),
      shiny::actionButton(ns("check_study_reference"),"Check whole-Study reference support"),
      shiny::checkboxInput(ns("study_review_ties"),"Keep equal-cost seam alternatives for human review",FALSE),
      shiny::p(class="small","When enabled, an equal-cost tie can display one reproducible candidate with all alternatives retained. It remains flagged for review and cannot establish an accepted frame."),
      shiny::uiOutput(ns("study_reference_result"))),
    bslib::layout_columns(col_widths=c(4,8),
      shiny::div(shiny::uiOutput(ns("events")), shiny::uiOutput(ns("streams")), shiny::uiOutput(ns("selection")),
        shiny::sliderInput(ns("channel"), "Channel REM elevation (ft)", 100, 130, 103, step=.1),
        shiny::sliderInput(ns("floodplain"), "Floodplain REM elevation (ft)", 100, 130, 109, step=.1),
        shiny::numericInput(ns("spacing"), "Spacing along channel centerline (m)", 20, min=1),
        shiny::checkboxInput(ns("overbank_bends"),"Allow additional floodplain vertices for deconfliction",TRUE),
        shiny::tags$details(shiny::tags$summary("Advanced layout"),
        shiny::numericInput(ns("tangent_distance"), "Centerline tangent distance (m)", 20, min=1),
        shiny::numericInput(ns("centerline_spacing"), "Centerline boundary spacing (m)", 2, min=0),
        shiny::numericInput(ns("smoothing"), "Centerline smoothing (Chaikin passes)", 2, min=0, max=10, step=1),
        shiny::numericInput(ns("overbank_angle"), "Maximum floodplain leg rotation (degrees)", 30, min=0, max=60, step=5),
        shiny::p(class="small","Extra vertices are optional and need not lie on a centerline. Rotation changes cross sections, not centerline smoothing; rotations over 30 degrees remain flagged for review.")),
        shiny::p(class="small", "Review the channel, left floodplain and right floodplain polygons and their independent polygon centerlines. Raw centerlines and skeletons are available in Layers. Orange sections identify geometry or direction review. Changing levels or layout settings replaces unsaved edits. Save a draft to retain results for these exact inputs."),
        shiny::uiOutput(ns("reference_connections")),
        shiny::uiOutput(ns("editor")),
        shiny::p(class="small", "Midwest starting REM levels: channel 103 ft and floodplain 109 ft, relative to the 100-ft reference. The current REM corridor can truncate mapped floodplain evidence.")),
      shiny::div(style="width:100%;height:650px;max-height:650px;align-self:start",
        leaflet::leafletOutput(ns("map"), height="650px"))))
}

cross_section_review_server <- function(id, context, store, events, active, revision,
                                        upstream_inputs=function()NULL) {
  shiny::moduleServer(id, function(input, output, session) {
    linked_survey_event_selector(input, output, session, events, context)
    review <- shiny::reactiveVal(NULL); selected <- shiny::reactiveVal(NULL)
    rem <- shiny::reactiveVal(NULL); extents <- shiny::reactiveVal(NULL)
    layout <- shiny::reactiveVal(NULL)
    reference_records <- shiny::reactiveVal(list())
    reach_levels <- shiny::reactiveVal(list())
    seam_result <- shiny::reactiveVal(NULL);seam_status<-shiny::reactiveVal("")
    seam_job<-NULL
    study_reference_result<-shiny::reactiveVal(NULL);study_reference_status<-shiny::reactiveVal("")
    channel_reference_review_server("connections",study_reference_result)
    study_reference_job<-NULL;study_reference_revision<-shiny::reactiveVal(0L)
    layout_resume<-shiny::reactiveVal(0L);layout_waiting_for_study<-FALSE
    resume_layout<-function() {
      if(!layout_waiting_for_study)return()
      layout_waiting_for_study<<-FALSE
      layout_resume(shiny::isolate(layout_resume())+1L)
    }
    stop_study_reference_job<-function() {
      if(!is.null(study_reference_job) && study_reference_job$is_alive()) {study_reference_job$kill();study_reference_job$wait(timeout=2000)}
      study_reference_job<<-NULL
    }
    stop_seam_job<-function() {
      if(!is.null(seam_job) && seam_job$is_alive()) {seam_job$kill();seam_job$wait(timeout=2000)}
      seam_job<<-NULL
    }
    saved_draft <- shiny::reactiveVal(NULL)
    editing <- shiny::reactiveVal(NULL)
    opening <- shiny::reactiveVal(FALSE);load_generation <- 0L;session_closed <- FALSE
    status <- shiny::reactiveVal(""); job <- NULL; job_kind <- NULL
    job_revision <- shiny::reactiveVal(0L)
    watch_job <- function(value) {
      job <<- value
      job_revision(shiny::isolate(job_revision())+1L)
    }
    job_key <- NULL; loaded <- NULL; generation <- 0L
    stop_job <- function() { if (!is.null(job) && job$is_alive()) {job$kill();job$wait(timeout=2000)}; job <<- NULL; job_kind <<- NULL }
    session$onSessionEnded(function() {session_closed <<- TRUE;stop_job();stop_seam_job();stop_study_reference_job()})
    output$streams <- shiny::renderUI({
      x<-review();if(is.null(x))return(NULL)
      panels<-lapply(names(x$bundle),function(id)
        bslib::nav_panel(x$bundle[[id]]$stream_name,value=id))
      do.call(bslib::navset_tab,c(panels,list(id=session$ns("stream"),
        selected=shiny::isolate(input$stream))))
    })
    output$selection <- shiny::renderUI({
      x <- review(); if (is.null(x)) return(NULL)
      streams <- vapply(x$bundle, `[[`, character(1), "stream_name")
      id <- input$stream
      if (is.null(id) || !id %in% names(streams)) id <- names(streams)[1]
      lines <- x$bundle[[id]]$flowline$flowlines
      reach <- shiny::isolate(input$reach)
      if(is.null(reach) || !reach %in% lines$reach_id)reach <- lines$reach_id[1]
      shiny::selectInput(session$ns("reach"), "Reach", choices=stats::setNames(as.character(lines$reach_id), as.character(lines$ReachName)),
          selected=reach)
    })
    output$status <- shiny::renderUI({job_revision();shiny::tagList(shiny::p(role="status",`aria-live`="polite",status()),
      if(opening() || !is.null(job)) shiny::tags$progress(
        style="width:100%",`aria-label`=status()))
    })
    load_review <- function(ctx,key,token,shared_key) {
      if(session_closed || !identical(token,load_generation) || !isTRUE(shiny::isolate(active())))return()
      on.exit(if(identical(token,load_generation))opening(FALSE),add=TRUE)
      tryCatch({
        shared <- if(is.function(upstream_inputs))shiny::isolate(upstream_inputs()) else NULL
        value <- if(!is.null(shared$value$saved) && identical(shared$key,shared_key))
          shared$value else load_flowline_points_review(store,ctx)
        if(session_closed || !identical(token,load_generation))return()
        if(is.null(value$saved) && is.null(ctx$processing_support))
          stop("Create and save Flowline Points before reviewing inundation.")
        reference_records(list());reach_levels(list());stop_seam_job();seam_result(NULL)
        stop_study_reference_job();layout_waiting_for_study<<-FALSE;study_reference_result(NULL);study_reference_status("")
        profile<-if(is.null(ctx$processing_support))list(reference_context_m=400,source_margin_m=200) else ctx$processing_support
        shiny::updateNumericInput(session,"study_reference_context",value=profile$reference_context_m)
        shiny::updateNumericInput(session,"study_source_margin",value=profile$source_margin_m)
        review(value);loaded <<- key;status("Choose a Stream and Reach.")
      },error=function(e){loaded <<- NULL;status(conditionMessage(e))})
    }
    shiny::observeEvent(list(context(), active(), revision(),
      if(is.function(upstream_inputs))upstream_inputs() else NULL), {
      if (!isTRUE(active())) {
        load_generation <<- load_generation+1L;opening(FALSE)
        if(!is.null(job) || is.null(layout())) {stop_job();loaded <<- NULL}
        return()
      }
      ctx <- context()
      if (is.null(ctx)) {
        stop_study_reference_job();layout_waiting_for_study<<-FALSE;study_reference_result(NULL);study_reference_status("")
        load_generation <<- load_generation+1L;opening(FALSE)
        stop_job(); rem(NULL); extents(NULL); layout(NULL); review(NULL); selected(NULL)
        reference_records(list());reach_levels(list());stop_seam_job();seam_result(NULL)
        loaded <<- NULL; status("Choose a saved Survey Event."); return()
      }
      key <- paste(ctx$path, ctx$group_path, revision(), sep="|")
      shared_key <- paste(ctx$path,ctx$group_path,shiny::isolate(revision()),sep="\r")
      shared <- if(is.function(upstream_inputs))upstream_inputs() else NULL
      same_points <- is.null(shared$value$saved) || !identical(shared$key,shared_key) ||
        identical(shared$value$saved$path,shiny::isolate(review())$saved$path)
      if (identical(key, loaded) && same_points) return()
      stop_study_reference_job();layout_waiting_for_study<<-FALSE;study_reference_result(NULL);study_reference_status("")
      stop_job(); rem(NULL); extents(NULL); layout(NULL); editing(NULL); review(NULL); selected(NULL)
      load_generation <<- load_generation+1L;token <- load_generation
      status("Opening saved Flowlines and Flowline Points...");opening(TRUE)
      # Yield a browser paint before validating saved inputs, as in Flowline Points.
      session$onFlushed(function() {
        if(session_closed)return()
        later::later(function() {
          if(!session_closed)shiny::withReactiveDomain(session,load_review(ctx,key,token,shared_key))
        },.05)
      },once=TRUE)
    }, ignoreNULL=FALSE,priority=30)
    shiny::observeEvent(list(input$stream, input$reach, review(),active()), {
      if(!isTRUE(active()))return()
      value <- review(); if (is.null(value) || is.null(input$stream) || is.null(input$reach)) return()
      if(is.null(value$saved)) {
        selected(NULL)
        status("Supported Flowlines are ready for Study reference support. Shared Flowline stationing is not required for that review; Reach XS layout still needs saved Flowline Points.")
        return()
      }
      if(!is.null(layout()) && !is.null(selected()) &&
          identical(as.character(selected()$line$reach_id),as.character(input$reach)))return()
      bundle <- value$bundle[[input$stream]]; if (is.null(bundle)) return()
      line <- bundle$flowline$flowlines[bundle$flowline$flowlines$reach_id == input$reach,,drop=FALSE]
      points <- flowline_rem_inputs(value,bundle,input$reach)
      if (nrow(line)!=1L || !nrow(points)) {
        stop_job(); rem(NULL); extents(NULL); layout(NULL); selected(NULL)
        status("Choose a Reach with saved Flowline Points."); return()
      }
      stop_job(); rem(NULL); extents(NULL); layout(NULL); editing(NULL); generation <<- generation+1L
      ctx <- context()
      saved <- tryCatch(if(is.function(store$cross_section_read))
        store$cross_section_read(ctx,value$saved,input$reach) else NULL,
        error=function(e){status(conditionMessage(e));NULL})
      saved_draft(saved)
      chosen_levels <- reach_levels()[[as.character(input$reach)]]
      if(is.null(chosen_levels))chosen_levels<-if(!is.null(saved))saved$settings else list(channel=103,floodplain=109)
      shiny::updateSliderInput(session,"channel",value=chosen_levels$channel)
      shiny::updateSliderInput(session,"floodplain",value=chosen_levels$floodplain)
      if(!is.null(saved)) {
        shiny::updateNumericInput(session,"spacing",value=saved$settings$spacing_m)
        shiny::updateNumericInput(session,"tangent_distance",value=saved$settings$tangent_distance_m)
        shiny::updateNumericInput(session,"smoothing",value=saved$settings$smoothing_refinements)
        shiny::updateNumericInput(session,"centerline_spacing",value=saved$settings$centerline_spacing_m)
        shiny::updateNumericInput(session,"overbank_angle",value=saved$settings$overbank_angle_limit_deg)
        shiny::updateCheckboxInput(session,"overbank_bends",value=saved$settings$allow_overbank_bends)
      }
      selected(list(line=line, points=points, dem=bundle$dem, key=generation,context=ctx,stream_id=input$stream,
        saved_points=value$saved,inputs=if(is.function(store$cross_section_inputs))
          store$cross_section_inputs(ctx,value$saved,input$reach) else NULL))
      if(is.function(store$cross_section_read) && is.function(store$cross_section_reopen) &&
          "reach_order" %in% names(bundle$flowline$flowlines)) {
        lines<-bundle$flowline$flowlines[order(bundle$flowline$flowlines$reach_order),,drop=FALSE]
        i<-match(input$reach,lines$reach_id);records<-reference_records()
        for(j in intersect(c(i-1L,i+1L),seq_len(nrow(lines)))) {
          id<-as.character(lines$reach_id[j])
          if(!is.null(records[[id]]) || !is.null(reach_levels()[[id]]))next
          adjacent<-tryCatch({
            draft<-store$cross_section_read(ctx,value$saved,id)
            if(is.null(draft))NULL else list(layout=store$cross_section_reopen(draft),settings=draft$settings)
          },error=function(e)NULL)
          if(is.null(adjacent))next
          settings<-adjacent$settings
          artifact <- if(is.function(store$cross_section_rem_request))
            cross_section_rem_artifact(store$cross_section_rem_request(ctx,value$saved,id)) else NULL
          if(!is.null(bundle$record$result$processing_support) && is.null(artifact$reference_path))next
          preparation <- channel_reference_preparation_request(artifact,ctx,bundle,lines[j,,drop=FALSE],
            settings$channel,settings$centerline_spacing_m,settings$smoothing_refinements)
          records[[id]]<-channel_reference_record(adjacent$layout,lines[j,,drop=FALSE],input$stream,
            settings$channel,settings$centerline_spacing_m,settings$smoothing_refinements,preparation)
        }
        if(!identical(records,reference_records()))reference_records(records)
      }
      request <- store$cross_section_rem_request(ctx,value$saved,input$reach)
      prepared <- cross_section_rem_artifact(request)
      if(!is.null(prepared)) {rem(prepared);status("Using the precomputed Reach REM.");return()}
      status("Precomputing the Reach REM for reuse...")
      job_key <<- generation; job_kind <<- "rem"
      watch_job(callr::r_bg(cross_section_rem_artifact,
        args=list(request=request,dem=bundle$dem,line=line,points=points),
      libpath=.libPaths(), supervise=TRUE, stdout=NULL, stderr=NULL))
    }, ignoreInit=TRUE)
    # Remember levels by Reach rather than carrying the previous Reach's sliders
    # into an unvisited Reach. Durable settings still belong to explicit drafts.
    shiny::observeEvent(list(input$channel,input$floodplain,input$centerline_spacing,input$smoothing), {
      s<-selected();if(is.null(s) || !identical(as.character(s$line$reach_id[1]),as.character(input$reach)))return()
      if(is.null(input$channel) || is.null(input$floodplain))return()
      choices<-reach_levels();choices[[as.character(input$reach)]]<-list(channel=input$channel,floodplain=input$floodplain)
      reach_levels(choices)
      records<-reference_records();r<-records[[as.character(input$reach)]]
      if(!is.null(r) && (!identical(r$channel_elevation,as.numeric(input$channel)) ||
          !identical(r$centerline_spacing_m,as.numeric(input$centerline_spacing)) ||
          !identical(r$smoothing_refinements,as.integer(input$smoothing)))) {
        records[[as.character(input$reach)]]<-NULL;reference_records(records)
      }
    },ignoreInit=TRUE)
    shiny::observeEvent(list(rem(),selected(),input$channel,input$centerline_spacing,input$smoothing), {
      artifact<-rem();s<-selected();value<-review()
      if(is.null(artifact$reference_path) || is.null(s) || is.null(value) ||
          length(input$channel)!=1L || !is.finite(input$channel) ||
          length(input$centerline_spacing)!=1L || !is.finite(input$centerline_spacing) || input$centerline_spacing<=0 ||
          length(input$smoothing)!=1L || !is.finite(input$smoothing) || input$smoothing<0 ||
          input$smoothing>10 || input$smoothing!=as.integer(input$smoothing))return()
      bundle<-value$bundle[[s$stream_id]]
      preparation<-channel_reference_preparation_request(artifact,s$context,bundle,s$line,
        input$channel,input$centerline_spacing,input$smoothing)
      record<-channel_reference_record(NULL,s$line,s$stream_id,input$channel,
        input$centerline_spacing,input$smoothing,preparation)
      records<-reference_records();id<-as.character(s$line$reach_id[1])
      if(!identical(records[[id]],record)) {records[[id]]<-record;reference_records(records)}
    },ignoreNULL=TRUE)
    shiny::observeEvent(layout(), {
      x<-layout();s<-selected()
      if(!is.null(rem()$reference_path))return()
      if(is.null(x$station_reference) || is.null(s$stream_id) || is.null(input$channel))return()
      record<-channel_reference_record(x,s$line,s$stream_id,input$channel,input$centerline_spacing,input$smoothing)
      records<-reference_records();id<-as.character(s$line$reach_id[1])
      if(!identical(records[[id]],record)) {records[[id]]<-record;reference_records(records)}
    },ignoreNULL=TRUE)
    shiny::observeEvent(list(reference_records(),selected(),active()), {
      stop_seam_job();seam_result(NULL);seam_status("")
      if(!isTRUE(active()))return()
      s<-selected();v<-review();if(is.null(s) || is.null(v))return()
      lines<-v$bundle[[s$stream_id]]$flowline$flowlines
      if(is.null(lines) || !"reach_order" %in% names(lines))return()
      requests<-tryCatch(channel_reference_connection_requests(reference_records(),lines,s$line$reach_id[1]),error=function(e)e)
      if(inherits(requests,"error")) {seam_status(conditionMessage(requests));return()}
      if(!length(requests)) {
        if(nrow(lines)>1L)seam_status("Review the adjacent Reach to preview their shared reference connection. Each Reach keeps its own REM levels.")
        return()
      }
      seam_status("Preparing the adjacent Reach reference connection preview...")
      seam_job<<-callr::r_bg(channel_reference_connections_job,
        args=list(requests=requests,prepare=channel_reference_preparation_job),
        libpath=.libPaths(),supervise=TRUE,stdout=NULL,stderr=NULL)
    },ignoreInit=TRUE)
    shiny::observe({
      reference_records();selected();active()
      if(is.null(seam_job))return()
      shiny::invalidateLater(200,session)
      if(seam_job$is_alive())return()
      result<-tryCatch(seam_job$get_result(),error=function(e)e);seam_job<<-NULL
      if(inherits(result,"error")) {seam_status(conditionMessage(result));return()}
      seam_result(result);seam_status("")
    })
    output$reference_connections<-shiny::renderUI({
      results<-seam_result();message<-seam_status()
      if(!length(results) && !nzchar(message))return(NULL)
      shiny::tags$details(open=TRUE,shiny::tags$summary("Reach reference connections"),
        if(nzchar(message))shiny::p(class="small",message),
        if(any(vapply(results,function(x)!is.null(x$result),logical(1))))shiny::tagList(
          shiny::selectInput(session$ns("connection_pair"),"Reach boundary",
            choices=stats::setNames(which(vapply(results,function(x)!is.null(x$result),logical(1))),
              vapply(Filter(function(x)!is.null(x$result),results),function(x)
                paste(x$downstream_name,"/",x$upstream_name),character(1)))),
          shiny::actionButton(session$ns("review_connection"),"Zoom to shared boundary",
            onclick=sprintf("document.getElementById('%s').scrollIntoView({block:'nearest'});",session$ns("map"))),
          shiny::actionButton(session$ns("return_to_reach"),"Show whole Reach",
            onclick=sprintf("document.getElementById('%s').scrollIntoView({block:'nearest'});",session$ns("map"))),
          shiny::p(class="small","Review continuity from the green downstream and orange upstream references through the magenta transition, inside the teal shared channel. The filled magenta point is the proposed ownership cut; the black ring is the saved Reach boundary. Check for hooks, gaps and an implausible cut location. This preview does not apply alignment. Save draft saves cross sections, not alignment approval.")),
        lapply(results,function(x) {
          label<-paste(x$downstream_name,"/",x$upstream_name)
          if(!is.null(x$error))return(shiny::p(class="small text-warning",paste0(label,": ",x$error)))
          supported <- !is.null(x$downstream$preparation_key) && !is.null(x$upstream$preparation_key)
          shiny::tagList(shiny::p(class="small",sprintf(
            "%s: channel levels %.1f / %.1f ft. %s A shared transition candidate joins the references with one ownership cut. Terrain/trend support and reference postprocessing remain unqualified; this does not change section stations or establish a Study Area frame.",
            label,x$downstream$channel_elevation,x$upstream$channel_elevation,
            if(supported) sprintf("References use terrain beyond Reach boundaries; %.2f m of connected Reach reference is retained, excluding processing context.",
              x$result$diagnostics$reconciled_length_m) else sprintf(
              "Original endpoint gap %.2f m. These older references use the local XS corridor. Enable processing overlap in Event Settings and rebuild upstream products for expanded reference support.",
              x$result$diagnostics$original_endpoint_gap_m))),
            if(supported)shiny::tags$details(shiny::tags$summary("Support details"),shiny::p(class="small",paste0("Expanded REM valid / requested cells: ",
              x$downstream$support_evidence$available_cells," / ",x$downstream$support_evidence$requested_cells,
              " and ",x$upstream$support_evidence$available_cells," / ",x$upstream$support_evidence$requested_cells,
              ". Missing coverage is retained explicitly."))))
        }))
    })
    levels <- shiny::debounce(shiny::reactive(list(channel=input$channel, floodplain=input$floodplain,
      spacing=input$spacing, tangent_distance=input$tangent_distance, smoothing=input$smoothing,centerline_spacing=input$centerline_spacing,
      overbank_angle=input$overbank_angle,overbank_bends=input$overbank_bends)), 400)
    start_study_reference<-function(retry_failed=FALSE) {
      value<-review()
      if(is.null(value) || (is.null(value$saved) && is.null(value$context$processing_support))) {
        study_reference_status("Open saved Flowlines and the required source inputs first.");return()
      }
      profile<-list(reference_context_m=as.numeric(input$study_reference_context),source_margin_m=as.numeric(input$study_source_margin))
      if(any(lengths(profile)!=1L) || any(!is.finite(unlist(profile))) || any(unlist(profile)<=0)) {
        study_reference_status("Set positive reference context and source margin distances.");return()
      }
      # Keep the expensive Study audit separate from a running native XS job.
      if(!is.null(job)) {study_reference_status("Wait for the current cross-section calculation to finish before checking Study support.");return()}
      stop_study_reference_job();stop_seam_job();study_reference_result(NULL)
      request<-tryCatch(channel_study_reference_request(value,store,profile,reference_records(),isTRUE(input$study_review_ties)),error=function(e)e)
      if(inherits(request,"error")) {study_reference_status(conditionMessage(request));return()}
      study_reference_status("Checking terrain coverage along all routes and at Study/Stream terminals...")
      study_reference_job<<-callr::r_bg(channel_study_reference_job,args=list(request=request,
        prepare_rem=cross_section_rem_artifact,prepare_reference=channel_reference_preparation_job,
        reference_request=channel_reference_preparation_request,
        prepare_sources=channel_reference_source_job,rem_store=study_cross_section_store,retry_failed=retry_failed),
        libpath=.libPaths(),supervise=TRUE,stdout="|",stderr=NULL)
      study_reference_revision(shiny::isolate(study_reference_revision())+1L)
    }
    shiny::observeEvent(input$check_study_reference,start_study_reference())
    shiny::observeEvent(input$retry_study_reference,start_study_reference(retry_failed=TRUE))
    shiny::observeEvent(list(input$study_reference_context,input$study_source_margin,input$study_review_ties), {
      if(is.null(study_reference_result()) && is.null(study_reference_job))return()
      stop_study_reference_job();study_reference_result(NULL)
      study_reference_status("The support proposal changed. Check it to update the review.")
      resume_layout()
    },ignoreInit=TRUE)
    shiny::observe({
      study_reference_revision()
      if(is.null(study_reference_job))return()
      shiny::invalidateLater(250,session)
      if(is.function(study_reference_job$read_output_lines)) {
        messages<-study_reference_job$read_output_lines()
        phases<-grep("^FGSTUDIO_STUDY_PHASE:",messages,value=TRUE)
        if(length(phases))study_reference_status(sub("^FGSTUDIO_STUDY_PHASE:","",utils::tail(phases,1L)))
      }
      if(study_reference_job$is_alive())return()
      result<-tryCatch(study_reference_job$get_result(),error=function(e)e);study_reference_job<<-NULL
      resume_layout()
      if(inherits(result,"error")) {study_reference_status(conditionMessage(result));return()}
      study_reference_result(result);study_reference_status("")
      study_reference_revision(shiny::isolate(study_reference_revision())+1L)
    })
    output$study_reference_result<-shiny::renderUI({
      x<-study_reference_result();message<-study_reference_status()
      shiny::tagList(if(nzchar(message))shiny::p(role="status",message),
        if(!is.null(study_reference_job))shiny::tags$progress(`aria-label`="Checking whole-Study support"),
        if(!is.null(x))shiny::tagList(
          shiny::p(if(isTRUE(x$reused))"Reopened the precomputed Study support review." else "Study support review completed."),
          if(identical(x$status,"REFERENCE_TOPOLOGY_UNAVAILABLE"))
            shiny::actionButton(session$ns("retry_study_reference"),"Retry failed reference preparation"),
          if(isTRUE(x$coverage_reused))shiny::p("Reused the unchanged whole-route coverage inspection while retrying reference preparation."),
          shiny::p(sprintf("Inspected reference context %.0f m plus additional source margin %.0f m.",
            x$profile$reference_context_m,x$profile$source_margin_m)),
          shiny::actionButton(session$ns("show_study_reference"),"Show whole Study reference",
            onclick=sprintf("document.getElementById('%s').scrollIntoView({block:'nearest'});",session$ns("map"))),
          if(length(x$point_support))shiny::p(sprintf(
            "%d non-finite context samples are retained as exclusions outside the conservative executed REM dependency. Missing required samples remain errors; no elevations were filled.",
            sum(vapply(x$point_support,function(p)p$excluded_nonfinite_fringe_points,numeric(1))))),
          shiny::p(if(!isTRUE(x$event_profile_matches))paste(
            "The saved Event does not use this overlap profile. Use matching overlap settings in Survey Events",
            "and rebuild the source DEM, Hydro, Flowlines and Points before deriving the expanded Study reference.",
            "Coverage gaps below identify missing requested terrain; they are not proof of a missing owned channel.",
            "This inspection does not revise those inputs.") else if(!is.null(x$topology_error))
            if(!is.null(x$reference_failures))paste(nrow(x$reference_failures),
              "Reach preparations could not complete. Review the issues table and mapped channel/Flowline evidence. Coverage evidence is retained below.") else
              paste("Study topology candidate unavailable:",x$topology_error,"Coverage evidence is retained below.") else
              "A connected topology candidate is mapped. All incident endpoints are exact and owned lengths are counted once. REM support, reference postprocessing and frame acceptance still require qualification."),
          if(length(x$reach_evidence) || length(x$topology$junctions))
            channel_reference_review_ui(session$ns("connections")),
          shiny::tags$details(shiny::tags$summary("Whole-route terrain coverage"),
            shiny::tableOutput(session$ns("study_reference_coverage"))),
          if(length(x$transition_review_evidence))shiny::tagList(
            shiny::p(class="text-warning","Equal-cost seam transitions require human review. Both contained alternatives are retained; a displayed candidate is not an approved route choice."),
            shiny::selectInput(session$ns("study_reference_transition"),"Seam alternatives",
              choices=stats::setNames(names(x$transition_review_evidence),vapply(x$transition_review_evidence,
                function(g)paste(g$stream_name,g$downstream_reach,"/",g$upstream_reach),character(1)))),
            shiny::actionButton(session$ns("review_study_transition"),"Zoom to seam alternatives",
              onclick=sprintf("document.getElementById('%s').scrollIntoView({block:'nearest'});",session$ns("map")))),
          if(length(x$guide_review_evidence))shiny::tagList(
            shiny::p("The candidate uses one connected channel containing both construction endpoints and a complete reference spanning the owned interval. Red Study reference guides show permitted Flowline excursions outside that channel. Review them; no channel levels or source drawings were changed."),
            shiny::tableOutput(session$ns("study_reference_guides")),
            shiny::selectInput(session$ns("study_reference_guide"),"Flowline/channel example",
              choices=stats::setNames(names(x$guide_review_evidence),vapply(x$guide_review_evidence,
                function(g)paste(g$stream_name,g$reach_name),character(1))),
              selected=names(x$guide_review_evidence)[which.max(vapply(x$guide_review_evidence,`[[`,numeric(1),"outside_length_m"))]),
            shiny::actionButton(session$ns("review_study_guide"),"Zoom to guide example",
              onclick=sprintf("document.getElementById('%s').scrollIntoView({block:'nearest'});",session$ns("map"))),
            shiny::p(class="small","Zoom shows the longest outside segment for the selected Reach. Black is the Flowline guide, red marks its excursion, and teal outlines the selected channel.")),
          if(!is.null(x$reference_failures))shiny::tableOutput(session$ns("study_reference_failures")),
          if(!is.null(x$core_support))shiny::tagList(
            shiny::p("Retained reference cells are inspected separately from the requested buffers. Complete focal neighborhoods are evidence for the executed REM recipe; these counts do not accept reference postprocessing or a Study frame."),
            shiny::tableOutput(session$ns("study_reference_core"))),
          if(!is.null(x$topology))shiny::tagList(
            shiny::p("Connected reference ownership uses new physical-metre lengths and outlet offsets. Discarded downstream context includes parent tails and local junction reconstruction; it was not all owned length. Owned length change compares the assembled pre-junction reference with the final reference. Original Flowline stations are unchanged."),
            shiny::tableOutput(session$ns("study_reference_ownership"))),
          shiny::tableOutput(session$ns("study_reference_terminals"))))
    })
    output$study_reference_failures<-shiny::renderTable({
      x<-study_reference_result();if(is.null(x$reference_failures))return(NULL)
      table<-x$reference_failures[,c("stream_name","reach_name","error")]
      names(table)<-c("Stream","Reach","Reference preparation issue");table
    },striped=TRUE,bordered=TRUE)
    output$study_reference_guides<-shiny::renderTable({
      x<-study_reference_result();if(!length(x$guide_review_evidence))return(NULL)
      do.call(rbind,lapply(x$guide_review_evidence,function(g)data.frame(
        Stream=g$stream_name,Reach=g$reach_name,`Flowline outside channel (m)`=round(g$outside_length_m,4),check.names=FALSE)))
    },striped=TRUE,bordered=TRUE)
    output$study_reference_core<-shiny::renderTable({
      x<-study_reference_result();if(is.null(x$core_support))return(NULL)
      table<-x$core_support[,c("stream_name","reach_name","stage","retained_cells","missing_terrain_cells",
        "missing_rem_cells","complete_neighborhood_cells","incomplete_or_missing_neighborhood_cells")]
      names(table)<-c("Stream","Reach","Reference stage","Retained cells","Missing terrain","Missing REM",
        "Complete focal support","Incomplete or missing focal support")
      table
    },digits=0,rownames=FALSE)
    output$study_reference_ownership<-shiny::renderTable({
      x<-study_reference_result();if(is.null(x$topology))return(NULL)
      table<-x$topology$measures
      labels<-stats::setNames(x$coverage$stream_name,x$coverage$stream_id)
      table$stream<-unname(labels[table$stream_id]);table$parent<-unname(labels[table$downstream_stream_id])
      table$parent[is.na(table$downstream_stream_id)]<-"Study outlet"
      table$shortening<-vapply(table$stream_id,function(id) {
        junction<-x$topology$junctions[[id]]
        if(is.null(junction))0 else junction$diagnostics$removed_tributary_tail_m
      },numeric(1))
      table$owned_change<-vapply(seq_len(nrow(table)),function(i) {
        original<-x$reach_evidence[[table$stream_id[i]]]$reference
        if(is.null(original))return(NA_real_)
        table$length_m[i]-as.numeric(units::set_units(sf::st_length(original),"m"))
      },numeric(1))
      table<-table[,c("stream","parent","length_m","mouth_offset_m","shortening","owned_change")]
      names(table)<-c("Stream","Parent","Connected length (m)","Outlet offset (m)","Discarded downstream context (m)","Owned length change (m)")
      table
    },digits=2,rownames=FALSE)
    output$study_reference_coverage<-shiny::renderTable({
      x<-study_reference_result();if(is.null(x))return(NULL)
      rows<-x$coverage$domain%in%c("reference","source")
      table<-x$coverage[rows,c("stream_name","domain","requested_cells","valid_cells","missing_cells")]
      table$domain<-tools::toTitleCase(table$domain)
      names(table)<-c("Stream","Domain","Requested cells","Valid terrain cells","Missing terrain cells")
      table
    },digits=0,rownames=FALSE)
    output$study_reference_terminals<-shiny::renderTable({
      x<-study_reference_result();if(is.null(x))return(NULL)
      table<-sf::st_drop_geometry(x$terminals)[,c("stream_name","end","available_route_context_m","requested_context_m","route_context_status")]
      table$end<-tools::toTitleCase(table$end)
      table$available_route_context_m<-pmax(0,table$available_route_context_m)
      table$route_context_status<-ifelse(table$route_context_status=="SHORT_ROUTE_CONTEXT","Less than proposed context","Proposed context present")
      names(table)<-c("Stream","End","Available route context (m)","Inspected context (m)","Route context")
      table
    },digits=1,rownames=FALSE)
    shiny::observeEvent(list(input$channel,input$floodplain,input$spacing,input$tangent_distance,input$smoothing,input$centerline_spacing,input$overbank_angle,input$overbank_bends), {
      if(identical(job_kind,"extent")) stop_job()
      extents(NULL); layout(NULL); editing(NULL)
    },priority=10)
    shiny::observeEvent(list(levels(), rem(),layout_resume()), {
      if(!shiny::isolate(isTRUE(active())))return()
      if(!is.null(study_reference_job)) {layout_waiting_for_study<<-TRUE;status("Study support is being checked; section changes will be prepared afterwards.");return()}
      x <- rem(); s <- selected(); v <- levels()
      if (is.null(x) || is.null(s) || is.null(v$channel) || is.null(v$floodplain)) return()
      if (!is.finite(v$channel) || !is.finite(v$floodplain) || v$channel>=v$floodplain) {
        stop_job(); extents(NULL); layout(NULL); status("Set the floodplain elevation above the channel elevation."); return()
      }
      if (is.null(v$spacing) || !is.finite(v$spacing) || v$spacing<=0 ||
          is.null(v$tangent_distance) || !is.finite(v$tangent_distance) || v$tangent_distance<=0 ||
          is.null(v$smoothing) || !is.finite(v$smoothing) || v$smoothing<0 || v$smoothing>10 || v$smoothing!=as.integer(v$smoothing) ||
          is.null(v$centerline_spacing) || !is.finite(v$centerline_spacing) || v$centerline_spacing<=0 ||
          is.null(v$overbank_angle) || !is.finite(v$overbank_angle) || v$overbank_angle<0 || v$overbank_angle>60 ||
          is.null(v$overbank_bends)) {
        stop_job(); layout(NULL); status("Set positive distances, 0 to 10 smoothing passes and 0 to 60 degrees of floodplain leg rotation."); return()
      }
      stop_job(); extents(NULL); layout(NULL); editing(NULL); status("Opening cross sections and map...")
      current_settings <- list(channel=as.numeric(v$channel),floodplain=as.numeric(v$floodplain),
        spacing_m=as.numeric(v$spacing),tangent_distance_m=as.numeric(v$tangent_distance),
        smoothing_refinements=as.integer(v$smoothing),centerline_spacing_m=as.numeric(v$centerline_spacing),
        overbank_angle_limit_deg=as.numeric(v$overbank_angle),allow_overbank_bends=isTRUE(v$overbank_bends))
      previous <- saved_draft()
      if((is.null(previous) || !identical(previous$settings,current_settings)) && is.function(store$cross_section_read)) {
        previous <- tryCatch(store$cross_section_read(s$context,s$saved_points,s$line$reach_id[1],current_settings),
          error=function(e)e)
        if(inherits(previous,"error")) {status(conditionMessage(previous));return()}
        if(!is.null(previous))saved_draft(previous)
      }
      if(!is.null(previous) && identical(previous$settings,current_settings)) {
        restored<-store$cross_section_reopen(previous)
        extents(restored$footprints);layout(restored)
        status("Saved draft and precomputed REM reopened; no layout recomputation needed.");return()
      }
      request <- cross_section_candidate_request(x,s,current_settings)
      generated <- tryCatch(cross_section_candidate_job(request),error=function(e)e)
      if(inherits(generated,"error")) {status(conditionMessage(generated));return()}
      if(!is.null(generated)) {
        extents(generated$footprints);layout(cross_section_session_candidates(generated$layout))
        status("Precomputed candidates reopened; no layout recomputation needed. These are generated previews, not a saved draft.");return()
      }
      job_kind <<- "extent"; job_key <<- list(s$key, v$channel, v$floodplain,v$spacing,v$tangent_distance,v$smoothing,v$centerline_spacing,v$overbank_angle,v$overbank_bends)
      status("Calculating inundation and section candidates...")
      watch_job(callr::r_bg(cross_section_candidate_job,
        args=list(request=request,compute=cross_section_layout_job),
        libpath=.libPaths(),supervise=TRUE,stdout="|",stderr=NULL))
    }, ignoreInit=TRUE)
    shiny::observe({
      job_revision() # Every replacement wakes polling, even when its status text is unchanged.
      if(is.null(job))return()
      shiny::invalidateLater(200, session)
      if(identical(job_kind,"extent") && is.function(job$read_output_lines)) {
        messages <- tryCatch(job$read_output_lines(),error=function(e)character())
        phases <- grep("^FGSTUDIO_PHASE:",messages,value=TRUE)
        if(length(phases))status(sub("^FGSTUDIO_PHASE:","",utils::tail(phases,1L)))
      }
      if (job$is_alive()) return()
      kind <- job_kind; key <- job_key
      result <- tryCatch(job$get_result(), error=function(e) e); job <<- NULL; job_kind <<- NULL
      if (inherits(result,"error")) { status(paste("Unable to prepare inundation:",conditionMessage(result))); return() }
      s <- selected(); if (is.null(s)) return()
      if (identical(kind,"rem") && identical(key,s$key)) { rem(result); status("REM ready; opening cross sections...") }
      if (identical(kind,"extent") && identical(key,list(s$key,input$channel,input$floodplain,input$spacing,input$tangent_distance,input$smoothing,input$centerline_spacing,input$overbank_angle,input$overbank_bends))) {
        restored <- saved_draft()
        current_settings <- list(channel=as.numeric(input$channel),floodplain=as.numeric(input$floodplain),
          spacing_m=as.numeric(input$spacing),tangent_distance_m=as.numeric(input$tangent_distance),smoothing_refinements=as.integer(input$smoothing),centerline_spacing_m=as.numeric(input$centerline_spacing),overbank_angle_limit_deg=as.numeric(input$overbank_angle),allow_overbank_bends=isTRUE(input$overbank_bends))
        if(!is.null(restored) && identical(restored$settings,current_settings)) {
          result$layout <- store$cross_section_reopen(restored)
          result$layout_error <- NULL
        } else if(!is.null(result$layout)) {
          result$layout<-cross_section_session_candidates(result$layout)
        }
        extents(result$footprints); layout(result$layout)
        status(if(!is.null(restored) && identical(restored$settings,current_settings))
          "Saved draft reopened for these inputs. Conflicts and coverage still require review." else if(is.null(result$layout_error))
          if(isTRUE(result$reused))"Precomputed candidates reopened; no layout recomputation needed. These are generated previews, not a saved draft." else
          "Candidates ready. Review inferred directions, conflicts and floodplain coverage before use." else
          paste("Inundation ready. Layout unavailable:",result$layout_error))
      }
    })
    output$map <- leaflet::renderLeaflet({
      x <- rem(); s <- selected(); if (is.null(x) || is.null(s)) return(
        fg_leaflet(prefer_canvas=FALSE) |> leaflet::addProviderTiles("Esri.WorldImagery") |>
          leaflet::addLayersControl(overlayGroups=c("Study reference inputs","Study reference guides",
            "Study reference issues","Study reference candidate","Study reference junctions",
            "Study junction evidence","Study Reach boundaries","Study seam alternatives","Study cut controls")))
      raster <- terra::rast(x$display); limits <- x$limits
      pal <- leaflet::colorNumeric(terrain_palette(), domain=limits, na.color="transparent")
      line <- sf::st_transform(s$line,4326); b <- sf::st_bbox(line)
      # SVG avoids stale Canvas redraw callbacks when Reach maps are replaced.
      fg_leaflet(prefer_canvas=FALSE) |> leaflet::addProviderTiles("Esri.WorldImagery") |>
        leaflet::addRasterImage(raster, colors=pal, project=FALSE, opacity=.8, maxBytes=12*1024^2, group="REM") |>
        leaflet::addPolylines(data=line,color="black",weight=3,group="Flowline") |>
        leaflet::addLegend(pal=pal,values=limits,title="REM elevation (ft)",position="bottomright") |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),
          unname(b[["xmax"]]),unname(b[["ymax"]])) |>
        leaflet::addLayersControl(overlayGroups=c("REM","Flowline","Station reference","Reference stations","Reference connections","Shared reference boundaries","Shared channel evidence","Neighbor references","Study reference inputs","Study reference issues","Study reference guides","Study reference candidate","Study reference junctions","Study junction evidence","Study Reach boundaries","Study seam alternatives","Study cut controls","Channel","Channel before cleanup","Removed channel arms","Channel cleanup reference","Floodplain","Left floodplain","Right floodplain","Centerlines","Raw centerlines","Polygon skeletons","Candidates","Section numbers","Direction review points","Ordering boundaries","Ordered boundary targets")) |>
        leaflet::hideGroup(c("Channel before cleanup","Removed channel arms","Channel cleanup reference","Raw centerlines","Polygon skeletons","Direction review points","Ordering boundaries","Ordered boundary targets"))
    })
    shiny::observeEvent(study_reference_result(), {
      x<-study_reference_result();proxy<-leaflet::leafletProxy("map",session)
      proxy<-leaflet::removeControl(proxy,"study_reference_legend")
      proxy<-leaflet::clearGroup(proxy,"Study reference candidate") |> leaflet::clearGroup("Study reference junctions") |>
        leaflet::clearGroup("Study Reach boundaries") |> leaflet::clearGroup("Study reference inputs") |>
        leaflet::clearGroup("Study junction evidence")
      available<-lapply(x$reach_evidence,`[[`,"reference")
      if(!length(available))available<-unlist(x$prepared_references,recursive=FALSE)
      proxy<-leaflet::clearGroup(proxy,"Study reference issues") |> leaflet::clearGroup("Study reference guides")
      proxy<-leaflet::clearGroup(proxy,"Study seam alternatives")
      proxy<-leaflet::clearGroup(proxy,"Study cut controls")
      for(issue in x$transition_review_evidence) {
        proxy<-leaflet::addPolygons(proxy,data=sf::st_transform(issue$shared_channel,4326),
          group="Study seam alternatives",color="#158093",weight=1,fillOpacity=.08)
        proxy<-leaflet::addPolylines(proxy,data=sf::st_transform(issue$alternatives,4326),
          group="Study seam alternatives",color=rep(c("#e48010","#8833bb"),length.out=nrow(issue$alternatives)),
          weight=4,label=paste(issue$stream_name,issue$downstream_reach,"/",issue$upstream_reach,
            "equal-cost alternative",issue$alternatives$alternative))
      }
      for(issue in c(x$failed_reference_evidence,x$guide_review_evidence)) {
        group<-if(isTRUE(issue$permitted))"Study reference guides" else "Study reference issues"
        label<-paste(issue$stream_name,issue$reach_name,"channel at the selected REM level")
        proxy<-leaflet::addPolylines(proxy,data=sf::st_transform(issue$owned_flowline,4326),
          group=group,color="#323d4e",weight=2,label=paste(issue$stream_name,issue$reach_name,"Flowline guide"))
        if(nrow(issue$channel))proxy<-leaflet::addPolygons(proxy,data=sf::st_transform(issue$channel,4326),
          group=group,color="#158093",weight=1,fillOpacity=.08,label=label)
        outside<-issue$uncovered_flowline[!sf::st_is_empty(issue$uncovered_flowline),,drop=FALSE]
        if(nrow(outside))proxy<-leaflet::addPolylines(proxy,data=sf::st_transform(outside,4326),
          group=group,color="#d03220",weight=5,
          label=paste(issue$stream_name,issue$reach_name,"Flowline outside selected channel"))
      }
      for(id in names(available))proxy<-leaflet::addPolylines(proxy,
        data=sf::st_transform(available[[id]],4326),group="Study reference inputs",
        color="#777777",weight=2,dashArray="4 4",label="Reference before Stream junction reconciliation")
      to_fit<-c(available,lapply(x$failed_reference_evidence,`[[`,"owned_flowline"),
        lapply(x$transition_review_evidence,`[[`,"shared_channel"))
      if(is.null(rem()) && length(to_fit)) {
        geometry<-do.call(c,lapply(to_fit,sf::st_geometry))
        b<-sf::st_bbox(sf::st_transform(geometry,4326))
        proxy<-leaflet::fitBounds(proxy,unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
      }
      if(is.null(x$topology))return()
      for(id in names(x$topology$references))proxy<-leaflet::addPolylines(proxy,
        data=sf::st_transform(x$topology$references[[id]],4326),group="Study reference candidate",color="#a020f0",weight=4)
      for(junction in x$topology$junctions)proxy<-leaflet::addCircleMarkers(proxy,
        data=sf::st_transform(junction$junction,4326),group="Study reference junctions",radius=5,color="#a020f0")
      for(junction in x$topology$junctions)proxy<-leaflet::addPolygons(proxy,
        data=sf::st_transform(junction$shared_channel,4326),group="Study junction evidence",
        weight=1,color="#a020f0",fillOpacity=.1,label="Shared channel evidence at the junction")
      for(owned in x$reach_ownership)if(nrow(owned$boundaries)) {
        proxy<-leaflet::addCircleMarkers(proxy,data=sf::st_transform(owned$source_boundaries,4326),
          group="Study cut controls",radius=5,color="#444444",fill=FALSE,label="Original construction Reach boundary")
        proxy<-leaflet::addCircleMarkers(proxy,data=sf::st_transform(owned$control_boundaries,4326),
          group="Study cut controls",radius=3,color="#b47500",label="Pre-junction canonical Reach cut")
        proxy<-leaflet::addCircleMarkers(proxy,
        data=sf::st_transform(owned$boundaries,4326),group="Study Reach boundaries",radius=4,
        color="#2070d0",fill=FALSE,label="Reach cut on the final connected reference: review candidate",
        popup=sprintf("Construction boundary to final cut: %.2f m. Pre-junction cut to final cut: %.2f m. Review candidate.",
          owned$boundaries$projection_distance_m,owned$boundaries$control_projection_distance_m))
      }
      proxy |> leaflet::hideGroup(c("Study reference inputs","Study reference guides","Study seam alternatives","Study cut controls")) |>
        leaflet::addControl("<b>Study reference review candidate</b><br>Purple: connected Stream references<br>Blue rings: final Reach cuts<br>Equal-cost alternatives remain flagged for review.",
          position="bottomleft",layerId="study_reference_legend")
    },ignoreNULL=FALSE)
    shiny::observeEvent(input$review_study_guide,{
      issue<-study_reference_result()$guide_review_evidence[[input$study_reference_guide]]
      if(is.null(issue))return()
      parts<-suppressWarnings(sf::st_cast(sf::st_geometry(issue$uncovered_flowline),"LINESTRING"))
      if(!length(parts))return()
      example<-parts[which.max(as.numeric(sf::st_length(parts)))]
      b<-sf::st_bbox(sf::st_transform(sf::st_buffer(example,units::set_units(30,"m")),4326))
      leaflet::leafletProxy("map",session) |> leaflet::hideGroup(c("Study seam alternatives","Study reference candidate")) |>
        leaflet::showGroup("Study reference guides") |>
        leaflet::removeControl("study_reference_legend") |>
        leaflet::addControl("<b>Flowline / channel review</b><br>Black: Flowline guide; red: outside channel<br>Teal: selected channel boundary<br>Continuous channel span is the review candidate.",
          position="bottomleft",layerId="study_reference_legend") |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
    })
    shiny::observeEvent(input$review_study_transition,{
      issue<-study_reference_result()$transition_review_evidence[[input$study_reference_transition]]
      if(is.null(issue))return()
      a<-sf::st_geometry(issue$alternatives)
      delta<-if(length(a)>1L)suppressWarnings(sf::st_sym_difference(a[1],a[2])) else a
      if(all(sf::st_is_empty(delta)))delta<-a
      b<-sf::st_bbox(sf::st_transform(sf::st_buffer(delta,units::set_units(10,"m")),4326))
      leaflet::leafletProxy("map",session) |> leaflet::hideGroup(c("Study reference inputs","Study reference guides","Study reference candidate")) |>
        leaflet::showGroup("Study seam alternatives") |>
        leaflet::removeControl("study_reference_legend") |>
        leaflet::addControl("<b>Equal-cost seam alternatives</b><br>Orange and purple: retained alternatives<br>Both require human review; neither is approved.",
          position="bottomleft",layerId="study_reference_legend") |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
    })
    shiny::observeEvent(input$show_study_reference,{
      x<-study_reference_result();if(is.null(x))return()
      refs<-if(!is.null(x$topology))x$topology$references else unlist(x$prepared_references,recursive=FALSE)
      if(!length(refs))return()
      b<-sf::st_bbox(sf::st_transform(do.call(c,lapply(refs,sf::st_geometry)),4326))
      leaflet::leafletProxy("map",session) |> leaflet::hideGroup(c("Study reference inputs","Study reference guides","Study seam alternatives")) |>
        leaflet::showGroup("Study reference candidate") |>
        leaflet::removeControl("study_reference_legend") |>
        leaflet::addControl("<b>Study reference review candidate</b><br>Purple: connected Stream references<br>Blue rings: final Reach cuts<br>Equal-cost alternatives remain flagged for review.",
          position="bottomleft",layerId="study_reference_legend") |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
    })
    shiny::observeEvent(extents(), {
      x <- extents(); proxy <- leaflet::leafletProxy("map",session)
      proxy <- leaflet::clearGroup(proxy,"Channel") |> leaflet::clearGroup("Floodplain")
      if (is.null(x)) return()
      proxy |> leaflet::addPolygons(data=sf::st_transform(x$floodplain_outer,4326), group="Floodplain",color="forestgreen",weight=2,fillOpacity=.08) |>
        leaflet::addPolygons(data=sf::st_transform(x$channel_outer,4326),group="Channel",color="navy",weight=2,fillOpacity=.15)
    }, ignoreNULL=FALSE)
    shiny::observeEvent(list(seam_result(),rem()), {
      proxy<-leaflet::leafletProxy("map",session=session) |>
        leaflet::clearGroup("Reference connections") |>
        leaflet::clearGroup("Shared reference boundaries") |>
        leaflet::clearGroup("Shared channel evidence") |>
        leaflet::clearGroup("Neighbor references")
      for(x in seam_result()) {
        if(is.null(x$result))next
        label<-paste(x$downstream_name,"/",x$upstream_name,"reference connection candidate")
        proxy<-proxy |>
          leaflet::addPolylines(data=sf::st_transform(x$result$original,4326),group="Neighbor references",
            color=rep(c("#1b9e77","#d95f02"),length.out=nrow(x$result$original)),weight=3,dashArray="4 4",label=label) |>
          leaflet::addPolygons(data=sf::st_transform(x$result$overlap,4326),group="Shared channel evidence",
            color="#00a6a6",weight=2,fillOpacity=.15,label="Shared Reach channel evidence") |>
          leaflet::addPolylines(data=sf::st_transform(x$result$transition,4326),group="Reference connections",
            color="#e7298a",weight=5,label=label) |>
          leaflet::addCircleMarkers(data=sf::st_transform(x$result$boundary,4326),group="Shared reference boundaries",
            color="#e7298a",fillOpacity=1,radius=6,label="Shared ownership cut: review candidate",
            popup=sprintf("Shared cut projected %.2f m from the saved Reach boundary. Original boundary is unchanged. Computational support remains unqualified.",
              x$result$diagnostics$boundary_projection_distance_m)) |>
          leaflet::addCircleMarkers(data=sf::st_transform(x$result$source_boundary,4326),group="Shared reference boundaries",
            color="black",fill=FALSE,radius=5,label="Saved Reach boundary: unchanged")
      }
    },ignoreNULL=FALSE)
    shiny::observeEvent(input$review_connection, {
      index<-suppressWarnings(as.integer(input$connection_pair))
      results<-seam_result()
      if(length(index)!=1L || is.na(index) || index<1L || index>length(results))return()
      x<-results[[index]]$result
      if(is.null(x))return()
      b<-sf::st_bbox(sf::st_transform(sf::st_buffer(sf::st_union(
        sf::st_geometry(x$transition),sf::st_geometry(x$source_boundary)),units::set_units(30,"m")),4326))
      leaflet::leafletProxy("map",session) |>
        leaflet::hideGroup(c("Candidates","Section numbers","Station reference","Reference stations","Channel","Floodplain","Left floodplain","Right floodplain")) |>
        leaflet::showGroup(c("Reference connections","Shared reference boundaries","Shared channel evidence","Neighbor references")) |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
    })
    shiny::observeEvent(input$return_to_reach, {
      s<-selected();if(is.null(s))return()
      b<-sf::st_bbox(sf::st_transform(s$line,4326))
      leaflet::leafletProxy("map",session) |>
        leaflet::showGroup(c("Candidates","Section numbers","Station reference","Channel","Floodplain","Left floodplain","Right floodplain")) |>
        leaflet::fitBounds(unname(b[["xmin"]]),unname(b[["ymin"]]),unname(b[["xmax"]]),unname(b[["ymax"]]))
    })
    output$editor <- shiny::renderUI({
      x <- layout(); if(is.null(x)) return(NULL)
      sections <- x$sections
      selected_row <- match(input$section,sections$candidate_id)
      if(!length(selected_row) || is.na(selected_row))selected_row <- 1L
      labels <- if(nrow(sections))cross_section_vertex_labels(sections[selected_row,]) else character()
      shiny::tagList(
        if(!is.null(x$station_reference)) shiny::p(class="small fw-semibold",
          sprintf("RAS-style / REM-threshold channel centerline / Reach-local distances: %.1f\u2013%.1f m. Bankfull interpretation is unverified; Study Area calibration is not applied.",
            min(sections$distance_m),max(sections$distance_m))),
        if("reference_position_status" %in% names(sections) && any(sections$reference_position_status=="REVIEW_REQUIRED"))
          shiny::p(class="text-warning","Edited channel segments no longer cross their original reference stations. Retained layout distances need position review."),
        if(!is.null(x$channel_branches)) shiny::p(class="small",sprintf(
          "Channel preparation: %d off-mainstem channel lobes removed using the polygon channel centerline. Raw channel, removed arms and the cleanup reference are available in Layers.",
          sum(x$channel_branches$removed))),
        if("left_geodesic_direction" %in% names(sections)) shiny::p(class="small",sprintf(
          "Bend handling: %d contained geodesic direction matches; %d overbank legs selected through group rerouting. Banks remain fixed; tight-bend groups consider outer endpoint spacing and route shape together.",
          sum(sections$left_geodesic_direction)+sum(sections$right_geodesic_direction),
          sum(sections$left_group_routed)+sum(sections$right_group_routed))),
        if("outer_chord_oriented" %in% names(sections) && any(!sections$outer_chord_oriented & sections$channel_oriented))
          shiny::p(class="small",sprintf("%d curved sections have endpoint chords that turn relative to local channel direction; their channel banks remain left to right. This chord diagnostic is separate from bank order and intersections.",
            sum(!sections$outer_chord_oriented & sections$channel_oriented))),
        if(!is.null(x$region_diagnostics)) shiny::p(sprintf(
          "%d polygon components; %d centerlines unavailable; %d smoothing proposals rejected to keep paths inside their polygons.",
          nrow(x$region_diagnostics),sum(!x$region_diagnostics$centerline_available),sum(x$region_diagnostics$smoothing_rejected))),
        shiny::p(sprintf("%d candidates; %d missing channel crossings; %d sections in conflict; %d incomplete floodplain legs; %d sides with no mapped floodplain width at the bank.",
          nrow(sections),nrow(x$failures),sum(sections$conflict),
          sum(!sections$left_supported & sections$left_leg_status!="no_floodplain")+
            sum(!sections$right_supported & sections$right_leg_status!="no_floodplain"),
          sum(sections$left_leg_status=="no_floodplain")+sum(sections$right_leg_status=="no_floodplain"))),
        shiny::p(class="small",sprintf("Cross sections: %d channel only; %d with one overbank; %d with both overbanks. Each contains a channel XS segment and optional LOB/ROB XS segments. Absent mapped overbanks are valid; failed segments and data coverage still require review.",
          sum(sections$section_parts=="channel_only"),
          sum(sections$section_parts %in% c("channel_left_overbank","channel_right_overbank")),
          sum(sections$section_parts=="channel_both_overbanks"))),
        shiny::p(class="small",sprintf("Direction evidence: %d shortened tangent windows; %d raw-centerline measurements; %d floodplain legs rotated from their centerline normal. These are separate from missing geometry. Rotations are limited to %.0f degrees and retain full floodplain coverage; remaining conflicts need correction.",
          sum(sections$channel_short_tangent)+sum(sections$left_short_tangent)+sum(sections$right_short_tangent),
          sum(sections$channel_raw_centerline)+sum(sections$left_raw_centerline)+sum(sections$right_raw_centerline),
          sum(abs(sections$left_rotation_deg)>1e-6,na.rm=TRUE)+sum(abs(sections$right_rotation_deg)>1e-6,na.rm=TRUE),
          x$parameters$overbank_angle_limit_deg)),
        shiny::p(class="small",sprintf("%d floodplain direction matches adjusted to stay inside their polygon instead of jumping across a channel indentation.",
          sum(sections$left_visibility_adjusted)+sum(sections$right_visibility_adjusted))),
        shiny::p(class="small",sprintf("Conflicts: %d sections with channel contacts; %d floodplain legs with contacts. %d added floodplain vertices. Channel segments prefer perpendicular; outer boundary targets follow section order.",
          sum(sections$channel_conflict),sum(sections$left_conflict)+sum(sections$right_conflict),
          sum(sections$left_bend_count)+sum(sections$right_bend_count))),
        shiny::p(class="small",sprintf("Channel deconfliction: %d segments rotated; %d exceed the %.0f-degree review threshold. Channel contact and bank-order windows, including sections with overbanks, use ordered, nonintersecting full-width segments within a %.0f-degree search bound. These provisional angles require hydraulic review.",
          sum(sections$channel_rotated),sum(sections$channel_skewed),
          x$parameters$channel_rotation_review_deg,x$parameters$angle_limit_deg)),
        shiny::p(class="small",sprintf("Floodplain boundary-order conflicts: %d sections; channel-bank order needs review at %d sections. Ordered boundary targets and Ordering boundaries are available in Layers; targets show final positions after bend planning.",
          sum(sections$left_order_conflict | sections$right_order_conflict),sum(sections$channel_order_review))),
        shiny::tags$details(shiny::tags$summary("Optional manual correction"),
        shiny::selectInput(session$ns("section"),"Section to correct",
          choices=stats::setNames(sections$candidate_id,paste("Section",sections$Seq)),
          selected=shiny::isolate(input$section)),
        shiny::selectInput(session$ns("vertex"),"Vertex to move",choices=stats::setNames(seq_along(labels),labels),
          selected=shiny::isolate(input$vertex)),
        shiny::actionButton(session$ns("move"),"Move vertex on map"),
        shiny::actionButton(session$ns("cancel_move"),"Cancel move"),
        shiny::actionButton(session$ns("add_bend"),"Add floodplain bend"),
        shiny::actionButton(session$ns("remove_bend"),"Remove floodplain bend"),
        shiny::actionButton(session$ns("delete"),"Delete section"),
        shiny::p(class="small","Select a section and vertex, choose Move vertex on map, then click its new position. Add/Remove floodplain bend uses the selected vertex's side; a new bend starts at the leg midpoint and can be moved. Deletion resequences review numbers; session keys stay unchanged.")),
        shiny::actionButton(session$ns("save_draft"),"Save draft",class="btn-primary"))
    })
    shiny::observeEvent(input$move, {
      if(is.null(layout()) || is.null(input$section)) return()
      editing(list(id=input$section,vertex=as.integer(input$vertex)))
      status("Click the map to place the selected vertex, or choose Cancel move.")
    })
    shiny::observeEvent(input$cancel_move, {editing(NULL);status("Vertex move cancelled.")})
    shiny::observeEvent(input$map_click, {
      edit <- editing(); x <- layout(); footprint <- extents()
      if(is.null(edit) || is.null(x) || is.null(footprint)) return()
      tryCatch({
        i <- match(edit$id,x$sections$candidate_id)
        if(is.na(i) || !edit$vertex %in% seq_len(nrow(sf::st_coordinates(x$sections[i,])))) stop("Select a current candidate and vertex.")
        click <- sf::st_transform(sf::st_sfc(sf::st_point(c(input$map_click$lng,input$map_click$lat)),crs=4326),sf::st_crs(x$sections))
        xy <- sf::st_coordinates(x$sections[i,])[,1:2,drop=FALSE]
        xy[edit$vertex,] <- sf::st_coordinates(click)[1,1:2]
        sf::st_geometry(x$sections)[[i]] <- sf::st_linestring(xy)
        x$sections$edited[i] <- TRUE
        if(edit$vertex %in% c(x$sections$left_bank_vertex[i],x$sections$right_bank_vertex[i]))
          x$sections$channel_deconfliction_status[i] <- "manual_review"
        side <- if(edit$vertex<=x$sections$left_bank_vertex[i])"left" else "right"
        bank <- x$sections[[paste0(side,"_bank_vertex")]][i]
        # A moved endpoint bank is still a bank, not a newly invented overbank.
        if(x$sections[[paste0(side,"_leg_status")]][i]!="no_floodplain")
          x$sections[[paste0(side,"_leg_status")]][i] <- "manual_review"
        x$sections[[paste0(side,"_supported")]][i] <- sqrt(sum((xy[if(side=="left")1 else nrow(xy),]-xy[bank,])^2))>1e-7
        x$sections[[paste0(side,"_rotation_deg")]][i] <- NA_real_
        x$sections <- fluvgeo::cross_section_layout_review(x$sections,footprint$floodplain_outer,boundary_chains=x$boundary_chains)
        layout(x); editing(NULL)
        status(sprintf("Section %d updated. Boundary gaps: left %.1f m, right %.1f m. %s",
          x$sections$Seq[i],x$sections$left_boundary_gap_m[i],x$sections$right_boundary_gap_m[i],
          if(x$sections$conflict[i] || x$sections$self_crossing[i] || !x$sections$channel_oriented[i]) "Geometry still needs correction." else "Review orientation and floodplain coverage."))
      },error=function(e)status(conditionMessage(e)))
    })
    change_bend <- function(add) {
      x <- layout();footprint <- extents()
      if(is.null(x) || is.null(footprint) || is.null(input$section) || is.null(input$vertex))return()
      tryCatch({
        i <- match(input$section,x$sections$candidate_id)
        if(is.na(i))stop("Select a current section.")
        xy <- sf::st_coordinates(x$sections[i,])[,1:2,drop=FALSE]
        left <- x$sections$left_bank_vertex[i];right <- x$sections$right_bank_vertex[i]
        side <- if(as.integer(input$vertex)<=left)"left" else "right"
        if((side=="left" && left==1L) || (side=="right" && right==nrow(xy)))
          stop("This side has no constructed overbank leg to bend.")
        has_bend <- if(side=="left")left>2L else nrow(xy)-right>1L
        if(!add && !has_bend)stop("This side has no bend to remove.")
        if(add) {
          vertex <- as.integer(input$vertex)
          edge <- if(side=="left")min(max(1L,vertex),left-1L) else min(max(right,vertex),nrow(xy)-1L)
          if(sqrt(sum((xy[edge+1L,]-xy[edge,])^2))<=1e-7)stop("Move the outer endpoint before adding a bend to a zero-width leg.")
          xy <- rbind(xy[seq_len(edge),,drop=FALSE],colMeans(xy[edge:(edge+1L),,drop=FALSE]),xy[(edge+1L):nrow(xy),,drop=FALSE])
          if(side=="left") {left<-left+1L;right<-right+1L}
        } else {
          vertex <- as.integer(input$vertex)
          remove <- if(side=="left")min(max(2L,vertex),left-1L) else min(max(right+1L,vertex),nrow(xy)-1L)
          xy <- xy[-remove,,drop=FALSE]
          if(side=="left") {left<-left-1L;right<-right-1L}
        }
        sf::st_geometry(x$sections)[[i]] <- sf::st_linestring(xy)
        x$sections$left_bank_vertex[i] <- as.integer(left);x$sections$right_bank_vertex[i] <- as.integer(right)
        x$sections[[paste0(side,"_bend_added")]][i] <- if(side=="left")left>2L else nrow(xy)-right>1L
        x$sections[[paste0(side,"_leg_status")]][i] <- "manual_review"
        x$sections[[paste0(side,"_rotation_deg")]][i] <- NA_real_
        x$sections$edited[i] <- TRUE
        x$sections <- fluvgeo::cross_section_layout_review(x$sections,footprint$floodplain_outer,boundary_chains=x$boundary_chains)
        layout(x);editing(NULL)
        next_vertex <- if(add) {if(side=="left")2L else nrow(xy)-1L} else {if(side=="left")1L else nrow(xy)}
        shiny::updateSelectInput(session,"vertex",selected=as.character(next_vertex))
        status(paste(if(add)"Bend added to" else "Bend removed from",side,"floodplain leg. Review conflicts and coverage."))
      },error=function(e)status(conditionMessage(e)))
    }
    shiny::observeEvent(input$add_bend,change_bend(TRUE))
    shiny::observeEvent(input$remove_bend,change_bend(FALSE))
    shiny::observeEvent(input$delete, {
      x <- layout(); footprint <- extents(); if(is.null(x) || is.null(footprint)) return()
      x$sections <- x$sections[x$sections$candidate_id!=input$section,,drop=FALSE]
      x$sections$Seq <- seq_len(nrow(x$sections))
      if(!is.null(x$boundary_anchors)) {
        x$boundary_anchors <- x$boundary_anchors[x$boundary_anchors$candidate_id %in% x$sections$candidate_id,]
        x$boundary_anchors$Seq <- x$sections$Seq[match(x$boundary_anchors$candidate_id,x$sections$candidate_id)]
      }
      x$sections <- fluvgeo::cross_section_layout_review(x$sections,footprint$floodplain_outer,boundary_chains=x$boundary_chains)
      layout(x); editing(NULL); status("Section deleted; review numbers resequenced.")
    })
    shiny::observeEvent(input$save_draft, {
      s <- selected();x <- layout();footprint <- extents()
      if(is.null(s) || is.null(x) || is.null(footprint)) return()
      tryCatch({
        fresh <- load_flowline_points_review(store,context())
        if(is.null(fresh$saved))stop("Inputs changed; recreate and save Flowline Points first.")
        expected <- store$cross_section_inputs(context(),fresh$saved,input$reach)
        if(!identical(expected,s$inputs))stop("Inputs changed; reopen Cross Sections before saving.")
        settings <- list(channel=as.numeric(input$channel),floodplain=as.numeric(input$floodplain),
          spacing_m=as.numeric(input$spacing),tangent_distance_m=as.numeric(input$tangent_distance),smoothing_refinements=as.integer(input$smoothing),centerline_spacing_m=as.numeric(input$centerline_spacing),overbank_angle_limit_deg=as.numeric(input$overbank_angle),allow_overbank_bends=isTRUE(input$overbank_bends))
        saved <- store$cross_section_publish(s$context,s$saved_points,input$reach,settings,x,footprint,s$inputs)
        saved_draft(saved)
        status("Draft saved with layout metadata. Reopening these exact inputs retains the corrected geometry; scientific review remains open.")
      },error=function(e)status(paste("Draft not saved:",conditionMessage(e))))
    })
    shiny::observeEvent(list(layout(),input$section), {
      x <- layout(); proxy <- leaflet::leafletProxy("map",session)
      proxy <- leaflet::clearGroup(proxy,"Candidates") |> leaflet::clearGroup("Centerlines") |>
        leaflet::clearGroup("Station reference") |> leaflet::clearGroup("Reference stations") |>
        leaflet::clearGroup("Channel before cleanup") |> leaflet::clearGroup("Removed channel arms") |>
        leaflet::clearGroup("Channel cleanup reference") |>
        leaflet::clearGroup("Ordering boundaries") |> leaflet::clearGroup("Ordered boundary targets") |>
        leaflet::clearGroup("Section numbers") |>
        leaflet::clearGroup("Direction review points") |> leaflet::clearGroup("Selected section") |>
        leaflet::clearGroup("Left floodplain") |> leaflet::clearGroup("Right floodplain") |>
        leaflet::clearGroup("Raw centerlines") |> leaflet::clearGroup("Polygon skeletons")
      if(is.null(x)) return()
      if(!is.null(x$source_channel))proxy <- leaflet::addPolygons(proxy,
        data=sf::st_transform(x$source_channel,4326),group="Channel before cleanup",color="#a65628",weight=2,fillOpacity=.15)
      if(!is.null(x$channel_branches)) {
        removed <- x$channel_branches[x$channel_branches$removed,]
        if(nrow(removed))proxy <- leaflet::addPolygons(proxy,data=sf::st_transform(removed,4326),
          group="Removed channel arms",color="#d73027",weight=2,fillOpacity=.5,label=~paste("Removed arm",branch_id))
      }
      if(!is.null(x$channel_reference) && nrow(x$channel_reference))proxy <- leaflet::addPolylines(proxy,
        data=sf::st_transform(x$channel_reference,4326),group="Channel cleanup reference",color="#a65628",weight=3,dashArray="5 4")
      sections <- sf::st_transform(x$sections,4326)
      if(!is.null(x$boundary_chains) && nrow(x$boundary_chains))proxy <- leaflet::addPolylines(proxy,
        data=sf::st_transform(x$boundary_chains,4326),group="Ordering boundaries",color="#555555",weight=3,
        label=paste(x$boundary_chains$role,"boundary; increasing distance follows upstream section order"))
      targets <- x$boundary_anchors
      if(!is.null(targets) && nrow(targets)) {
        targets <- targets[targets$role=="outer",]
        proxy <- leaflet::addCircleMarkers(proxy,data=sf::st_transform(targets,4326),group="Ordered boundary targets",
          radius=4,color="#ffcc00",fillOpacity=1,
          label=paste("Planned",targets$side,"outer target; Section",targets$Seq),
          popup=paste0("Section ",targets$Seq," ",targets$side," planned outer target<br>Boundary position: ",
            round(targets$measure,2)," ",targets$measure_units,"<br>Status: ",targets$status))
      }
      if(nrow(sections)) {
        number_points <- cross_section_number_points(x$sections)
        proxy <- leaflet::addLabelOnlyMarkers(proxy,data=sf::st_transform(number_points,4326),
          group="Section numbers",label=as.character(number_points$Seq),
          labelOptions=leaflet::labelOptions(noHide=TRUE,direction="center",textOnly=FALSE,
            style=list("color"="#111","background"="white","font-size"="11px","padding"="1px 3px")))
      bank_oriented <- if("channel_oriented" %in% names(sections))sections$channel_oriented else sections$oriented
      chord_oriented <- if("outer_chord_oriented" %in% names(sections))sections$outer_chord_oriented else sections$oriented
      evidence_flag <- function(name)if(name %in% names(sections))sections[[name]] else rep(NA,nrow(sections))
      flagged <- sections$conflict | sections$self_crossing | !bank_oriented | sections$channel_direction_unavailable |
          sections$channel_skewed | sections$channel_limit_exceeded | sections$channel_order_review | sections$left_order_conflict | sections$right_order_conflict |
          (!is.na(sections$left_rotation_deg) & abs(sections$left_rotation_deg)>30+1e-7) |
          (!is.na(sections$right_rotation_deg) & abs(sections$right_rotation_deg)>30+1e-7) |
          (!sections$left_supported & sections$left_leg_status!="no_floodplain") |
          (!sections$right_supported & sections$right_leg_status!="no_floodplain") |
          sections$left_boundary_gap_m>.1 | sections$right_boundary_gap_m>.1 | sections$outside_floodplain_m>.1
        if("reference_position_status" %in% names(sections))
          flagged <- flagged | sections$reference_position_status=="REVIEW_REQUIRED"
        reference_detail <- if("reference_position_status" %in% names(sections))paste0(
          "<br>RAS-style / channel-centerline local distance: ",round(sections$distance_m,3),
          " m<br>Reference position: ",sections$reference_position_status,
          "<br>Bankfull interpretation: assumed REM threshold, unverified",
          "<br>Study Area calibration: not applied") else ""
        proxy <- leaflet::addPolylines(proxy,data=sections,group="Candidates",layerId=~candidate_id,
          color=ifelse(flagged,"#ff8c00","white"),weight=3,
          label=paste("Section",sections$Seq),popup=paste0("Section ",sections$Seq,reference_detail,
            "<br>Cross section: ",gsub("_"," ",sections$section_parts),"; ",
            vapply(sf::st_geometry(sections),function(z)nrow(z),integer(1))," vertices",
            "<br>Conflicts with: ",sections$conflicts_with,"<br>Left boundary gap: ",round(sections$left_boundary_gap_m,1),
            " m<br>Right boundary gap: ",round(sections$right_boundary_gap_m,1)," m<br>Outside floodplain: ",
            round(sections$outside_floodplain_m,1)," m<br>Channel banks left to right: ",bank_oriented,
            "<br>Endpoint chord follows local channel orientation: ",chord_oriented,
            "<br>LOB XS segment: ",gsub("_"," ",sections$left_leg_status),"; rotation: ",round(sections$left_rotation_deg,3)," degrees",
            "<br>ROB XS segment: ",gsub("_"," ",sections$right_leg_status),"; rotation: ",round(sections$right_rotation_deg,3)," degrees",
            "<br>Geodesic direction association: LOB ",evidence_flag("left_geodesic_direction"),"; ROB ",evidence_flag("right_geodesic_direction"),
            "<br>Group-selected route: LOB ",evidence_flag("left_group_routed"),"; ROB ",evidence_flag("right_group_routed"),
            "<br>Channel departure from perpendicular: ",round(sections$channel_rotation_deg,3)," degrees",
            "<br>Channel deconfliction: ",gsub("_"," ",sections$channel_deconfliction_status),
            "<br>Boundary order: left ",sections$left_order_status,"; right ",sections$right_order_status,
            "<br>Channel bank order: left ",sections$channel_left_order_status,"; right ",sections$channel_right_order_status,
            "<br>Added vertices: left ",sections$left_bend_count,"; right ",sections$right_bend_count))
        one <- sections[sections$candidate_id %in% input$section,,drop=FALSE]
        if(nrow(one)) {
          vertices <- sf::st_as_sf(as.data.frame(sf::st_coordinates(one)[,1:2]),coords=c("X","Y"),crs=4326)
          proxy <- leaflet::addCircleMarkers(proxy,data=vertices,group="Selected section",radius=5,
            color="cyan",fillOpacity=1,label=cross_section_vertex_labels(one))
        }
      }
      colors <- c(channel="#2b8cbe",left_floodplain="#d01c8b",right_floodplain="#238b45")
      if(!is.null(x$regions)) for(side in c("left_floodplain","right_floodplain")) {
        region <- x$regions[x$regions$region==side,,drop=FALSE]
        if(nrow(region))proxy <- leaflet::addPolygons(proxy,data=sf::st_transform(region,4326),
          group=if(side=="left_floodplain")"Left floodplain" else "Right floodplain",
          color=colors[[side]],weight=1,fillOpacity=.2,label=~region_id)
      }
      if(!is.null(x$station_reference)) {
        proxy <- leaflet::addPolylines(proxy,data=sf::st_transform(x$station_reference,4326),
          group="Station reference",color="#ffd700",weight=3,label="REM-threshold channel centerline: Reach-local station reference")
        stations <- x$reference_positions[x$reference_positions$candidate_id %in% x$sections$candidate_id,,drop=FALSE]
        proxy <- leaflet::addCircleMarkers(proxy,data=sf::st_transform(stations,4326),
          group="Reference stations",radius=3,color="#ffd700",fillOpacity=1,
          label=paste0(round(stations$distance_m,3)," m from Reach centerline start"))
      }
      if(nrow(x$paths)) proxy <- leaflet::addPolylines(proxy,data=sf::st_transform(x$paths,4326),group="Centerlines",
        color=unname(colors[x$paths$region]),weight=4,label=~paste(region_id,"polygon centerline"))
      if(!is.null(x$raw_centerlines) && nrow(x$raw_centerlines))proxy <- leaflet::addPolylines(proxy,
        data=sf::st_transform(x$raw_centerlines,4326),group="Raw centerlines",color="#ffbf00",weight=2,dashArray="5 4",label=~region_id)
      if(!is.null(x$skeletons) && nrow(x$skeletons))proxy <- leaflet::addPolylines(proxy,
        data=sf::st_transform(x$skeletons,4326),group="Polygon skeletons",color="#888888",weight=1,label=~region_id)
      evidence <- x$samples[x$samples$inferred,,drop=FALSE]
      if(nrow(evidence)) leaflet::addCircleMarkers(proxy,data=sf::st_transform(evidence,4326),group="Direction review points",
        radius=3,color="#ff8c00",fillOpacity=.7,label=paste(evidence$side,
          ifelse(evidence$direction_status!="centerline",gsub("_"," ",evidence$direction_status),
            paste(ifelse(evidence$short_tangent,"shortened tangent window", "full tangent window"),
              ifelse(evidence$raw_centerline,"on raw centerline","on smoothed centerline")))))
    },ignoreNULL=FALSE)
  })
}
