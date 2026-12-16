test_that("support guards reject clipped Hydro inputs and changed Event support", {
  expected <- list(reference_context_m=400,source_margin_m=200,event_revision="event-2.gpkg")
  expect_error(check_event_processing_support(expected,NULL),"Rebuild the Stream DEM")
  observed <- list(profile=expected,event_revision="event-1.gpkg")
  expect_error(check_event_processing_support(expected,observed),"older or different support")
  observed$event_revision <- "event-2.gpkg"
  expect_no_error(check_event_processing_support(expected,observed))
  observed$profile$reference_context_m <- 200
  expect_error(check_event_processing_support(expected,observed),"different support")
  expect_no_error(check_event_processing_support(NULL,NULL))
  expect_error(check_event_processing_support(NULL,observed),"different support")
})

test_that("Event saves round-trip explicit support settings without changing earlier snapshots", {
  f <- event_test_setup();s <- f$store;x <- f$x
  withr::defer(unlink(dirname(dirname(x$path)),recursive=TRUE))
  first <- s$save_acquisition_group(x$key,"USIEI:1",x$stream_inventory$stream_id,
    2020,2,1,"",character(),NULL,x$path,f$selection,NULL)
  g <- first$groups[[1]]; before <- tools::md5sum(g$path)
  next_saved <- s$save_acquisition_group(x$key,"USIEI:1",x$stream_inventory$stream_id,
    2020,2,1,"",character(),g$settings$group_id,x$path,f$selection,first$path,
    reference_context_m=400,source_margin_m=200)
  next_g <- next_saved$groups[[g$settings$group_id]]
  expect_equal(next_g$settings$reference_context_m,400)
  expect_equal(next_g$settings$source_margin_m,200)
  expect_identical(tools::md5sum(g$path),before)
  expect_null(fluvgeo::read_survey_acquisition_group(g$path)$settings$reference_context_m)
})

test_that("REM support uses complete Stream context points without pooling nearby Streams", {
  points <- data.frame(reach_id=c("r","neighbor"),stream_id="s",Z=c(1,2))
  value <- list(saved=list(points=points,support_points=data.frame(stream_id=c("s","s","other"),Z=1:3)))
  bundle <- list(stream_id="s",record=list(result=list()))
  expect_equal(nrow(flowline_rem_inputs(value,bundle,"r")),1)
  bundle$record$result$processing_support <- list(profile=list())
  expect_equal(flowline_rem_inputs(value,bundle,"r")$Z,1:2)
  value$saved$support_points <- NULL
  expect_error(flowline_rem_inputs(value,bundle,"r"),"Recreate Flowline Points")
})

test_that("supported Flowlines reject source choices changed after Hydro creation", {
  profile <- list(reference_context_m=400,source_margin_m=200,event_revision="e")
  support <- list(profile=profile,event_revision="e")
  selection <- list(processing_support=profile,key="study",event="event",stream="stream",path="context",group="event")
  record <- list(source="dem-edition",result=list(processing_support=support))
  source <- list(processing_support=support,source_selection=data.frame(path="one"))
  store <- list(dem_request=function(...) list(),find_dem=function(...)source)
  with_mocked_bindings({
    expect_no_error(check_supported_hydro_source(store,selection,record))
    source$source_selection$path <- "two"
    expect_error(check_supported_hydro_source(store,selection,record),"source choices")
  },terrain_dem_sources=function(...)data.frame(path="one"))
})
