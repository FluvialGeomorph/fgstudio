# Local workflow guards; reusable polygon/raster processing belongs to fluvgeo.
check_event_processing_support <- function(expected,observed) {
  if(is.null(expected) && is.null(observed)) return(invisible(NULL))
  profile <- observed$profile
  if(is.null(profile) || !isTRUE(all.equal(as.numeric(profile$reference_context_m),
      as.numeric(expected$reference_context_m))) ||
      !isTRUE(all.equal(as.numeric(profile$source_margin_m),as.numeric(expected$source_margin_m))) ||
      (!is.null(expected$event_revision) && !identical(expected$event_revision,observed$event_revision)))
    stop("This Event requests processing overlap, but the saved Hydro DEM uses older or different support. Rebuild the Stream DEM in Survey Events, then apply Hydro Modify and recreate its Flowline.")
  invisible(NULL)
}

flowline_rem_inputs <- function(value,bundle,reach_id) {
  if(is.null(bundle$record$result$processing_support))
    return(value$saved$points[value$saved$points$reach_id==reach_id,,drop=FALSE])
  points <- value$saved$support_points
  if(is.null(points)) stop("Recreate Flowline Points to retain the complete processing-support route.")
  points[points$stream_id==bundle$stream_id,,drop=FALSE]
}

check_supported_hydro_source <- function(store,selection,record) {
  check_event_processing_support(selection$processing_support,record$result$processing_support)
  if(is.null(selection$processing_support)) return(invisible(NULL))
  binding <- store$dem_request(selection$key,selection$event,selection$path,selection$group)
  source <- store$find_dem(binding,stream_id=selection$stream,scope="stream",edition_id=record$source)
  if(is.null(source) || !identical(source$processing_support,record$result$processing_support) ||
      !identical(source$source_selection,terrain_dem_sources(store,selection$key,selection$event,
        selection$stream,selection$path,selection$group)))
    stop("The supported Hydro source no longer matches the saved Event/source choices. Rebuild the DEM in Survey Events and apply Hydro Modify before recreating Flowlines.")
  invisible(NULL)
}
