test_that("connection requests use ordered Reach boundaries and independent channel settings", {
  line<-function(a,b)sf::st_linestring(rbind(c(a,0),c(b,0)))
  lines<-sf::st_sf(reach_id=c("r1","r2","r3"),ReachName=c("R1","R2","R3"),reach_order=1:3,
    geometry=sf::st_sfc(line(0,50),line(50,100),line(100,150),crs=26915))
  record<-function(i,level)list(line=lines[i,],channel_elevation=level,reference_geometry_id=paste0("ref",i))
  records<-list(r1=record(1,103),r2=record(2,103.5),r3=record(3,102.8))
  requests<-channel_reference_connection_requests(records,lines[c(3,1,2),],"r2")
  expect_length(requests,2)
  expect_identical(names(requests),c("r1|r2","r2|r3"))
  expect_equal(requests[[1]]$downstream$channel_elevation,103)
  expect_equal(requests[[1]]$upstream$channel_elevation,103.5)
  expect_equal(sf::st_coordinates(requests[[1]]$boundary)[1,1:2],c(X=50,Y=0))
  expect_length(channel_reference_connection_requests(records["r2"],lines,"r2"),0)
  sf::st_geometry(lines)[[2]]<-line(51,100)
  expect_error(channel_reference_connection_requests(records,lines,"r2"),"exact boundary")
})

test_that("reference records exclude floodplain and XS settings and retain exact geometry", {
  f<-cross_section_review_fixture()
  line<-sf::st_sf(reach_id="r1",ReachName="R1",reach_order=1L,geometry=sf::st_sfc(
    sf::st_linestring(rbind(c(0,0),c(200,0))),crs=26915))
  r<-channel_reference_record(f$layout,line,"stream",103,2,2)
  expect_identical(r$reference,f$layout$station_reference)
  expect_identical(r$channel,f$layout$channel_footprint)
  expect_false(any(c("floodplain","spacing_m","sections") %in% names(r)))
  expect_identical(r$reference_geometry_id,f$layout$parameters$reference_geometry_id)
})

test_that("worker session identities preserve section-to-reference relationships", {
  f<-cross_section_review_fixture();x<-cross_section_session_candidates(f$layout)
  expect_false(any(x$sections$candidate_id %in% f$layout$sections$candidate_id))
  expect_true(fluvgeo::check_cross_section_reference(x$sections,x$station_reference,x$reference_positions))
  expect_setequal(x$reference_positions$candidate_id,x$sections$candidate_id)
  expect_true(all(x$boundary_anchors$candidate_id %in% x$sections$candidate_id))
})

test_that("Reach levels remain separate and only channel preparation invalidates reference evidence", {
  f<-cross_section_review_fixture()
  r1<-sf::st_sf(reach_id="r1",ReachName="R1",reach_order=1L,geometry=sf::st_sfc(
    sf::st_linestring(rbind(c(0,0),c(200,0))),crs=26915))
  r2<-r1;r2$reach_id<-"r2";r2$ReachName<-"R2";r2$reach_order<-2L
  shiny::testServer(cross_section_review_server,args=list(context=function()NULL,
    store=list(),events=NULL,active=function()FALSE,revision=function()0L),{
    session$flushReact();selected(list(line=r1,stream_id="stream"))
    session$setInputs(reach="r1",channel=103.5,floodplain=109,centerline_spacing=2,smoothing=2)
    expect_equal(reach_levels()$r1$channel,103.5)
    selected(list(line=r2,stream_id="stream"))
    session$setInputs(reach="r2",channel=103,floodplain=110)
    expect_equal(reach_levels()$r1$channel,103.5)
    expect_equal(reach_levels()$r2$channel,103)
    records<-list(r2=channel_reference_record(f$layout,r2,"stream",103,2,2))
    reference_records(records);session$flushReact()
    session$setInputs(floodplain=111,spacing=30)
    expect_identical(reference_records(),records)
    session$setInputs(channel=103.2)
    expect_null(reference_records()$r2)
    expect_equal(reach_levels()$r1$channel,103.5)
  })
})
