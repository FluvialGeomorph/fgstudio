test_that("precomputed REMs persist across reads and reject changed outputs", {
  root<-withr::local_tempdir();key<-paste(rep("a",64),collapse="")
  request<-list(key=key,directory=file.path(root,key),inputs=list(source="immutable-input"),
    recipe=list(buffer_distance=150,display_max_cells=250000,display_crs="EPSG:3857"))
  raster<-terra::rast(nrows=8,ncols=8,xmin=500000,xmax=500080,ymin=4700000,ymax=4700080,crs="EPSG:26915")
  terra::values(raster)<-100:163
  dem<-file.path(root,"dem.tif");terra::writeRaster(raster,dem)
  calls<-0L
  testthat::with_mocked_bindings({
    expect_null(cross_section_rem_artifact(request))
    first<-cross_section_rem_artifact(request,dem=dem,line=NULL,points=NULL)
    second<-cross_section_rem_artifact(request,dem=dem,line=NULL,points=NULL)
    expect_equal(calls,1L)
    expect_true(file.exists(first$path))
    expect_true(second$precomputed)
    expect_identical(first$path,second$path)
    expect_equal(as.vector(terra::values(terra::rast(first$path))),100:163)
    expect_true(file.exists(file.path(request$directory,"preparation.json")))
    writeLines("changed",second$display)
    expect_null(cross_section_rem_artifact(request))
  },detrend=function(...) {calls<<-calls+1L;list(rem=raster)},.package="fluvgeo")
})

test_that("section numbers stay at the channel for polylines with extra floodplain vertices", {
  f<-cross_section_review_fixture();s<-f$layout$sections[3,]
  xy<-sf::st_coordinates(s)[,1:2]
  sf::st_geometry(s)[[1]]<-sf::st_linestring(rbind(xy[1,],c(46,-22),c(48,-15),xy[2:3,],xy[4,]))
  s$left_bank_vertex<-4L;s$right_bank_vertex<-5L
  points<-cross_section_number_points(s)
  expect_identical(points$Seq,3L)
  expect_equal(unname(sf::st_coordinates(points)[1,]),c(50,0),tolerance=1)
  expect_equal(cross_section_vertex_labels(s)[2:3],paste("Left floodplain bend",1:2))
})

test_that("supported preparation retains context separately from owned XS input and verifies both", {
  root<-withr::local_tempdir();key<-paste(rep("b",64),collapse="")
  r<-terra::rast(nrows=120,ncols=120,xmin=500000,xmax=500120,ymin=4700000,ymax=4700120,crs="EPSG:26915")
  terra::values(r)<-110;terra::units(r)<-"ft"
  dem<-file.path(root,"dem.tif");terra::writeRaster(r,dem)
  reference<-terra::crop(r,terra::ext(500040,500080,4700040,4700080));terra::values(reference)<-1
  owned<-terra::crop(reference,terra::ext(500050,500070,4700050,4700070))
  ref_path<-file.path(root,"reference.tif");own_path<-file.path(root,"owned.tif")
  terra::writeRaster(reference,ref_path,datatype="INT1U",NAflag=255)
  terra::writeRaster(owned,own_path,datatype="INT1U",NAflag=255)
  xy<-expand.grid(POINT_X=seq(500000,500120,10),POINT_Y=seq(4700000,4700120,10));xy$Z<-100
  points<-sf::st_as_sf(xy,coords=c("POINT_X","POINT_Y"),crs=26915,remove=FALSE)
  request<-list(key=key,directory=file.path(root,key),inputs=list(source="context"),
    recipe=list(method="fluvgeo::detrend_supported",buffer_distance=25,focal_cells=11,
      reference_mask=ref_path,ownership_mask=own_path,display_max_cells=250000,display_crs="EPSG:3857"))
  result<-cross_section_rem_artifact(request,dem=dem,points=points)
  expect_equal(terra::ncell(terra::rast(result$reference_path)),1600)
  expect_equal(terra::ncell(terra::rast(result$path)),400)
  expect_equal(terra::units(terra::rast(result$path)),"ft")
  expect_identical(cross_section_rem_artifact(request)$reference_path,result$reference_path)
  expect_true(file.exists(result$neighborhood_path))
  expect_identical(cross_section_rem_artifact(request)$neighborhood_path,result$neighborhood_path)
  record<-readRDS(file.path(request$directory,"preparation.rds"))
  expect_match(record$processing_support$consumer_scope,"OWNED_REACH_XS")
  writeLines("changed",result$reference_path)
  expect_null(cross_section_rem_artifact(request))
})
