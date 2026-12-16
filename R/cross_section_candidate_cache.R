# Generated previews are reusable computation, not analyst-saved drafts.
cross_section_candidate_request <- function(artifact,selection,settings) {
  con<-file(artifact$path,"rb");on.exit(close(con))
  inputs<-list(schema="FGSTUDIO_XS_PREVIEW_INPUTS_1",method="polygon-centerline-v12",
    source=selection$inputs,rem_key=artifact$key,
    rem_sha256=unclass(as.character(openssl::sha256(con))),line=selection$line,
    settings=settings,software=lapply(c("fgstudio","fluvgeo","sf","terra","centerline","smoothr"),
      function(p)as.character(utils::packageVersion(p))))
  key<-unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  list(key=key,inputs=inputs,path=artifact$path,
    directory=file.path(dirname(selection$context$path),"cross-section-candidates",key))
}

# Self-contained for callr. NULL compute performs a read-only cache lookup.
cross_section_candidate_job <- function(request,compute=NULL) {
  hash<-function(path) {con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  if(!grepl("^[0-9a-f]{64}$",request$key) || basename(request$directory)!=request$key ||
      !identical(unclass(as.character(openssl::sha256(serialize(request$inputs,NULL,version=3)))),request$key))
    stop("Invalid generated-preview cache identity.")
  read_ready<-function() {
    index<-file.path(request$directory,"manifest.rds")
    if(!file.exists(index))return(NULL)
    manifest<-readRDS(index);path<-file.path(request$directory,"preview.rds")
    if(!identical(manifest$inputs,request$inputs) || !file.exists(path) ||
        !identical(hash(path),manifest$sha256))stop("The generated cross-section preview cache is incomplete or changed.")
    result<-readRDS(path);result$reused<-TRUE;result
  }
  ready<-read_ready();if(!is.null(ready) || is.null(compute))return(ready)
  if(!identical(hash(request$path),request$inputs$rem_sha256))stop("The REM changed before preview generation.")
  settings<-request$inputs$settings
  # Existing native worker owns the method; this layer adds persistence only.
  # Keep regions independently reusable when only XS spacing/direction changes.
  # A flat directory avoids nested hash lengths in ordinary Windows paths.
  regions<-file.path(dirname(dirname(request$directory)),"cross-section-regions")
  fs::dir_create(regions)
  result<-compute(path=request$path,line=request$inputs$line,channel=settings$channel,
    floodplain=settings$floodplain,spacing=settings$spacing_m,window=settings$tangent_distance_m,
    smoothing=settings$smoothing_refinements,boundary_spacing=settings$centerline_spacing_m,
    overbank_angle=settings$overbank_angle_limit_deg,overbank_bends=settings$allow_overbank_bends,
    region_directory=regions,cache_identity=request$inputs[c("source","rem_key","rem_sha256","line","software")])
  if(is.null(result$layout))return(result)
  fs::dir_create(dirname(request$directory))
  staging<-tempfile("xs-preview-pending-",tmpdir=dirname(request$directory));dir.create(staging)
  root<-normalizePath(dirname(request$directory),winslash="/",mustWork=TRUE)
  if(!identical(dirname(normalizePath(staging,winslash="/",mustWork=TRUE)),root))stop("Invalid preview staging path.")
  on.exit(unlink(staging,recursive=TRUE),add=TRUE)
  path<-file.path(staging,"preview.rds");saveRDS(result,path)
  saveRDS(list(inputs=request$inputs,sha256=hash(path)),file.path(staging,"manifest.rds"))
  # RDS-only output has no GDAL directory handles. A complete directory is
  # published atomically; simultaneous sessions may reuse the first publisher.
  if(!file.rename(staging,request$directory)) {
    ready<-read_ready();if(!is.null(ready))return(ready)
    stop("Cannot retain the generated cross-section preview.")
  }
  result$reused<-FALSE;result
}
