survey_event_processing_context <- function(current,group,selection) {
  if(is.null(current) || is.null(group))return(NULL)
  x<-current;g<-group
  list(key=x$key,path=x$path,selection=selection,group_id=g$settings$group_id,group_path=g$path,
    event_label=paste0(g$settings$year,if(!is.na(g$settings$month))sprintf("-%02d",g$settings$month) else " (month unknown)"),
    vertical_reference=x$vertical_reference,
    processing_support=if(is.null(g$settings$reference_context_m))NULL else
      list(reference_context_m=g$settings$reference_context_m,source_margin_m=g$settings$source_margin_m,event_revision=basename(g$path)),
    streams=x$stream_inventory[x$stream_inventory$stream_id%in%g$streams$stream_id,,drop=FALSE],
    reaches=x$reach_inventory[x$reach_inventory$stream_id%in%g$streams$stream_id,,drop=FALSE])
}

survey_event_settings_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    bslib::card(bslib::card_header("Survey Event"),
      shiny::p("Choose a Survey Event, then review its Stream DEMs below. Saved settings and source selections drive processing automatically."),
      shiny::uiOutput(ns("event_choices")),
      shiny::uiOutput(ns("status")),
      shiny::conditionalPanel("input.group != null && input.group !== ''",ns=ns,
        shiny::tags$details(shiny::tags$summary("Event Settings"),
          shiny::tableOutput(ns("inventory")),
          shiny::actionButton(ns("edit"),"Review / edit Survey Event",class="btn-outline-primary btn-sm"))),
      shiny::uiOutput(ns("new_event_controls"))),
    shiny::conditionalPanel("input.group != null && input.group !== ''",ns=ns,
      terrain_transform_review_ui(ns("transforms")),
      event_masks_ui(ns("masks")),survey_event_dems_ui(ns("dems"))))
}

survey_event_choice_labels <- function(groups) {
  if (!length(groups)) return(character())
  labels <- vapply(groups, function(g) paste0(g$settings$year,
    if (!is.na(g$settings$month)) sprintf("-%02d", g$settings$month) else
      " (month unknown)"), character(1))
  duplicate <- duplicated(labels) | duplicated(labels, fromLast = TRUE)
  labels[duplicate] <- paste(labels[duplicate], vapply(groups[duplicate],
    function(g) paste(g$members$title, collapse = ", "), character(1)), sep = " | ")
  stats::setNames(as.character(names(groups)), labels)
}

survey_event_overview <- function(groups,streams=NULL) {
  if(!length(groups)) return(data.frame())
  labels <- survey_event_choice_labels(groups)
  inventory <- if(is.null(streams)) data.frame() else sf::st_drop_geometry(streams)
  do.call(rbind,lapply(names(groups),function(id) {
    g <- groups[[id]]
    stream_names <- if("stream_name" %in% names(g$streams)) g$streams$stream_name else
      inventory$stream_name[match(g$streams$stream_id,inventory$stream_id)]
    stream_names <- unique(stream_names[!is.na(stream_names) & nzchar(stream_names)])
    data.frame(`Survey Event`=names(labels)[match(id,unname(labels))],
      Collections=paste(unique(g$members$title),collapse=", "),
      Streams=if(length(stream_names)) paste(stream_names,collapse=", ") else "Unavailable",
      `Output cell size`=paste(g$settings$cell_size,g$settings$unit),
      check.names=FALSE)
  }))
}

linked_survey_event_selector <- function(input, output, session, events, context) {
  output$events <- shiny::renderUI({
    if (is.null(events)) {
      ctx <- context()
      if (is.null(ctx)) return(shiny::p("Create a Survey Event to continue."))
      return(shiny::p(shiny::strong(paste("Survey Event:", ctx$event_label))))
    }
    choices <- events$choices()
    if (!length(choices)) return(shiny::p("Create a Survey Event to continue."))
    shiny::selectInput(session$ns("event"), "Survey Event",
      choices = choices, selected = events$selected(), selectize = FALSE,
      width = "18rem")
  })
  if (!is.null(events)) {
    shiny::observeEvent(input$event, {
      id <- input$event
      if (length(id) == 1L && nzchar(id) && !identical(id, events$selected()))
        events$select(id)
    }, ignoreInit = TRUE)
    shiny::observeEvent(events$selected(), {
      id <- events$selected()
      if (length(id) == 1L && nzchar(id))
        shiny::updateSelectInput(session, "event", selected = id)
    }, ignoreInit = TRUE)
  }
  invisible(NULL)
}

survey_event_settings_server <- function(id,current,store,selection_path,selection_pending) {
  shiny::moduleServer(id,function(input,output,session) {
    saved <- shiny::reactiveVal(list(path=NULL,groups=list()))
    discovery <- shiny::reactiveVal(NULL); editing <- shiny::reactiveVal(FALSE)
    active_group <- shiny::reactiveVal(NULL)
    status <- shiny::reactiveVal("Save Survey Collection selections and the Study Area analysis CRS first.")
    edit_id <- NULL; expected <- NULL
    selected_group <- shiny::reactive({
      ids <- names(saved()$groups)
      if(length(active_group())==1L && active_group() %in% ids)
        return(active_group())
      if(length(ids)) ids[[1]] else NULL
    })
    shiny::observeEvent(input$group, {
      ids <- names(saved()$groups)
      active_group(if(length(input$group)==1L && input$group %in% ids)
        input$group else if(length(ids)) ids[[1]] else NULL)
    },ignoreInit=TRUE)
    preflight_context <- shiny::reactive({
      id <- selected_group();if(is.null(id)) return(NULL)
      x <- current(); g <- saved()$groups[[id]]
      if(is.null(x) || is.null(g)) return(NULL)
      survey_event_processing_context(x,g,selection_path())
    })
    masks <- event_masks_server("masks",preflight_context,store,
      pending=function() isTRUE(editing()) || selection_pending())
    terrain_transform_review_server("transforms",current,shiny::reactive({
      if(isTRUE(editing()) || selection_pending()) return(NULL)
      preflight_context()
    }),store)
    survey_event_dems_server("dems", current, shiny::reactive({
      if (isTRUE(editing()) || selection_pending()) return(NULL)
      preflight_context()
    }), store=store,ready=function() !is.function(masks$busy) || !masks$busy())
    reload <- function() {
      chosen <- active_group()
      x <- current(); editing(FALSE); shiny::removeModal(session=session)
      saved(list(path=NULL,groups=list())); discovery(NULL)
      if(is.null(x)) return()
      tryCatch({
        next_saved <- store$acquisition_groups(x$key)
        saved(next_saved)
        active_group(if(length(chosen)==1L && chosen %in% names(next_saved$groups))
          chosen else if(length(next_saved$groups)) names(next_saved$groups)[1] else NULL)
        discovery(store$survey_collections(x$key)$discovery)
        status("")
      },error=function(e) status(conditionMessage(e)))
    }
    shiny::observeEvent(list(current()$key,current()$path,selection_path()),reload(),ignoreNULL=FALSE)
    output$event_choices <- shiny::renderUI({
      groups <- saved()$groups
      if(!length(groups)) return(shiny::p("No Survey Events yet. Use Define a Survey Event below to create the first one."))
      shiny::selectInput(session$ns("group"),"Survey Event date",
        choices=survey_event_choice_labels(groups),selectize=FALSE,
        selected=shiny::isolate(selected_group()))
    })
    output$new_event_controls <- shiny::renderUI(shiny::tags$details(
      open=if(!length(saved()$groups)) TRUE else NULL,
      shiny::tags$summary("Define a Survey Event"),
      shiny::p("Use this only to add another Survey Event from saved Survey Collections. Existing events are selected above."),
      shiny::uiOutput(session$ns("definition_choices")),
      shiny::actionButton(session$ns("new"),"Define a Survey Event",class="btn-primary btn-sm"),
      shiny::tags$details(shiny::tags$summary("Acquisition Date Evidence"),shiny::tableOutput(session$ns("evidence")))))
    proposals <- shiny::reactive({
      if(is.null(discovery())) return(NULL)
      fluvgeo::propose_survey_acquisition_groups(discovery())
    })
    definition_options <- shiny::reactive({
      p <- proposals();if(is.null(p) || !nrow(p)) return(list())
      keys <- ifelse(is.na(p$proposed_month),paste0("collection:",p$candidate_key),paste0("month:",p$proposed_month))
      lapply(stats::setNames(unique(keys),unique(keys)),function(k) {
        rows <- p[keys==k,,drop=FALSE]
        list(members=rows$candidate_key,month=rows$proposed_month[1],
          label=paste(if(is.na(rows$proposed_month[1])) "Date needs review" else rows$proposed_month[1],
            paste(rows$title,collapse=", "),sep=" | "))
      })
    })
    output$definition_choices <- shiny::renderUI({
      options <- definition_options()
      if(!length(options)) return(shiny::p("Save selections in Collections first."))
      shiny::selectInput(session$ns("definition"),"Saved Survey Collections for this Survey Event",
        choices=stats::setNames(names(options),vapply(options,`[[`,character(1),"label")),selectize=FALSE)
    })
    output$evidence <- shiny::renderTable({
      p <- proposals(); if(is.null(p)) return(NULL)
      p[c("title","catalog","record_id","acquisition_evidence","proposed_month","review")]
    },spacing="xs")
    open_editor <- function(group_id=NULL) {
      x <- current(); d <- discovery()
      if(is.null(x) || is.null(d) || is.null(x$analysis_crs)) {
        status("Save Survey Collection selections and the Study Area analysis CRS first."); return()
      }
      if(selection_pending()) { status("Save pending collection and DEM file selections first."); return() }
      g <- if(is.null(group_id)) NULL else saved()$groups[[group_id]]
      if(!is.null(group_id) && is.null(g)) { status("Choose a saved Survey Event."); return() }
      edit_id <<- group_id
      expected <<- list(context=x$path,selection=selection_path(),groups=saved()$path)
      p <- proposals(); s <- x$stream_inventory; e <- x$event_inventory
      options <- definition_options()
      choice <- if(length(input$definition)==1L) options[[input$definition]] else if(length(options)) options[[1]] else NULL
      if(is.null(g) && is.null(choice)) {status("Save Survey Collection selections first.");return()}
      month <- if(is.null(choice)) NA_character_ else choice$month
      suggested_streams <- if(!is.null(g)) g$streams$stream_id else s$stream_id[vapply(s$stream_id,function(id)
        any(vapply(choice$members,function(k) length(store$dem_files(x$key,id,k)$result$selected)>0L,logical(1))),logical(1))]
      if(is.null(g) && !length(suggested_streams) && nrow(s)==1L) suggested_streams <- s$stream_id
      ns <- session$ns
      shiny::showModal(shiny::modalDialog(title="Define a Survey Event",size="l",easyClose=FALSE,
        shiny::tags$details(shiny::tags$summary("Change the suggested collections and survey month"),
          shiny::selectInput(ns("proposal"),"Suggested survey month",choices=c("Choose a saved date suggestion"="",
            stats::setNames(sort(unique(stats::na.omit(p$proposed_month))),sort(unique(stats::na.omit(p$proposed_month))))),selectize=FALSE),
          shiny::actionButton(ns("apply_proposal"),"Use suggested collections",class="btn-outline-primary btn-sm")),
        shiny::checkboxGroupInput(ns("members"),"Survey Collections",choices=stats::setNames(p$candidate_key,
          paste(p$title,p$date_label,p$review,sep=" | ")),selected=if(!is.null(g)) g$members$candidate_key else choice$members),
        shiny::checkboxGroupInput(ns("streams"),"Streams supplied by this acquisition",choices=stats::setNames(as.character(s$stream_id),s$stream_name),
          selected=suggested_streams),
        bslib::layout_columns(
          shiny::numericInput(ns("year"),"Survey year",value=if(!is.null(g)) g$settings$year else if(!is.na(month)) as.integer(substr(month,1,4)) else NA,min=1,max=9999,step=1),
          shiny::selectInput(ns("month"),"Month / precision",choices=c("Unknown (year only)"="",stats::setNames(1:12,month.name)),
            selected=if(!is.null(g)) {if(is.na(g$settings$month)) "" else as.character(g$settings$month)} else if(!is.na(month)) as.character(as.integer(substr(month,6,7))) else ""),
          shiny::numericInput(ns("cell_size"),paste("Output cell size (",x$analysis_crs$unit,")"),
            value=if(is.null(g)) NA else g$settings$cell_size,min=0)),
        shiny::tags$details(shiny::tags$summary("Processing overlap"),
          shiny::checkboxInput(ns("processing_support"),"Use separate processing-support masks",
            value=is.null(g) || !is.null(g$settings$reference_context_m)),
          shiny::numericInput(ns("reference_context_m"),"Reference context beyond boundaries (m)",
            value=if(is.null(g$settings$reference_context_m)) 400 else g$settings$reference_context_m,min=0),
          shiny::numericInput(ns("source_margin_m"),"Additional source context (m)",
            value=if(is.null(g$settings$source_margin_m)) 200 else g$settings$source_margin_m,min=0),
          shiny::p(class="small","These are starting values from the Spencer trials, not a universal sufficient overlap. Source context must also cover interpolation, smoothing and complete Hydro cutlines. Ownership boundaries stay unchanged. Existing clipped products are retained; this creates new processing editions.")),
        shiny::checkboxGroupInput(ns("events"),"Link existing Reach Events (optional)",
          choices=stats::setNames(as.character(e$survey_event_id),if(is.null(e)) character() else
            paste(x$reach_inventory$reach_name[match(e$reach_id,x$reach_inventory$reach_id)],
              e$survey_year,substr(e$survey_event_id,1,8),sep=" | ")),
          selected=if(!is.null(g)) g$event_links$survey_event_id),
        shiny::p(class="small","One Study Area CRS and fixed (0, 0) anchor apply. Equal cell sizes align across Events. Finer output cells do not improve source information. This saves the local Survey Event definition; FGDB Reach Event records are not created here."),
        shiny::uiOutput(ns("editor_status")),
        footer=shiny::tagList(shiny::actionButton(ns("discard"),"Cancel"),
          shiny::actionButton(ns("save"),"Save Survey Event",class="btn-success"))),session=session)
      editing(TRUE)
    }
    shiny::observeEvent(input$new,open_editor(),ignoreInit=TRUE)
    shiny::observeEvent(input$edit,open_editor(selected_group()),ignoreInit=TRUE)
    shiny::observeEvent(input$discard,{ editing(FALSE); shiny::removeModal(session=session) },ignoreInit=TRUE)
    shiny::observeEvent(input$apply_proposal,{
      if(!editing() || !nzchar(input$proposal)) return()
      p <- proposals(); m <- input$proposal
      shiny::updateCheckboxGroupInput(session,"members",selected=p$candidate_key[!is.na(p$proposed_month) & p$proposed_month==m])
      shiny::updateNumericInput(session,"year",value=as.integer(substr(m,1,4)))
      shiny::updateSelectInput(session,"month",selected=as.character(as.integer(substr(m,6,7))))
    },ignoreInit=TRUE)
    shiny::observeEvent(input$save,{
      if(!editing()) return()
      tryCatch({
        if(selection_pending()) stop("Save pending collection choices first.")
        next_saved <- store$save_acquisition_group(current()$key,
          members=if(is.null(input$members)) character() else input$members,
          stream_ids=if(is.null(input$streams)) character() else input$streams,
          year=input$year,month=if(is.null(input$month) || !nzchar(input$month)) NA_integer_ else as.integer(input$month),
          cell_size=input$cell_size,rationale=if(is.null(edit_id)) "" else saved()$groups[[edit_id]]$settings$rationale,
          event_ids=if(is.null(input$events)) character() else input$events,group_id=edit_id,
          expected_path=expected$context,expected_selection=expected$selection,expected_groups=expected$groups,
          reference_context_m=if(isTRUE(input$processing_support)) input$reference_context_m else NULL,
          source_margin_m=if(isTRUE(input$processing_support)) input$source_margin_m else NULL)
        selected <- if(!is.null(edit_id)) edit_id else setdiff(names(next_saved$groups),names(saved()$groups))[1]
        saved(next_saved);active_group(selected);editing(FALSE); shiny::removeModal(session=session)
        shiny::updateSelectInput(session,"group",selected=selected)
        status("Event settings saved. Prior revisions and acquisition evidence are retained.")
      },error=function(e) status(paste("Event settings not saved:",conditionMessage(e))))
    },ignoreInit=TRUE)
    output$status <- shiny::renderUI(shiny::div(role="status",status()))
    output$editor_status <- shiny::renderUI(shiny::div(role="status",status()))
    output$inventory <- shiny::renderTable({
      groups <- saved()$groups
      if(is.null(selected_group())) return(NULL)
      groups <- groups[selected_group()]
      do.call(rbind,lapply(groups,function(g) data.frame(Year=g$settings$year,Month=g$settings$month,
        Cell_size=g$settings$cell_size,Unit=g$settings$unit,Collections=nrow(g$members),Streams=nrow(g$streams),
        Processing_context=if(is.null(g$settings$reference_context_m)) "Legacy ownership masks" else
          paste0(g$settings$reference_context_m," m reference + ",g$settings$source_margin_m," m source"),
        Reach_events=nrow(g$event_links),Review=if(is.null(current()$analysis_crs) ||
          !identical(g$settings$wkt,current()$analysis_crs$wkt) ||
          !identical(g$settings$selection_revision,basename(selection_path()))) "Changed setup: review required" else "Saved")))
    },spacing="xs")
    list(has_pending=function() isTRUE(shiny::isolate(editing())),status=status,
      context=shiny::reactive({if(isTRUE(editing()) || selection_pending()) return(NULL);preflight_context()}),
      choices=shiny::reactive(survey_event_choice_labels(saved()$groups)),
      overview=shiny::reactive(survey_event_overview(saved()$groups,current()$stream_inventory)),
      selected=shiny::reactive(selected_group()),
      select=function(id) {
        if(length(id)==1L && id %in% names(saved()$groups)) {
          active_group(id)
          shiny::updateSelectInput(session,"group",selected=id)
        }
      })
  })
}
