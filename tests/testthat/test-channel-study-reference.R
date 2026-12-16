test_that("whole-Study support review preserves sources and retains coverage after unavailable topology", {
  root<-withr::local_tempdir();context<-file.path(root,"study.gpkg");event<-file.path(root,"event.gpkg")
  writeLines("context",context);writeLines("event",event)
  hash<-function(path){con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  line<-sf::st_sf(reach_id="r1",ReachName="R1",reach_order=1L,geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(100,0))),crs=26915))
  r<-terra::rast(nrows=2,ncols=2,xmin=0,xmax=100,ymin=0,ymax=100,crs="EPSG:26915");terra::values(r)<-100
  dem<-file.path(root,"dem.tif");terra::writeRaster(r,dem)
  source<-list(context_sha256=hash(context),event_sha256=hash(event))
  profile<-list(reference_context_m=400,source_margin_m=200)
  inputs<-list(source=source,profile=profile,streams=list(s=list(bundle=list(stream_name="Stream",dem=dem,
    flowline=list(flowlines=line,stream_flowline=line)),reaches=list(list(rem=list(),line=line,points=line)))),connections=NULL)
  key<-unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  request<-list(inputs=inputs,key=key,context=list(path=context,group_path=event),directory=file.path(root,key))
  areas<-sf::st_sf(level="Stream",id="s",role=c("reference","source"),geometry=rep(sf::st_geometry(sf::st_buffer(line,20)),2))
  counts<-new.env();counts$coverage<-0L
  with_mocked_bindings({
    result<-channel_study_reference_job(request,function(...)stop("No REM work"),function(...)stop("No reference work"),NULL)
    expect_null(result$topology)
    expect_identical(result$status,"REFERENCE_TOPOLOGY_UNAVAILABLE")
    expect_match(result$topology_error,"No REM work|every Stream")
    expect_identical(readLines(context),"context");expect_identical(readLines(event),"event")
    reopened<-channel_study_reference_job(request,NULL,NULL,NULL)
    expect_true(reopened$reused)
    retried<-channel_study_reference_job(request,function(...)stop("retry witness"),NULL,NULL,retry_failed=TRUE)
    expect_false(retried$reused)
    expect_true(retried$coverage_reused)
    expect_match(retried$topology_error,"retry witness")
    expect_equal(counts$coverage,1L)
    expect_true(any(grepl("-failed-",basename(list.dirs(root,recursive=FALSE)))))
    writeLines("changed",event)
    expect_error(channel_study_reference_job(request,NULL,NULL,NULL),"inputs changed")
  },event_processing_support=function(...)list(profile=profile,areas=areas),
    channel_reference_support=function(...){counts$coverage<-counts$coverage+1L;list(coverage=data.frame(domain="source",requested_cells=100,valid_cells=50,missing_cells=50),
      terminals=sf::st_sf(end="upstream",available_route_context_m=0,requested_context_m=400,
        route_context_status="SHORT_ROUTE_CONTEXT",geometry=sf::st_centroid(sf::st_geometry(line))))},.package="fluvgeo")
})

test_that("Study reference requests preserve session channel choices and exclude XS controls", {
  line<-sf::st_sf(reach_id="r1",reach_order=1L,geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(100,0))),crs=26915))
  points<-sf::st_sf(reach_id="r1",geometry=sf::st_sfc(sf::st_point(c(0,0)),crs=26915))
  value<-list(context=list(path="study.gpkg"),saved=list(inputs=list(source="fixed"),points=points,connections=list()),
    bundle=list(s=list(flowline=list(flowlines=line))))
  draft<-list(settings=list(channel=103,floodplain=109,spacing_m=20,centerline_spacing_m=2,smoothing_refinements=2L))
  store<-list(cross_section_read=function(...)draft,cross_section_rem_request=function(...)list(key="rem"))
  profile<-list(reference_context_m=400,source_margin_m=200)
  first<-channel_study_reference_request(value,store,profile)
  draft$settings$floodplain<-110;draft$settings$spacing_m<-40
  expect_identical(first$key,channel_study_reference_request(value,store,profile)$key)
  current<-list(r1=list(channel_elevation=104,centerline_spacing_m=3,smoothing_refinements=1L))
  selected<-channel_study_reference_request(value,store,profile,current)
  expect_identical(selected$inputs$streams$s$reaches[[1]]$settings$channel,104)
  expect_identical(selected$inputs$streams$s$reaches[[1]]$settings_origin,"SESSION_REVIEW")
  expect_false(identical(first$key,selected$key))
  tied<-channel_study_reference_request(value,store,profile,review_equal_cost=TRUE)
  expect_true(tied$inputs$review_equal_cost)
  expect_false(first$inputs$review_equal_cost)
  expect_false(identical(first$key,tied$key))
})

test_that("supported Study orchestration constructs native topology without requiring every fringe cell", {
  root<-withr::local_tempdir();context<-file.path(root,"study");event<-file.path(root,"event")
  writeLines("context",context);writeLines("event",event)
  hash<-function(path){con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  line<-function(id,coords)sf::st_sf(reach_id=id,ReachName=id,reach_order=1L,
    geometry=sf::st_sfc(sf::st_linestring(matrix(coords,ncol=2,byrow=TRUE)),crs=26915))
  parent<-line("parent",c(0,0,1000,0));child<-line("child",c(200,0,500,0,700,400))
  shared<-sf::st_sf(geometry=sf::st_sfc(sf::st_polygon(list(matrix(c(200,-22,800,-18,802,21,533,23,636,236,599,255,488,26,198,18,200,-22),ncol=2,byrow=TRUE))),crs=26915))
  channels<-list(parent=sf::st_sf(geometry=sf::st_union(sf::st_geometry(sf::st_buffer(parent,20)),sf::st_geometry(shared))),
    child=sf::st_sf(geometry=sf::st_union(sf::st_geometry(shared),sf::st_geometry(sf::st_buffer(line("arm",c(500,0,700,400)),20)))))
  references<-list(parent=parent,child=child)
  r<-terra::rast(nrows=2,ncols=2,xmin=0,xmax=1000,ymin=0,ymax=1000,crs="EPSG:26915");terra::values(r)<-100
  dem<-file.path(root,"dem.tif");terra::writeRaster(r,dem)
  streams<-lapply(names(references),function(id)list(bundle=list(stream_name=id,dem=dem,
    flowline=list(flowlines=references[[id]],stream_flowline=references[[id]])),
    reaches=list(list(line=references[[id]],points=references[[id]],rem=list(),
      settings=list(channel=103,centerline_spacing_m=5,smoothing_refinements=2L)))))
  names(streams)<-names(references)
  profile<-list(reference_context_m=400,source_margin_m=200)
  inputs<-list(source=list(context_sha256=hash(context),event_sha256=hash(event)),profile=profile,streams=streams,
    connections=data.frame(stream_id=c("parent","child"),downstream_stream_id=c(NA,"parent"),confluence_measure_km=c(0,999)))
  key<-unclass(as.character(openssl::sha256(serialize(inputs,NULL,version=3))))
  request<-list(inputs=inputs,key=key,context=list(path=context,group_path=event),directory=file.path(root,key))
  areas<-do.call(rbind,lapply(names(references),function(id)sf::st_sf(level="Stream",id=id,role=c("reference","source"),
    geometry=rep(sf::st_geometry(sf::st_buffer(references[[id]],30)),2))))
  with_mocked_bindings({
    x<-channel_study_reference_job(request,function(...)list(reference_path="expanded"),
      function(id)list(reference=references[[id]],channel=channels[[id]]),
      function(artifact,context,bundle,line,...)line$reach_id[1])
    expect_identical(x$status,"TOPOLOGY_REVIEW_CANDIDATE")
    expect_equal(x$topology$diagnostics$duplicate_length_m,0,tolerance=1e-6)
    expect_lt(x$topology$measures$mouth_offset_m[2],1000)
    expect_true(any(x$coverage$missing_cells>0))
    expect_identical(x$topology$diagnostics$computational_support,"UNQUALIFIED")
    request$inputs$attempt<-"collect-independent-failures"
    request$key<-unclass(as.character(openssl::sha256(serialize(request$inputs,NULL,version=3))))
    request$directory<-file.path(root,request$key)
    attempted<-character()
    failed<-channel_study_reference_job(request,function(...)list(reference_path="expanded"),
      function(id){attempted<<-c(attempted,id);stop(paste("missing core",id))},
      function(artifact,context,bundle,line,...)line$reach_id[1])
    expect_identical(attempted,c("parent","child"))
    expect_identical(failed$status,"REFERENCE_TOPOLOGY_UNAVAILABLE")
    expect_equal(nrow(failed$reference_failures),2)
    expect_match(failed$topology_error,"parent parent reference: missing core parent")
    expect_match(failed$topology_error,"child child reference: missing core child")
    expect_null(failed$topology)
  },event_processing_support=function(...)list(profile=profile,areas=areas),
    channel_reference_support=function(...)list(coverage=data.frame(domain="source",requested_cells=100,valid_cells=90,missing_cells=10),
      terminals=sf::st_sf(end="upstream",available_route_context_m=0,requested_context_m=400,
        route_context_status="SHORT_ROUTE_CONTEXT",geometry=sf::st_sfc(sf::st_point(c(0,0)),crs=26915))),.package="fluvgeo")
})

test_that("finishing a support review preserves unsaved XS edits and only resumes deferred layout", {
  f<-cross_section_review_fixture();f$layout$unsaved_edit_marker<-"retain"
  result<-list(profile=list(reference_context_m=400,source_margin_m=200),event_profile_matches=FALSE,
    coverage=data.frame(stream_name="Stream",domain="source",requested_cells=100,valid_cells=90,missing_cells=10),
    terminals=sf::st_sf(stream_name="Stream",end="upstream",available_route_context_m=0,
      requested_context_m=400,route_context_status="SHORT_ROUTE_CONTEXT",
      geometry=sf::st_sfc(sf::st_point(c(0,0)),crs=26915)))
  shiny::testServer(cross_section_review_server,args=list(context=function()NULL,
    store=list(),events=NULL,active=function()FALSE,revision=function()0L),{
    session$flushReact();layout(f$layout);editing(list(id="sample-1",vertex=1L));session$flushReact()
    original<-layout();armed<-editing()
    assign("study_reference_job",list(is_alive=function()FALSE,get_result=function()result),envir=environment(stop_study_reference_job))
    study_reference_revision(1L);session$flushReact()
    expect_identical(layout(),original)
    expect_identical(editing(),armed)
    expect_identical(layout_resume(),0L)
    expect_identical(study_reference_result()$profile,result$profile)
    assign("study_reference_job",list(is_alive=function()FALSE,get_result=function()simpleError("review failed")),envir=environment(stop_study_reference_job))
    study_reference_revision(3L);session$flushReact()
    expect_identical(layout(),original)
    expect_identical(editing(),armed)
    assign("layout_waiting_for_study",TRUE,envir=environment(resume_layout))
    assign("study_reference_job",list(is_alive=function()FALSE,get_result=function()result),envir=environment(stop_study_reference_job))
    study_reference_revision(5L);session$flushReact()
    expect_identical(layout_resume(),1L)
    expect_false(get("layout_waiting_for_study",envir=environment(resume_layout)))
  })
})

test_that("permitted guide excursions have an explicit example review and map zoom", {
  f<-cross_section_review_fixture()
  guide<-sf::st_sf(geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(10,0))),crs=26915))
  result<-list(profile=list(reference_context_m=400,source_margin_m=200),event_profile_matches=TRUE,
    topology=NULL,topology_error="remaining review",
    coverage=data.frame(stream_name="Stream",domain="source",requested_cells=10,valid_cells=10,missing_cells=0),
    terminals=sf::st_sf(stream_name="Stream",end="upstream",available_route_context_m=400,
      requested_context_m=400,route_context_status="CONTEXT_PRESENT",geometry=sf::st_sfc(sf::st_point(c(0,0)),crs=26915)),
    guide_review_evidence=list(r1=list(stream_name="Stream",reach_name="R1",
      outside_length_m=10,permitted=TRUE,owned_flowline=guide,uncovered_flowline=guide,
      channel=sf::st_buffer(guide,5))))
  shiny::testServer(cross_section_review_server,args=list(context=function()NULL,
    store=list(),events=NULL,active=function()FALSE,revision=function()0L),{
    session$flushReact();study_reference_result(result);session$flushReact()
    expect_match(paste(as.character(output$study_reference_result),collapse=""),"Flowline/channel example")
    expect_match(paste(as.character(output$study_reference_result),collapse=""),"Zoom to guide example")
    expect_match(as.character(output$study_reference_guides),"R1")
    expect_no_error({session$setInputs(study_reference_guide="r1",review_study_guide=1L);session$flushReact()})
    expect_null(layout())
  })
})
