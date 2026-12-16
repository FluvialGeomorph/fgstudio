# Application architecture

FG Studio is a local-first Shiny client for defining Study Areas and progressing
through Stream/Reach geometry, Survey Collection acquisition, analysis references,
Survey Events and DEM processing. fluvgeo owns scientific methods and domain
persistence. FGDB defines the enterprise data model and delivery requirements.
The analyst guide owns operating instructions; numbered developer articles and
`agent-routes.md` trace implementation.

The app-wide bslib theme is Bootstrap 5 Bootswatch Flatly. Standard tab navigation
is used throughout, including the Study Workspace sidebar. Theme colors and tab
states come from Flatly rather than module-specific CSS overrides.

Opening or restoring a saved Study Area lands on Overview, which presents the
persisted definition as a review artifact: Purpose, boundary, Stream/Reach
hierarchy, analysis CRS and local Survey Event definitions. Its hierarchy map
shows the saved Study Area, Streams and Reaches without entering an editor. Definition
and derived-result tabs retain their detailed maps and evidence. Change actions
for names and Purpose are collapsed in the persistent header, while one explicit
continuation action routes to the next incomplete/downstream definition step.
Creating a new Study Area bypasses Overview and opens Study Structure because
the analyst's immediate intent is initial definition.

OpenTopoMap is the default on interactive maps except the Survey Collections
coverage map, which defaults to OpenStreetMap so colored collection footprints
remain distinguishable from the basemap. Other offered basemaps remain
analyst-selectable alternatives. Maps correct their dimensions automatically
when hidden workflow tabs become visible. Hydro Modify, Flowline and Flowline
Points use the saved Stream feature as their shared fit target, with the Stream
DEM extent only as a fallback. They refit with a small edge margin after each
Stream selection and whenever the map returns from a hidden workflow tab; later
container resizes within the visible tab preserve analyst zoom and pan. The
delayed app-wide working overlay is reserved for opening or restoring a saved
Study Area, when the workspace is not yet usable. Background work within a
workflow tab uses that module's analyst-language status and blue activity bar;
tab navigation and task actions do not also show the blocking overlay. These two
progress representations are mutually exclusive.

Scale-dependent rendering is an application-wide interactive-cartography
invariant. Every map uses Leaflet's canvas renderer, viewport clipping and
zoom-dependent vector simplification. Basemaps use provider tiles at their
native scale. Dense point and raster detail must additionally be bounded on the
server: do not transmit it at overview scale, request only the visible window
after an explicit inspection-zoom threshold, cap the display payload, and
replace the prior detail layer when the view changes. Flowline Points begins at
Stream extent with no point markers and requests at most 1,000 visible markers
at zoom 17 or closer. Hydro DEM displays have a fixed pixel budget, reuse a
bounded file-backed viewport cache, and clear existing image layers before
adding the current elevation and hillshade pair. Hydro DEM production
precomputes full-resolution elevation/hillshade COG overviews and statistics in
the existing background job; review tabs only consume that cache and never
trigger pyramid construction. Saved analytical data are never
sampled or generalized by these display rules.
Hydro Modify, Flowline and Flowline Points expose the same linked Survey Event
selector. Changing it once changes the active Event context across those tabs.
Flowline and Flowline Points place their review map (and the Study-wide profile
for points) before optional parameter and diagnostic details so saved data is
visible when the tab opens. Their Survey Event control is a dropdown; the
separately labeled Stream tabs select the map target. A changed Event or Stream clears the preceding
review before prerequisites are resolved; an unavailable result therefore shows
an explicit empty/error state instead of geometry from another selection.

## Session and storage boundaries

`fgstudio_app()` creates the application; `run_app()` supplies the local data root.
Study modules receive a store interface rather than constructing user paths.
The store tracks saved context revisions and separately managed acquisition,
mask and DEM editions. Revision guards reject stale writes. A save publishes a
new snapshot, retaining prior contexts and evidence.

New/Open and explicit reload govern session selection. The opaque study key in
the URL reopens the latest saved revision. Unsaved drawing, selection and form
state remains session-local; explicit reopening discards it. Pending-work guards
protect task, mode and metadata changes from accidental draft loss.

The shared local catalog is intended for a trusted single analyst. Authentication,
tenancy, concurrent enterprise editing and arbitrary uploads are not implemented.
Enterprise transport is a separate contract, not a interchangeable database URL.

## Geometry and map interaction

Leaflet and leaflet.extras provide display, navigation and drawing events. sf,
lwgeom and fluvgeo implement CRS-aware geometry. Display coordinates are never a
substitute for the saved analysis frame. Completed valid polygons form boundary
candidates; edits invalidate previews until checked again. Saving recomputes from
current inputs and preserves identity/provenance.

Reference discovery is cancellable and retains service outcomes separately from
candidate selection. Stream construction clips selected flowlines to the Study
Area, buffers retained lines and clips the area. Reach creation inherits Stream
buffer/CRS evidence; combination and splitting preserve versioned piece identities.
Schemas and ADRs own containment, identity and dependent-record constraints.

Saved-feature labels, popups and zoom belong to View mode; edit modes retain
noninteractive context layers. Renaming changes display names, not identities,
source evidence or channel ordering. Purpose is separate from provenance notes.
The map search changes viewport only.

## Terrain workflow

1. Collection discovery records acquisition/product intent at Study Area scale.
2. Source file selection and acquisition use the saved Stream polygon and immutable
   receipts. Inspection opens bounded displays with session cache reuse.
3. The CRS tab records horizontal and vertical targets. Survey Events record
   Collection/Stream membership and output cell size.
4. `event_masks_server()` prepares/reuses the saved grid/domain in a background
   worker. Mask visualization is an optional diagnostic, disabled by default.
5. `survey_event_dems_server()` serializes assigned Streams through
   `terrain_dem_trial_job()`. `terrain_dem_request()` binds saved inputs and mask;
   `terrain_dem_sources()` resolves receipt-backed files in source order.
6. The worker calls fluvgeo crop/merge, mask and international-foot conversion.
   `study_dem_store()` publishes immutable local editions. Display-only Stream
   tabs reopen their own eligible edition.
7. Hydro Modify saves cutline-adjusted Hydro revisions and derives immutable
   synthetic Stream Network candidates without changing the source DEM edition.
   Its apply control exists only for pending nonempty cutlines; extraction carries
   the original DEM forward unchanged when no cutline is needed.
8. Flowline reads one exact Hydro/network pair, uses retained NHDPlusV2 evidence
   to select the intended terrain path, prepares the requested bounded smoothing
   candidate, divides it by ordered Reach evidence and saves the conservative
   default or explicit smoothing choice automatically as an immutable local
   Reach-Flowline candidate revision.
9. Flowline Points creates the one-metre Study Area candidate automatically when
   no exact saved result exists. Alternate spacing remains an explicit advanced
   recreation action.

Prepared Hydro, Flowline and Flowline Points reviews remain in their module for
the current session. Merely hiding and showing a tab does not reopen files or
recompute geometry. Exact saved Flowlines reopen directly; alternative smoothing
strengths are prepared lazily and retained in a small per-Stream session cache.
Hydro and Flowline saves advance explicit downstream revision signals so this
reuse cannot conceal changed inputs.

Cross Sections uses the same Stream-tab convention, with Reach selection inside
the Stream. Its store retains at most four parsed draft records and map views per
session. Every read still verifies current upstream and output SHA-256 hashes;
reuse skips repeated geometry parsing and native validation only after exact-byte
validation. New sessions reopen persisted drafts or generated previews from disk.

The integrated DEM path requires aligned grids and NAVD88 metre sources with an
international-foot target. Differing-grid and other vertical operations remain
separate integration work. The mosaic design owns unresolved scientific choices,
including confirmation of the initial shared grid anchor. Saved grids are retained.

## Worker and publication lifecycle

Pass paths and serializable settings across process boundaries; workers open their
own rasters. Expensive computation uses native file-backed GIS operations.
Controllers snapshot inputs, reject stale completions and stop workers before
cleaning owned staging. Successful editions are retained on failure/cancellation.
Recorded process ownership permits conservative abandoned-stage recovery.

The Event UI shows one DEMs card with Stream tabs and optional details. Processing,
failure and pause messages describe actionable state. Internal reports and source
annotations are developer facilities, not analyst prerequisites or processing inputs.

## Domain objects and storage

Use [the storage crosswalk](../../vignettes/storage-model.Rmd) to relate operations
to FGDB entities, GeoPackage feature layers/tables and external GeoTIFF products.
The intended terrain design processes Stream DEMs and shares explicit editions
with Reach analyses. Synthetic networks and Flowline candidates are immutable
local children of the exact Hydro/network revisions they consume. FGDB's existing
hydro DEM ownership rule requires revision for Stream-scale sharing, and local
Flowline candidates still require governed Reach-owned Survey Event and Dataset
Edition identities before delivery.

## Durable data

FGDB ADR-0025 requires filesystem GeoTIFF DEMs and GeoPackage vectors/tables with
linked metadata. The internal DEM edition RDS index supports local reuse; network
and Flowline stores add hashed GeoPackage revisions with RDS/JSON indexes.
Portable folder binding and enterprise transfer remain unfinished. Source
originals and prior output editions are preserved. Detailed contracts live in
the schemas; method evidence lives in feature records, not this architecture
overview.
