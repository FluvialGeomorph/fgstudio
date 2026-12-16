# Cross-section qualification, performance and retained evidence

Status: method-v11 geometric baseline accepted by the owner on 2026-11-19 as
an "80% solution," sufficiently performant and good for now. The increment is
closed. The [feature baseline](../features/cross-section-layout.md) owns design
intent, defaults, constraints and parked options; the
[draft schema](../schemas/cross-section-drafts.md) owns persistence. This record
holds compact measurements and limitations, not a sequence of instructions to
resume earlier experiments. Hydraulic acceptance remains separate.

The owner accepted the connected-reference implementation and illustrated
per-connection reviewer on 2026-12-16. That closes the development increment;
the recorded review flags, terminal shortfalls and frame qualifications remain.
Use the [checkpoint](../checkpoints/current/resume-connected-reference.md) to
resume only when requested. The measurements below retain their original scope.

## Expanded whole-Study preparation and containment limit (2026-12-14)

All three Spencer Stream source mosaics were rebuilt from their own saved tile
selections and Hydro cutline editions. Complete-cutline validation passed for
mainstem/east/west (8/12/7 drawings). Native network extraction, canonical
Flowlines and exact owned Reach division completed. Owned Stream lengths are
21,696.53/7,776.57/7,422.91 m; their full context routes are
22,246.40/10,876.84/7,686.28 m. Original Study/Event and seven saved draft
GeoPackages remain byte-identical against the retained manifests.

A separate complete native Study copy at `C:/workspace/FluvialGeomorph/.fg-audit`
holds the matching 400/200 m supported Event and upstream editions. Source
preparation retains 35,675/17,332/12,461 finite context points. Two east fringe
samples are nonfinite outside the conservative executed REM dependency; they are
explicit exclusions, not filled elevations. The finite dependency margin is
188.184 m beyond reference support for the executed 150 m IDW/55-cell focal
recipe (the circumscribed inspection polygon uses 188.248 m). Each Stream retains
its own terrain/Hydro sources; no source reconciliation is required or performed.

Common legacy Flowline stationing rejects east's owned endpoint at 69.754 m
from its parent Flowline, against its unchanged 2.828 m gate. Independent native
reference-source preparation removes that unrelated prerequisite without changing
the legacy producer or inventing common point measures.

The initial real all-Reach pass exposed exact Flowline containment as an
excessive guard, independently of requested fringe coverage. All inspected
failures have one connected channel component and finite sampled REM values.

| Stream / Reach | Flowline outside 103 ft channel (m) | Longest outside piece (m) | Sampled maximum distance outside (m) |
| --- | ---: | ---: | ---: |
| Mainstem R3 | 2.25065 | 0.16481 | 0.05510 |
| Mainstem R4 | 0.03545 | 0.03545 | 0.00911 |
| East R1 | 14.35206 | 9.89949 | 1.55008 |
| East R2 | 0.97232 | 0.10278 | 0.03204 |
| West R1 | 0.30014 | 0.14358 | 0.04863 |
| West R2 | 0.00262 | 0.00262 | 0.00000 |
| West R3 | 0.30332 | 0.06617 | 0.01862 |

Distances outside are sampled along the exact outside segments at at most 0.01 m
spacing; their maxima are measurements, not approved tolerances. East R1 includes
an inside-bend shortcut of the smoothed guide, larger than the raster-corner
excursions elsewhere. East R3 instead has two context-route intersections with
its support polygon, with one uniquely covering the owned Reach. Explicit
required-interval selection resolves that clipping case while leaving ordinary
owned Stream trimming strict. No channel threshold or source drawing is changed.
The owner authorized a complete-channel-span review candidate on 2026-12-14,
with examples now in the illustrated analyst guide. Method v3 requires one component containing both
owned endpoints and a complete native reference spanning their context-route
measures. Internal guide excursions remain mapped; fragmented routes still fail.
Controlled native fixtures verify exact junction nodes, nonduplicated lengths and
final canonical Reach partitioning. Real whole-Study qualification is recorded
separately from this input-selection evidence.

The actual app worker now completes `TOPOLOGY_REVIEW_CANDIDATE` with the owner's
explicit equal-cost review policy. All eleven final Reach reference inspections
have zero missing terrain/REM cells and complete executed 55-cell focal support.
This verifies retained-cell availability, not bankfull interpretation, terminal
trend sufficiency or cartographic invariance. Proposed buffers still include
missing terrain, and route context is short at mainstem upstream (0 m), west
downstream (263.371 m) and west upstream (0 m), against the 400 m proposal.
East has 1,333.212/1,767.055 m downstream/upstream route context.

| Stream | Final owned reference (m) | Physical outlet offset (m) |
| --- | ---: | ---: |
| Mainstem | 20,596.834 | 0.000 |
| East | 7,502.128 | 1,634.045 |
| West | 7,023.333 | 7,591.509 |

All incident junction nodes and Reach cut endpoints are exact. Duplicate length
is 1.24e-10 m (below the one-micrometre numerical check). Final ownership uses
resolved pre-junction channel cuts as controls while retaining construction
boundaries separately; it does not repeat an ambiguous Flowline projection.
East's disposable downstream context intersects the shared parent channel three
times. Junction v2 takes its unique upstream exit, records the two earlier parts
and removes 631.006 m of context/tail plus local reconstruction; west removes
454.949 m. Those values are not all formerly owned length. The app separately
reports net owned-reference length change. No Hydro reconciliation is involved.

West R2/R3 retains two equal 1,358.834 m seam routes differing by at most 0.5 m
within one 1 m cell corner. Explicit review mode binds the policy to the result,
retains both geometries and flags the reproducible displayed candidate. The
owner authorized continuing with this flag; no scientific preference or frame
acceptance is inferred. Both whole-Study geometry and final Reach partitions
pass independent native verification. Reference GeoPackages reopen with exact WKB
equality. An earlier worker took 133.68 s using already prepared upstream/Reach
artifacts; its read-only report reopen took 0.824 s. The final exact live-app
context took 886.12 s including source-linked Reach preparation, then reopened
read-only in 1.012 s with no computation callbacks. A fresh browser also reopened
that matching report directly. Native and live preparation now share
`survey_event_processing_context()` so their request identities agree.

Ignored evidence lives under `dev/check-output/connected-study-qualification-20261214`:
native chains, requests/results, failure geometry/summary and R3/east R1 figures.
Reproduction uses `qualify-connected-study.R`, `qualify-connected-routes.R`,
`publish-connected-preview.R`, `run-connected-study-worker.R` and
`inspect-all-reference-failures.R` in `dev/check-output`. These are bounded native
verification tools, not a new production experiment or accepted frame.

## Reach-local RAS v12 reference qualification (2026-11-20)

The subsequent support investigation is recorded under
[REM support and tributary qualification](#rem-support-and-tributary-qualification).
It qualifies local operations and identifies producer changes; it does not
upgrade the current app's Reach-local drafts or seam previews to accepted frames.

The first centerline-stationed slice retains v11 routing/v10 pruning and uses
schema 10. Saved Spencer mainstem R1/R2 inputs were audited at channel/floodplain
REM levels 103/109 ft, 20 m spacing/tangent support, 2 m boundary sampling and two
Chaikin passes. All 11 existing Reach REMs were ready; this run reused them and
did not regenerate terrain or publish into the analyst Study.

| Reach | Centerline length (m) | Sections | Contacts | Construction failures | Incomplete floodplain legs | Reference anchors needing review |
|---|---:|---:|---:|---:|---:|---:|
| R1 | 1639.921 | 82 | 0 | 0 | 0 | 0 |
| R2 | 5776.473 | 289 | 0 | 0 | 2 | 0 |

R1 inundation/centerline/layout stages took 0.60/30.05/33.04 s; R2 took
1.62/138.52/215.34 s with R profiling enabled. R2 retained three unavailable
overbank component centerlines as diagnostic evidence; its channel reference
was available and connected. Residual overbank limitations remain flagged and
are not an optimization task reopened by this increment.

Both results were published and reopened in audit-owned copies of the context,
with exact section and reference WKB equality and successful
`check_cross_section_reference()` validation. The accepted v11 R1/R2 GeoPackages
still matched their original stored SHA-256 hashes. Geometry/reference outputs,
timings and persistence summaries are under ignored
`dev/check-output/ras-v12-audit`. The generated distances are Reach-local physical
metres, not connected-Study kilometer stationing or multi-event calibration.
These single-event measurements do not demonstrate reduced cross-event variance
or establish hydraulic acceptance.

Focused backend coverage passed 238 checks across layout, reference validation,
regions, channel repair, order and bend routing. A subsequent reference-only run
passed 24 checks including the additional disconnected-component rejection.
The attempted full backend suite was stopped after credential-dependent ArcGIS
failures and extensive unrelated legacy plot generation; it is not a passing
full-suite result. Task-generated plot PDFs were archived outside the source
package. The full app suite passed with ten fixture-dependent terrain skips;
targeted persistence/review checks also passed after adding the bankfull-evidence
status. The documentation site build completed. Source-package checking stopped
at the pre-existing dependency declaration error described below. A fresh
whole-app preview generated the R1 local RAS result without saving into the
analyst Study.

The current R1/R2 channel polygons overlap by 339 m² before preparation and
188.4683 m² after preparation, but the independently derived reference endpoints
remain 1.828864 m apart. The minimum line-to-line gap is 1.671476 m and the lines
do not intersect. Polygon overlap alone therefore does not establish a connected
reference. The next increment must define overlap reconciliation and shared
ownership cuts before accumulating Study Area measures. Measurements and a
boundary figure are retained as `r1-r2-reference-overlap` audit artifacts.

## Shared reference connection qualification

### Whole-route and terminal coverage (2026-12-11)

The retained Spencer 2019-12 Stream Hydro editions were inspected on their native
1 m grids against the recorded 400 m reference/200 m additional source proposal,
without editing the original Study or Event. The polygons include Stream/Reach
support unions. Native crop/extend/rasterize counts requested cells beyond the
saved raster extent as missing, rather than confusing its rectangle with coverage.

| Stream | Requested source cells | Valid source cells | Missing source cells |
|---|---:|---:|---:|
| Spencer mainstem | 33,055,625 | 10,890,882 | 22,164,743 |
| East tributary | 12,906,995 | 2,411,766 | 10,495,229 |
| West tributary | 10,882,240 | 1,956,115 | 8,926,125 |

Both requested domains contain missing terrain at all six Stream terminals.
Source terminal windows include the additional 200 m margin. These measurements
do not assert a missing owned channel or establish a universal all-buffer rule.
They show that the old products cannot demonstrate the entire requested support;
the saved legacy Event has not been reworked into the matching expanded chain.
The earlier interior seam qualification remains bounded evidence. Outputs and
terminal geometries are under ignored `dev/check-output/whole-route-final-20261211`.

The local implementation adds explicit whole-Study inspection and supported
topology orchestration. Synthetic native tests cover a three-Reach sequence,
exact parent/tributary graph vertices, removed parent tails, new physical offsets,
and rejected invalid parentage. Missing fringe coverage is retained while a
supported candidate may still be computed. This is implementation verification,
not qualification of the real entire Spencer network, reference postprocessing,
multi-event calibration or accepted frame publication.

### Expanded-support application integration (2026-12-11)

A bounded mainstem R2/R3 replay exercises two adjacent 100 m construction
intervals on the saved Spencer 2019-12 inputs, with 400 m context, 103 ft channel
level, 2 m boundary spacing and the existing two-pass reference recipe.
The new component selection retains the complete owned core and records extra
processing-fringe components instead of rejecting the whole window.
Native union/line merge normalizes exactly contiguous GEOS overlay pieces;
no gap snapping or new reference-smoothing method is used.

The app's real callr preparation/connection workers checksum-publish and reopen
the references in audit-owned caches. Their fixed Event-support context retains
two/one fringe components and produces 199.8736 m of connected owned reference,
with exact shared endpoints and no duplicated length. The shared cut is
0.208822 m from the saved construction boundary. All 1,620.009 m of original
context-reference geometry remains evidence; it is not counted as owned length.
The independent narrower-context direct replay produces 199.8565 m and retains
one/no fringe components. These are distinct fixed contexts, not interchangeable
reference editions or a qualified invariance result.

The worker run verifies exact GeoPackage geometry reopening and unchanged
source context/Event hashes. Evidence is under ignored
`dev/check-output/connected-reference-20261211`. This bounded integration does
not qualify an entire Reach/Stream, terminal support, tributary reconciliation,
reference postprocessing, comparison calibration or an accepted Study Area frame.
The original Study inputs and section stations are unchanged.

Current supported-preview verification passes 64 focused backend assertions and
71 focused app assertions. The installed app suite passes 1,364 assertions with
ten opt-in real-fixture skips and two dependency build-version warnings. After
fixing the full check's namespace/non-ASCII findings, the final source build/check
reports `Status: OK`; that final pass skips tests/examples/vignettes already
exercised by the preceding full check. This is not a full backend-suite result.

The connected-reference prototype was qualified separately as geometry, not as
an accepted frame. Baseline R1/R2 reconciliation replaces 14.26655 m of overlapping
reference tails with one 15.93974 m shared transition. The reconciled total is
7418.06689 m, with exact shared endpoints and no duplicate owned line length.
The ownership cut projects 2.91797 m from the unchanged saved Flowline boundary.
Original local references remain intact. Status is `REVIEW_CANDIDATE` and
computational support remains `UNQUALIFIED`.

Additional real R1 preparations at 102.9 and 103.1 ft, with R2 held at 103 ft,
both produce contained candidates. Their shared areas are 187.5370 and
188.4461 m²; reconciled totals are 7408.73769 and 7390.77060 m respectively.
These are diagnostic perturbations, not approved alternative levels or accepted
calibration controls. The operation retains existing continuous overlap linework
when reconstruction is unnecessary. Updated focused suites pass 52 backend and
168 app checks with no test warnings/skips. The site build and 781 generated
local links pass. Package-wide check limitations below remain unresolved.
Candidate RDS/GeoPackage/figure, separate-level CSV and execution logs are under
the same ignored audit directory. This does not qualify the REM support halo,
cross-event stability, tributary joins or Study Area stationing.
A fresh whole-app preview generated R1 then R2 through normal navigation and
automatically displayed the R1/R2 connection candidate, original 1.83 m endpoint
gap, independent channel-level metadata and support qualification. R1 retained
82 sections/zero contacts; R2 retained 289 sections/zero contacts/two incomplete
floodplain legs. No analyst draft was saved. R2 map publication remained busy
after worker completion; no rendering-performance improvement is claimed.

## One-step channel-level sensitivity diagnostic

On 2026-11-20, the owner reaffirmed channel-scale referencing because it is
expected to reduce churn and be relatively insensitive to small differences in
the selected bankfull/channel level. A read-only R1 check used the existing REM,
the accepted preparation recipe and one UI increment around the 103 ft default.
This is one Reach/Event and not an accepted bankfull uncertainty interval,
cross-event calibration, or a comparison with re-extracted Flowlines.

| REM level (ft) | Centerline length (m) | Median nearest-path offset from 103 ft reference (m) | Maximum offset (m) |
|---|---:|---:|---:|
| 102.9 | 1630.663 | 0.069 | 16.388 |
| 103.0 | 1639.921 | approximately 0 | approximately 0 |
| 103.1 | 1612.409 | 0.341 | 5.382 |

Offsets sample the baseline every 5 m. All variants retained one channel
component and no partial-skeleton fallback. The maximum for both alternatives
was around baseline chainage 140 m, not a sampled endpoint. An interior
nearest-projection length diagnostic excluding 100 m at each end still changed
by -8.03 m and -25.85 m respectively; 100 m is a diagnostic exclusion, not a
chosen overlap width or processing limit. Bulk lateral agreement is encouraging,
but localized pipeline sensitivity remains to be qualified. Do not attribute
the differences to endpoint trimming alone or treat nearest projections as
accepted calibration correspondences.

The alternative reference lines/footprints, CSV measurements and bend-scale
figure are retained under `dev/check-output/ras-v12-audit`. No Study outputs were
changed. No geometry optimization was performed. Overlapping extraction support,
consistent shared cuts, confluence connectivity and level sensitivity remain
requirements for the next connected-frame increment.

## Repeatable audit

### REM support and tributary qualification

The owner approved overlap as the default processing strategy across Reach,
Stream and Study Area boundaries, including revisiting upstream masks and source
acquisition. The [FGDB support contract](../../../FGDB/dev/schemas/reference-computational-support.md)
separates computational support from ownership. The tests below read Spencer's
2019-12 saved inputs and write only ignored `dev/check-output/reference-support`.
No masks, terrain, Flowlines, points, cross sections or accepted frames were
replaced. No optional XS shape optimization was performed.

Protocol: Windows R 4.6.0, terra 1.9.46, GEOS 3.14.1 and centerline 0.2.5;
1 m projected-metre grid with foot elevations. Current finite-radius IDW (150 m),
55-cell square focal mean, REM reference 100 and channel threshold 103 ft are
held fixed. Reference trials retain 2 m boundary sampling, accepted channel
preparation and two Chaikin passes. Polygon-support windows extend independently
on both sides of each saved boundary; physical endpoints are trimmed only for
comparison. This is a single-Event qualification, not cross-event calibration or
a demonstrated reduction of historical coordinate noise.

**Finite REM support.** A fixed 101 by 101 cell window at the R1/R2 boundary
was recomputed with 0, 10 and 27 extra rows/columns and compared with a 54-cell
reference halo, using the complete available Stream point neighborhood. Mean/
maximum absolute REM differences were 0.110409/0.492310 ft, 0.047660/0.349915 ft,
and exactly zero respectively. The 27-cell result matches all 10,201 comparison
cells. This verifies the finite smoothing halo for this recipe; the point
neighborhood must additionally include the 150 m IDW radius. The native
[IDW](https://rspatial.github.io/terra/reference/interpIDW.html) and
[focal](https://rspatial.github.io/terra/reference/focal.html) semantics explain
why masking or truncating before smoothing changes the retained result.

**Increasing reference context.** The controlled mainstem R1/R2 series used a
common supported Stream REM and compared a fixed central 10 m seam neighborhood.

| Nominal extension into adjacent Reach (m) | Boundary gap (m) | Maximum central 10 m offset (m) |
|---:|---:|---:|
| 10 | 2.458627 | 3.811078 |
| 25 | 0.626639 | 0.928827 |
| 50 | 1.975746 | 2.556707 |
| 100 | 0.790269 | 1.058427 |
| 200 | 0.043812 | 0.043812 |
| 400 | 0.018921 | 0.018921 |

This supports larger context but is not monotonic or a universal minimum.
The historical 1.83 m seam preview used different preparation/context and is not
the 10 m controlled baseline above. A separate census tested all eight internal
Reach boundaries at 200/400 m extensions and sampled retained 100 m cores.
All successful pairs had 3,025 valid IDW cells per 55-square focal sample and
zero missing DEM/reference samples. At 400 m the strict current single-component
check accepted seven pairs; its remaining case is described below. Among those
seven, boundary gaps ranged from zero to 0.241404 m and maximum sampled core
offsets from 0.010414 to 0.649411 m. Source/context and postprocessing must be distinguished.

**Processing fringe versus owned core.** At mainstem R2/R3 the larger downstream
window includes two channel components. The extra reference component spans
approximately 413–500 m downstream of the shared boundary; a different, unique
component spans the retained core. Selecting that core-spanning component for
diagnosis gives zero boundary gap and less than 1e-8 m disagreement over the
central 100 m, with and without channel preparation. This is not permission to
choose the largest component, ignore a gap in an entire owned Reach, or weaken
the current app validator without adding an explicit owned-core contract.

**Nonlocal postprocessing.** At east-tributary R1/R2, raw medial routes agree
within 1e-8 m in the retained 100 m core at both 200/400 m extensions. At 400 m,
the current Douglas-Peucker/Chaikin proposal instead differs by 0.241404 m at the
boundary and 0.649411 m in the core; its two core lengths are 100.769404 and
98.941607 m. Bypassing only the Douglas-Peucker stage in a diagnostic local
Chaikin comparison restores agreement within 1e-8 m and equal 100.156999 m core
lengths. Toggling channel preparation does not change this result. This isolates
a postprocessing effect; it does not adopt the diagnostic smoother or establish
its temporal length stability. A consistent canonical context or separately
qualified reference postprocessing is required. Accepted XS routing/pruning
remains closed and unchanged.
One current cartographic proposal is rejected by the existing containment guard
and falls back to raw, while its neighbor's proposal is accepted. Both local
Chaikin diagnostic paths remain contained (zero outside length). An independent
endpoint-inclusive native Hausdorff check gives 0.652892 m for the current
cartographic pair, confirming that the sampled maximum is not the whole-curve
maximum. This is a reference-method qualification issue, not a request to refine
accepted XS shapes.

**Tributaries.** Each junction trial uses all three incident branches in a
shared local channel neighborhood. Native Voronoi/weighted paths identify a
shared existing graph vertex; splitting there removes duplicated parent tails
without endpoint-gap snapping. The resulting three arms are simple/contained,
share an exact node, and have no duplicated owned length (floating-point residual
below 1e-6 m). Both nodes are identical in the 400 m and 800 m trials. Shorter
windows sometimes contain only the overlapping parent path and collapse an arm.

| Tributary | Original join to candidate node, straight-line distance (m) | Node projected along original tributary Flowline (m) | Node projected along parent Flowline (m) |
|---|---:|---:|---:|
| east unnamed trib | 156.286941 | 171.8206 | 1694.544 |
| west unnamed trib | 192.648248 | 239.0912 | 7957.956 |

The tributary Flowlines include overlapping parent-channel tails: east remains
within 0.01 m of the parent at sampled 25–150 m stations; west remains near the
parent through approximately 200 m. The offsets above therefore do not represent
an arbitrary snapped connection. Existing Flowline confluence measures
1523.268/7726.428 m must not be copied into the new channel frame. The new figures
are **Flowline projection diagnostics**, not centerline mouth measures. Reach
boundaries and channel confluences are distinct. The 400 m candidates also retain
their nodes under the tested 102.9/103 ft common-channel levels. These are raw
local topology witnesses, not a qualified smoothed Study network.

The conservative 400 m reference/600 m source mask proposal expands the 51.0038
km² owned Study Area to 74.9402 km² of source context. Existing footprints of 57
saved source tiles leave 27.8511 km² of that blanket proposal uncovered. This is
a **footprint-only screen**, not a valid-cell audit, minimum acquisition area,
download quota or requirement to process all non-channel land. A narrower
network dependency envelope can reduce cost. Conservative 600 m screens at the
mainstem outlet and all three upstream ends also extend beyond those footprints;
both internal tributary mouths have footprint coverage. Old clipped masks and
point endpoints cannot be relabeled as complete source support. Plan context
from acquisition through Hydro/routing/points/REM, then trim delivery ownership.

Artifacts include kernel/overlap CSVs, all-boundary results, stage/component
diagnosis, local junction GeoPackages and figures,
and the support-mask proposal. They remain opt-in local qualification evidence.
The maintained `dev/scripts/audit-reference-support.R` accepts
`STORE STUDY_KEY EVENT_ID NEW_OUTPUT MODE`, with `inventory`, `kernel`, `reach`,
`junctions` or `all`. It records exact input fingerprints/software and never
publishes a Study. Its kernel mode was independently replayed against fresh
saved-input loading and reproduced the measurements above.
Its callable routines also reproduced a bounded real-data two-extension Reach
trial and an 800 m tributary witness. The broader census and source/stage
diagnostics remain recorded separately; no package-wide green result is implied
by these opt-in scientific trials.
The updated published articles build successfully with pkgdown; all 781 local
links across 24 pages and 22 article navigation/text exports pass, including
the rendered storage crosswalk rows.

### Processing-support asset chain

Separate support is implemented as an explicit Event profile, not a rewrite of
older Events. Ownership masks and legacy Flowline/point fields remain intact.
Reference/source masks have independent identities, source queries retain their
actual acquisition domain, and terrain/Hydro/network/point recipes carry the
support associations. Whole-route interpolation points remain separate from
owned measures. REM preparation smooths with its full halo and retains expanded
`reference-rem.tif` separately from the owned-Reach XS consumer.

A read-only Spencer 2019-12 trial created and checksum-reopened seven ownership
plus fourteen reference/source mask products for the main Stream. A nominal
600 by 600 m real terrain window about R1/R2 snapped to 601 by 601 cells. The
actual mosaic/mask/foot-conversion background worker completed in 17.76 s, and
the audit-owned immutable DEM edition published/reopened with matching recipe
and support evidence. Its `stream_portion` scope correctly records 361,201
available cells against a 33,055,625-cell full Stream source request; this is
deliberately incomplete full-domain coverage, not an acquisition-area estimate.

The halo-aware REM completed in 4.53 s: 361,201 requested reference-window cells,
285,284 available REM cells and 198,751 complete 55-square IDW neighborhoods.
Missing output cells remain explicit; the broader polygon extends beyond the
150-unit interpolation neighborhood. Full compound DEM CRS and foot band units
are preserved when the logical mask carries only the horizontal CRS. Source
Study/context/Event/Hydro hashes remained unchanged. Evidence is under ignored
`dev/check-output/processing-support-real-1` and its execution log.

This bounded trial reuses the existing bound Stream point pool and contains no
cutlines requiring a burn. It verifies mask production, the real terrain worker,
storage/reuse and supported REM execution; it does not qualify a complete new
Stream route or the connected frame.
Deterministic backend tests independently cover complete cutline rejection,
halo-before-trimming values, compound CRS/units, native cap selection on foot
grids, ownership trimming and legacy layer fields. App tests cover Event/profile
round trips, stale Hydro/source rejection, separate context-point persistence,
owned versus expanded REM caching and corruption detection. Installed backend
changes are confined to `dev/local-library`.

The full app suite passes with ten opt-in real-fixture skips; final focused app
checks also cover the new straight-route ownership/context integration. The
curated backend contract suites pass. Package source building succeeds; limited
`R CMD check` still stops at the pre-existing eight namespace dependencies absent
from DESCRIPTION Imports/Depends (confirmed in baseline NAMESPACE), before tests.
The published site builds and 782 local links across 24 pages/22 article exports
pass. A fresh whole-app Spencer preview shows the existing Event's unchecked
overlap option, proposed 400/200 m inputs, and the Collections source-search
600 m control. The editor was cancelled; no Study settings were saved.

### Cross-section layout audit

From the fgstudio root, use the workstation Rscript and isolated development
library:

```text
Rscript dev/scripts/audit-cross-sections.R STORE STUDY_KEY EVENT_ID OUTPUT [REACH_ID ...]
```

Without Reach IDs the maintained audit inventories saved Stream/Reach inputs and
REM readiness. Optional Reach IDs run layouts and record timings, geometry RDS
and Rprof under the explicit OUTPUT directory. It never publishes drafts or
changes source data. Prepare missing REMs through the app. Real Study inputs are
opt-in qualification evidence, not automatic test fixtures. Ordinary regression
tests remain in tests/testthat in the owning package.

Separate cold input opening, REM preparation, inundation, polygon-centerline
construction, layout/review and saved-draft reopening. Record method, cache state,
settings, section count and diagnostic completeness. Partial profiles are not
full completion times; indeterminate progress is not a percentage estimate.

## Accepted current qualification

Spencer Study, December 2019 Event; accepted 103/109 ft levels, 20 m spacing and
other feature defaults. Measurements used Windows R 4.6.0, fluvgeo development
9074 and sf/GEOS 3.14.1, GDAL 3.12.1, PROJ 9.7.1. They are workstation evidence,
not performance guarantees for different geometry or hardware.

| Method-v11 Reach | Sections | Incomplete floodplain legs | Section/channel/floodplain contacts | Removed channel lobes | Cached-region layout including review |
| --- | ---: | ---: | --- | ---: | ---: |
| Mainstem R1 | 84 | 0 | 0 / 0 / 0 | 19 | 25.03 s |
| Mainstem R2 | 310 | 0 | 0 / 0 / 0 | 60 | 199.53 s |

Both have zero actual bank/outer-order conflicts and self-crossings, and less
than 1 mm outside-footprint length. Every previously complete baseline leg is
preserved. R2's four prior incomplete legs (84 and 267-269) are complete. Its
channel search uses 18 nodes, rotating 268 by 7.5 degrees and 269 by 5 degrees.
All saved Flowline station measures are unchanged. The channel, raw source,
cleanup reference, regions and centerlines match the retained preparation
artifacts exactly. Direction, coverage and hydraulic review remain distinct
from these geometry checks.

R2 improves 17 of 19 bend families in 138 route trials; its isolated final bend
pass took 31.92 s. R1 improves two families in ten trials. R2 uses 179 added
floodplain vertices and R1 two; these permit contained deformation and useful
endpoint distribution without imposing bends on feasible straight legs. R2's
full layout is about 6% slower than v10's 188.50 s while resolving its four
incomplete legs and three channel-contact flags. V10 R1 took 19.64 s.

Shared mesh edges, boundary clearance and point/triangle attachments are reused;
obstacle contacts are recalculated for each proposal. Valid incumbent paths are
reused as deformation guides. Matching saved drafts and analytical/display REMs
reopen without geometry regeneration. Loading feedback paints before slow work;
its 650 ms continuous-busy fallback avoids short-poll flicker and layout shifts.

All 11 saved Reaches have matching Flowline Points and prepared REMs. Additional
historical method-v8 qualification is retained for mainstem R3 (297 sections,
zero contacts, five incomplete legs) and east tributary R1 (189 sections, zero
contacts, two incomplete legs). Those are distinct Reach baselines, not current
v11 qualifications. Other-Reach testing is available through the ordinary app;
it is not a blocker to this accepted increment or an R1-only product restriction.

## R2 sinuosity investigation

The accepted pruning recipe uses the raw polygon channel medial route and
boundary-distance discs, a native shallow-depth screen, single-attachment tests
and one removal overlay. It preserves the reference and other original banks.
Large arms at 253/19-20, hooked arms at 246, stubby arms at 130/109 and the narrow
obstruction at 133 are the owner's representative review cases. All have
complete legs without contact/order flags in the accepted result. Removed areas
remain available to LOB/ROB routing; the three removed patches near 109-114 total
29.342 square metres and XS 109 already traverses 2.584 m within them.

Cleanup-only measurements reuse the saved raw medial reference; they exclude
constructing its skeleton and exclude section layout:

| Input | Time | Reviewed / removed lobes |
| --- | ---: | ---: |
| R1 | 1.12 s | 64 / 19 |
| R2 | 3.37 s | 142 / 60 |
| Two translated R2 copies | 8.44 s | 284 / 120 |
| Four translated R2 copies | 25.59 s | 568 / 240 |

These are finite translated-copy stress checks, not additional natural reaches
or evidence of linear scaling. Normal processing is Reach-scoped. Retain the
accepted pruning balance; a routing limitation is not a reason to weaken it.

## Remaining tight bends and endpoint distribution

| Family | V10 minimum outer-edge gap | V11 minimum gap | V10 / v11 outer-edge span |
| --- | ---: | ---: | ---: |
| ROB 222-224 | 0.008 m | 4.707 m | 1.120 / 9.415 m |
| LOB 281-284 | 0.008 m | 2.370 m | 1.123 / 7.659 m |
| ROB 191-197 | 0.008 m | 9.622 m | 0.161 / 57.735 m |
| LOB 91-103 | 0.008 m | 2.382 m | 73.700 / 74.699 m |
| LOB 109-114 | 0.008 m | 0.008 m | 15.080 / 15.080 m |

These are arc distances along the actual outer edge, not hydraulic reach lengths
or universal minimums. The visible 281-284 cluster is LOB in descending-bank
labels. Moving neighboring targets together explains why ROB 191-197 can spread
beyond its old fixed-neighbor interval. LOB 109-114 remains valid but tightly
fanned: bounded alternatives do not improve the complete family safely. This
is an accepted current limitation, not proof of impossibility or selected work.

The reversed LOB banks/contacts at 267-269 predated pruning. V10 excluded sections
with mapped overbanks from channel repair, then held outer targets fixed during
route repair. V11 repairs channel anchors first and jointly plans difficult
endpoint/route families. The old 269 ROB detour's direct chord had 8.069 m outside
its component; the new bank/route planning resolves it.

The retained v10 R2 comparison also preserves the XS 268 example: Flowline
stations were 5330/5350/5370 m, while their channel segments crossed the separate
polygon centerline at gaps of 17.727 and 3.468 m. Map labels use bank midpoints.
The [XS 268 stay-or-go gate](../goals/project-plan.md#near-term-decision-gate-the-xs-268-issue)
was the basis for the now-resolved referencing decision. Acceptance of v11 alone
did not authorize reference migration or historical reprocessing; the subsequent
two-method decision authorizes the implementation described above. Wholesale
historical reprocessing remains outside the selected scope.

## Verification and compatibility boundary

The accepted implementation passed focused backend layout/order/channel/bend/
mesh/region and legacy-validator suites, plus app review/preparation/loading/
store, Flowline Points and Study-module suites. Tests cover deterministic
reconstruction, projected-foot units, changing barriers, fixed banks/stations,
legitimate absent overbanks and mixed-size GeoPackage round trips. Native
qualification independently checks containment, contacts, order and unchanged
preparation geometry. A fresh whole-app preview reopens accepted R1/R2 drafts
and REMs with their measured diagnostic counts and no regeneration.

The retained legacy CC_R15 xs_100_100 sample has 13 rows, integer Seq and double
native-coordinate endpoint fields. Existing names, types, units and meanings
are preserved under the owner-directed standard cross_section/table-metadata
binding. See the [FGDB compatibility contract](../../../FGDB/dev/schemas/legacy-derived-feature-compatibility.md)
for ArcPy/manual/sample/downstream evidence; this is not a claim of completed
legacy export or governed FGDB publication.

The isolated backend installs and the standard source build succeeds. Package
checking stops at pre-existing namespace dependencies absent from DESCRIPTION
Imports/Depends: hydrogeofetch, leafem, raster, rmarkdown, stars, terrainr,
testthat and tmap. The source build also reports an older declared R-version
floor than syntax already used in the package. No package-wide green result is
claimed. Dependency cleanup is separate from this accepted geometry increment.

## Retained data and lifecycle policy

The 2026-11-19 cleanup checks edits and hashes before retiring automatic drafts,
and uses the Windows Recycle Bin without emptying it. It removes five superseded,
unedited draft revisions (20,608,148 bytes) and 155 developer artifacts/trees
(39,612,533 bytes). Recycling removes active clutter; disk space is not reclaimed
until the Recycle Bin is emptied. The manifest and protected-input/retained-draft
hashes are under ignored dev/check-output/cross-section-cleanup.

Retained Study-local revision roles are:

| Revision | Purpose |
| --- | --- |
| 9a69296ba837053674defd79f24cca41 | Accepted v11 mainstem R1 |
| d7bdd7e5e2957de5d52d3697c3ba8275 | Accepted v11 mainstem R2 |
| cc3a3b2b344906dfa16a1cabda4c80f5 | V10 R2 before/after and XS 268 comparison |
| bfc11dcb7328e2e6527faed5f336cd85 | Earlier accepted R1 channel-only regression reference |
| fe167e185c43beebc587e12b2a489044 | Distinct mainstem R3 qualification baseline |
| 4005ede8ecbb5d043f14c2a18d8f11fa | Distinct east tributary R1 qualification baseline |

Every retained revision keeps its original bytes. All upstream Study/Event,
terrain/Hydro, Flowline/Flowline Points and preparation assets are protected;
none is an automatic fixture to purge. Scientific code, synthetic tests and
representative legacy data are retained. Further lifecycle cleanup requires
fresh evidence of supersession and edits; this is not permission to clear
studies or sources.

The curated ignored cross-section-audit folder retains final qualification/test/
publication/build logs, final bend profiles, pruning scale CSV, other-Reach
summary CSV, representative comparison figures and the accepted preview image.
One small pre-bend R2 v11 snapshot is retained for deliberate future solver
troubleshooting without repeating the expensive earlier stages. It is not an
app dependency, a required context source or a task to resume. The running
preview's launch script/logs and earlier cleanup manifests remain. Duplicate
layout/region/input RDS files, obsolete probes/publishers, failed or partial
trial logs, intermediate figures and generated package-check trees are retired.
