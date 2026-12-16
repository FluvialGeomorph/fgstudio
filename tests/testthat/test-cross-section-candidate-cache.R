test_that("generated previews reopen across sessions without becoming saved drafts", {
  root<-withr::local_tempdir();rem<-file.path(root,"rem.tif");writeBin(as.raw(1:5),rem)
  line<-sf::st_sf(reach_id="a",geometry=sf::st_sfc(sf::st_linestring(rbind(c(0,0),c(100,0))),crs=26915))
  settings<-list(channel=103,floodplain=109,spacing_m=20,tangent_distance_m=20,
    smoothing_refinements=2L,centerline_spacing_m=2,overbank_angle_limit_deg=30,allow_overbank_bends=TRUE)
  selected<-list(inputs=list(source="edition-1"),line=line,context=list(path=file.path(root,"study.gpkg")))
  artifact<-list(path=rem,key="rem-key")
  request<-cross_section_candidate_request(artifact,selected,settings)
  calls<-0L
  compute<-function(...) {calls<<-calls+1L;list(layout=list(sections=line),footprints=list(channel_outer=line))}
  expect_null(cross_section_candidate_job(request))
  first<-cross_section_candidate_job(request,compute)
  second<-cross_section_candidate_job(cross_section_candidate_request(artifact,selected,settings),
    function(...)stop("Must not recompute"))
  expect_identical(calls,1L)
  expect_false(first$reused);expect_true(second$reused)
  expect_identical(first$layout,second$layout)
  expect_false(dir.exists(file.path(root,"cross-sections")))
  settings$spacing_m<-25
  expect_false(identical(request$key,cross_section_candidate_request(artifact,selected,settings)$key))
  selected$inputs$source<-"edition-2"
  expect_false(identical(request$key,cross_section_candidate_request(artifact,selected,request$inputs$settings)$key))
  writeBin(as.raw(9),file.path(request$directory,"preview.rds"))
  expect_error(cross_section_candidate_job(request),"incomplete or changed")
})

test_that("failed or changed-input previews are never published", {
  root<-withr::local_tempdir();path<-file.path(root,"rem");writeLines("first",path)
  x<-list(path=path,key="k");s<-list(inputs=list(),line=NULL,context=list(path=file.path(root,"study")))
  settings<-list(channel=103,floodplain=109)
  request<-cross_section_candidate_request(x,s,settings)
  result<-cross_section_candidate_job(request,function(...)list(layout=NULL,layout_error="missing channel"))
  expect_match(result$layout_error,"missing channel")
  expect_false(dir.exists(request$directory))
  writeLines("changed",path)
  expect_error(cross_section_candidate_job(request,function(...)stop("not reached")),"REM changed")
})
