reference_preparation_fixture <- function(root) {
  hash <- function(path) {con<-file(path,"rb");on.exit(close(con));unclass(as.character(openssl::sha256(con)))}
  r <- terra::rast(nrows=40,ncols=240,xmin=-20,xmax=220,ymin=-20,ymax=20,crs="EPSG:26915")
  xy <- terra::xyFromCell(r,seq_len(terra::ncell(r)))
  terra::values(r) <- ifelse(abs(xy[,2])<5,100,110)
  path <- file.path(root,"reference-rem.tif");terra::writeRaster(r,path)
  context <- list(path=file.path(root,"context.gpkg"),group_path=file.path(root,"event.gpkg"))
  writeLines("context",context$path);writeLines("event",context$group_path)
  saveRDS(list(inputs=list(context_sha256=hash(context$path),event_sha256=hash(context$group_path))),
    file.path(root,"preparation.rds"))
  line <- function(a,b)sf::st_sf(reach_id="r1",geometry=sf::st_sfc(
    sf::st_linestring(rbind(c(a,0),c(b,0))),crs=26915))
  list(artifact=list(reference_path=path,reference_sha256=hash(path),key="rem-key",
      processing_support=list(requested_cells=9600,available_cells=9600)),
    context=context,bundle=list(stream_id="stream",flowline=list(stream_flowline=line(-10,210))),
    line=line(20,180),channel=103,spacing=2,smoothing=2)
}

test_that("expanded reference identity tracks exact inputs and excludes unrelated layout controls", {
  f <- reference_preparation_fixture(withr::local_tempdir())
  first <- do.call(channel_reference_preparation_request,f)
  expect_identical(first,do.call(channel_reference_preparation_request,f))
  f$channel<-103.1
  expect_false(identical(first$key,do.call(channel_reference_preparation_request,f)$key))
  f$channel<-103;f$artifact$reference_sha256<-"different"
  expect_false(identical(first$key,do.call(channel_reference_preparation_request,f)$key))
  f$artifact$reference_path<-NULL
  expect_null(do.call(channel_reference_preparation_request,f))
  expect_false(any(c("floodplain","xs_spacing","tangent_distance") %in% names(first$inputs)))
})

test_that("reference preparation checksum-reopens exact geometry and rejects stale or corrupt evidence", {
  f <- reference_preparation_fixture(withr::local_tempdir())
  request <- do.call(channel_reference_preparation_request,f)
  area <- sf::st_sf(role="reference",level="Reach",id="r1",geometry=sf::st_as_sfc(
    sf::st_bbox(c(xmin=-20,ymin=-20,xmax=220,ymax=20),crs=sf::st_crs(26915))))
  calls <- 0L
  with_mocked_bindings({
    first <- channel_reference_preparation_job(request)
    expect_identical(calls,1L)
    second <- channel_reference_preparation_job(request)
    expect_identical(calls,1L)
    expect_identical(sf::st_as_binary(sf::st_geometry(first$reference)),
      sf::st_as_binary(sf::st_geometry(second$reference)))
    expect_identical(first$reference$reference_geometry_id,second$reference$reference_geometry_id)
    expect_identical(first$diagnostics$status,"REVIEW_CANDIDATE")
    expect_true(file.exists(file.path(first$path,"provenance.json")))
    expect_equal(nrow(first$owned_flowline),1)
    writeLines("changed",file.path(first$path,"reference.gpkg"))
    expect_error(channel_reference_preparation_job(request),"incomplete or changed")
    writeLines("new Event",f$context$group_path)
    expect_error(channel_reference_preparation_job(request),"Event inputs changed")
  },event_processing_support=function(...) {calls<<-calls+1L;list(areas=area)},.package="fluvgeo")
})

test_that("connection workers use expanded evidence and reject mixed processing modes", {
  line <- function(y)sf::st_sf(geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,y),c(100,y))),crs=26915))
  record <- list(reference=line(0),channel=NULL,centerline_spacing_m=2,preparation=list(key="support"))
  prepared <- list(reference=line(1),channel=line(2),processing_support=list(available_cells=5),
    diagnostics=data.frame(status="REVIEW_CANDIDATE"),key="prepared-key")
  prepared$reference$reference_geometry_id <- "expanded-reference"
  request <- list(downstream=record,upstream=record,boundary=NULL,
    downstream_name="R1",upstream_name="R2")
  with_mocked_bindings({
    result <- channel_reference_connections_job(list(request),prepare=function(...)prepared)[[1]]
    expect_null(result$error)
    expect_identical(result$downstream$reference,prepared$reference)
    expect_identical(result$downstream$preparation_key,"prepared-key")
    expect_identical(result$result$marker,"expanded")
    request$upstream$preparation<-NULL
    result <- channel_reference_connections_job(list(request),prepare=function(...)prepared)[[1]]
    expect_match(result$error,"different processing modes")
  },reconcile_channel_references=function(downstream,upstream,...) {
    stopifnot(identical(downstream,prepared$reference),identical(upstream,prepared$reference))
    list(marker="expanded")
  },.package="fluvgeo")
})

test_that("supported reference requests do not wait for XS layout or respond to floodplain tuning", {
  f <- reference_preparation_fixture(withr::local_tempdir())
  f$bundle$stream_name <- "Stream"
  f$bundle$flowline$flowlines <- f$line
  shiny::testServer(cross_section_review_server,args=list(context=function()NULL,
    store=list(),events=NULL,active=function()FALSE,revision=function()0L),{
    session$flushReact()
    review(list(bundle=list(stream=f$bundle)))
    selected(list(line=f$line,stream_id="stream",context=f$context))
    session$setInputs(reach="r1",channel=103,floodplain=109,centerline_spacing=2,smoothing=2)
    rem(f$artifact);session$flushReact()
    first <- reference_records()$r1
    expect_null(layout())
    expect_true(is.list(first$preparation))
    session$setInputs(floodplain=110,spacing=30)
    expect_identical(reference_records()$r1,first)
    session$setInputs(channel=103.1)
    expect_false(identical(reference_records()$r1$preparation$key,first$preparation$key))
  })
})

test_that("supported connection review reports owned lengths rather than context endpoint gaps", {
  shiny::testServer(cross_section_review_server,args=list(context=function()NULL,
    store=list(),events=NULL,active=function()FALSE,revision=function()0L),{
    session$flushReact()
    record<-list(preparation_key="prepared",channel_elevation=103,
      support_evidence=list(available_cells=80,requested_cells=100))
    reference<-sf::st_sf(geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(100,0))),crs=26915))
    boundary<-sf::st_sf(geometry=sf::st_sfc(sf::st_point(c(50,0)),crs=26915))
    seam_result(list(list(downstream_name="R2",upstream_name="R3",downstream=record,upstream=record,
      result=list(original=reference,transition=reference,overlap=sf::st_buffer(reference,5),
        boundary=boundary,source_boundary=boundary,
        diagnostics=list(reconciled_length_m=199.87,original_endpoint_gap_m=549.05,boundary_projection_distance_m=0)))))
    session$flushReact()
    html<-as.character(output$reference_connections$html)
    expect_match(html,"199.87 m of connected Reach reference")
    expect_false(grepl("549.05",html,fixed=TRUE))
    expect_match(html,"does not change section stations")
    expect_match(html,"80 / 100")
    expect_match(html,"Zoom to shared boundary")
    expect_match(html,"Save draft saves cross sections, not alignment approval",fixed=TRUE)
    before<-seam_result()
    session$setInputs(connection_pair="1",review_connection=1)
    session$setInputs(return_to_reach=1)
    expect_identical(seam_result(),before)
  })
})

test_that("live cache writers are protected and abandoned PENDING preparations can resume", {
  f <- reference_preparation_fixture(withr::local_tempdir())
  request <- do.call(channel_reference_preparation_request,f)
  dir.create(request$directory,recursive=TRUE)
  pending<-file.path(request$directory,"PENDING")
  writeLines(as.character(Sys.getpid()),pending)
  expect_error(channel_reference_preparation_job(request),"already running")
  expect_true(file.exists(pending))
  # No process can use this Windows-invalid PID; the old evidence must survive.
  writeLines(as.character(.Machine$integer.max),pending)
  writeLines("unfinished evidence",file.path(request$directory,"partial.txt"))
  area <- sf::st_sf(role="reference",level="Reach",id="r1",geometry=sf::st_as_sfc(
    sf::st_bbox(c(xmin=-20,ymin=-20,xmax=220,ymax=20),crs=sf::st_crs(26915))))
  with_mocked_bindings({
    result<-channel_reference_preparation_job(request)
    expect_true(file.exists(file.path(result$path,"reference.gpkg")))
    expect_false(file.exists(pending))
    archived<-list.dirs(dirname(request$directory),recursive=FALSE,full.names=TRUE)
    archived<-archived[grepl("-incomplete-",basename(archived),fixed=TRUE)]
    expect_length(archived,1)
    expect_identical(readLines(file.path(archived,"partial.txt")),"unfinished evidence")
  },event_processing_support=function(...)list(areas=area),.package="fluvgeo")
})
