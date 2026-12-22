# Project plan

Current position reviewed 2026-12-22: the connected-reference implementation and
reviewer were accepted on 2026-12-16 and remain parked; scientific frame
acceptance is separate. The earlier method-v11 tooling was accepted as a
sufficiently performant "80% solution". Further geometric
optimization is parked. The owner/team resolved the
[XS 268 stay-or-go gate](#near-term-decision-gate-the-xs-268-issue), before
further feature expansion: RAS-style sections use bankfull centerline referencing
for all new work/rework; simple sections retain Flowline referencing for legacy
compatibility. FGDB must distinguish the two methods. The remaining roadmap is
context, not authorization to resume completed cross-section experiments.

Next-session entry point: read this plan, then the
[two-method implementation plan](cross-section-implementation-plan.md) and
[FGDB ADR-0027](../../../FGDB/dev/decisions/adr-0027-two-cross-section-methods-and-reference-families.md).
The first implementation binds controlled method/reference metadata and delivers
Reach-local centerline-referenced RAS-style generation/save/reopen (v12/schema 10).
The owner reaffirmed channel-scale Study Area referencing on 2026-11-20:
reduced churn and limited sensitivity to small bankfull-level choices are the
rationale to qualify. Address overlapping Reach support, centerline connectivity,
nonduplicated seam lengths and confluence measures in the connected frame.
The approved workflow preserves Reach-specific REM levels: derive locally,
reconcile shared boundaries and maintain the connected reference. The app
previews conservative shared-channel transition candidates between reviewed
adjacent Reaches; these do not yet qualify computational support or change stations.
The next investigation qualified the finite REM halo and local tributary topology
on Spencer 2019-12 inputs. Overlapping support is the approved default across
Reach, Stream and Study Area boundaries, including upstream masks/acquisition.
Read the [support qualification](../performance/cross-sections.md#rem-support-and-tributary-qualification)
and [FGDB support contract](../../../FGDB/dev/schemas/reference-computational-support.md)
for the implemented local support asset chain. New/reworked Events can save
separate reference/source masks; source discovery, terrain, Hydro/routing,
context Flowline points and halo-aware REM preparation carry those bindings.
Existing Events retain legacy processing until explicitly revised. Requested
support and valid terrain coverage remain distinct. Supported connection previews
now consume fixed-context expanded reference preparations, retain fringe evidence
and trim explicit owned construction intervals before one shared cut. Original
section stations remain unchanged. Explicit whole-route/terminal coverage review
and a declared-topology candidate path are implemented. Spencer's expanded-domain
inspection retains missing requested fringe terrain. A separate Study copy now
has native expanded upstream products for all three Streams, leaving the original
Event and saved drafts unchanged. The owner authorized a complete-channel-span
review candidate after the all-Reach pass exposed excessive guide-line
containment constraints on connected channel polygons; the
[implementation plan](cross-section-implementation-plan.md#immediate-next-implementation-action)
owns the concrete example review and continuation. The native Spencer candidate
now verifies exact junctions, nonduplicated ownership and all eleven final Reach
partitions, with complete retained-cell terrain/REM/focal availability. Three
terminal ends have less than the proposed route context; terminal trend behavior
and nonlocal reference postprocessing remain unqualified before frame publication.
The owner accepted the implemented connected-reference increment, its illustrated
method guide and junction-by-junction reviewer on 2026-12-16. This is a clean
development checkpoint, retaining the frozen candidate and its review flags;
it does not establish an accepted scientific frame or resolve terminal support.
Further connected-reference work is parked while the owner pivots to a fluvgeo
bugfix. Resume this work only on an explicit request, using the
[checkpoint](../checkpoints/current/resume-connected-reference.md).
Local metadata/UI qualify the bankfull assumption; existing Flowline common
stationing remains unchanged during implementation. Complete the connected-frame
design, the open-source simple legacy layout
and multi-event/delivery qualification in the documented dependency order.
The selected shared-class design uses one `cross_section`
class with controlled method type plus edition/reference records; the exact
enterprise binding remains to be implemented. Flowline remains required for REM creation.
No optional geometry optimization or wholesale historical reprocessing is implied.

## Goal and design authority

Let a browser user define a study and progress to desktop-equivalent L1 analysis
with less installation and conceptual overhead. Work backward from L1 Report
inputs, reuse fluvgeo, and design QGIS views alongside the Shiny workflow.
FG Studio is also the grounded implementation loop for replacing legacy ArcPy
geospatial tools with open-source `fluvgeo` functions. It builds on the
successful `ohwm2` refactoring strategy that already moved reusable spatial work
into `fluvgeo` for Shiny use. `ohwm2` used a manually digitized Flowline as an
expedient entry point and already drove `flowline_points` and downstream
integration. FG Studio does not originate or replace that precedent: it closes
the missing upstream derivation gap and qualifies the existing functions against
the complete workflow.
Replacement outputs retain
the legacy derived feature-class contracts so historical projects and downstream
tools remain usable. Accepted FGDB invariants constrain development, while
verified GeoPackage/interoperability requirements discovered here flow back into
the still-developing FGDB specification. Apply the
[legacy-derived-feature workflow](../workflows/legacy-derived-feature-compatibility.md)
before changing a historically produced vector dataset.
FG Studio is independent of `ohwm2` and does not deploy changes into the
production ArcGIS toolbox. Nevertheless, existing R-client behavior and the
ArcPy tools' derived feature-class contracts are mandatory compatibility
evidence for replacement functions. Inspect those repositories without assuming
authorization to modify or migrate their production workflows. The owner reviews
working increments and chooses the next functional step. Do not infer
authorization for new terrain or scientific operations from this roadmap.

Advance through the L1, L2, and L3 sequence documented by the User Manual, one
cohesive analyst outcome at a time. This is a workflow-order strategy, not a
one-for-one script port. For each increment, identify which historical inputs
express real scientific intent, automate the rest with deterministic defaults,
add fail-closed integrity checks, and keep reusable logic in `fluvgeo`. The
long-term desktop target is thin `FluvialGeomorph-toolbox` orchestration of the
same functions with no ArcPy derivation dependency. Update FGDB contracts with
the portable representation and interoperability evidence learned here.

Owner clarification: deliver cohesive, usable functionality per implementation
turn, including the necessary backend integration and focused verification;
do not hand back routine intermediate steps for repeated "proceed" messages.
Follow [task completion and delivery cadence](../workflows/complete-development-task.md).
For app behavior changes, refresh the whole-app preview and identify the changed
controls. Documentation-only tasks need no app restart. Use established
FluvialGeomorph terminology (Survey Event, Survey Collection, Stream, Reach).
Ask before introducing an unfamiliar domain concept; do not expose internal
"acquisition group" implementation names as a new analyst concept. Review the UI
backlog for constraints relevant to the selected feature; optional UI polish does
not take priority over it.

## Implemented local hierarchy

The application supports:

- A review-first saved-study Overview that maps and summarizes Purpose, hierarchy,
  analysis CRS and local Survey Event definitions without opening editors;
  new Study creation still routes directly to Study Structure for definition.
- Durable Study Area creation/reopening, editable name and Purpose; drawn or
  selected watershed boundaries with explicit save and child-area checks.
- Cancellable drainage discovery, lightweight NHDPlusV2 reference display,
  named candidate lists, service-outcome feedback and compact responsive mapping.
- Streams assembled from selected flowlines: clip lines to Study Area, buffer
  retained lines, clip area to Study Area, preserve source evidence, repeat.
- Reaches assembled from one or more retained segments/pieces, inheriting Stream
  buffer settings; combine saved same-Stream Reaches or split a supported saved
  Reach at a snapped map point, with explicit identity and provenance handling.
- Stream/Reach renaming; downstream-to-upstream candidate ordering; View-mode
  labels/popups, selection zoom and a nested saved inventory. Reach rename lists
  display Stream / Reach and sort by Stream first, then Reach.

## Terrain workflow and remaining scope

The same-horizontal-CRS DEM workflow includes:
source acquisition/viewing, saved Study analysis references, Survey Event settings,
automatic masks, serial Stream assembly, NAVD88 international-foot conversion,
immutable local GeoTIFF publication and reuse, bilinear resampling to the selected
Event cell size, and per-Stream map review. Source tiles may differ in spacing or
alignment while sharing their full CRS and elevation units. Consecutive compatible
tiles are assembled before resampling, preserving saved source priority.

Survey Events follows saved inputs. One DEMs card contains Stream tabs and optional
technical details; messages appear for processing, failure or pause. No backend
approval screens, extra source/Stream pickers or output-download/save controls.
Masks remain hidden except optional development troubleshooting.

Transformation candidate review and saved analyst selection are implemented as
a planning step before cross-CRS execution. Destination CRS selection alone
does not choose a datum transformation. Present feasible horizontal/vertical
operations with their applicability, accuracy and resource requirements; no
automatic selection, including a sole candidate. Preserve the selected and
executed pipeline in each DEM's provenance. This scientific choice is required
under [ADR 0009](../decisions/adr-0009-nsrs-modernization-and-explicit-vertical-operations.md),
and is distinct from a backend approval screen. Selected-pipeline DEM execution
remains to be integrated; existing same-CRS processing remains unchanged.

The [mosaic design](../features/dem-mosaic-design.md) owns the current processing
contract, measured real-data evidence and unresolved choices. The
[edition schema](../schemas/survey-event-dem.md) owns local persistence. The
[analyst guide](../../vignettes/guide-study-workflow.Rmd) owns UI procedure; article
13 and [agent routes](../architecture/agent-routes.md) trace implementation.

Remaining terrain work includes
cross-CRS integration, other vertical operations, and FGDB
portable folder binding. Grid placement is an internal implementation detail;
no analyst anchor decision or clean-coordinate requirement is needed. The
standalone horizontal-warp primitive has no app caller. Preserve saved grids and
retain actionable unsupported-case failures until methods are resolved. Do not
infer authorization for a new scientific operation from this list.

Follow [R spatial processing](../workflows/r-spatial.md): native terra/GDAL,
file-backed large rasters, no arbitrary processing caps, and small actual DEM
windows for development. Full Stream runs require a specific integration question.
FGDB ADR-0025 requires filesystem GeoTIFF DEMs with GeoPackage vectors/tables and
linked metadata; the internal RDS index does not complete portable delivery.

Preserve acquisition ADR 0007 and reference/vertical-operation ADR 0009. FGDB
Survey Events remain Reach-owned; app settings retain explicit links. Do not expose
internal acquisition-group identifiers as analyst terminology.

Other pending work includes boundary import, Stream geometry editing, pre-assembly
cuts, child/Event reconciliation, downstream L1/report integration and Enterprise
authentication/edit transport. These are not an ordered implementation commitment.

Developer documentation follows ADR 0006 and the paired maintenance workflow.
Human and agent development must remain interchangeable; generated navigation is
not scientific authority. Keep local diagnostics opt-in.

## Hydro modification: implemented locally

The Hydro Modify workflow includes map inspection, edition-bound cutline drawing,
background application, and saved-result review as documented in article 15.
The owner authorized comparable terra cell
assignment: touched cells, first-drawn shared-cell priority, and no widening in
this version. Preserve legacy minimum-elevation conditioning and source NoData.
Each terrain workflow tab exposes the shared Survey Event selector; the first
saved Event remains the initial default and an explicit valid selection is
preserved across tabs. Synthetic stream extraction is also
complete locally. Do not resume optional hydro polish or unrelated transform
probes by default.

## Synthetic stream extraction: implemented locally

The owner selected synthetic stream extraction from prepared Stream terrain,
using saved Hydro DEMs. The first local analyst workflow is implemented in
Hydro Modify. The legacy reference tools remain:

- `_03_ContributingArea.py`: pit removal, D-infinity flow and contributing area.
- `_03a_ContributingAreaD8.py`: the alternate D8 route.
- `_04_StreamNetwork.py`: thresholding and vector network construction.

The implemented backend uses compact Priority-Flood conditioning, steepest-
downslope D8 with Barnes flat resolution, upstream-cell accumulation and an
analyst threshold in hectares. One hectare is the default accepted starting
threshold. The saved Hydro DEM is never overwritten. The owner accepted the
functional local `stream_network` derivation workflow on 2026-10-02 after review
of all three Spencer Creek Stream candidates. Broader validation on other terrain
forms remains future qualification, not a blocker to this feature.
Keep horizontal raster units distinct from elevation units.

The whole-app workflow selects the prepared Stream/Event DEM,
calculates contributing area, exposes an analyst-controlled channel threshold with
explicit units, previews the resulting network, and saves/reopens vector output
linked to the exact input DEM edition, parameters, method and software evidence.
Show processing, failure and empty-result states. Preserve existing source DEMs,
hydro results and drawings. Keep local outputs distinct from governed FGDB network
objects until their delivery binding is defined.

Backend and app integration, persistence, focused scientific and lifecycle checks,
paired developer documentation, and whole-app owner review are complete locally.
Threshold changes reuse saved direction and accumulation outputs and rebuild only
the vector candidate. Fill depth remains diagnostic evidence and is not displayed
on the analyst review map. Saved-Study restoration and long-running extraction
show explicit working feedback, and the terminal NLDI fallback permits extraction
when the service returns no next downstream segment but local reference and
terrain evidence remain sufficient.

The related loss of the shared Mapbox account is closed independently for legacy
`fluvgeo` static reach maps with credential-free USDA FPAC NAIP imagery. It does
not change FG Studio terrain analysis or its interactive basemap contract. A
multi-year or multi-provider catalog of sub-metre imagery is deferred as a
nice-to-have feature rather than extending this completed increment.

## Automatic Flowline derivation: implemented locally

Flowline is the selected feature after the accepted synthetic Stream Network.
The legacy tool assumed the analyst had already removed tributaries and assigned
Reach names. FG Studio performs that work automatically: its Flowline tab selects
and displays one smoothed Stream-level path without segment controls.
It defaults to the historical conservative 2-map-unit result and prepares other
2–5-map-unit candidates only when the analyst selects them, without rerunning
mainstem selection or terrain processing. Prepared candidates remain cached for
the session. It divides the
chosen candidate at ordered retained Reach transitions and persists immutable
local Reach/event-setting Flowline candidates.
Follow the canonical backend design in
[the fluvgeo feature design](../../../fluvgeo/dev/features/stream-network-to-flowline.md)
and the draft [FGDB Flowline contract](../../../FGDB/dev/schemas/flowline-feature-contract.md).

The implemented Flowline step opens an exact saved Stream Network revision,
automatically selects one terrain-derived Stream-level path using retained
NHDPlusV2 evidence, and displays a bounded candidate from the historical
2–5-map-unit smoothing range over the Hydro DEM, divides that path, and can
save/reopen one candidate for every applicable Reach under that event setting.
Stream definition already expresses the analyst's
choice of Stream, so this step must not ask the analyst to select network heads or
segments. If the available topology and retained evidence cannot support one
defensible result, fail with an actionable route back to Stream definition rather
than offering a one-off branch override. The Spencer 2019-12 setting has
no governed Reach-owned Survey Event IDs; preserve that fact and do not fabricate
them. Smoothing and Reach division reuse the saved vector network; they do not
rerun filling, direction, accumulation, or thresholding.

Synthetic path selection remains separate from the existing `fluvgeo::flowline()`
preparation function. `derive_reach_flowlines()` splits the chosen Stream-scale
candidate first, then passes each Reach-owned line and Reach name through that
contract with `direction="preserve"`. The historical DEM-oriented default and
arbitrary user-drawn Flowline workflow used by `{ohwm2}` remain unchanged.

The app review and Reach division are available for all three Spencer Streams:
gold selected route, colored Reach Flowlines, muted cyan network, dashed magenta
reference and locally stretched Hydro DEM. The current real-data integration
produces five mainstem, three east-tributary and three west-tributary Flowlines,
with exact shared endpoints. Immutable local candidates reopen only while their
Study, Survey Event, Hydro DEM, Stream Network, reference and Reach mappings still
match. This completes the analyst-facing local Flowline selection and save/reopen
workflow. Its portable replacement output must additionally retain the legacy
`flowline` layer and `ReachName`, `from_measure`, and `to_measure` fields under
the FGDB compatibility profile. That compatibility gate is implemented for the
current local workflow. Governed stationing calibration, field thalweg import,
governed FGDB publication, and desktop/QGIS migration remain outside this
increment.

Exact saved Flowlines now reopen as the primary review artifact instead of
recomputing every smoothing alternative. On the Spencer mainstem this reduced
the measured saved-review preparation from about 42 seconds to 0.59 seconds;
returning to an unchanged tab uses the in-session review without disk reopening.

## Flowline Points: implemented current/base-event workflow

The User Manual's **Create Flowline Points** step is implemented for the
current/base-event case. This was a gap-closing increment around the existing
`fluvgeo::flowline_points()` capability, not a new implementation from scratch.
The durable feature record is
[Flowline Points from saved Reach Flowlines](../features/flowline-points.md).
The completed audit and implementation automatically consume the exact saved
Flowlines and Hydro DEMs for every included Stream, identify the one Study
outlet and tributary confluences from prior Stream Definition, create continuous
upstream-increasing kilometer stationing across the connected Study Area
automatically at the default one-meter spacing, sample elevation, review the
combined profile, and
save/reopen a compatible `flowline_points` layer plus connection evidence. They preserve
`ReachName`, `POINT_X`, `POINT_Y`, `POINT_M`, `POINT_M_uncalibrated`,
`calibration_diff`, `Z`, and `km_to_mouth` exactly; additive identities and
provenance are included. Spencer Creek verification places the mainstem at zero,
the east tributary at 1.523 km, and the west tributary at 7.726 km in the same
reference frame.

Comparison-event calibration follows within the same feature family when
multiple eligible governed Survey Events exist. Do not simulate that state in
the single-event Spencer study. Automate file, field, and tolerance selection
from saved context while preserving the analyst's explicit base-event and
comparison-event decision required by the FGDB longitudinal-reference contract.
Hydro Modify, Flowline and Flowline Points nevertheless
support any number of locally defined Survey Events through one synchronized
selector and keep each Event's saved candidates separate. That navigation does
not itself designate a base/comparison pair or perform calibration.

## Cross sections: accepted baseline and next planning gate

### Near-term decision gate: the XS 268 issue

Owner/team decision (2026-11-19): **RAS-style** sections use bankfull centerline
linear referencing for all new work/rework. **Simple** (straight-ish) sections
use Flowline referencing and remain the legacy backward-compatible method.
Both geometries remain; Flowline still supports REM creation. FGDB stores method
and exact reference-frame/geometry/calibration metadata, as specified in the
[two-method contract](../../../FGDB/dev/schemas/cross-section-feature-contract.md#accepted-two-method-direction).
The adoption gate is resolved. V12/schema 10 implements Reach-local RAS
generation/save/reopen with exact reference geometry and anchors. Connected
frames/calibration, simple-generator replacement and normalized enterprise
storage remain unfinished; existing v11 drafts remain Flowline-stationed evidence,
not completed implementations of the new RAS-style reference contract.
The [implementation plan](cross-section-implementation-plan.md) owns work order,
source findings, dependencies, acceptance and the next cohesive delivery. Its
phase 0 decision is recorded; the initial local slice is implemented and the
remaining code/enterprise phases remain explicit.

The [evidence assessment](xs-268-reference-analysis.md) contains the
scientific benefits, FGDB coexistence proposal, read-only Copperas archive sample,
migration/crosswalk options and remaining qualification work. FGDB reconstruction and scientific reprocessing
are separate work packages; neither wholesale reprocessing nor migration is
presumed necessary.

The resolved question was whether Study Area stream linear referencing should
continue to use saved Flowlines or adopt bankfull channel centerlines. FGDB must
accommodate historical Flowline-referenced and new centerline-referenced
observations without compulsory historical reprocessing. XS 268 exposes the difference between
Flowline station spacing and channel-centerline geometry. This question affects
the entire referencing system, not just cross-section labels or directions.

The analysis must compare scientific rationale, reproducibility and
reference stability across Survey Events, channel thresholds/pruning and route
versions; network/confluence continuity; historical calibration, reports,
identities and downstream consumers; and the effort and validation needed to
reprocess prior projects. Assess whether FGDB reconstruction already entails
that reprocessing; it is not an established commitment. Evaluate explicit
versioned migration/crosswalk options when common-frame comparisons need them.
The team's decision supplies the direction; remaining qualification does not
reopen the adoption gate by default. FGDB's longitudinal-reference model owns the governing
contract. Current routing work preserves Flowline stationing and all established
distance meanings. No migration or reprocessing is authorized by this reminder.

### Closed cross-section increment

On 2026-11-19 the owner accepts method v11 as an "80% solution," sufficiently
performant and good for now. Cross-section geometry iteration is closed for
this increment. Remaining shape limitations, including LOB 109-114, are parked
rather than scheduled refinements. The
[feature baseline](../features/cross-section-layout.md) owns the final
requirements, intelligent defaults and scope; the draft schema owns exact
storage. Keep those artifacts current rather than repeating requirements here.

The accepted workflow includes visible loading feedback, reusable preparation
assets and immutable drafts, and supports testing on other saved Reaches.
The [performance audit](../performance/cross-sections.md) owns measurements and
verification limits. Preserve the current accepted R1/R2 drafts and upstream assets.
There is no R1-only product restriction. Further browser editing, cross-Reach
handling, hydraulic calculations, governed publication and legacy export are
separate increments.

The owner accepts method-v10 channel polygon pruning as the preparation baseline:
it removes large, hooked, stubby and narrow arms while retaining the mainstem
and reviewable raw/removal evidence. Preserve that recipe in later work. Method v11 extends
bank-order repair to mapped-overbank sections and jointly plans endpoints and
routes in bounded bend families. This implementation does not change the
accepted pruning recipe or confer governed hydraulic acceptance.
The feature and performance audit own exact requirements, measurements and limits.

Resolve routine implementation, integration and verification without separate
owner handoffs. Record genuine unresolved scientific choices explicitly.

## Standing safeguards

- Shared fluvgeo methods own CRS-aware geometry, scientific validation and evidence.
  Leaflet display coordinates are not the terrain analysis CRS.
- Preserve prior contexts and evidence; explicit reopening discards transient work,
  not saved records. Unsupported/missing evidence must not be guessed.
- Start the analyst preview in a fresh R process, never a test process. This
  prevents test bindings from entering the analyst runtime.
- Keep user-facing methods deterministic; development AI assistance does not
  authorize a deployed agentic service.
- The app remains a trusted, single-analyst local preview. No production client,
  shared package library or Enterprise deployment is implied.
- Existing active studies are retained. The earlier authorized retirement of four
  trial studies is not standing permission to clear current studies.

Measured terrain evidence is consolidated in the mosaic feature record; do not
restore superseded development steps or completed checkpoints as standing
instructions.
