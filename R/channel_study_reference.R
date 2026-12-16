# Explicit whole-Study review; opening the XS tab never starts this work.
channel_study_reference_request <- function(value,store,profile,records=list(),review_equal_cost=FALSE) {
  context<-value$context
  independent<-if(!is.null(context$processing_support))channel_reference_source_request(value) else NULL
  streams<-lapply(value$bundle,function(bundle) {
    lines<-bundle$flowline$flowlines[order(bundle$flowline$flowlines$reach_order),,drop=FALSE]
    reaches<-lapply(seq_len(nrow(lines)),function(i) {
      line<-lines[i,,drop=FALSE];id<-line$reach_id[1]
      draft<-if(is.null(value$saved))NULL else store$cross_section_read(context,value$saved,id)
      fields<-c("channel","centerline_spacing_m","smoothing_refinements")
      settings<-if(is.null(draft))list(channel=103,centerline_spacing_m=2,smoothing_refinements=2L) else draft$settings[fields]
      origin<-if(is.null(draft))"DEFAULT_NOT_REVIEWED" else "SAVED_DRAFT"
      record<-records[[as.character(id)]]
      if(!is.null(record)) {
        settings<-list(channel=record$channel_elevation,centerline_spacing_m=record$centerline_spacing_m,
          smoothing_refinements=record$smoothing_refinements)
        origin<-"SESSION_REVIEW"
      }
      list(line=line,settings=settings,settings_origin=origin,
        rem=if(is.null(independent))store$cross_section_rem_request(context,value$saved,id) else NULL,
        points=if(is.null(independent))flowline_rem_inputs(value,bundle,id) else NULL)
    })
    list(bundle=bundle,reaches=reaches)
  })
  inputs<-list(schema="FGSTUDIO_STUDY_REFERENCE_REVIEW_2",reference_method="supported-channel-reference-v3",
    topology_method="canonical-interior-shortest-attachment-v2",
    junction_method="upstream-exit-channel-junction-v2",
    review_equal_cost=isTRUE(review_equal_cost),
    source=if(is.null(independent))value$saved$inputs else independent$inputs$source,
    profile=profile,streams=streams,
    connections=if(is.null(independent))value$saved$connections else independent$inputs$connections,
    source_preparation=independent,
    point_support=value$saved$support_point_evidence,
    software=stats::setNames(lapply(c("fgstudio","fluvgeo","sf","terra","centerline","smoothr"),
      function(p)as.character(utils::packageVersion(p))),c("fgstudio","fluvgeo","sf","terra","centerline","smoothr")))
  key<-unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  list(key=key,inputs=inputs,context=context,
    directory=file.path(dirname(context$path),"channel-study-references",key))
}

# Self-contained callr entry. Native fluvgeo functions own spatial computation.
channel_study_reference_job <- function(request,prepare_rem,prepare_reference,reference_request,
                                        prepare_sources=NULL,rem_store=NULL,retry_failed=FALSE) {
  hash<-function(path) {con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  if(!grepl("^[0-9a-f]{64}$",request$key) || basename(request$directory)!=request$key ||
      !identical(unclass(as.character(openssl::sha256(serialize(request$inputs,NULL,version=3)))),request$key))
    stop("Invalid Study reference review identity.")
  verify<-function() {
  if(!identical(hash(request$context$path),request$inputs$source$context_sha256) ||
      !identical(hash(request$context$group_path),request$inputs$source$event_sha256))
    stop("Study or Event inputs changed; reopen this review.")
  if(identical(request$inputs$source$schema,"FGSTUDIO_REFERENCE_SOURCE_INPUTS_1") &&
      any(!vapply(request$inputs$source$streams,function(s)identical(hash(s$hydro),s$hydro_sha256) &&
        identical(hash(s$flowline),s$flowline_sha256),logical(1))))
    stop("Reference source inputs changed; reopen this review.")
  }
  verify();previous<-NULL
  index<-file.path(request$directory,"manifest.rds");path<-file.path(request$directory,"result.rds")
  if(file.exists(index)) {
    manifest<-readRDS(index)
    if(!identical(manifest$key,request$key) || !file.exists(path) || !identical(hash(path),manifest$sha256))
      stop("The saved Study reference review is incomplete or changed.")
    result<-readRDS(path)
    if(!isTRUE(retry_failed) || !identical(result$status,"REFERENCE_TOPOLOGY_UNAVAILABLE")) {
      result$reused<-TRUE;return(result)
    }
    previous<-result
  }
  fs::dir_create(dirname(request$directory))
  staging<-tempfile("study-reference-pending-",tmpdir=dirname(request$directory));dir.create(staging)
  root<-normalizePath(dirname(request$directory),winslash="/",mustWork=TRUE)
  if(!identical(dirname(normalizePath(staging,winslash="/",mustWork=TRUE)),root))stop("Invalid Study review staging path.")
  on.exit(unlink(staging,recursive=TRUE),add=TRUE)
  context<-request$context;x<-request$inputs
  phase<-function(message){cat("FGSTUDIO_STUDY_PHASE:",message,"\n",sep="");utils::flush.console()}
  support<-fluvgeo::event_processing_support(context$path,context$group_path,profile=x$profile)
  coverage<-terminals<-list()
  for(id in names(x$streams)) {
    stream<-x$streams[[id]];bundle<-stream$bundle
    directory<-file.path(staging,id);dir.create(directory)
    if(!is.null(previous)) {
      coverage[[id]]<-previous$coverage[previous$coverage$stream_id==id,,drop=FALSE]
      terminals[[id]]<-previous$terminals[previous$terminals$stream_id==id,,drop=FALSE]
      files<-list.files(file.path(request$directory,id),pattern="\\.tif$",full.names=TRUE)
      if(length(files) && !all(file.copy(files,directory)))stop("Cannot retain verified coverage evidence for retry.")
      next
    }
    phase(paste("Checking whole-route and terminal terrain:",bundle$stream_name))
    lines<-bundle$flowline$flowlines[order(bundle$flowline$flowlines$reach_order),,drop=FALSE]
    coords<-lapply(seq_len(nrow(lines)),function(i)sf::st_coordinates(lines[i,])[,1:2,drop=FALSE])
    owned<-sf::st_sf(geometry=sf::st_sfc(sf::st_linestring(do.call(rbind,
      lapply(seq_along(coords),function(i)if(i==1)coords[[i]] else coords[[i]][-1,,drop=FALSE]))),crs=sf::st_crs(lines)))
    area<-support$areas[support$areas$level=="Stream" & support$areas$id==id,,drop=FALSE]
    checked<-fluvgeo::channel_reference_support(owned,area[area$role=="reference",],area[area$role=="source",],
      terra::rast(bundle$dem),directory,x$profile$reference_context_m,bundle$flowline$stream_flowline,
      source_margin_m=x$profile$source_margin_m)
    checked$coverage$stream_name<-bundle$stream_name;checked$coverage$stream_id<-id
    checked$terminals$stream_id<-id;checked$terminals$stream_name<-bundle$stream_name
    coverage[[id]]<-checked$coverage;terminals[[id]]<-checked$terminals
  }
  result<-list(coverage=do.call(rbind,coverage),terminals=do.call(rbind,terminals),profile=x$profile,
    source_inputs=x$source,software=x$software,point_support=x$point_support,
    settings=lapply(x$streams,function(stream)lapply(stream$reaches,function(reach)
      list(reach_id=as.character(reach$line$reach_id[1]),settings=reach$settings,origin=reach$settings_origin))),
    topology=NULL,status="SOURCE_SUPPORT_INCOMPLETE",reused=FALSE,coverage_reused=!is.null(previous))
  current<-fluvgeo::event_processing_support(context$path,context$group_path)
  supported<-!is.null(current) && identical(current$profile$reference_context_m,x$profile$reference_context_m) &&
    identical(current$profile$source_margin_m,x$profile$source_margin_m)
  # Coverage is evidence, not a universal all-buffer eligibility rule. A
  # supported Event may still produce a unique core/topology candidate while
  # retaining incomplete fringe/terminal evidence; it cannot thereby qualify it.
  if(supported) {
    core_support<-list();ownership<-list();failures<-list();failed_evidence<-list();prepared_references<-list();guide_evidence<-list();transition_evidence<-list()
    topology<-tryCatch({
    if(!is.null(x$source_preparation)) {
      if(!is.function(prepare_sources) || !is.function(rem_store))stop("Reference source preparation is unavailable.")
      prepared<-prepare_sources(x$source_preparation)
      adapter<-rem_store(function(key)context$path,function(key,event)context$group_path)
      result$source_preparation<-list(key=x$source_preparation$key,path=prepared$path)
      result$point_support<-prepared$support_point_evidence
      for(id in names(x$streams))for(i in seq_along(x$streams[[id]]$reaches)) {
        reach<-x$streams[[id]]$reaches[[i]]
        reach$rem<-adapter$cross_section_rem_request(context,prepared,as.character(reach$line$reach_id[1]))
        reach$points<-prepared$support_points[prepared$support_points$stream_id==id,,drop=FALSE]
        x$streams[[id]]$reaches[[i]]<-reach
      }
    }
    references<-channels<-list();reach_evidence<-list();preparations<-list();artifacts<-list()
    inspect<-function(geometry,artifact,stream,reach,index,stage) {
      if(is.null(artifact$neighborhood_path))return(NULL)
      folder<-file.path(staging,stream$bundle$stream_id,paste0(stage,"-",index))
      dir.create(folder,recursive=TRUE)
      checked<-fluvgeo::channel_reference_core_support(geometry,terra::rast(stream$bundle$dem),
        terra::rast(artifact$reference_path),terra::rast(artifact$neighborhood_path),
        reach$rem$recipe$focal_cells,folder)$coverage
      checked$stream_id<-stream$bundle$stream_id;checked$stream_name<-stream$bundle$stream_name
      checked$reach_id<-as.character(reach$line$reach_id[1]);checked$reach_name<-as.character(reach$line$ReachName[1])
      checked$stage<-stage;checked
    }
    for(id in names(x$streams)) {
      stream<-x$streams[[id]];records<-lapply(stream$reaches,function(reach) {
        tryCatch({
        phase(paste("Preparing supported reference:",stream$bundle$stream_name,reach$line$ReachName[1]))
        artifact<-prepare_rem(reach$rem,stream$bundle$dem,reach$line,reach$points)
        if(is.null(artifact$reference_path))stop("Expanded reference REMs are required for Study topology.")
        record<-prepare_reference(reference_request(artifact,context,stream$bundle,reach$line,
          reach$settings$channel,reach$settings$centerline_spacing_m,reach$settings$smoothing_refinements))
        if(!is.null(record$diagnostics$guide_outside_channel_m) && record$diagnostics$guide_outside_channel_m>1e-6)
          guide_evidence[[as.character(reach$line$reach_id[1])]]<<-list(
            stream_name=stream$bundle$stream_name,reach_name=as.character(reach$line$ReachName[1]),
            channel=record$source_channel,owned_flowline=record$owned_flowline,
            uncovered_flowline=record$guide_outside_channel,
            outside_length_m=record$diagnostics$guide_outside_channel_m,permitted=TRUE)
        record$rem_artifact<-artifact;record
        },error=function(e) {
          if(inherits(e,"channel_reference_component_error"))
            failed_evidence[[as.character(reach$line$reach_id[1])]]<<-list(
              stream_name=stream$bundle$stream_name,reach_name=as.character(reach$line$ReachName[1]),
              channel=e$source_channel,owned_flowline=e$owned_flowline,uncovered_flowline=e$uncovered_flowline)
          failures[[length(failures)+1L]]<<-data.frame(stream_id=id,
            stream_name=stream$bundle$stream_name,reach_id=as.character(reach$line$reach_id[1]),
            reach_name=as.character(reach$line$ReachName[1]),error=conditionMessage(e))
          NULL
        })
      })
      preparations[[id]]<-lapply(records,function(record)if(is.null(record))NULL else list(key=record$key,path=record$path))
      ready<-which(!vapply(records,is.null,logical(1)))
      prepared_references[[id]]<-lapply(records[ready],`[[`,"reference")
      if(any(vapply(records,is.null,logical(1))))next
      spacing<-min(vapply(stream$reaches,function(reach)reach$settings$centerline_spacing_m,numeric(1)))
      phase(paste("Connecting Reach references:",stream$bundle$stream_name))
      assembled<-tryCatch(fluvgeo::reconcile_channel_reach_sequence(lapply(records,`[[`,"reference"),
        lapply(records,`[[`,"channel"),lapply(stream$reaches,`[[`,"line"),spacing,review_equal_cost=isTRUE(x$review_equal_cost)),
        error=function(e)e)
      if(inherits(assembled,"error")) {
        if(inherits(assembled,"channel_reference_transition_error")) {
          transition_evidence[[id]]<-unclass(assembled)
          transition_evidence[[id]]$stream_name<-stream$bundle$stream_name
        }
        failures[[length(failures)+1L]]<-data.frame(stream_id=id,stream_name=stream$bundle$stream_name,
          reach_id=NA_character_,reach_name="Reach assembly",error=conditionMessage(assembled))
        next
      }
      for(j in seq_along(assembled$seams)) {
        seam<-assembled$seams[[j]]
        if(!is.null(seam$attachment_alternatives))transition_evidence[[paste(id,j,sep="|")]]<-list(
          stream_name=stream$bundle$stream_name,
          downstream_reach=as.character(stream$reaches[[j]]$line$ReachName[1]),
          upstream_reach=as.character(stream$reaches[[j+1L]]$line$ReachName[1]),
          alternatives=seam$attachment_alternatives,shared_channel=seam$overlap,
          source_boundary=seam$source_boundary)
      }
      reach_evidence[[id]]<-assembled
      artifacts[[id]]<-lapply(records,`[[`,"rem_artifact")
      phase(paste("Checking retained reference cells:",stream$bundle$stream_name))
      core_support[[id]]<-do.call(rbind,lapply(seq_along(records),function(i)
        inspect(assembled$reaches[[i]],artifacts[[id]][[i]],stream,stream$reaches[[i]],i,"REACH_ASSEMBLY")))
      parent<-x$connections$downstream_stream_id[match(id,x$connections$stream_id)]
      references[[id]]<-if(length(parent)==1L && !is.na(parent))
        assembled$downstream_context_reference else assembled$reference
      channels[[id]]<-sf::st_sf(geometry=sf::st_union(do.call(c,lapply(records,function(r)sf::st_geometry(r$channel)))))
    }
    if(length(failures)) {
      failed<-do.call(rbind,failures)
      stop(paste(paste(failed$stream_name,failed$reach_name,"reference:",failed$error),collapse="\n"),call.=FALSE)
    }
    junction_spacing<-min(vapply(x$streams,function(stream)
      min(vapply(stream$reaches,function(reach)reach$settings$centerline_spacing_m,numeric(1))),numeric(1)))
    phase("Resolving declared Stream junctions and tributary ownership...")
    network<-fluvgeo::connect_channel_reference_network(references,channels,x$connections,junction_spacing)
    for(id in names(x$streams)) {
      stream<-x$streams[[id]]
      phase(paste("Partitioning final Reach ownership:",stream$bundle$stream_name))
      lines<-do.call(rbind,lapply(stream$reaches,`[[`,"line"))
      controls<-if(length(reach_evidence[[id]]$seams))
        do.call(rbind,lapply(reach_evidence[[id]]$seams,`[[`,"boundary")) else NULL
      ownership[[id]]<-fluvgeo::channel_reference_reach_ownership(network$references[[id]],lines,controls)
      core_support[[id]]<-do.call(rbind,lapply(seq_along(stream$reaches),function(i) {
        inspect(ownership[[id]]$reaches[i,,drop=FALSE],artifacts[[id]][[i]],stream,
          stream$reaches[[i]],i,"CONNECTED_STUDY")
      }))
    }
    list(network=network,reaches=reach_evidence,preparations=preparations)
    },error=function(e)e)
    if(inherits(topology,"error")) {
      result$status<-"REFERENCE_TOPOLOGY_UNAVAILABLE";result$topology_error<-conditionMessage(topology)
    } else {
      result$topology<-topology$network;result$reach_evidence<-topology$reaches
      result$reference_preparations<-topology$preparations
      result$status<-"TOPOLOGY_REVIEW_CANDIDATE"
    }
    result$core_support<-do.call(rbind,core_support)
    result$reach_ownership<-ownership
    result$reference_failures<-if(length(failures))do.call(rbind,failures) else NULL
    result$failed_reference_evidence<-failed_evidence
    result$prepared_references<-prepared_references
    result$guide_review_evidence<-guide_evidence
    result$transition_review_evidence<-transition_evidence
    if(exists("reach_evidence",inherits=FALSE))result$reach_evidence<-reach_evidence
    if(exists("preparations",inherits=FALSE))result$reference_preparations<-preparations
  } else if(!supported)result$status<-"EVENT_REWORK_REQUIRED"
  result$event_profile_matches<-supported
  verify();saveRDS(result,file.path(staging,"result.rds"))
  manifest<-list(key=request$key,sha256=hash(file.path(staging,"result.rds")),
    schema="FGSTUDIO_STUDY_REFERENCE_REVIEW_2",status=result$status,profile=x$profile,
    reference_method=x$reference_method,topology_method=x$topology_method,junction_method=x$junction_method,
    review_equal_cost=isTRUE(x$review_equal_cost),
    source_inputs=x$source,settings=result$settings,software=x$software)
  saveRDS(manifest,file.path(staging,"manifest.rds"))
  jsonlite::write_json(manifest,file.path(staging,"provenance.json"),auto_unbox=TRUE,pretty=TRUE)
  archived<-NULL
  if(!is.null(previous)) {
    target<-normalizePath(request$directory,winslash="/",mustWork=TRUE)
    archived<-tempfile(paste0(request$key,"-failed-"),tmpdir=root)
    if(tolower(dirname(target))!=tolower(root) ||
        tolower(dirname(normalizePath(archived,winslash="/",mustWork=FALSE)))!=tolower(root) ||
        !file.rename(target,archived))stop("Cannot retain the preceding failed Study review.")
  }
  if(!file.rename(staging,request$directory)) {
    if(!is.null(archived))file.rename(archived,request$directory)
    stop("Cannot retain the Study reference review.")
  }
  result
}
