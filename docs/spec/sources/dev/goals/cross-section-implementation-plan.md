# Implement the two cross-section methods

Status: implementation underway, 2026-11-20. The owner authorizes moving forward
with the accepted two-method direction. RAS-style v12/schema 10 implements the
Reach-local centerline generation/save/reopen slice, with exact reference geometry,
anchors and controlled metadata. The normalized FGDB contract is specified in
[the reference binding](../../../FGDB/dev/schemas/cross-section-reference-binding.md).
Connected-Study centerline stationing, comparison calibration, the simple producer
replacement and enterprise implementation remain unfinished. Do not infer
completion of those from local draft tests.
Start sessions at [project-plan.md](project-plan.md). The governing decision is
[FGDB ADR-0027](../../../FGDB/dev/decisions/adr-0027-two-cross-section-methods-and-reference-families.md).
The [reference analysis](xs-268-reference-analysis.md) retains scientific rationale
and inspected historical evidence; it is not a pending adoption gate.

## Outcome and boundaries

Produce RAS-style sections stationed on the bankfull channel centerline for new
work/rework. Preserve and support simple legacy sections stationed on Flowline,
including an open-source replacement of ArcPy layout. Both remain distinguishable
in saved outputs and eventual FGDB ingestion. Flowline still creates the REM.

Retain accepted v11 routing and v10 pruning; change their reference inputs and
necessary integration, not their geometric objectives or optional refinements.
Retain existing saved studies/drafts. No automatic archival relabeling, bulk rerun,
customer deployment or production ArcPy replacement follows from this plan.
RAS-style is not a hydraulic certification or a promise of HEC-RAS export.

## Source findings that determine the sequence

- `fluvgeo/R/cross_section_layout.R` currently samples `flowline` beginning at
  half-spacing and derives polygon-centerline direction separately. Passing a
  centerline in place of that argument everywhere would also change preparation,
  artifact matching and routing associations. Separate construction Flowline
  from reference geometry explicitly; do not perform a global argument rename.
- `fgstudio/R/cross_section_preparation.R` creates footprints/region assets
  before layout; `cross_section_store.R` binds schema 9 and
  `polygon-centerline-v11`. New reference semantics need a new method/schema
  fingerprint, while unchanged upstream DEM/REM assets remain reusable.
- `fluvgeo::cross_section()` takes already supplied transects, attaches nearest
  Flowline Point attributes and enriches downstream fields. It is not a port of
  `_11_XSLayout.py`, and a centerline-aware route-position operation must not
  inherit its implicit nearest-sampled-point behavior accidentally.
- `_11_XSLayout.py` splits a dissolved Flowline at requested distances or existing
  vertices, centers a transect at each split piece's along-line midpoint and
  derives perpendicular direction from that piece's endpoints. Width is one-side
  length in separately declared units. Its bearing construction uses ArcPy
  geodesic operations; exact open replacement equivalence is not established.
- The ArcPy layout stage emits only `ReachName`, short `Seq`, double endpoint
  coordinates and line geometry under `xs_<spacing>_<width>` naming. Later
  watershed/river-position/section-point stages add more fields. The manual's
  combined dictionary must not turn those into fictitious layout-stage outputs.
  Retained R15 data confirms later-stage products and a section-length versus
  dictionary-unit conflict; resolve that profile before claiming later-stage
  export compatibility.

Source paths below are repository-relative unless a sibling is named. These
findings describe inspected working-tree behavior, not approved new API names.

## Storage recommendation

Use one standard `cross_section` polyline feature class with a descriptive
`cross_section_type` field/domain exposed to clients, plus edition-level method
contracts and frame-qualified reference relationships. Prefer named codes
`RAS_STYLE` and `SIMPLE_LEGACY` over a generic free-text `type`. Exact spelling
and physical duplication remain proposed in the
[owning FGDB storage analysis](../../../FGDB/dev/schemas/cross-section-feature-contract.md#storage-alternatives-and-recommended-binding).

Do not create a feature class per algorithm version. Keep one authoritative
family per dataset role/edition; a feature-level copy must be enforced equal or
derived in a view. Reference family and method family must be independently
identifiable and their allowed pairings validated. Preserve unknown/transitional
source records without falsely assigning either conforming family.

## Delivery sequence and acceptance

Each implementation increment includes backend, necessary app/storage integration,
focused verification and maintained documentation. Routine integration does not
require separate owner handoffs. Genuine scientific ambiguities are recorded for
review while independent work continues.

### 0. Record the direction — completed in this planning task

ADR-0027 records the accepted pairings, Flowline retention, compatibility and
rework rules. FGDB owns the decision; FG Studio routes to it. Detailed storage
and algorithm choices below remain unfinished rather than being labeled accepted.

### 1. Bind the minimum data/reference contract

Owners: FGDB contract; fluvgeo constructors/validators; FG Studio local adapter.

- Finalize method-family domain, separate dataset roles, section identity and
  rework correspondence, edition/provenance requirements and unknown-evidence
  behavior. Preserve Survey Event/Reach ownership and source labels.
- Define bankfull centerline identity, edition-qualified polygon lineage, and
  which channel path is the longitudinal reference. LOB/ROB centerlines remain
  geometric support, not alternative stationing routes. Specify path orientation,
  Reach endpoints and disconnected/branch/gap dispositions.
- Extend base/reference/calibration bindings to either geometry family with
  enforceable foreign keys, retaining legacy Flowline bindings. Separate
  derivation inputs from `cross_section_position`-style frame-qualified positions.
- Define local physical centerline distance, calibrated kilometer distance to
  mouth, within-section distance and their exact fields. Keep existing legacy
  field names/units/meanings; no implicit meters/kilometers conversion.
- Resolve spacing policy before implementation: proposed default retains physical
  20 m sampling and half-spacing offset, now along the event's selected centerline,
  then calibrates positions to the chosen base. Uniform spacing on that event
  geometry is not uniform spacing in a calibrated comparison frame. Fixed-base
  repeat-transect sampling is a different operation and must not be implied.
- Reconcile the kernel, feature catalog, longitudinal/centerline/cross-section
  contracts, compatibility profiles and local draft binding together. Register
  scientific method/schema versions; do not wait for a complete enterprise loader.

Acceptance: explicit contract examples for both families in the same Event,
unknown legacy evidence, immutable reference editions and prohibited mixed-family
claims. A developer can trace every displayed station to its source frame/geometry.

### 2. Deliver centerline-referenced RAS-style layout in FG Studio

Owners: fluvgeo scientific operations; FG Studio orchestration and persistence.

- Reuse the saved Flowline/Flowline Points → DEM/REM → channel polygon preparation
  chain. Persist/select the exact resulting bankfull-reference centerline and its
  polygon/recipe evidence. Label the current threshold-based bankfull interpretation
  accurately; do not claim independent hydraulic bankfull determination.
- Decouple layout station sampling from construction Flowline. Use centerline
  positions for centers, distances, sequence and station evidence. Retain accepted
  polygon-derived directions/deconfliction, modifying only associations required
  by the new reference. Keep old API defaults or provide an explicit new profile.
- Support current/base-event Reach stationing and connected-Study offsets through
  one outlet, shared Reach boundaries and tributary confluences. The reference
  geometry must be independent of XS spacing; never define it from the sections
  it will station. Fail clearly on unsupported or ambiguous topology.
- Update request/worker/cache keys, validators, GeoPackage tables, exact-lineage
  reopening and UI method/reference information together. New schema/method IDs
  must prevent old Flowline-stationed drafts being reused as centerline products.
  Preserve original draft files and reuse unchanged upstream assets safely.
- Make RAS-style the normal new-work path. Expose legacy compatibility in its
  appropriate context; do not present simple as an equivalent default for new work.

Acceptance: generate, inspect, save and reopen a centerline-referenced RAS-style
draft in the whole app. Cover an ordinary Reach, XS 268's tight-bend neighborhood
and a connected tributary case. Verify actual reference locations, upstream order,
units, confluence continuity, stale-input failures and old-draft preservation.
Record expected geometry changes caused by new anchors without optimizing shapes.
Refresh the app in a fresh R process and identify the changed controls.

### 3. Replace the simple legacy layout producer with open-source R

Owner: fluvgeo; FG Studio proves save/reopen and the compatibility path.

- Define an explicit simple-layout entry point/profile rather than changing
  `cross_section()`'s existing enrichment role. Reuse suitable existing line,
  stationing and validation primitives after inspecting their contracts.
- Implement both historical split modes, split-piece midpoint/chord direction,
  residual end pieces, one-side width and explicit CRS/width-unit conversion.
  Cover zero-length/duplicate vertices, axis-aligned segments, multipart inputs,
  direction and multiple Reach labels. Do not preserve accidental divide-by-zero
  defects or silently guess unsupported multipart/branch semantics.
- Qualify planar/geodesic construction differences against retained legacy
  geometry and declared tolerances; define any material departure as a reviewed
  method/profile difference. Match scientific intent and output contract without
  promising ArcPy vertex-for-vertex equivalence.
- Emit the defined layout-stage legacy profile and additive method/reference
  metadata. Preserve `xs_<spacing>_<width>` for compatibility export and original
  names as evidence; canonical local/FGDB delivery uses `cross_section` under the
  accepted naming migration. Enforce short-integer `Seq` range in that profile.
- Connect Flowline referencing and later-stage consumers explicitly; test
  `cross_section()`, `xs_upstream()`, `cross_section_points()`, resequencing and
  representative report inputs. Resolve rather than conceal the later-stage
  `POINT_M`/`to_measure` unit/profile conflicts before those exports are claimed.

Acceptance: no ArcPy runtime for the replaced layout operation; constructor and
validator tests cover both split modes, units, field/types, geometry and negative
cases, with retained Copperas fixtures and GeoPackage round trips. Old and new
method roles coexist without replacement. Only the demonstrated layout scope is
declared replaced. Keep production toolbox wrappers unchanged until separately
authorized and qualified; check source attribution before redistributing code.

### 4. Qualify multi-event centerline calibration and mixed-method comparisons

- Extend/reuse calibration primitives only after confirming their existing API
  and unit contracts. Preserve explicit base-event choice, controls, uncalibrated
  measures, adjustments, QA and exact geometry edition bindings.
- Owner/team clarification (2026-11-20): default the base to the most recent
  Survey Event, using occurrence date and exact resolved geometry editions.
  The purpose is to explain how prior conditions led to the most recent
  condition. Resolve ties/insufficient date precision explicitly and expose
  missing newest-event preparation; do not silently substitute an older event.
  Newer events never mutate accepted historical frames or silently rerun them.
- Use eligible real multi-event data; do not invent comparison events in the
  single-event Spencer study. Exercise lateral migration, changed lengths,
  cutoffs, ambiguous intersections and confluence shifts.
- Measure station displacement, residuals and manual exceptions relative to the
  existing Flowline approach using predeclared tolerances. Preserve real geometry
  change separately from calibrated reference positions.
- Add reviewed old-to-new position mappings where a common-axis query needs
  them. Preserve native historical positions. Reject/exclude unmapped observations
  explicitly; do not join on `Seq`, station or label alone.

Acceptance: reproducible base/comparison frame selection, documented calibration
QA, one native-frame historical query and one accepted common-frame comparison.
Mixed-method metric compatibility is declared separately from position mapping.
Full historical centerline reconstruction is required only by a specific analysis.

### 5. Verify delivery contracts and downstream adoption

- Verify shared-type constraints, Event/role/edition replacement, references,
  GeoPackage round trips and compatible legacy export. Exercise the FGDB ingestion
  contract with validation fixtures; do not claim a deployed loader or enterprise
  round-trip implementation before one exists. Test Enterprise bindings as that
  implementation becomes available.
- Assess fluvgeo reports, ohwm2, RegionalCurve, fluvgeodata, desktop and QGIS
  adapters for units, assumptions and release impact. Preserve existing defaults;
  no production client migration or deployment is automatic.
- Update package help/NEWS, FG Studio analyst guide, article 18, storage crosswalk,
  function/data mappings and agent routes as behavior changes. Keep tested source
  and owning FGDB contracts aligned; preserve GeoTIFF terrain deliverables.
- Run focused deterministic tests, required package checks and applicable client
  checks using workstation routing and the isolated backend library. Record
  service/platform limitations separately from deterministic failures. Review
  whole-app outcomes and representative runtime without reopening optimization.

Acceptance: both method families are distinguishable and reproducible end to end;
new/rework uses centerline; legacy remains usable; an export never silently
reinterprets reference semantics. List any unimplemented adapter or comparison
scope instead of declaring universal compatibility.

## Immediate next implementation action

The implemented increment is accepted and parked as of 2026-12-16. The current
action is checkpoint/commit cleanup followed by the owner's separate fluvgeo
bugfix. Do not start another connected-reference investigation automatically.
The [checkpoint](../checkpoints/current/resume-connected-reference.md) preserves
the frozen result and the remaining limits for an explicit future resumption.

### Delivered support chain and remaining limits

The support qualification is complete as an investigation of Spencer 2019-12
boundary neighborhoods, not as acceptance of the current whole-Study producer.
Measured evidence is in the
[performance record](../performance/cross-sections.md#rem-support-and-tributary-qualification).
The owner approved overlapping computational support by default at Reach,
Stream and Study Area boundaries and authorized revisiting upstream masks and
acquisition. Apply the [FGDB support contract](../../../FGDB/dev/schemas/reference-computational-support.md).

The local support asset chain preserves ownership masks and adds separately
identified reference/source support. Event settings, source-file query evidence,
terrain recipes/coverage, Hydro/network lineage, full-route context points and
halo-aware REM preparation carry those associations. Flowline support geometry
is trimmed to ownership before Reach division and owned measures. Existing Events
retain their earlier mode until explicitly revised. New Event controls propose
400 m reference context plus 200 m source margin; they do not declare universal
sufficiency. A newly supported Event rejects older/different Hydro support.

The supported-preview integration prepares fixed-context references from expanded
REMs independently of XS generation, retains complete owned-core/fringe evidence,
and checksum-reopens separate reference GeoPackages. Explicit owned construction
intervals trim processing context before the shared ownership cut. The app worker
and cache path have bounded mainstem evidence in the performance record; this is
not whole-Study frame acceptance or a change to saved section positions.

Whole-route/terminal coverage inspection and the declared Study topology candidate
path are implemented: exact Reach-sequence cuts, native parent/tributary junctions,
removed parent tails and new centerline measures. The real Spencer inspection
finds missing valid terrain in the requested expanded domains/terminal windows.
A separate native Study copy has a matching expanded source/Hydro/network/
Flowline chain for all three Streams; original Event and draft bytes are retained.
Independent interpolation sources remove common Flowline stationing as a
prerequisite for this reference operation. Coverage is evidence, not an automatic
rejection of otherwise usable owned cores. The real all-Reach pass exposes an
component-selection issue: complete point-for-point containment of a smoothed
Flowline rejects small raster-boundary excursions and an east R1 inside-bend
shortcut despite a connected channel. On 2026-12-14 the owner authorized a
review candidate using complete channel span, with examples for human review.
The feature contract requires unique endpoint-component membership and a complete
unfragmented reference spanning the owned interval, retaining guide excursions.
The real expanded Spencer candidate now verifies whole-route retained-cell
availability, exact connected junctions and final nonduplicated Reach/Stream
ownership. All eleven retained reference inspections have terrain, REM and full
focal support. Three terminal ends remain short of the proposed route context.
The owner accepted the implemented increment and its illustrated guide and
before/after viewer on 2026-12-16. The viewer covers the frozen eight Reach seams
and two tributary junctions. Connected-reference development is parked for a
fluvgeo bugfix; the [checkpoint](../checkpoints/current/resume-connected-reference.md)
is the resumption entry point when explicitly requested. Terminal trend behavior,
reference postprocessing and scientific frame acceptance remain future work.
The owner authorized keeping both equal-cost west R2/R3 seam alternatives with
a flagged reproducible displayed candidate. Bind that explicit review policy to
the result; do not silently promote the displayed alternative into acceptance.
Qualify reference-specific postprocessing before frame publication. An enlarged final
polygon cannot restore data clipped earlier. Do not impose a single Study-wide
bankfull level, blindly pool nearby Streams, silently choose a Hydro source
priority, or treat 400/600 m diagnostic envelopes as a universal minimum.
Source reconciliation is not a prerequisite inferred from diagnostic differences.
Raise a scientific input decision only when a concrete selected operation needs
it and its accepted input contracts cannot resolve the case.

Reference selection must distinguish a unique delivered-core component from
extra processing-fringe components. Shared junctions must include all incident
branches and controls beyond overlapping parent tails. Trim tributary ownership
at the resolved channel junction, preserve exact incident endpoints and calculate
new centerline measures. Keep Reach cuts and Stream confluences distinct.
The experiment confirms approximately 172/239 m parent tails and stable raw
junctions at 400/800 m context, rather than validating old Flowline mouth offsets.

The connected-reference increment must also qualify reference postprocessing: an unchanged raw route
can acquire 0.65 m positional and 1.83 m/100 m length differences from independent
whole-line cartographic simplification. Use a consistent canonical derivation
context or a separately qualified reference method. The local-Chaikin experiment
is a diagnostic candidate, not an adopted change. Keep accepted XS geometry,
routing and pruning unchanged; do not restart its optimization. Integrate the new
source/support lineage, owned-core contract, validators, persistence and UI before
claiming an accepted Study Area frame. Supported Event previews use the new assets;
legacy Events retain their explicitly qualified local-corridor candidates. Both
remain review candidates until their full frame requirements are met.

The owner approved the combined workflow on 2026-11-20: derive locally using
each Reach's own channel/floodplain REM levels, reconcile shared boundaries,
and maintain a connected reference. Continuous reference geometry does not
require uniform Study Area REM levels. A Reach level change invalidates that
Reach's extraction and incident seams; changed lengths can propagate through
accumulated measures/calibration. Accepted historical editions remain immutable.
Floodplain-only edits do not redefine the channel stationing reference.

The app retains unsaved level choices per Reach within the current Event session;
unvisited Reaches start at 103/109 ft rather than inheriting the previous Reach's
sliders. Explicit drafts retain durable choices. Reviewing adjacent Reaches
automatically previews shared reference connections in a background worker.
Available adjacent saved RAS drafts can supply their exact reference evidence.
Seam candidates are transient and do not change XS stations or publish a frame.

`fluvgeo::reconcile_channel_references()` implements candidate method
`shared-channel-skeleton-v2`: intersect adjacent prepared channel footprints,
require one continuous overlap at both reference ends, derive a native Voronoi
transition within that shared evidence, and replace the overlapping tails.
Already continuous shared linework is retained rather than reconstructed.
Project the saved Reach boundary uniquely onto the transition and divide it
at one shared cut. The source boundary/Reach definitions remain unchanged.
This conservative intersection avoids imposing either Reach's threshold on its
neighbor; it can reject a connection that a separately reviewed method could
resolve. The shared polygon is geometric evidence, not proof of adequate REM
computational support. Current candidates explicitly retain `UNQUALIFIED` support.
They must not become accepted stationing automatically.

Native facilities considered are GEOS overlay and centerline Voronoi/shortest-path
routing. Direct endpoint snapping lacks channel evidence and does not remove
duplicate overlap length. Ordinary polygon overlap leaves the observed 1.83 m
R1/R2 line gap. Native Voronoi output also contains exterior tips, so the candidate
operation clips the skeleton before attaching anchors. It rejects noncontained
attachments, missing/fragmented overlap, multiple line entries, ambiguous boundary
projection and nonsimple results. A 1 micrometre containment tolerance handles
floating-point boundary arithmetic; it is not a physical gap allowance.
Independent qualification checks unchanged exterior endpoints, containment,
exact shared endpoints, length accounting and no duplicate owned length.

Initial support and boundary/junction qualification now has measured evidence.
Resolve the producer gaps above before assigning Study Area measures; do not
advertise the seam preview as that completed frame.

The owner reaffirmed channel-scale Study Area referencing on 2026-11-20 after
considering its REM/channel-extraction dependencies. Expected reduced sensitivity
to low-flow-path churn and small bankfull-level choices is the rationale to test;
it is not an established measurement. Keep that direction and qualify its
implementation. Current local drafts record `ASSUMED_REM_THRESHOLD` evidence;
existing Flowline common stationing remains unchanged until a new frame is accepted.

Use longitudinally overlapping Reach extraction/support windows, inspecting
existing terrain/trend coverage before assuming ordinary buffer overlap suffices.
Existing `detrend()` simplifies the Flowline, uses flat buffer caps and adds
10 native coordinate units of padding. This is not qualified longitudinal
reference overlap. Derive required support from the actual IDW search radius,
focal neighborhood, DEM grid and source-point coverage, and distinguish extraction
support from the Reach's delivered/owned extent. Reuse compatible native GIS
operations and existing ordered line/Reach division contracts; do not invent
an unreviewed seam algorithm or change saved Reach boundaries.
Derive centerlines with common overlap evidence, reconcile a single shared
boundary position, and trim overlap portions to avoid counting their lengths
twice. Record source polygons/REMs, selected levels, overlap extent, original
and reconciled geometry, gap/displacement and review status. Do not bridge
missing data or ambiguous branches by arbitrary endpoint snapping. Qualify
tributary-parent joins separately and recompute their measures on the centerline
network. Reference geometry/seams must be independent of XS spacing and ordering.
Qualify straight and bend boundaries, different neighboring level choices,
tributary joins and missing overlap. A shared geometry-only endpoint does not
prove that both source windows had sufficient terrain/trend support.
Overlap is extraction support; delivered Reach reference intervals partition the
connected path without duplicate length/ownership. Cross-Reach cross-section
deconfliction retains its separate scope.
Archived Reach terrain may lack overlap support; expose that limitation instead
of fabricating geometry. Freeze exact source/reference editions after review.

Extend the implemented Reach-local slice into a connected-Study centerline frame:
define and qualify centerline transitions at Reach boundaries and tributaries,
then propagate centerline-derived mouth offsets using explicit base realizations.
Do not copy Flowline offsets into centerline stationing. Preserve the exact
local reference editions and v11 drafts. Integrate frame evidence into the worker,
draft tables, stale-input keys and UI together. Later calibration defaults its
base to the most recent Survey Event under the owner's 2026-11-20 policy, storing
resolved IDs and editions in each new frame. The current Spencer local candidates
alone do not constitute an accepted governed base/comparison calibration.

Use `cross_section_layout.R`, `cross_section_regions.R`,
`cross_section_preparation.R`, `cross_section_store.R` and their tests alongside
FGDB's reference and feature contracts.
Phase 3 can follow the shared contract independently of multi-event qualification;
phases 4–5 complete the wider scientific and delivery scope. The full initiative
is not complete when only a type field or a single-event geometry test passes.
