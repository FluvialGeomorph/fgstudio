reference_source_fixture<-function(root) {
  context<-file.path(root,"study.gpkg");event<-file.path(root,"event.gpkg")
  writeLines("study",context);writeLines("event",event)
  line<-sf::st_sf(reach_id="r1",ReachName="R1",reach_order=1L,
    geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(100,0))),crs=26915))
  sf::st_write(line,file.path(root,"route.gpkg"),quiet=TRUE)
  dem<-terra::rast(nrows=60,ncols=120,xmin=-10,xmax=110,ymin=-30,ymax=30,crs="EPSG:26915")
  terra::values(dem)<-100;terra::writeRaster(dem,file.path(root,"hydro.tif"))
  area<-sf::st_buffer(line,20);area$stream_id<-"s";area$stream_name<-"Stream"
  profile<-list(reference_context_m=400,source_margin_m=200)
  value<-list(context=list(key="study",group_id="event",path=context,group_path=event,
    streams=area,processing_support=profile),saved=NULL,
    bundle=list(s=list(stream_id="s",stream_name="Stream",dem=file.path(root,"hydro.tif"),
      record=list(result=list(processing_support=list(profile=profile))),
      flowline=list(path=root,files=list(geopackage="route.gpkg"),flowlines=line,stream_flowline=line))))
  areas<-rbind(area,area);areas$level<-"Stream";areas$id<-"s";areas$role<-c("reference","source")
  list(value=value,line=line,area=area,areas=areas,profile=profile)
}

test_that("reference sources reopen without a common Flowline frame and reject changed bytes", {
  f<-reference_source_fixture(withr::local_tempdir())
  request<-channel_reference_source_request(f$value)
  expect_false(any(grepl("measure|offset",names(request$inputs$connections))))
  with_mocked_bindings({
    a<-channel_reference_source_job(request);b<-channel_reference_source_job(request)
    expect_true(all(is.finite(a$support_points$Z)))
    expect_identical(sf::st_as_binary(sf::st_geometry(a$support_points)),sf::st_as_binary(sf::st_geometry(b$support_points)))
    expect_false("points"%in%names(a))
    cat("changed",file=file.path(a$path,a$files$geopackage),append=TRUE)
    expect_error(channel_reference_source_job(request),"incomplete or changed")
    writeLines("changed source",f$value$bundle$s$dem)
    expect_error(channel_reference_source_job(request),"source inputs changed")
  },event_processing_support=function(...)list(areas=f$areas),.package="fluvgeo")
})

test_that("supported Study reference preparation does not require shared Flowline Points", {
  f<-reference_source_fixture(withr::local_tempdir())
  store<-list(cross_section_read=function(...)stop("No owned Points"),cross_section_rem_request=function(...)stop("No early REM"))
  request<-channel_study_reference_request(f$value,store,f$profile)
  expect_null(request$inputs$streams$s$reaches[[1]]$points)
  expect_true(is.list(request$inputs$source_preparation))
  with_mocked_bindings({
    result<-channel_study_reference_job(request,
      function(request,dem,line,points){expect_true(all(is.finite(points$Z)));list(reference_path="expanded")},
      function(...)list(reference=f$line,channel=f$area),function(...)NULL,
      prepare_sources=channel_reference_source_job,
      rem_store=function(...)list(cross_section_rem_request=function(...)list(recipe=list(focal_cells=55))))
    expect_identical(result$status,"TOPOLOGY_REVIEW_CANDIDATE")
    expect_equal(sum(result$reach_ownership$s$reaches$length_m),100)
    expect_true(is.list(result$source_preparation))
    expect_equal(result$point_support$s$excluded_nonfinite_fringe_points,0)
  },event_processing_support=function(...)list(areas=f$areas,profile=f$profile),
    channel_reference_support=function(...)list(coverage=data.frame(domain="source",requested_cells=10,valid_cells=10,missing_cells=0),
      terminals=sf::st_sf(end="upstream",geometry=sf::st_sfc(sf::st_point(c(100,0)),crs=26915))),.package="fluvgeo")
})
