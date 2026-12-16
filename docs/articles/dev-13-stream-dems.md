# 13. Stream DEM processing

The Survey Events page builds and reuses a DEM for each assigned Stream.
One DEMs card contains Stream-named tabs and maps. Selecting a tab
changes the viewed result; the saved Event inputs determine which work
runs.

## Event queue

`survey_event_settings_server()` supplies saved context to
`survey_event_dems_server()`. The latter runs one
`terrain_dem_trial_job()` at a time, using the [input
request](https://fluvialgeomorph.github.io/fgstudio/articles/dev-11-dem-inputs.md)
for the active Stream. [Mask
readiness](https://fluvialgeomorph.github.io/fgstudio/articles/dev-12-event-masks.md)
is a dependency. Matching saved editions are reused. Completion or
failure advances the queue to the next Stream.

Processing messages identify the Stream being built. Failures retain
their explanation. Pause stops unfinished work while retaining completed
results; Resume retries unfinished Streams. Waiting and Ready are
internal queue states. The analyst guide describes the controls; this
chapter describes their execution.

Events with processing overlap select their separate **source** mask in
`terrain_dem_request()`. Its hash, mask edition, reference/ownership
association and profile enter the recipe and saved trial, so a clipped
historical DEM cannot satisfy the new request. Source-file discovery can
search beyond the Stream and includes saved applicable Event source
domains. The owned Stream polygon remains unchanged. After the
file-backed mosaic/mask/unit-conversion worker finishes, native
summaries record requested and available source cells; incomplete
terrain coverage remains explicit and the completion message directs
users to Collections. NoData is retained. A complete source grid still
does not qualify a reference.

## Transformation planning

The DEMs card groups status, queue controls and Stream tabs in one card
body with no top padding. A single block wrapper keeps empty
status/control outputs from creating flex gaps. Active processing and
recovery messages still appear above the tabs.

Stream **DEM details \> Coordinate-operation provenance** reads
execution evidence from the displayed edition.
`terrain_dem_provenance_ui()` shows retained input and output
references, methods, datum declaration and producer version; missing
historical fields remain unknown. Current Study settings and
transformation plans are not substituted for execution evidence. New
native same-CRS calculations add `FGSTUDIO_DEM_EXECUTION_1` inside the
trial before publication, including full WKT, methods and software
versions. Cached copies retain the original record. This adds no raster
computation and does not rewrite earlier editions. The nested **Software
used** disclosure reads the saved package and linked geospatial
versions, including GDAL and PROJ, rather than the current session’s
versions. Missing historical software information stays unknown.

The bounded execution qualification in fluvgeo’s
`test_terrain_selected_operation_execution.R` verifies an exact catalog
unit-conversion pipeline on a small real DEM window. Direct GDAL output
can retain the source band-unit label after changing elevations. A
file-backed warped VRT followed by explicit target CRS/unit metadata at
final GeoTIFF materialization resolves that mismatch. This does not
qualify datum-shift or coupled-operation execution; saved plans are not
yet connected to DEM workers.

`test_terrain_projected_operation_execution.R` extends that
qualification to a 2 m output grid in NAD83(2011) / UTM zone 16N,
bilinear interpolation and NAVD88 international-foot samples. Its exact
catalog pipeline is compared with terra’s ordinary horizontal-only
projection followed by arithmetic unit conversion. The bounded
real-window check requires matching NoData, output grid, reference
metadata, units and values within 0.0001 ft. Both routes use the
installed GDAL stack; this is a configuration comparison, not
independent datum validation.

`test_terrain_datum_operation_execution.R` adds an opt-in NADCON5
horizontal datum shift check with four official, checksummed grids in
isolated development storage. Forward/inverse point checks and
inverse-coordinate raster sampling verify the explicit pipeline, while a
fresh process verifies missing-grid rejection. PROJ may retain loaded
resources after a path change. The NAVD88 datum remains unchanged;
vertical datum shifts and Stream-worker integration are still
unqualified.

Survey Events automatically checks datum compatibility and displays
**Datum transformations** only for pairs requiring a choice. Matching
horizontal and vertical datums hide the controls, including projection
or unit differences; distinct datum realizations still require review.
Candidate review uses the saved Survey Event context in the whole app,
before mask and DEM preparation. A brief checking message is displayed
while discovery runs. It uses the saved source files, Study reference
targets and analysis area; no source or target picker duplicates saved
choices. `terrain_transform_review_server()` runs backend
`review_terrain_transformations()` in a worker. One complete operation
is chosen per distinct reference pair, with no default even for a sole
available candidate. Missing-resource, ballpark and epoch-dependent
operations remain visible with reasons but cannot be selected.
Descriptions retain combined horizontal/vertical steps; the analyst does
not assemble arbitrary independent pipelines.

`study_transform_store()` saves immutable local JSON plans after
rechecking the input binding and resource/catalog evidence. The plan
retains complete candidate evidence, exact selected pipelines and prior
revisions. Reopening restores only matching choices. These plans do not
yet drive DEM execution; the same-CRS worker below remains unchanged. No
datum choice is invented for matching references or the existing NAVD88
unit conversion. See the analyst guide for the controls and
`dev/schemas/terrain-transform-plan.md` for the persistence contract.

| Function | Data read or written | Ownership and representation |
|----|----|----|
| `transform_request()` | Saved source selections/receipts, targets and boundary | Reads Study/Event GeoPackages and original GeoTIFF paths |
| `review_terrain_transformations()` | Embedded source references, local operation catalog/resources | Returns metadata only; no raster writes |
| `save_transform_plan()` / `transform_plan()` | Candidate evidence and explicit selections | Immutable JSON under the Study, bound to its Survey Event; local planning asset |

## Raster calculation

`launch_terrain_dem_trial()` runs these fluvgeo operations in one
background worker:

| Operation | Function | Result |
|----|----|----|
| Join consecutive compatible tiles, bilinearly resample each source grid, then merge in priority order | `mosaic_terrain_tiles(template=...)` | First-valid surface on the Event grid |
| Apply the saved Stream domain | `mask_terrain_mosaic()` | DEM on the saved mask grid |
| Convert NAVD88 metres to international feet | `terrain_to_international_feet()` | Float32 DEM with vertical EPSG:8228 |

The worker opens input paths as file-backed terra rasters. Crops
restrict work to the requested extent plus interpolation support, merge
preserves first-valid precedence, bilinear resampling uses the saved
mask’s geometry, and subsequent masking retains NoData outside the
analysis domain. Unit conversion divides metre elevations by 0.3048 and
preserves the horizontal grid and NoData. Outputs use filesystem
GeoTIFFs. Original sources are retained.

The integrated pipeline accepts differing source cell sizes/alignment,
with the same full source CRS/units, the Event’s horizontal CRS, and
NAVD88 metre elevations. Consecutive compatible tiles are joined before
resampling. Source-grid runs are resampled to the same full Event
template, then combined in saved first/last-valid order without
averaging overlaps. Interleaved source priorities are not reordered.
Runs outside the output extent are omitted; newly adjacent compatible
runs are joined so an irrelevant input cannot split a contributing tile
seam. A two-cell halo at the larger source/output spacing preserves
bilinear support before masking. Source compound CRS and band units are
retained; there is no datum transformation. Cross-CRS processing and
other vertical operations need explicit integration; the standalone warp
API is described under [terrain developer
tools](https://fluvialgeomorph.github.io/fgstudio/articles/terrain-developer-tools.html#horizontal-warp-api).

## Completion and display

The job checks the current input binding and recipe before publishing;
full Stream output dimensions/alignment must match the saved mask.
Edits, a changed Event or session closure stop pending work before owned
staging cleanup. [Saved DEM
editions](https://fluvialgeomorph.github.io/fgstudio/articles/dev-14-dem-editions.md)
explains publication and reuse.

Each tab mounts `terrain_mosaic_trial_server(process=FALSE)` as a
display-only module. Lookup is filtered by Stream and scope. The plot
uses a bounded display sample while the analytical GeoTIFF retains its
full resolution. The map shows elevation units, analysis boundary,
source tile boundaries and NoData. Optional DEM details group
output/source cell spacing, resampling, storage, method and timing
metadata. Legacy aligned editions retain their original method label and
are reused when their full saved-input recipe still matches. Earlier
single-grid bilinear editions also remain reusable. Mixed-grid details
list the input cell spacings and identify resampling from differing
source grids.

## Implementation and tests

Trace `R/survey_event_dems.R`, `R/terrain_dem_trial.R` and
`R/terrain_mosaic_trial.R`. The queue/job tests cover serial dispatch,
reuse, failure retention, cancellation and resume; display tests cover
Event-bound results. Scientific raster tests belong to fluvgeo’s
terrain-tile-mosaic contract.

Use small actual downloaded DEM windows for development. The mosaic
feature record contains representative full-Stream verification evidence
and remaining design questions. Developer targets and diagnostic
fixtures are described in the separate tools reference rather than used
as inputs to the analyst workflow.

## Data objects and storage

See [Data objects and local
storage](https://fluvialgeomorph.github.io/fgstudio/articles/storage-model.md)
for the FGDB ownership and physical representation crosswalk.

| Operation | Data object read or changed | Physical representation |
|----|----|----|
| `mosaic_terrain_tiles(template=...)` | Combines and resamples differing source grids to the Event grid | Reads source GeoTIFFs and mask geometry; writes one mosaic GeoTIFF; transient source-grid/run rasters are removed |
| `mask_terrain_mosaic()` | Restricts the mosaic to the saved analysis domain | Reads mosaic/mask GeoTIFFs; writes masked DEM GeoTIFF |
| `terrain_to_international_feet()` | Converts supported elevation units | Writes Float32 GeoTIFF with vertical reference evidence |
| Stream result display | Reads assembled terrain associated with the selected Stream and acquisition definition | External GeoTIFF; no governed feature-class update |

The intended design keeps DEM processing at Stream scale; Reaches
reference the applicable edition and apply their analysis domains. This
pipeline does not perform hydro-modification or create the governed
Reach Survey Event hydro DEM. Shared Stream terrain can support several
later Reach/Event products through explicit asset associations; it must
not be assigned a fictitious single Event owner.
