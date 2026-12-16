# Opt-in, read-only qualification of the current metre-grid REM/reference recipe.
# Run from fgstudio: Rscript dev/scripts/audit-reference-support.R STORE STUDY EVENT OUTPUT MODE
# MODE: inventory, kernel, reach, junctions, all. OUTPUT must be a new directory.
# Native diagnostics only: no Study publication, accepted frame or production
# source priority is established. Parent/child priority runs are sensitivity cases.
# Geometry helpers use the package's native Voronoi/weighted-path method;
# these are qualification witnesses, not an alternate application producer.

# Native finite-neighborhood qualification recipe; not an app producer.
audit_supported_rem <- function(dem,pool,area,halo,prefix) {
  target<-terra::crop(dem,area,snap='out',extend=TRUE)
  e<-terra::ext(target);h<-halo*terra::res(target)
  e<-terra::ext(terra::xmin(e)-h[1],terra::xmax(e)+h[1],terra::ymin(e)-h[2],terra::ymax(e)+h[2])
  grid<-terra::rast(nrows=nrow(target)+2*halo,ncols=ncol(target)+2*halo,ext=e,crs=terra::crs(dem))
  support<-sf::st_as_sfc(sf::st_bbox(c(xmin=terra::xmin(e)-150,ymin=terra::ymin(e)-150,
    xmax=terra::xmax(e)+150,ymax=terra::ymax(e)+150),crs=sf::st_crs(dem)))
  points<-pool[lengths(sf::st_intersects(pool,support))>0,]
  stopifnot(nrow(points)>0,all(is.finite(points$Z)))
  raw<-terra::interpIDW(grid,as.matrix(sf::st_drop_geometry(points)[,c('POINT_X','POINT_Y','Z')]),
    radius=150,filename=paste0(prefix,'-idw.tif'),overwrite=TRUE)
  trend<-terra::focal(raw,55,fun='mean',na.rm=TRUE,
    filename=paste0(prefix,'-trend.tif'),overwrite=TRUE)
  terra::writeRaster(target-terra::crop(trend,target)+100,paste0(prefix,'-rem.tif'),overwrite=TRUE)
}

audit_orient <- function(line,start) {
  xy<-sf::st_coordinates(line)[,1:2,drop=FALSE];p<-sf::st_coordinates(start)[1,1:2]
  if(sum((xy[1,]-p)^2)>sum((tail(xy,1)-p)^2))line<-sf::st_reverse(line)
  line
}

audit_junction <- function(polygon,anchors,spacing=2) {
  crs<-sf::st_crs(polygon);xy<-function(x)sf::st_coordinates(x)[,1:2,drop=FALSE]
  components<-suppressWarnings(sf::st_cast(sf::st_union(sf::st_geometry(polygon)),'POLYGON'))
  keep<-vapply(seq_along(components),function(i)all(lengths(sf::st_covered_by(anchors,components[i]))>0),logical(1))
  if(sum(keep)!=1L)stop('No unique channel component covers all three branch controls.')
  polygon<-components[keep]
  sk<-centerline::cnt_skeleton(sf::st_segmentize(polygon,spacing),keep=1)
  sk<-suppressWarnings(sf::st_intersection(sk,polygon))
  sk<-suppressWarnings(sf::st_cast(sf::st_collection_extract(sk,'LINESTRING'),'LINESTRING'))
  sk<-sk[!sf::st_is_empty(sk)&as.numeric(sf::st_length(sk))>0]
  sk<-suppressWarnings(sf::st_cast(sf::st_union(sk),'LINESTRING'))
  parent<-audit_orient(centerline::cnt_path(sk,anchors[1],anchors[2]),anchors[1])
  route<-audit_orient(centerline::cnt_path(sk,anchors[1],anchors[3]),anchors[1])
  common<-suppressWarnings(sf::st_intersection(parent,route))
  if(sf::st_geometry_type(common)=='MULTILINESTRING')common<-sf::st_line_merge(common)
  if(length(common)!=1||sf::st_geometry_type(common)!='LINESTRING')stop('Shared branch path is ambiguous.')
  common<-audit_orient(common,anchors[1]);node<-sf::st_sfc(sf::st_point(as.numeric(tail(xy(common),1))),crs=crs)
  # The point is an existing shared skeleton vertex, not a nearest-line snap.
  arm<-function(line,from_node) {
    d<-sqrt(rowSums((xy(line)-matrix(as.numeric(xy(node)),nrow(xy(line)),2,byrow=TRUE))^2))
    index<-which(d<=1e-7)
    if(length(index)!=1)stop('The shared skeleton node is not an exact unique route vertex.')
    coords<-if(from_node)xy(line)[index:nrow(xy(line)),,drop=FALSE] else xy(line)[1:index,,drop=FALSE]
    if(nrow(coords)<2)stop('A junction arm collapsed.')
    sf::st_sfc(sf::st_linestring(coords),crs=crs)
  }
  arms<-sf::st_sf(role=c('parent_downstream','parent_upstream','tributary'),
    geometry=c(arm(parent,FALSE),arm(parent,TRUE),arm(route,TRUE)))
  if(!all(sf::st_is_simple(arms)) || any(lengths(sf::st_covered_by(arms,sf::st_buffer(polygon,1e-6)))==0))
    stop('Junction paths are not simple and contained.')
  length_sum<-sum(as.numeric(sf::st_length(arms)))
  unique_length<-as.numeric(sf::st_length(sf::st_union(sf::st_geometry(arms))))
  if(abs(length_sum-unique_length)>1e-6)stop('Owned junction paths duplicate length.')
  list(arms=arms,node=sf::st_sf(geometry=node),polygon=sf::st_sf(geometry=polygon),
    anchors=sf::st_sf(role=c('parent_downstream','parent_upstream','tributary'),geometry=anchors),
    diagnostics=data.frame(connected_arms=3L,duplicate_length_m=length_sum-unique_length,
      total_length_m=length_sum,status='LOCAL_TOPOLOGY_CANDIDATE'))
}


audit_reference_reaches <- function(s,out) {
  rows<-list();cases<-list()
  for(id in names(s$bundle)) {
    bundle<-s$bundle[[id]];lines<-bundle$flowline$flowlines[order(bundle$flowline$flowlines$reach_order),]
    dem<-rast(bundle$dem);crs<-st_crs(lines);pool<-s$points[s$points$stream_id==id,]
    path<-st_sfc(st_linestring(fluvgeo:::ordered_flowline_coordinates(lines)),crs=crs)
    total<-as.numeric(st_length(path))
    segment<-function(a,b)st_sf(geometry=lwgeom::st_linesubstring(path,a/total,b/total))
    for(j in seq_len(nrow(lines)-1L)) {
      m<-sum(lines$length_m[seq_len(j)]);boundary<-st_line_interpolate(path,m)
      key<-paste(id,j,sep='-');prefix<-file.path(out,paste0('boundary-',key))
      domain<-st_buffer(segment(m-550,m+550),160,endCapStyle='FLAT')
      rem<-audit_supported_rem(dem,pool,domain,27,prefix)
      valid_count<-focal(!is.na(rast(paste0(prefix,'-idw.tif'))),55,fun='sum',na.rm=TRUE,
        filename=paste0(prefix,'-counts.tif'),overwrite=TRUE)
      for(extension in c(200,400)) {
        refs<-channels<-list();reason<-''
        result<-tryCatch({
          for(side in 1:2) {
            a<-if(side==1)m-100-extension else m-extension
            b<-if(side==1)m+extension else m+100+extension
            l<-segment(a,b);mask<-st_buffer(l,160,endCapStyle='FLAT')
          foot<-fluvgeo::water_surface_extents(crop(rem,vect(mask),mask=TRUE),l,103,109)
          region<-fluvgeo::cross_section_regions(l,foot$channel_outer,foot$channel_outer,2,2)
            ref<-region$centerlines[region$centerlines$region=='channel',]
          if(nrow(ref)!=1 || any(region$diagnostics$route_fragment_fallback[region$diagnostics$region=='channel'])) {
            saveRDS(list(line=l,footprints=foot,regions=region),
              paste0(prefix,'-',extension,'-side-',side,'-context-diagnostic.rds'))
            stop('Processing context has no single complete channel route; inspect owned-core/component evidence.')
          }
            refs[[side]]<-ref;channels[[side]]<-region$channel_footprint
          }
          controls<-st_line_interpolate(path,m+c(-50,50))
          core<-lapply(refs,function(ref) {
            f<-as.numeric(st_line_project(st_geometry(ref),controls))/as.numeric(st_length(ref))
            if(f[1]>=f[2])stop('Ambiguous or reversed central reference interval.')
            lwgeom::st_linesubstring(st_geometry(ref),f[1],f[2])
          })
          samples<-lapply(core,function(x)st_cast(st_line_sample(x,n=101),'POINT'))
          offset<-c(as.numeric(st_distance(samples[[1]],core[[2]])),as.numeric(st_distance(samples[[2]],core[[1]])))
          cuts<-lapply(refs,function(x)st_line_interpolate(st_geometry(x),as.numeric(st_line_project(st_geometry(x),boundary))))
          counts<-unlist(lapply(samples,function(x)terra::extract(valid_count,vect(x))[,2]))
          values<-unlist(lapply(samples,function(x)terra::extract(dem,vect(x))[,2]))
          list(refs=refs,channels=channels,cores=core,cuts=cuts,
            gap=as.numeric(st_distance(cuts[[1]],cuts[[2]])),median=median(offset),max=max(offset),
            length_difference=abs(diff(vapply(core,function(x)as.numeric(st_length(x)),numeric(1)))),
            focal_min=min(counts,na.rm=TRUE),missing_samples=sum(!is.finite(values)|!is.finite(counts)))
        },error=function(e)e)
        tag<-paste(key,extension,sep='-');ok<-!inherits(result,'error')
        rows[[tag]]<-data.frame(stream=bundle$stream_name,downstream=lines$ReachName[j],upstream=lines$ReachName[j+1],
          extension_m=extension,success=ok,reason=if(ok)'' else conditionMessage(result),
          boundary_gap_m=if(ok)result$gap else NA_real_,median_100m_core_offset_m=if(ok)result$median else NA_real_,
          max_100m_core_offset_m=if(ok)result$max else NA_real_,core_length_difference_m=if(ok)result$length_difference else NA_real_,
          minimum_focal_valid_count=if(ok)result$focal_min else NA_real_,missing_samples=if(ok)result$missing_samples else NA_integer_)
        if(ok)cases[[tag]]<-result
        write.csv(do.call(rbind,rows),file.path(out,'all-boundary-qualification.csv'),row.names=FALSE)
        saveRDS(cases,file.path(out,'all-boundary-candidates.rds'))
        cat(bundle$stream_name,j,extension,if(ok)'complete' else conditionMessage(result),'\n');flush.console()
      }
    }
  }
  print(do.call(rbind,rows))
}

audit_reference_junctions <- function(s,out,wide=FALSE) {
  suffix<-if(wide)'-wide' else ''
  results<-list();summary<-list();pools<-list()
  for(i in which(!s$connections$is_study_outlet)) {
    con<-s$connections[i,];pid<-con$downstream_stream_id;cid<-con$stream_id
    parent<-s$bundle[[pid]];child<-s$bundle[[cid]];crs<-st_crs(s$points)
    parent_path<-st_sfc(st_linestring(fluvgeo:::ordered_flowline_coordinates(parent$flowline$flowlines)),crs=crs)
    child_path<-st_sfc(st_linestring(fluvgeo:::ordered_flowline_coordinates(child$flowline$flowlines)),crs=crs)
    parent_m<-as.numeric(st_line_project(parent_path,st_geometry(con)))
    parent_length<-as.numeric(st_length(parent_path));child_length<-as.numeric(st_length(child_path))
    segments<-function(size) {
      a<-st_sf(geometry=lwgeom::st_linesubstring(parent_path,(parent_m-size)/parent_length,(parent_m+size)/parent_length))
      b<-st_sf(geometry=lwgeom::st_linesubstring(child_path,0,size/child_length))
      rbind(a,b)
    }
    full<-segments(if(wide)850 else 450);domain<-st_union(st_buffer(full,160,endCapStyle='FLAT'))
    e<-ext(vect(st_buffer(domain,200)))
    a<-crop(rast(parent$dem),e,snap='out',extend=TRUE)
    b<-crop(rast(child$dem),e,snap='out',extend=TRUE)
    stopifnot(compareGeom(a,b))
    for(priority in if(wide)'parent' else c('parent','child')) {
      prefix<-file.path(out,paste0('junction-',i,'-',priority,suffix))
      # Explicit sensitivity cases, not an adopted cross-Stream source priority.
      dem<-if(priority=='parent')cover(a,b,filename=paste0(prefix,'-dem.tif'),overwrite=TRUE) else
        cover(b,a,filename=paste0(prefix,'-dem.tif'),overwrite=TRUE)
      pool<-s$points[s$points$stream_id %in% c(pid,cid),]
      pool<-pool[lengths(st_intersects(pool,st_as_sfc(st_bbox(dem))))>0,]
      z<-terra::extract(dem,vect(pool))[,2];stopifnot(all(is.finite(z)))
      pools[[paste(i,priority)]]<-data.frame(junction=i,priority=priority,points=nrow(pool),
        changed_z=sum(abs(z-pool$Z)>1e-5),max_z_change_ft=max(abs(z-pool$Z)))
      pool$Z<-z
      rem<-audit_supported_rem(dem,pool,domain,27,prefix)
      sizes<-if(wide)800 else if(priority=='parent')c(50,100,200,400) else 400
      for(size in sizes)for(level in if(size==400)c(102.9,103) else 103) {
        seg<-segments(size);mask<-st_union(st_buffer(seg,160,endCapStyle='FLAT'))
        clipped<-crop(rem,vect(mask),mask=TRUE)
        anchors<-c(st_line_interpolate(parent_path,parent_m-.8*size),
          st_line_interpolate(parent_path,parent_m+.8*size),st_line_interpolate(child_path,.8*size))
        key<-paste(i,priority,size,level,sep='-')
        result<-tryCatch({
        foot<-fluvgeo::water_surface_extents(clipped,seg,level,109)
          audit_junction(foot$channel_outer,anchors)
        },error=function(e)e)
        if(inherits(result,'error')) {
          summary[[key]]<-data.frame(junction=i,child=child$stream_name,priority=priority,context_m=size,
            common_channel_ft=level,success=FALSE,reason=conditionMessage(result),
            duplicate_length_m=NA_real_,junction_to_flowline_m=NA_real_,x=NA_real_,y=NA_real_)
        } else {
          results[[key]]<-result
          xy<-st_coordinates(result$node)[1,1:2]
          summary[[key]]<-data.frame(junction=i,child=child$stream_name,priority=priority,context_m=size,
            common_channel_ft=level,success=TRUE,reason='',duplicate_length_m=result$diagnostics$duplicate_length_m,
            junction_to_flowline_m=as.numeric(st_distance(result$node,con)),x=xy[1],y=xy[2])
          gpkg<-paste0(prefix,'-',size,'-',round(level*10),'.gpkg')
          for(layer in c('arms','node','polygon','anchors'))st_write(result[[layer]],gpkg,layer,quiet=TRUE,delete_layer=TRUE)
        }
        cat(key,if(inherits(result,'error'))conditionMessage(result) else 'connected','\n');flush.console()
        write.csv(do.call(rbind,summary),file.path(out,paste0('tributary-connectivity',suffix,'.csv')),row.names=FALSE)
        saveRDS(results,file.path(out,paste0('tributary-candidates',suffix,'.rds')))
      }
    }
  }
  write.csv(do.call(rbind,pools),file.path(out,paste0('shared-pool-elevations',suffix,'.csv')),row.names=FALSE)
  print(do.call(rbind,summary))
}

audit_reference_kernel <- function(s,out) {
  ids<-names(s$bundle)[vapply(s$bundle,function(b)nrow(b$flowline$flowlines)>1L,logical(1))]
  if(!length(ids))stop('The kernel trial needs an existing internal Reach boundary.')
  b<-s$bundle[[ids[1]]];lines<-b$flowline$flowlines[order(b$flowline$flowlines$reach_order),]
  path<-sf::st_sfc(sf::st_linestring(fluvgeo:::ordered_flowline_coordinates(lines)),crs=sf::st_crs(lines))
  point<-sf::st_line_interpolate(path,lines$length_m[1]);xy<-sf::st_coordinates(point)[1,1:2]
  area<-terra::ext(xy[1]-50,xy[1]+50,xy[2]-50,xy[2]+50)
  pool<-s$points[s$points$stream_id==ids[1],];dem<-terra::rast(b$dem)
  reference<-audit_supported_rem(dem,pool,area,54,file.path(out,'kernel-reference'))
  rows<-lapply(c(0,10,27),function(h) {
    r<-audit_supported_rem(dem,pool,area,h,file.path(out,paste0('kernel-',h)))
    delta<-abs(r-reference);v<-terra::global(delta,c('mean','max'),na.rm=TRUE)
    data.frame(halo_cells=h,mean_abs_ft=v[1,'mean'],max_abs_ft=v[1,'max'],
      compared_cells=terra::global(!is.na(delta),'sum')[1,1])
  })
  utils::write.csv(do.call(rbind,rows),file.path(out,'kernel-support.csv'),row.names=FALSE)
  print(do.call(rbind,rows))
}

audit_reference_support <- function(args=commandArgs(trailingOnly=TRUE)) {
  if(length(args)!=5L || !args[5] %in% c('inventory','kernel','reach','junctions','all'))
    stop('Supply STORE STUDY_KEY EVENT_ID NEW_OUTPUT MODE (inventory, kernel, reach, junctions, all).')
  .libPaths(c(normalizePath('dev/local-library',mustWork=TRUE),.libPaths()))
  library(sf);library(terra)
  pkgload::load_all('.',quiet=TRUE)
  store<-fgstudio:::local_study_store(args[1]);study<-store$read(args[2])
  groups<-store$acquisition_groups(args[2])$groups
  matches<-which(vapply(groups,function(g)identical(g$settings$group_id,args[3]),logical(1)))
  if(length(matches)!=1L)stop('Select one existing Survey Event ID.')
  g<-groups[[matches]]
  ctx<-list(key=args[2],path=study$path,group_id=args[3],group_path=g$path,
    vertical_reference=study$vertical_reference,
    streams=study$stream_inventory[study$stream_inventory$stream_id %in% g$streams$stream_id,],
    reaches=study$reach_inventory[study$reach_inventory$stream_id %in% g$streams$stream_id,])
  if(file.exists(args[4]))stop('OUTPUT must be a new audit directory, not a Study or previous run.')
  dir.create(args[4],recursive=TRUE);out<-normalizePath(args[4],mustWork=TRUE)
  v<-fgstudio:::load_flowline_points_review(store,ctx)
  if(is.null(v$saved))stop('Save the current Flowline Points candidate first.')
  if(isTRUE(sf::st_is_longlat(v$saved$points)) ||
      abs(as.numeric(units::set_units(sf::st_crs(v$saved$points)$ud_unit,'m'))-1)>1e-10)
    stop('This audit profile uses projected metre coordinates; other units need an explicit qualification profile.')
  s<-list(bundle=v$bundle,points=v$saved$points,connections=v$saved$connections,context=ctx,
    source_inputs=v$saved$inputs)
  saveRDS(s,file.path(out,'state.rds'))
  hash<-function(x)unclass(as.character(openssl::sha256(serialize(x,NULL,version=2))))
  manifest<-list(schema='REFERENCE_SUPPORT_AUDIT_1',role='QUALIFICATION_ONLY',status='RUNNING',
    study=args[2],event=args[3],mode=args[5],source_fingerprint=hash(v$saved$inputs),
    inputs=lapply(v$bundle,function(b)list(stream_id=b$stream_id,hydro_revision=b$record$id,
      hydro_sha256=unclass(as.character(b$record$result$output_sha256)),flowline_revision=basename(b$flowline$path))),
    recipe=list(horizontal_units='m',vertical_units='ft',idw_radius=150,focal_square_cells=55,
      boundary_sampling_m=2,chaikin_passes=2,channel_threshold_ft=103,reference_level_ft=100,
      nominal_extensions_m=c(200,400),junction_contexts_m=c(50,100,200,400,800),
      source_priorities='parent-first and child-first are sensitivity cases, not adopted authority'),
    software=list(R=R.version.string,fluvgeo=as.character(utils::packageVersion('fluvgeo')),
      terra=as.character(utils::packageVersion('terra')),sf=as.character(utils::packageVersion('sf')),
      centerline=as.character(utils::packageVersion('centerline')),native=as.list(sf::sf_extSoftVersion())),
    backend_body_hash=lapply(c('detrend','cross_section_regions'),function(name)
      hash(paste(deparse(body(getExportedValue('fluvgeo',name))),collapse='\n'))))
  jsonlite::write_json(manifest,file.path(out,'audit-manifest.json'),auto_unbox=TRUE,pretty=TRUE)
  inventory<-do.call(rbind,lapply(v$bundle,function(b)data.frame(stream_id=b$stream_id,
    stream_name=b$stream_name,reaches=nrow(b$flowline$flowlines),points=sum(s$points$stream_id==b$stream_id),
    res_x=terra::res(terra::rast(b$dem))[1],res_y=terra::res(terra::rast(b$dem))[2])))
  utils::write.csv(inventory,file.path(out,'inventory.csv'),row.names=FALSE)
  if(args[5] %in% c('kernel','all'))audit_reference_kernel(s,out)
  if(args[5] %in% c('reach','all'))audit_reference_reaches(s,out)
  if(args[5] %in% c('junctions','all')) {
    audit_reference_junctions(s,out)
    audit_reference_junctions(s,out,wide=TRUE)
  }
  manifest$status<-'RUN_COMPLETE'
  jsonlite::write_json(manifest,file.path(out,'audit-manifest.json'),auto_unbox=TRUE,pretty=TRUE)
  cat('Audit complete. Outputs are qualification evidence, not accepted frames.\n')
}

if(sys.nframe()==0L)audit_reference_support()
