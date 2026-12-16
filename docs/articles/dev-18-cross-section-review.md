# 18. Cross-section regions, centerlines and drafts

## Workflow and responsibility

Cross Sections presents three hydraulic review regions: channel, left
descending-bank floodplain and right descending-bank floodplain.
Polygon-derived centerlines describe each region independently. They are
reviewable geometric direction proxies, not measured hydraulic flow
paths. The accepted MVP baseline in
`dev/features/cross-section-layout.md` owns defaults, requirements and
scientific limits. All saved Streams and Reaches are eligible. On
2026-11-19 the owner accepts method v11 as an “80% solution,”
sufficiently performant and good for now. The geometric development
increment is closed; residual shape optimization is parked. It retains
the accepted method-v10 channel-pruning recipe and defaults. ADR-0027
selects RAS-style centerline referencing for new work/rework and simple
Flowline referencing for legacy use. Method v12 adds the first
Reach-local RAS implementation without changing those geometric
objectives. Connected Study Area stationing and comparison-event
calibration remain unfinished and are not implied by local draft
acceptance.

The layout worker explicitly requests
`station_reference="channel_centerline"`. Preparation still uses
Flowline. Once prepared regions are validated, layout selects the single
channel centerline and samples physical metres beginning at
half-spacing. Missing, ambiguous or partial-skeleton reference routes
fail rather than falling back to Flowline. Existing backend callers
retain the default v11 Flowline sampling.
`check_cross_section_reference()` validates the new identity, family,
anchor coordinates and metre distances independently of line geometry
checks. Editing preserves generated station anchors; detached channel
segments receive `REVIEW_REQUIRED` rather than silent repositioning.

Schema-10 draft publication adds the exact `station_reference`
LINESTRING and `reference_positions` POINT layer, typed feature metadata
and layout-table reference context. Full GeoPackage hashes and
method/input fingerprints protect reopening. Local content-qualified IDs
are not FGDB identity or calibration. See
`FGDB/dev/schemas/cross-section-reference-binding.md` for the
implemented subset and normalized target. The gold Station reference and
Reference stations map layers show which geometry/distance generated
each section.

1.  `mod_study_server()` mounts `cross_section_review_server()` with the
    linked Event selector and upstream revision signals.
    `load_flowline_points_review()` resolves exact saved Flowlines,
    Flowline Points and Hydro DEM inputs. A matching
    `flowline_points$loaded_inputs` value reuses the session’s validated
    inputs; context/Event/revision changes force reopening. Opening is
    deferred until after the browser paints the status/progress
    indicator above the map. Cancellation tokens prevent hidden-tab or
    superseded callbacks from populating review. The status slot
    reserves its height. A CSS transition delays the synchronous busy
    fallback by 650 ms, so short worker polls do not flash another
    message or shift the map; explicit input-opening and worker phases
    remain immediate.
2.  `cross_section_rem_queue()` queues saved Reaches from Flowline
    Points. `cross_section_rem_artifact()` calls
    [`fluvgeo::detrend()`](https://fluvialgeomorph.github.io/fluvgeo/reference/detrend.html)
    in a sequential background worker and publishes analytical/display
    REM GeoTIFFs, display limits and provenance. They persist across
    sessions with exact-input/recipe fingerprints and output hashes.
    Cross Sections reads those files immediately, preparing a missing
    Reach once when necessary. The inherited corridor can truncate
    evidence; the current metric project uses approximately 150 m.
3.  The debounced `cross_section_layout_job()` worker reports
    inundation, centerline and deconfliction phases through its stdout
    pipe, with elapsed stage timings in its result. It calls
    `water_surface_extents()` with strictly ordered analyst levels.
    Original inundation retains holes; outer footprints fill holes
    without connecting disconnected parts.
4.  `cross_section_regions()` partitions the outer footprint into three
    multipart parent regions with explicit component identities. Before
    partitioning, it derives a raw channel polygon centerline.
    `cross_section_mainstem_channel()` evaluates off-route lobes using
    boundary-distance discs along that centerline. A native depth screen
    rejects shallow chips. Single-attachment lobes qualify at 1 m depth
    and a depth/chord ratio of at least 0.5, with 0.5 m envelope
    padding. Tangent advance remains diagnostic so hooked arms can
    qualify. One overlay removes eligible lobes along the envelope.
    Validity, component count, the remaining original banks and
    reference route are protected. Raw channel, removed/candidate lobes
    and the reference centerline remain separate artifacts. The saved
    Flowline identifies the longitudinal skeleton route; the polygon
    channel centerline supplies the cleanup geometry.
    [`centerline::cnt_skeleton()`](https://centerline.anatolii.nz/reference/cnt_skeleton.html)
    and `cnt_path()` produce per-component Voronoi skeletons and
    longitudinal raw routes. A failed route whose anchors lie in
    disconnected skeleton fragments retries within the connected
    component with the greatest longitudinal span; diagnostics retain
    the fallback and span fraction, with no fragment joining.
    Douglas-Peucker/Chaikin proposals are retained only when simple and
    contained in their own component. Failures and rejected smoothing
    are explicit.
5.  `cross_section_layout()` samples the selected station reference (the
    prepared channel centerline in the app’s v12 profile; Flowline for
    existing v11 calls), uses local tangents from the three polygon
    centerlines and constructs channel, LOB and ROB XS segments. An
    overbank uses the component touching its bank. A bank already on the
    outer boundary with no adjacent overbank is a zero-width floodplain
    side, distinct from missing/ambiguous direction evidence. A
    bank-to-centerline connector that leaves its polygon is replaced by
    the closest tested visible segment projection, preserving the source
    line and recording the adjustment. If the centerline is hidden
    around a bend, a cached constrained triangulation supplies a
    contained geodesic association, explicitly marked as inferred. A
    contained path to the outer boundary can seed an ordered target when
    no direct outward ray reaches it. Channel segments begin
    perpendicular to the local channel-centerline tangent.
    `cross_section_channel_deconflict()` jointly searches angular
    alternatives for contacting or bank-order-conflicted channel
    windows, including those with mapped overbanks, preserving full
    width, stations and strict bank rank/nonintersection. Cyclic
    boundary measures prune a bounded constraint search; actual bank
    arcs and GEOS contacts audit the result. A 2.5-degree grid,
    30-degree search bound and separate provisional 15-degree review
    threshold retain larger departures as warnings. Window/node limits
    and unavailable solutions leave original flagged geometry. Width
    minimization is excluded. Selected banks then freeze. One-sided GEOS
    rays propose full-coverage floodplain endpoints within the angular
    bound; tentative alternatives reduce contacts and angular departure
    before rank assignment. `cross_section_boundary_chains()` extracts
    directed shared edges and whole-channel bank arcs.
    `cross_section_order_anchors()` assigns outer targets in Seq order;
    `cross_section_refine_targets()` can repair infeasible proposals
    inside their ordered neighbor interval before freezing them.
    `cross_section_ordered_routes()` builds complete nonintersecting
    floodplain routes to those fixed targets, treating other channels
    and accepted legs as barriers. A fixed target beyond the straight
    angular bound can try one genuine bend at half the endpoint
    distance, with its initial direction clamped to the bound; fixed
    endpoints, containment and contacts still govern. This proposal is
    only made when needed. Extra vertices are checked by default. When
    enabled, constrained triangulation/graph routing and visibility
    shortcuts can add multiple vertices away from centerlines.
    Unsupported routes and channel contacts stay explicit. Failed
    neighborhoods and geodesic-association neighborhoods can release
    their earlier reservations for group repair. Four deterministic
    priorities reuse a component mesh; complete-route count takes
    precedence over reducing interior crowding. Weighted mesh routes
    prefer room away from the boundary, with contained
    simplification/smoothing. Groups have at most 64 sections and 16
    exact polygon-route fallbacks. A repair replaces the current group
    only when its measured score improves, and banks/outer targets stay
    fixed. `cross_section_bend_plan()` then jointly tests targets and
    routes in crowded, incomplete or multi-bend families, including
    already complete legs. Overlapping neighborhoods form groups of at
    most 32 sections. Five boundary distributions and three routing
    priorities reuse a component mesh. Complete coverage precedes
    adaptive endpoint separation, then fewer unnecessary
    turns/backtracking. Replacements must complete the entire family,
    retain bank vertices and pass containment/nonintersection. Otherwise
    the incumbent remains. Final target measures and group-selection
    evidence are retained for save/reopen. Existing valid paths can
    guide contained deformation toward new targets. Mesh geometry,
    boundary clearance and point/triangle attachments are reused; each
    proposal still receives current obstacle and containment checks.
    Explicit left_bank_vertex/right_bank_vertex retain channel identity
    with two or more vertices. Endpoint banks permit channel-only or
    one-sided cross sections; absent/failed legs have no duplicate
    edges. section_parts describes geometry, while leg status and
    boundary gaps distinguish absence, failure and coverage. Adding a
    bend requires a constructed overbank. No leg is shortened. The
    backend routing helper is `cross_section_deconflict.R`, with
    ordering in `cross_section_order.R`; tests include multi-bend
    obstacles, fixed endpoints and a wide confluence.
6.  Original polygons, components, skeletons and raw/smoothed
    centerlines are separately reviewable. Polygons/centerlines appear
    first; candidate cross sections and permanent Seq numbers appear by
    default. Advanced settings and manual correction are collapsed.
    Boundary spacing, Chaikin passes and local tangent distance are
    distinct parameters. Direction review points identify shortened
    tangent windows, raw-centerline use and unavailable direction
    evidence separately from incomplete geometry.
    `cross_section_candidate_request/job()` checksum-reopens generated
    previews across sessions. Independent persistent region artifacts
    reuse skeletons and centerlines when only cross-section spacing or
    tangent distance changes. These computation caches do not save edits
    or replace an explicit draft; exact matching drafts take precedence.
    The draft store retains four parsed records and views per session,
    after checking current source/output hashes on each read. Reuse
    avoids native geometry validation and layer parsing for the same
    verified bytes. Opening messages remain distinct from actual
    calculation phases. Stream tabs match Flowline Points, with Reach
    selection within the active Stream.
7.  Map clicks move an armed vertex after transformation from display to
    analysis CRS. `cross_section_layout_review()` refreshes orientation,
    endpoint fields, all-pair touches/crossings, self-crossings,
    endpoint gaps and outside length. Channel-bank direction and the
    outer endpoint chord have separate flags: a winding overbank can
    reverse the chord without reversing the channel banks. The
    established combined `oriented` flag retains its original meaning.
    With boundary chains supplied it also refreshes actual bank/outer
    rank and channel departure from perpendicular without moving
    geometry. Generated target evidence remains distinct from later
    manual edits. Deletion resequences mutable `Seq` and preserves
    remaining local candidate IDs. `cross_section_vertex_labels()`
    identifies banks and optional bends. Add/Remove floodplain bend
    changes the selected side, keeping banks/endpoints fixed and
    refreshing bank indices. Manual additions start at the leg midpoint.
8.  Save draft re-resolves upstream evidence and
    `study_cross_section_store()` publishes an immutable schema-10 /
    method-v12 GeoPackage revision with PENDING protection, exact
    input/output hashes, and RDS/JSON indexes. Reopening restores
    controls and corrections only for matching inputs and method.
    Incompatible drafts are never silently reused. Explicit lifecycle
    cleanup may retire obsolete automatic drafts after checking edits
    and retaining the accepted baseline. Changing controls can also
    reuse a saved draft for that exact settings set; readers verify the
    same lineage/output hashes before bypassing computation.

Raw input changes clear candidates before the 400 ms debounce expires.
Workers receive file paths and serializable inputs, validate their
generation key, stop before session cleanup and do not transfer raster
external pointers. A failed layout preserves valid inundation review.
The analyst preview uses a fresh R process and the isolated development
backend library.

## Whole-Study support and topology review

Start with the [illustrated method and review
guide](https://fluvialgeomorph.github.io/fgstudio/articles/guide-connected-centerlines.md)
for scientific intent, construction diagrams, worked Spencer examples
and review criteria. That article and the app’s **Centerline method and
review guide** include the same maintained HTML fragment from
`inst/guides/connected-centerlines.html`.

`channel_reference_review_cases()` reads every retained seam in
`reach_evidence` and every tributary operation in `topology$junctions`.
It pairs exact original and reconciled geometry with the operation’s
shared polygon, cut/junction, alternatives, diagnostics and recorded
settings. `channel_reference_review_server()` presents Previous/Next
selection and two independent Leaflet maps at the same initial extent.
The display clips geometry to shared evidence plus 30 m; Reset both maps
restores that common extent. An alternative-difference focus uses 5 m
padding. These are display distances, not scientific routing parameters.
The After map can overlay originals and individual retained
alternatives. Stage captions distinguish pre-tributary Reach seams from
the specific Stream junction operation. Final ownership remains on the
main Study map. No computation worker, source writer, cache identity or
acceptance state changes when navigating these comparisons. The viewer
works without shared Flowline Points or an active Reach XS layout.
Coverage tables are collapsed below it so they do not conceal the
comparison.

The explicit **Study reference support** action dispatches
`channel_study_reference_request/job()` independently of XS layout. The
proposal preserves current unsaved section edits. Only XS inputs changed
during a support job trigger deferred layout work after that job
completes; polling/completion does not reopen or replace an unchanged
edited layout. The proposal uses saved support distances, or the
documented 400/200 m starting values for a legacy Event; inspecting it
does not save an Event revision. The worker calls
`event_processing_support(profile=...)` and
`channel_reference_support()` to measure requested/valid cells across
whole Stream domains and terminal windows. Source terminal windows
include the additional source margin. Retained route context is measured
separately. These diagnostics neither infer a missing owned core from
fringe coverage nor establish universal sufficiency.

For a supported Event, reference source sampling is independent of
shared Flowline stationing. `channel_reference_source_request/job()`
binds the exact Hydro and canonical context Flowline bytes, prepares
finite interpolation sources and explicit fringe exclusions, and
checksum-reopens their own GeoPackage cache.
`stream_flowline_parentage()` applies the existing saved-corridor
membership rule without inferring confluence measures. This permits the
explicit Study review before shared Flowline Points exist. Reach XS
generation still requires its saved points; the source-only cache does
not masquerade as an owned point edition.

Supported method `supported-channel-reference-v3` selects the unique
connected channel component containing both owned endpoints, then
requires its complete native reference to span their context-route
measures. The Flowline is the REM/direction guide; internal polygon
excursions are retained as `guide_outside_channel` geometry and metre
diagnostics. Partial skeleton fallbacks remain forbidden. Guide review
has a Stream/Reach selector and map zoom to its longest excursion. This
is an owner-authorized review candidate, not an accepted frame or a
change to ordinary XS generation.

Seam v2 tests equally nearest contained attachments as complete native
paths. One unique shortest geometry resolves a local node tie; competing
complete equal-cost geometries fail by default. The explicit **Keep
equal-cost seam alternatives for human review** option binds a separate
request identity. It retains all tied geometries and a review flag while
displaying one candidate by stable geometry-hash order, without
declaring scientific preference. **Zoom to seam alternatives** focuses
their differing linework. An accepted frame cannot be inferred from this
display. Between end transitions, assembly uses the verified unchanged
canonical interior, excluding incidental crossings inside the
reconstructed neighborhoods.

Only a matching supported Event can feed expanded references into
`reconcile_channel_reach_sequence()` and
`connect_channel_reference_network()`. Each Reach uses its current
reviewed channel settings, then a matching saved draft, then the
existing starting defaults for an unvisited Reach. The recorded settings
origin distinguishes defaults from reviewed choices. Floodplain and XS
layout controls are excluded from this reference request. The first
preserves both incident Reach cuts through unchanged common interior
linework. The second follows exact saved Stream parentage and native
shared-channel junctions, removes duplicated tributary parent tails, and
derives physical-metre mouth offsets from the reconciled centerlines. It
never copies Flowline offsets, pools Hydro sources or imposes a common
level. Overlapping junction neighborhoods require a joint derivation and
fail explicitly instead of silently applying two binary operations.
Candidate lines/junctions have separate map layers. Coverage,
original/reconciled geometry, seam/junction evidence and new measures
persist as a checksummed Study review cache, independently of draft
GeoPackages. A failed topology retains the coverage report; no accepted
frame or station changes follow.

Native precomputation uses `survey_event_processing_context()` just like
the live Event selector. Complete context identity belongs to the
request: an abbreviated audit-only list does not reproduce the app’s
cache key. The shared constructor keeps persisted
date/vertical-reference metadata and field ordering consistent without
adding transient display state.

Reach preparation failures are collected across Streams before topology
is attempted, so one failed Reach does not conceal independent input
problems. An explicit retry retains the prior failed report and reuses
unchanged coverage, source points, REMs and successful reference
preparations. It retries failed geometry; simply reopening a report does
not rerun it. `channel_reference_core_support()` counts terrain, REM and
complete focal neighborhoods on the retained reference cells separately
from buffer coverage. After Stream junction reconciliation,
`channel_reference_reach_ownership()` projects ordered internal
construction boundaries to the final canonical line and partitions its
physical length exactly once. Tributary downstream context is retained
until the physical junction is resolved; neither a saved ownership cap
nor a legacy Flowline mouth offset supplies that junction.

Final Reach partitioning carries the already reconciled channel cuts
forward as controls, retaining the original construction points
separately. This avoids reintroducing an ambiguous Flowline-to-channel
projection after a cut was resolved. Junction v2 uses the tributary’s
unique upstream shared-channel exit; earlier intersections of disposable
downstream context are counted and retained as source evidence. The
parent still crosses one continuous shared interval. Discarded
downstream context and net owned-length change are reported separately.

## Data objects and storage

Adjacent Reach reference connections are a separate transient preview.
`channel_reference_record()` retains the exact channel
reference/footprint, Reach/Stream linkage, channel level and preparation
settings. It excludes floodplain and XS spacing.
`channel_reference_connection_requests()` follows saved Reach order and
exact construction-Flowline boundaries;
`channel_reference_connections_job()` runs the backend reconciliation
through callr. Reach-specific levels remain independent, with unsaved
choices retained per Reach in the current Event session and durable
choices in explicit drafts.

[`fluvgeo::reconcile_channel_references()`](https://fluvialgeomorph.github.io/fluvgeo/reference/reconcile_channel_references.html)
preserves already continuous shared linework; when reconstruction is
needed, it clips a native Voronoi skeleton to the intersection of the
two channel footprints, attaches contained entry/exit anchors, replaces
overlapping reference tails, and partitions the transition at the unique
projection of the saved ownership boundary. Exact original evidence is
retained. The app maps the magenta transition/shared cut, shared channel
evidence and neighboring original references. The boundary selector and
local zoom hide section clutter for inspection. Green and orange
distinguish downstream/upstream references; the saved boundary remains a
black ring. Whole-Reach reset restores the section overview. Display
controls do not accept alignment; Save draft continues to save cross
sections only. Cross Sections uses SVG vector rendering to avoid stale
Canvas redraw callbacks when Reach maps are replaced. Both focus actions
bring the map into view. Errors expose unsupported or ambiguous
geometry; there is no endpoint gap-snap fallback. Event changes discard
session candidates; channel preparation changes invalidate incident
connections. Background jobs are cancelled before replacement and at
session end. These artifacts remain transient; neither the local draft
writer nor an FGDB frame/seam writer consumes them yet. Computational
support remains unqualified, and section stations remain local.

Events with processing overlap use `detrend_supported()` and complete
relevant Stream context points. REM preparation retains
`reference-rem.tif` over the expanded reference mask; `rem.tif`/display
remain restricted to the owned Reach for the current local XS consumer.
This prevents neighboring context from becoming owned section stations.
Both analytical products are fingerprinted on reuse. Supported Events
use this expanded asset for reference preparation independently of XS
generation and floodplain controls. `channel_reference_candidate()`
selects the unique component spanning both owned endpoints and requires
a complete reference spanning the construction interval, retaining
fringe components and raw/prepared geometry as evidence. The
fixed-context reference checksum-reopens from a separate GeoPackage
preparation cache. The supported reconciliation profile uses explicit
owned Flowline endpoints and the exact shared boundary to remove context
before partitioning one transition. Exact contiguous overlay pieces are
merged. Fragmented overlays use the canonical interior between the two
incident transition anchors, excluding incidental crossings inside
reconstructed ends. Both seam results must cover that entire unchanged
interval within one micrometre before joining at a canonical vertex;
physical divergence and ambiguous projections fail. Connection results
remain transient and unqualified for frame publication. Reference
postprocessing and whole-route qualification remain unfinished. No
accepted XS routing or pruning method is replaced.

| Object | Input/output | Representation and ownership |
|----|----|----|
| Generated previews and regions | Reusable unedited computation | `cross_section_candidate_request/job()` and the layout worker retain Study-local RDS caches keyed by exact source/REM/line/settings/software; matching explicit draft GeoPackages take precedence |
| Study support/topology review | Proposal coverage and unqualified reference network | `channel_study_reference_request/job()` retains native-grid coverage GeoTIFFs and checksummed RDS/JSON evidence; the backend derives exact Reach cuts, Stream junctions, owned lengths and new metre offsets, without accepted frame identities or Event edits |
| Reference-only interpolation sources | Independent per-Stream preparation, before common Flowline stationing | `channel_reference_source_request/job()` writes `channel-source-points/<hash>/source-points.gpkg`, support/exclusion layers and checksummed RDS/JSON; exact Hydro/Flowline hashes and parentage bind consumers; no owned Flowline Points edition is published |
| Flowline, Flowline Points, Hydro DEM | Exact saved Event/Reach inputs | Existing GeoPackage candidates and shared Stream GeoTIFF; resolved through the app store |
| Analytical/display REM | Persistent local preparation | Study-local cross-section-preparation//rem.tif and display.tif; preparation.json/RDS retain source and output hashes; prepared by cross_section_rem_artifact, read by Cross Sections |
| Expanded channel reference | Fixed-context local preparation for supported Events | `channel_reference_preparation_job()` reads `reference-rem.tif` and calls `channel_reference_candidate()`; separate Study-scoped `channel-references/<hash>/reference.gpkg` retains reference/raw reference, channel/source components and owned/context routes, with hash-checked RDS/JSON and PENDING protection |
| Supported Reach connection | Transient review candidate | `channel_reference_connections_job()` consumes those preparations and explicit owned construction intervals; original/reconciled lines, shared transition/cut and length accounting remain session-owned, without changing draft positions or creating a governed frame |
| Inundation and outer footprints | Selected levels and layout evidence | sf during review; saved source/outer polygon layers with draft |
| Three hydraulic regions | Channel, left and right floodplain parent polygons | `hydraulic_regions`, three MULTIPOLYGON rows including explicitly empty sides; `region_components` retains disconnected parts and local region_id |
| Skeletons and raw/smoothed centerlines | Independent polygon geometry and direction evidence | `centerline_skeleton`, `centerline_raw`, `centerline`; each row links to its source component and region role |
| RAS station reference and anchors | Exact line and generated positions | `station_reference` LINESTRING and `reference_positions` POINTs; content-qualified local identity and candidate keys link to type/family, local metre distances and anchor-status fields on `cross_section`; no governed frame or calibration is fabricated |
| Cross-section polylines and samples | Editable candidate geometry and local diagnostics | Standard `cross_section` and `side_support`; explicit bank indices, optional bend flags, leg status, generated channel deconfliction status, actual rotation and degree-valued search/review bounds, and tangent/raw-source flags; opaque local candidate IDs survive edits/reopen, Seq is mutable |
| Ordered edges and targets | Generated layout evidence | `boundary_chains` LINESTRINGs and `boundary_anchors` POINTs retain chain identity/role/orientation and candidate/Seq/side, planned boundary positions, status and explicit feature-CRS measure units. Whole-channel bank arcs check order across floodplain components. Actual section order flags are refreshed on edits/save. |
| Method and review evidence | Settings, source lineage, component failure/rejection and software | `layout_metadata`, `region_diagnostics`, provenance JSON and local reopening index |
| Mainstem channel preparation | Raw threshold polygon and its own polygon centerline | `channel_outer_raw`, `channel_reference_centerline`, `channel_branch_review`; prepared geometry is `channel_outer`; original inundation remains unchanged |

The owning schema is `dev/schemas/cross-section-drafts.md`. FGDB’s
naming contract requires standard names with descriptive variables in
tables. Historical fields retain their types and meanings; exact
compatibility details belong in the schema. Region-specific hydraulic
calculations, governed identity/acceptance, additions, cross-Reach
collision management and legacy export remain open.

## Verification

`dev/scripts/audit-reference-support.R` is separate opt-in real-data
qualification tooling. It reads an exact saved Study/Event and writes a
new audit directory; modes inventory sources, test finite REM halos,
compare retained Reach-boundary cores and construct shared-skeleton
tributary junction witnesses. It records input/software fingerprints.
These experiments do not publish a frame, alter current app drafts, or
adopt their diagnostic postprocessing as production behavior. Separate
support masks are implemented through the explicit Event profile and
local asset-chain binding. Measured evidence and remaining producer gaps
are in `dev/performance/cross-sections.md`; the owning direction is
`FGDB/dev/schemas/reference-computational-support.md`.

Sibling `test_cross_section_regions.R`, `test_cross_section_layout.R`
and `test_cross_section_bend.R` cover geometry, area/nonoverlap, side
labels, containment, artifacts and cross sections.
`test-cross-section-review.R` and `test-cross-section-store.R` cover
interaction, invalidation, identity, metadata and GeoPackage reopening.
Owner acceptance of the current method-v11 geometric baseline includes
its performance and known limitations. Testing new Reaches still
requires review of actual polygons, centerlines and cross sections,
especially narrow/disconnected components, branching routes and end
caps. It is not a requirement to continue refining the accepted R2
result. The legacy toolbox Centerline raster-thinning/PAEK code is
inspected context and is not copied or invoked.

`test-cross-section-loading.R` covers prepaint progress, matching-input
reuse, cancelled loads, Reach selection and worker phase delivery.
Performance evidence and the repeatable audit entry point are in
`dev/performance/cross-sections.md`. Backend planar operations use
CRS-free working copies only after checking the projected source CRS and
converting distances; returned geometry, units and source artifacts
retain the original CRS. Current accepted R1/R2 revisions remain
immutable; explicit lifecycle cleanup may retire redundant unedited
automatic drafts while retaining useful comparison evidence.
