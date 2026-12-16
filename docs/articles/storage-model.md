# Data objects and local storage

The [connected-centerline review
guide](https://fluvialgeomorph.github.io/fgstudio/articles/guide-connected-centerlines.md)
explains the distinction between polygon-derived local layers, the saved
Study review network and the future governed `bankfull_centerline`
feature class. The app’s before/after viewer reads
`reach_evidence$seams` and `topology$junctions` from
`channel-study-references/<hash>/result.rds`; display clipping creates
no edition, approval record or revised stationing.

FluvialGeomorph is local-first: its feature classes and related tables
are held in a local geodatabase, with analytical rasters stored as
external GeoTIFFs. In the open-source workflow the vector/table
container is OGC GeoPackage. FGDB defines the enduring data objects,
ownership and acceptance contracts; functions create, use and revise
representations of those objects.

Read this article alongside the function-flow chapters. Their **Data
objects and storage** tables identify each operation’s domain inputs,
outputs and physical representation. Exact internal revision filenames
and worker files belong to implementation schemas, rather than defining
the data model.

## Stream terrain shared by Reaches

The intended application design processes a DEM at Stream scale and lets
Reaches use that same terrain asset. Reach-based analysis supplies its
spatial domain and references the applicable Stream DEM edition; a Reach
boundary alone is not a reason to rebuild, copy or permanently clip the
DEM. A bounded read or temporary crop may support an operation without
becoming a duplicate terrain product.

Terrain extent, raster identity and the identity of a consuming Reach
Survey Event are separate concerns. Associations must identify the exact
terrain edition and applicable acquisition period so results remain
reproducible when terrain changes. The physical design direction is an
external Stream GeoTIFF referenced by the applicable Reach/Event
records, with relationships and metadata in the local
GeoPackage/delivery binding. Exact relationship tables and keys require
FGDB schema definition; this article does not invent their physical
names.

The current app implements Stream assembly, reuse and local
hydro-modification. Binding shared terrain to downstream Reach analyses
is not yet integrated. The owner’s direction is to retain Stream-scale
processing as these capabilities mature. FGDB’s existing
Reach-Survey-Event hydro DEM ownership rule must be revised to express
that sharing; it must not force independent DEM production per Reach.
Other Reach-owned features and Survey Event relationships are not
changed by this terrain-sharing direction.

Archived legacy projects may retain only a Reach-Survey-Event hydro DEM.
Preserve that GeoTIFF at its actual extent and retain its original Event
association and provenance. It remains usable without reconstructing a
Stream DEM. The storage model therefore accommodates both new shared
Stream terrain and legacy Reach-scoped terrain: an asset’s extent and
identity are separate from the Reach Events that consume it. Do not
mosaic legacy rasters merely to conform to the new processing pattern.

## Existing FGDB ownership contract

``` text
FGDB Collection
  Study Area
    Stream
      Reach
        Survey Event
          governed feature datasets and raster products
```

Stable identifiers and explicit parent relationships establish
ownership. Display names, dates, filenames and spatial containment do
not establish parentage. A Survey Event belongs to one Reach.
Reprocessing changes its derived content, not its position in the
hierarchy. Stream/Study summaries traverse that ownership rather than
duplicating Reach-owned products.

The Study Area has a governed polygon; Stream, Reach and Survey Event
geometry are optional in FGDB. The current terrain-processing functions
require the polygons needed for their masks. That algorithmic input
requirement does not make optional geometry mandatory throughout the
FGDB model.

FGDB also governs Study-Area-owned Stream Network Configurations and
time-specific Network Observations. Reference hydrography used to choose
app Stream geometry is not automatically a governed terrain-derived
network observation.

## Objects, physical structure and function responsibilities

Physical names below identify existing local representations where
implemented. They are not declarations of final enterprise feature-class
names. The FGDB kernel relational model remains a design-review draft;
exact local delivery bindings are pending where indicated.

| Object | Local physical representation | Function relationship | FGDB relationship |
|----|----|----|----|
| Collection | No FGDB Collection binding in the app yet | Study creation does not assign enterprise Collection membership | Top-level ownership/governance partition; required for governed Study Areas |
| Study Area | GeoPackage `study_area` polygon/table and stable ID | `start_study_context()` creates; `revise_study_context()` updates; readers supply geometry and identity | Maps conceptually to Study Area; district/name, extent type, collection and enterprise spatial binding require FGDB conformance |
| Stream | GeoPackage `streams`, with Study Area parent ID and optional polygon | `define_study_streams()` or `add_study_stream_corridor()` creates; `rename_study_feature()` updates; Reach and terrain functions consume | Mandatory child entity of Study Area; selected national hydrography is provenance, not its governed ID |
| Reach | GeoPackage `reaches`, with Stream parent ID and optional polygon | `add_study_reach_corridor()`, `merge_study_reaches()`, `split_study_reach()` create/revise; downstream analysis uses Reach identity | Normative spatial owner of Survey Events and unit of derivation |
| Survey Event | GeoPackage `survey_events`, when supplied, with Reach parent ID and year/optional month/day | Context readers preserve records; app Event definitions can link existing IDs but do not create these Reach Event rows | Governs a terrain condition/acquisition period and its derived content |
| Analysis reference | GeoPackage `analysis_reference` and `vertical_reference` tables; CRS also attached to geometry/rasters | `set_study_analysis_crs()` and `set_study_vertical_reference()` record specifications; processing reads them | Supplies spatial/scientific provenance; selecting a target is not transforming a product |
| Hydro-modified DEM | External numerical GeoTIFF, associated with consuming Reach Survey Events through delivery metadata | Local Hydro Modify uses `burn_hydro_cutlines()` and saves source-linked GeoTIFF editions; governed delivery binding remains pending | Governed terrain product; existing Reach ownership requires reconciliation with shared Stream terrain |
| Other governed FG features/products | GeoPackage feature layers/attribute tables; external GeoTIFFs for raster products | Downstream producers are not integrated by the current DEM assembly | Feature catalog governs object meaning, ownership, attributes and edition acceptance |

The app’s local hierarchy can be incomplete during study definition. It
is not therefore a fully qualified FGDB delivery. FGDB requires complete
governed parentage and its own spatial/attribute contract at the
relevant boundary.

## Preparation assets and their relation to governed objects

Cross Sections reuses exact generated previews and region artifacts in
Study-local RDS caches through `cross_section_candidate_request/job()`
and the existing layout worker. They retain computation across browser
sessions without saving analyst edits or becoming a portable draft.
Explicit matching draft GeoPackages take precedence.
`channel_study_reference_request/job()` separately retains file-backed
whole-route/terminal coverage rasters and checksummed support/topology
evidence. The backend assembles Reach cuts and declared Stream junctions
with new centerline measures; it does not create accepted FGDB frames or
repurpose legacy offsets.

Local preparation is durable when needed for reproducibility without
becoming a new FGDB domain entity. Preserve the distinction in both code
and documentation.

| Preparation asset | Physical structure | Producer/consumer | Relationship to governed content |
|----|----|----|----|
| Survey Collection selection | GeoPackage collection footprints, acquisition plan and provider metadata | `write_survey_collection_selection()` writes; source selection and Event definition read | Acquisition evidence; not FGDB Collection |
| Source DEM selection and acquisition | GeoPackage file-selection tables plus original external GeoTIFFs and transfer receipts | `write_stream_dem_selection()` and download APIs produce; inspection and mosaic functions read | Sources/provenance; outside governed FGDB feature persistence |
| App Survey Event definition | GeoPackage `settings`, `members`, Stream ID list and `event_links` | `write_survey_acquisition_group()` writes; mask/DEM request functions read | Coordinates shared acquisition inputs and links to Reach Survey Events; not an added hierarchy level |
| Geometry source/piece evidence | GeoPackage line, polygon and cut layers linked to hierarchy IDs | Corridor and Reach-editing functions write/read | Reproducible construction evidence; source COMIDs and piece IDs do not replace FGDB entity IDs |
| Study/Stream/Reach masks | External Byte GeoTIFFs linked to geometry and Event grid | `write_event_masks()` produces; `mask_terrain_mosaic()` consumes | Processing domain, not a governed feature class or observed terrain product |
| Assembled Stream DEM | External Float32 GeoTIFF in international feet on the Event grid | `mosaic_terrain_tiles(template=...)` (same-CRS bilinear resampling) -\> `mask_terrain_mosaic()` -\> `terrain_to_international_feet()` | Shared Stream terrain consumed by local Hydro Modify; downstream Reach delivery binding remains pending |
| Local DEM execution evidence | Additive `execution` record inside the edition’s `edition.rds`; retained backend result metadata for older editions | `launch_terrain_dem_trial()` captures methods, WKT and software; `study_dem_store()` persists; `terrain_dem_provenance_ui()` reads | Bound to the displayed Stream/Event edition; separate from planned operations and not yet portable FGDB delivery metadata |
| Synthetic stream candidate | Hydro-revision-local GeoTIFF routing evidence plus `stream-network.gpkg`, outlet record and provenance; layer `stream_network` retains nullable legacy `ReachName` plus additive routing attributes | `locate_stream_outlet()` and `extract_synthetic_stream_network()` produce; `study_stream_network_store()` publishes/reopens | Historical first-cut vector for analyst review; not accepted governed network content merely because processing succeeds |
| Local Flowline candidate | Hydro/network-revision-local immutable directory with `flowlines.gpkg`, `result.rds` and `provenance.json`; GeoPackage layers retain raw/smoothed Stream paths, internal `reach_flowlines`, legacy-compatible `flowline`, selected network segments and shared boundaries | `select_stream_mainstem()` and `smooth_flowline()` prepare candidates; `derive_reach_flowlines()` divides the chosen path and supplies `ReachName`, kilometer `from_measure`/`to_measure`; `study_flowline_store()` fingerprints, publishes and reopens the local revision | Complete local preparation candidate for Flowline Points and backward-compatible vector output; not a governed FGDB Flowline or Dataset Edition until the separate delivery contract is implemented |
| Local Flowline Points candidate | Study-scoped immutable `flowline-points/<revision>` directory with `flowline-points.gpkg`, `result.rds` and `provenance.json`; `flowline_points` retains exact legacy fields and Study-wide kilometer additions, while `stream_connections` records outlet/parent/confluence evidence | `study_area_flowline_points()` connects all exact saved Reach Flowlines using prior Stream corridors and samples each bound Hydro DEM; `check_flowline_points(..., "fgstudio_replacement")` enforces the portable profile; `study_flowline_points_store()` fingerprints, publishes and reopens the complete network candidate | Current/base-event Study Area profile for review and downstream open-source functions; not an accepted FGDB longitudinal reference frame or Dataset Edition |

Ownership masks intersect their parent Study/Stream ownership domains.
Events with saved processing-overlap settings additionally produce
separate reference and source masks under `processing_support` /
`PROCESSING_SUPPORT_MASKS_1` in the manifest, using external
`support-NNNN.tif` Byte One/NoData GeoTIFFs.
`event_processing_support()` buffers children and unions parent support
without clipping to ownership. `terrain_dem_request()` selects the
source mask; DEM, Hydro, network and point lineage retain its profile,
revision, hashes and coverage. `flowline_support_points` in the points
GeoPackage supplies complete Stream interpolation samples, separate from
owned `flowline_points` kilometer measures. `detrend_supported()` reads
those samples and a Reach reference mask, applies the full smoothing
halo, then writes REM and neighborhood evidence. These preparations
retain expanded `reference-rem.tif` separately from the owned-Reach
`rem.tif` consumed by current local cross sections. Both participate in
reuse. These bindings do not establish a qualified reference frame or
complete the portable FGDB registry. See
`FGDB/dev/schemas/reference-computational-support.md`. Audit
GeoPackages/GeoTIFFs and topology witnesses written under an explicit
developer output directory are qualification artifacts, not saved Study
masks, governed references or deliveries.

Study/Stream terrain may support several Reach Events. FGDB’s folder
requirements allow explicitly associated shared project assets; they do
not require copying or clipping a raster merely to fit a folder
hierarchy. Subsequent Reach/Event products must retain their own
identities, methods and source associations.

## Physical delivery boundary

Transformation plans are another local preparation asset. The
Study/Event-bound JSON revisions under `terrain-transformations` retain
the full source/target reference evidence, operation candidates,
resource identities and explicit analyst choices.
`review_terrain_transformations()` discovers candidates;
`study_transform_store()` writes and reopens plans. These are not
executed-operation records or governed FGDB assets. Linking verified
execution evidence to DEM editions remains unfinished; the current
same-CRS DEM path is independent of plans.

The existing FGDB delivery contract describes a Reach-Survey-Event
folder containing:

- **GeoPackage feature classes and tables:** geometry, attributes,
  identities and relationships governed by the applicable object
  contracts.
- **External GeoTIFF rasters:** numerical terrain/analysis values with
  their grid, CRS, elevation reference/unit and NoData representation.
- **Linked machine-readable metadata:** owning/context IDs, product role
  and edition, relative asset location, layer or band, integrity and
  provenance.
- **Related reports and declared shared dependencies.**

This is the accepted structure under FGDB ADR-0025. Exact manifest
serialization, filenames and adapters remain to be bound; the app’s
internal RDS edition index is not that manifest. A GeoPackage by itself
is not a complete raster-containing delivery, and a file path is not a
durable domain identifier.

Local analysis uses the selected appropriate projected CRS. FGDB’s
enterprise contract specifies EPSG:3857 for governed spatial content
while retaining native analysis and vertical-reference evidence.
Enterprise publication therefore needs an explicit qualified boundary
transform; the documentation does not imply that the app’s native-grid
products are already transformed or accepted.

## Reading function-flow documentation through the data model

For each operation, ask: **Which object is read? Which object is created
or changed? In which feature layer, table or raster does that
representation live? Which identity links it to its parent and inputs?**
Preview-only functions have no durable output. A renamed object retains
identity. A processing intermediate is not promoted to a governed
product by being written to disk.

The numbered chapters provide these mappings at the operation boundary.
Readers who need exact working-file resolution can follow
`R/study_store.R`, `R/study_dem_store.R` and the persistence schemas.
Internal staging, cache and revision naming are implementation details,
not additions to FGDB’s ontology.

## Governing sources

The sibling FGDB repository owns these contracts:

- `dev/schemas/conceptual-data-model.md`: accepted hierarchy and
  ownership.
- `dev/schemas/feature-catalog.md`: governed objects and exclusions,
  including local source terrain versus the hydro-modified DEM.
- `dev/schemas/kernel-relational-model.md`: proposed identity/edition
  relations.
- `dev/schemas/platform-type-crosswalk.md`: logical versus physical
  binding.
- `dev/decisions/adr-0025-folder-deliverables-and-geotiff-terrain.md`
  and `dev/schemas/local-project-folder-requirements.md`: accepted
  delivery structure and unresolved physical binding.

Local context representation is specified in fluvgeo’s
`dev/schemas/study-context.md`; app DEM persistence is specified in
fgstudio’s `dev/schemas/survey-event-dem.md`. These implementations
support the data model without claiming to complete FGDB conformance or
enterprise transport.

Hydro Modify cutlines are local preparation assets linked to the Study,
selected Survey Event, Stream and source DEM edition.
`study_hydro_store()` publishes immutable drawing revisions under the
Study’s `hydro-modify` directory. Nonempty drawings use a `cutlines`
GeoPackage layer; an internal RDS record retains binding and revision
evidence. Empty revisions retain the deletion state. Applying cuts
publishes a derived `result/hydro-dem.tif` with JSON provenance and an
internal completion index, linked to the source DEM edition and exact
drawing revision. This local preparation result does not complete the
governed FGDB hydro DEM or portable delivery binding. See [Hydro
modification](https://fluvialgeomorph.github.io/fgstudio/articles/dev-15-hydro-modify.md)
for operation and storage routes.

The Flowline tab reads those immutable inputs, derives one raw Stream
path, and computes the historical 2–5-map-unit candidates with 2 as the
default. The default is divided at retained Reach transitions and saved
automatically; selecting another smoothing strength prepares and saves
that candidate without mutating terrain or the saved network. Exact
Study, Event, Hydro, network, reference and Reach-mapping fingerprints
govern reopening. See [Automatic Flowline
creation](https://fluvialgeomorph.github.io/fgstudio/articles/dev-16-flowline.md).
The revision contains `flowlines.gpkg`, `result.rds` and
`provenance.json`; its required layers are the raw path, chosen smoothed
path, Reach Flowlines and selected network segments, with a boundary
layer when applicable. Flowline Points can consume the saved local Reach
candidates; governed FGDB publication remains separate.

The Flowline Points tab consumes every exact saved Stream candidate and
bound Hydro DEM in the Survey Event. When no matching candidate exists
it automatically creates the one-metre default. Creation retains
existing vertices, inserts points no farther than the chosen spacing
(one metre by default), finds the one Study outlet and tributary
confluences from prior Stream definitions, carries a common kilometer
measure upstream, and samples elevation. The immutable output lives at
Study scope to avoid Windows path-length failure, but hashes preserve
its complete upstream lineage. Stream tabs change map review; the
profile and saved GeoPackage retain every point across the Study Area.
See [Flowline
Points](https://fluvialgeomorph.github.io/fgstudio/articles/dev-17-flowline-points.md).

Synthetic stream revisions live below that exact Hydro revision. Their
result record repeats the Hydro output hash, cutline revision, threshold
in hectares, selected outlet, method and software. Routing and fill
surfaces are derived evidence; the Hydro DEM remains unchanged. The
native fill-depth raster remains available for diagnostics but is not
mounted on the review map. The vector remains a local candidate until a
later FGDB acceptance/delivery binding is defined.

Regenerable elevation/hillshade COG pyramids live separately under
Study-local `terrain-display`, keyed by source identity and display
recipe. Interactive views reuse these when present and otherwise prepare
only temporary viewport rasters; opening a DEM does not require building
a full cache. These caches accelerate inspection and are not analytical
terrain editions or portable FGDB products.

The RAS-style Cross Sections workflow reads the selected Survey Event’s
saved Reach Flowline, Flowline Points and Stream Hydro DEM. It derives
precomputed analytical/display REM GeoTIFFs and transient
channel/floodplain footprints. `cross_section_rem_artifact()` persists
the rasters under Study-local cross-section-preparation/ with
source/output hashes and recipe metadata; Flowline Points queues Reaches
and Cross Sections reuses those files. Matching already-validated
Flowline Points inputs can be shared within the same
session/context/revision; this creates no new persistent entity. A
visible opening indicator precedes cold input loading, and background
layout reports inundation, centerline and deconfliction phases. Regional
geometry caches remain session-owned. `cross_section_layout()` adds
candidate polylines, three polygon regions, independent polygon
centerlines and direction support. Method v12 / draft schema 10 samples
centers along the single prepared channel centerline, while retaining
Flowline for preparation and REM creation. Its `station_reference`
LINESTRING and `reference_positions` POINT layer retain exact reference
identity and generated anchor evidence. Type/family, Reach-local metre
distance, anchor coordinates and position-review status are explicit
metadata. These distances are not calibrated Study Area measures. The
owning FGDB contract is
`dev/schemas/cross-section-reference-binding.md`; normalized
alignment/base/calibration/position relations remain a target, not
implemented enterprise storage. Earlier v11/schema-9 drafts remain
unchanged. Adjacent reference-connection previews are session-owned
transient sf evidence, not GeoPackage `reference_seam` records or
accepted frames.

Whole-Study supported reference preparation can precede common Flowline
Points. `channel_reference_source_request/job()` binds each Stream’s
Hydro and full canonical Flowline bytes to an immutable
`channel-source-points/<hash>` cache. Its `source-points.gpkg` contains
interpolation-only support points and, when present, explicit nonfinite
samples outside the finite REM dependency. RDS/JSON records hold hashes,
sampling diagnostics and declared Stream parentage; these are local
preparation assets, not owned point editions or governed FGDB
identities. `channel_study_reference_job()` consumes this cache, records
native retained-cell coverage and partitions final post-junction
canonical lines into new physical Reach intervals. It preserves original
construction measures and section stations. `channel_reference_record()`
reads exact local reference/channel geometry and Reach-specific channel
settings; saved adjacent RAS drafts or completed session layouts supply
legacy inputs. Supported Events instead use
`channel_reference_preparation_request/job()` with the exact expanded
REM, context route and owned construction interval. Backend
`channel_reference_candidate()` retains channel/fringe evidence in the
separate Study-scoped `channel-references/<hash>/reference.gpkg` cache,
with `result.rds`/`provenance.json`, input/output hashes and a PENDING
write guard. It creates local preparation assets, not governed
alignments. `channel_reference_connections_job()` calls
`reconcile_channel_references()` in a background worker.
Original/reconciled lines, shared overlap, transition and shared/source
boundaries plus metric diagnostics are returned for map review. No saved
Reach boundary, draft or section position is changed. In the supported
profile, explicit owned construction endpoints trim processing context
before reconciliation. Shared cuts partition the connected candidate
without duplicate length. Computational support remains explicitly
unqualified. The accepted routing retains perpendicular-first channel
segments and ordered, fixed-target floodplain routing, with explicit
bank indices, multiple-bend flags, leg status, rotation bounds/angles
and separate short-tangent/raw-route flags. Channel-only contact windows
use bounded joint angular deconfliction before banks freeze for overbank
routing. Generated deconfliction status, actual rotation and separate
search/review bounds in degree-valued columns retain policy and
diagnostics in cross_section. Failed/exhausted windows remain flagged.
Endpoint bank indices permit two-vertex channel-only and one-sided cross
sections; absent/failed legs contribute no duplicate coordinates.
section_parts describes constructed geometry independently of leg status
and coverage warnings. The starting levels are 103/109 ft. Extra
vertices are checked by default; when enabled, polygon routing may place
several away from the centerline. Permanent Seq labels support
troubleshooting. Sides with no mapped floodplain width are distinct from
incomplete legs. Manual bend addition/removal preserves candidate
identity and banks/endpoints. `cross_section_layout_review()` refreshes
geometry diagnostics after vertex correction or deletion. Candidate keys
are retained while mutable review `Seq` values are resequenced.
`study_cross_section_store()` publishes explicit local drafts at Study
scope in `cross-sections/<revision>/cross-sections.gpkg`, with standard
`cross_section` feature table, explicit layout/REM metadata columns,
`layout_metadata` table, outer/source footprints, three multipart
hydraulic regions, component geometries, raw/smoothed centerlines,
skeletons and diagnostics. Additional boundary_chains LINESTRINGs and
boundary_anchors POINTs retain directed shared edges and whole-channel
bank arcs, generated bank/planned outer anchors, candidate/Seq links and
explicit feature-CRS chainage units. Review refreshes actual order/skew
diagnostics after edits; generated target evidence remains separate.
Input/output hashes and a PENDING marker protect exact-lineage reopening
and incomplete publication. Metadata is stored in tables rather than
encoded in the feature-class name, following the FGDB cross-section
naming contract. Local draft keys and revisions do not create governed
cross-section, Survey Event or Dataset Edition identities. Original
inundation holes remain in source inundation layers when available;
saved outer footprints document the geometry used for layout. Legacy
export and enterprise binding remain open.

Mainstem preparation retains `channel_outer_raw`,
`channel_reference_centerline` and `channel_branch_review` beside
prepared `channel_outer`. Cleanup uses depth-screened envelope pruning
in one removal overlay. `attachment_depth` and `cleanup_status`
supplement the established branch measurements; the mainstem route and
source component count are protected. The polygon channel centerline
supplies local geometry/width for lobe removal; the saved Flowline
selects the longitudinal route. Removed lobes remain in the floodplain
partition. Per-side `geodesic_direction` and `group_routed` fields
retain generated association and group-selection evidence. Group repair
can reconsider earlier reservations while preserving channel banks and
ordered targets. Exact policies and limits remain in run metadata; these
are local review artifacts rather than governed FGDB identities or
hydraulic acceptance.
