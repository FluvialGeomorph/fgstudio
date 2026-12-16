# Reference interpolation sources are independent of a shared Flowline frame.
channel_reference_source_request <- function(value) {
  context<-value$context
  hash<-function(path){con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  streams<-lapply(value$bundle,function(b)list(stream_id=b$stream_id,
    hydro=b$dem,hydro_sha256=hash(b$dem),
    flowline=file.path(b$flowline$path,b$flowline$files$geopackage),
    flowline_sha256=hash(file.path(b$flowline$path,b$flowline$files$geopackage)),
    processing_support=b$record$result$processing_support))
  source<-list(schema="FGSTUDIO_REFERENCE_SOURCE_INPUTS_1",method="finite-rem-dependency-v1",
    key=context$key,event=context$group_id,context_file=basename(context$path),
    context_sha256=hash(context$path),event_file=basename(context$group_path),
    event_sha256=hash(context$group_path),streams=streams,station_distance_m=1)
  connections<-fluvgeo::stream_flowline_parentage(lapply(value$bundle,function(b)b$flowline$flowlines),context$streams)
  inputs<-list(source=source,bundle=value$bundle,context=context,connections=connections,
    software=as.character(utils::packageVersion("fluvgeo")))
  key<-unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  list(key=key,inputs=inputs,directory=file.path(dirname(context$path),"channel-source-points",key))
}

# Self-contained callr entry; no Shiny state or common stationing is required.
channel_reference_source_job <- function(request) {
  hash<-function(path){con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  x<-request$inputs;source<-x$source
  if(!grepl("^[0-9a-f]{64}$",request$key) || basename(request$directory)!=request$key ||
      !identical(unclass(as.character(openssl::sha256(serialize(x,NULL,version=3)))),request$key))
    stop("Invalid reference source-point identity.")
  verify<-function() {
    if(!identical(hash(x$context$path),source$context_sha256) ||
        !identical(hash(x$context$group_path),source$event_sha256) ||
        any(!vapply(source$streams,function(s)identical(hash(s$hydro),s$hydro_sha256) &&
          identical(hash(s$flowline),s$flowline_sha256),logical(1))))
      stop("Reference source inputs changed; reopen the Study review.")
  }
  verify()
  index<-file.path(request$directory,"result.rds");gpkg<-file.path(request$directory,"source-points.gpkg")
  pending<-file.path(request$directory,"PENDING")
  read_ready<-function() {
    if(file.exists(pending) || !file.exists(index))return(NULL)
    saved<-readRDS(index)
    if(!identical(saved$inputs,source) || !file.exists(gpkg) || !identical(hash(gpkg),saved$files$sha256))
      stop("Saved reference source points are incomplete or changed.")
    saved$path<-request$directory
    saved$support_points<-sf::st_read(gpkg,"flowline_support_points",quiet=TRUE)
    saved
  }
  ready<-read_ready();if(!is.null(ready))return(ready)
  fs::dir_create(dirname(request$directory))
  root<-normalizePath(dirname(request$directory),winslash="/",mustWork=TRUE)
  target<-normalizePath(request$directory,winslash="/",mustWork=FALSE)
  if(tolower(dirname(target))!=tolower(root))stop("Reference source storage must remain inside its Study cache.")
  if(file.exists(pending)) {
    owner<-suppressWarnings(as.integer(readLines(pending,n=1L,warn=FALSE)))
    if(length(owner)!=1L || is.na(owner) || tryCatch(ps::ps_is_running(ps::ps_handle(owner)),error=function(e)FALSE))
      stop("Reference source points are already being prepared; wait for that worker.")
    archive<-tempfile(paste0(request$key,"-incomplete-"),tmpdir=root)
    if(!identical(dirname(normalizePath(archive,winslash="/",mustWork=FALSE)),root) ||
        !file.rename(request$directory,archive))stop("Cannot retain abandoned source preparation.")
  }
  if(!dir.create(request$directory,showWarnings=FALSE))stop("Reference source storage is incomplete or already running.")
  writeLines(as.character(Sys.getpid()),pending)
  complete<-FALSE
  on.exit(if(!complete)unlink(target,recursive=TRUE),add=TRUE)
  support<-fluvgeo::event_processing_support(x$context$path,x$context$group_path)
  if(is.null(support))stop("Reference source preparation requires the saved processing-support profile.")
  sampled<-lapply(names(x$bundle),function(id) {
    b<-x$bundle[[id]]
    cat("FGSTUDIO_STUDY_PHASE:Sampling reference source points: ",b$stream_name,"\n",sep="");utils::flush.console()
    area<-support$areas[support$areas$role=="reference" & support$areas$level=="Stream" & support$areas$id==id,,drop=FALSE]
    route<-b$flowline$stream_flowline;route$ReachName<-"Stream processing context"
    result<-fluvgeo::flowline_support_points(route,terra::rast(b$dem),area)
    result$points$stream_id<-id
    result$excluded_points$stream_id<-rep(id,nrow(result$excluded_points));result
  })
  names(sampled)<-names(x$bundle)
  points<-do.call(rbind,lapply(sampled,`[[`,"points"))
  sf::st_write(points,gpkg,"flowline_support_points",quiet=TRUE)
  excluded<-Filter(function(p)nrow(p)>0L,lapply(sampled,`[[`,"excluded_points"))
  if(length(excluded))sf::st_write(do.call(rbind,excluded),gpkg,"flowline_support_exclusions",quiet=TRUE)
  saved<-list(schema="FGSTUDIO_REFERENCE_SOURCE_POINTS_1",inputs=source,
    files=list(geopackage=basename(gpkg),sha256=hash(gpkg)),
    support_point_evidence=lapply(sampled,`[[`,"diagnostics"),connections=x$connections)
  verify();saveRDS(saved,index)
  jsonlite::write_json(saved,file.path(request$directory,"provenance.json"),auto_unbox=TRUE,pretty=TRUE,null="null")
  if(unlink(pending)!=0L)stop("Cannot complete reference source preparation.")
  complete<-TRUE;read_ready()
}
