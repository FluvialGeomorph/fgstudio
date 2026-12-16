# Session preview of reference seams. No Study frame, draft, or source is changed.
# Floodplain and XS layout controls are deliberately absent from the reference key.
channel_reference_record <- function(candidate,line,stream_id,channel,spacing,smoothing,preparation=NULL) {
  list(reference=candidate$station_reference,channel=candidate$channel_footprint,
    line=line,stream_id=stream_id,reach_id=as.character(line$reach_id[1]),
    channel_elevation=as.numeric(channel),centerline_spacing_m=as.numeric(spacing),
    smoothing_refinements=as.integer(smoothing),
    reference_geometry_id=candidate$parameters$reference_geometry_id,preparation=preparation)
}

# Exact REM identity and fixed Event support, independent of XS/floodplain controls.
channel_reference_preparation_request <- function(artifact,context,bundle,line,channel,spacing,smoothing) {
  if(is.null(artifact$reference_path)) return(NULL)
  inputs <- list(schema="FGSTUDIO_CHANNEL_REFERENCE_INPUTS_1",rem_key=artifact$key,
    reference_rem_sha256=unclass(as.character(artifact$reference_sha256)),processing_support=artifact$processing_support,
    context=context$path,event=context$group_path,stream_id=bundle$stream_id,
    owned=line,route=bundle$flowline$stream_flowline,
    channel=as.numeric(channel),spacing=as.numeric(spacing),smoothing=as.integer(smoothing),
    method="supported-channel-reference-v3",fluvgeo=as.character(utils::packageVersion("fluvgeo")))
  key <- unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  list(inputs=inputs,key=key,rem=artifact$reference_path,
    # A Study-scoped cache avoids nesting two 64-character hashes in GIS paths.
    directory=file.path(dirname(context$path),"channel-references",key))
}

# Self-contained background worker. Writes immutable candidate evidence only;
# this is not a draft/frame publication or an alteration of analyst inputs.
channel_reference_preparation_job <- function(request) {
  hash <- function(path) {con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  x <- request$inputs
  if(!grepl("^[0-9a-f]{64}$",request$key) || basename(request$directory)!=request$key ||
      !identical(unclass(as.character(openssl::sha256(serialize(x,NULL,version=3)))),request$key))
    stop("Invalid channel-reference preparation identity.")
  if(!file.exists(request$rem) || !identical(hash(request$rem),x$reference_rem_sha256))
    stop("Expanded REM changed; reopen Cross Sections to rebuild its reference preparation.")
  # Bind the original context/Event bytes as well as their paths. The REM key
  # already holds their hashes; recheck its manifest before using live polygons.
  manifest <- readRDS(file.path(dirname(request$rem),"preparation.rds"))
  if(!identical(hash(x$context),manifest$inputs$context_sha256) ||
      !identical(hash(x$event),manifest$inputs$event_sha256))
    stop("Study or Event inputs changed; reopen Cross Sections.")
  read_ready <- function() {
    if(file.exists(file.path(request$directory,"PENDING")))return(NULL)
    index <- file.path(request$directory,"result.rds")
    if(!file.exists(index)) return(NULL)
    saved <- readRDS(index);path <- file.path(request$directory,"reference.gpkg")
    if(!identical(saved$schema,"FGSTUDIO_CHANNEL_REFERENCE_1") ||
        !identical(saved$inputs,x) || !file.exists(path) || !identical(hash(path),saved$sha256))
      stop("Saved channel-reference preparation is incomplete or changed.")
    value <- lapply(saved$layers,function(layer)sf::st_read(path,layer,quiet=TRUE))
    names(value) <- saved$layers
    value$diagnostics <- saved$diagnostics;value$path<-request$directory;value$key<-request$key
    value$processing_support <- x$processing_support
    value
  }
  ready <- read_ready();if(!is.null(ready))return(ready)
  pending <- file.path(request$directory,"PENDING")
  if(file.exists(pending)) {
    owner <- suppressWarnings(as.integer(readLines(pending,n=1L,warn=FALSE)))
    if(length(owner)!=1L || is.na(owner))
      stop("Reference preparation is incomplete; its worker identity is unavailable. Retain it for inspection before regeneration.")
    alive <- tryCatch(ps::ps_is_running(ps::ps_handle(owner)),error=function(e)FALSE)
    if(alive)stop("Reference preparation is already running; wait for its worker to finish.")
    # Preserve an abandoned derived cache, then regenerate at the same identity.
    root<-normalizePath(dirname(request$directory),winslash="/",mustWork=TRUE)
    archived<-tempfile(paste0(request$key,"-incomplete-"),tmpdir=root)
    if(tolower(dirname(normalizePath(request$directory,winslash="/",mustWork=TRUE)))!=tolower(root) ||
        tolower(dirname(normalizePath(archived,winslash="/",mustWork=FALSE)))!=tolower(root))
      stop("Abandoned reference preparation must remain inside its cache directory.")
    if(!file.rename(request$directory,archived))stop("Cannot retain abandoned reference preparation for regeneration.")
  }
  support <- fluvgeo::event_processing_support(x$context,x$event)
  area <- support$areas
  area <- area[area$role=="reference" & area$level=="Reach" & area$id==x$owned$reach_id[1],,drop=FALSE]
  if(nrow(area)!=1L)stop("The Event has no exact Reach reference support. Review Event Settings.")
  route <- sf::st_sf(geometry=sf::st_geometry(x$route))
  route <- fluvgeo::trim_flowline_support(route,area,required_interval=x$owned)
  result <- fluvgeo::channel_reference_candidate(terra::rast(request$rem),route,x$owned,
    x$channel,x$spacing,x$smoothing)
  fs::dir_create(dirname(request$directory))
  root <- normalizePath(dirname(request$directory),winslash="/",mustWork=TRUE)
  # Use the package's existing PENDING publication protocol: Windows can retain
  # a directory handle after GDAL writes, preventing a whole-directory rename.
  staging <- request$directory
  if(!dir.create(staging,showWarnings=FALSE)) {
    ready<-read_ready();if(!is.null(ready))return(ready)
    stop("Reference preparation is incomplete or already running; reopen after it finishes.")
  }
  if(tolower(dirname(normalizePath(staging,winslash="/",mustWork=TRUE)))!=tolower(root))
    stop("Reference staging must remain inside its preparation directory.")
  complete <- FALSE
  on.exit(if(!complete)unlink(staging,recursive=TRUE),add=TRUE)
  pending <- file.path(staging,"PENDING")
  writeLines(as.character(Sys.getpid()),pending)
  layers <- names(result)[vapply(result,inherits,logical(1),what="sf")]
  path <- file.path(staging,"reference.gpkg")
  for(layer in layers) sf::st_write(result[[layer]],path,layer,quiet=TRUE)
  saved <- list(schema="FGSTUDIO_CHANNEL_REFERENCE_1",inputs=x,layers=layers,
    diagnostics=result$diagnostics,sha256=hash(path))
  saveRDS(saved,file.path(staging,"result.rds"))
  portable <- saved
  portable$inputs$owned <- sf::st_as_text(sf::st_geometry(x$owned))
  portable$inputs$route <- sf::st_as_text(sf::st_geometry(x$route))
  portable$inputs$crs_wkt <- sf::st_crs(x$owned)$wkt
  jsonlite::write_json(portable,file.path(staging,"provenance.json"),auto_unbox=TRUE,
    pretty=TRUE,digits=NA,null="null")
  if(unlink(pending)!=0L)stop("Cannot complete reference preparation.")
  complete <- TRUE
  read_ready()
}

channel_reference_connection_requests <- function(records,lines,reach_id) {
  lines<-lines[order(lines$reach_order),,drop=FALSE]
  i<-match(reach_id,as.character(lines$reach_id));result<-list()
  if(is.na(i))return(result)
  for(j in intersect(c(i-1L,i),seq_len(max(0L,nrow(lines)-1L)))) {
    ids<-as.character(lines$reach_id[c(j,j+1L)])
    if(!all(ids %in% names(records)))next
    a<-records[[ids[1]]];b<-records[[ids[2]]]
    # Saved construction Flowlines already have exact shared Reach boundaries.
    first<-utils::tail(sf::st_coordinates(lines[j,])[,1:2,drop=FALSE],1)
    second<-utils::head(sf::st_coordinates(lines[j+1L,])[,1:2,drop=FALSE],1)
    if(!identical(unname(first),unname(second)))
      stop("Adjacent Reach definitions do not share an exact boundary; reopen Flowline review.")
    boundary<-sf::st_sf(geometry=sf::st_sfc(sf::st_point(as.numeric(first)),crs=sf::st_crs(lines)))
    result[[paste(ids,collapse="|")]]<-list(downstream=a,upstream=b,boundary=boundary,
      downstream_name=as.character(lines$ReachName[j]),upstream_name=as.character(lines$ReachName[j+1L]))
  }
  result
}

# Self-contained callr worker: small seam operations still run off the Shiny loop.
channel_reference_connections_job <- function(requests,prepare=channel_reference_preparation_job) {
  lapply(requests,function(request) {
    a<-request$downstream;b<-request$upstream
    result<-tryCatch({
      for(side in c("a","b")) {
        record <- if(side=="a")a else b
        if(!is.null(record$preparation)) {
          prepared <- prepare(record$preparation)
          record$reference<-prepared$reference;record$channel<-prepared$channel
          record$reference_geometry_id<-prepared$reference$reference_geometry_id[1]
          record$support_evidence<-prepared$processing_support
          record$reference_diagnostics<-prepared$diagnostics
          record$preparation_key<-prepared$key
        }
        if(side=="a")a<-record else b<-record
      }
      if(xor(is.null(a$preparation),is.null(b$preparation)))
        stop("Adjacent references use different processing modes. Rebuild both from the same saved Event support.")
      fluvgeo::reconcile_channel_references(a$reference,b$reference,
      a$channel,b$channel,request$boundary,
      centerline_spacing_m=min(a$centerline_spacing_m,b$centerline_spacing_m),
      owned_flowlines=if(is.null(a$preparation))NULL else list(a$line,b$line))
    },error=function(e)e)
    list(downstream_name=request$downstream_name,upstream_name=request$upstream_name,
      downstream=a,upstream=b,
      result=if(inherits(result,"error"))NULL else result,
      error=if(inherits(result,"error"))conditionMessage(result) else NULL)
  })
}
