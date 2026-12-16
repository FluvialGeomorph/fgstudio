connection_review_fixture <- function() {
  line<-function(x)sf::st_sf(geometry=sf::st_sfc(sf::st_linestring(matrix(x,ncol=2,byrow=TRUE)),crs=26915))
  original<-rbind(line(c(0,0,60,0)),line(c(40,2,100,2)))
  adjusted<-rbind(line(c(0,0,50,1)),line(c(50,1,100,2)))
  shared<-sf::st_sf(geometry=sf::st_buffer(sf::st_geometry(line(c(40,1,60,1))),10))
  point<-sf::st_sf(geometry=sf::st_sfc(sf::st_point(c(50,1)),crs=26915))
  alternatives<-rbind(line(c(40,1,50,0,60,1)),line(c(40,1,50,2,60,1)))
  alternatives$alternative<-1:2
  alternatives$length_m<-as.numeric(sf::st_length(alternatives))
  alternatives$selected<-c(TRUE,FALSE)
  seam<-list(original=original,reconciled=adjusted,overlap=shared,
    transition=line(c(40,1,60,1)),boundary=point,source_boundary=point,
    attachment_alternatives=alternatives,diagnostics=data.frame(
      method="supported-shared-channel-skeleton-v2",equal_cost_review_required=TRUE))
  setting<-function(id)list(reach_id=id,settings=list(channel=103,
    centerline_spacing_m=2,smoothing_refinements=2L),origin="DEFAULT_NOT_REVIEWED")
  junction<-list(original=original,reconciled=adjusted,shared_channel=shared,
    junction=point,arms=adjusted,parent_id="main",stream_id="east",
    diagnostics=data.frame(method="shared-channel-junction-v2",removed_tributary_tail_m=20))
  list(coverage=data.frame(stream_id=c("main","east"),stream_name=c("Main","East")),
    settings=list(main=list(setting("r1"),setting("r2")),east=list(setting("e1"))),
    core_support=data.frame(reach_id=c("r1","r2","e1"),reach_name=c("R1","R2","E1")),
    reach_evidence=list(main=list(seams=list(seam))),topology=list(junctions=list(east=junction)))
}

test_that("review pairs every stored operation without changing its evidence", {
  x<-connection_review_fixture();before<-serialize(x,NULL)
  cases<-channel_reference_review_cases(x)
  expect_length(cases,2)
  expect_identical(cases[[1]]$label,"Main R1 / R2")
  expect_identical(cases[[2]]$label,"East joins Main")
  expect_identical(cases[[1]]$original,x$reach_evidence$main$seams[[1]]$original)
  expect_identical(cases[[2]]$reconciled,x$topology$junctions$east$reconciled)
  expect_equal(nrow(cases[[1]]$alternatives),2)
  expect_match(cases[[1]]$stage,"before tributary")
  expect_match(cases[[2]]$stage,"downstream processing context")
  expect_identical(serialize(x,NULL),before)
  expect_length(channel_reference_review_cases(NULL),0)
})

test_that("comparison maps and controls operate without shared Points or analysis", {
  x<-connection_review_fixture();before<-serialize(x,NULL)
  shiny::testServer(channel_reference_review_server,args=list(result=function()x),{
    session$setInputs(connection="seam-main-1")
    expect_identical(selected()$kind,"Reach seam")
    v<-view();expect_equal(nrow(v$before),2)
    expect_equal(sf::st_crs(v$after)$epsg,4326)
    first<-paint(FALSE);second<-paint(TRUE)
    fit_calls<-function(widget)Filter(function(call)identical(call$method,"fitBounds"),widget$x$calls)
    expect_identical(fit_calls(first),fit_calls(second))
    expect_match(output$description$html,"Neither route is approved")
    session$setInputs(zoom_alternatives=1,reset=1,focus_node=1)
    session$setInputs(connection="junction-east")
    expect_identical(selected()$kind,"Tributary junction")
    expect_null(view()$boundary)
    expect_s3_class(paint(TRUE),"leaflet")
    session$setInputs(previous=1,next_connection=1)
  })
  expect_identical(serialize(x,NULL),before)
})
