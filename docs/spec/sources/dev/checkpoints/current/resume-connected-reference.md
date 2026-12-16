# Accepted checkpoint: connected-reference implementation

- Updated and accepted: 2026-12-16
- Status: implementation and illustrated reviewer accepted; further development parked for a fluvgeo bugfix

## Authority and scope

The owner accepted the work through the per-connection reviewer and requested
this clean commit/push checkpoint. The [project plan](../../goals/project-plan.md),
[implementation plan](../../goals/cross-section-implementation-plan.md) and
[feature contract](../../features/cross-section-layout.md) own the requirements.
Acceptance closes this development increment; the stored result remains
`TOPOLOGY_REVIEW_CANDIDATE`. It does not accept a scientific frame, choose a tied
route, certify bankfull interpretation or establish comparison calibration.

The implementation spans fgstudio (workflow/storage/reviewer), fluvgeo (native
methods) and FGDB (compatibility/reference contracts). Their matching changes
form this accepted checkpoint; keep the separate bugfix in a later commit.
Do not resume the canceled
western-junction experiment or infer shared Hydro reconciliation.

## Stable result and review entry points

Start with [Connected centerlines: method and review](../../../vignettes/guide-connected-centerlines.Rmd).
It shares the explanation and three diagrams in `inst/guides/connected-centerlines.html`
with the app. Four retained native figures show seam/tributary before-and-after
geometry, the east guide excursion and west equal-cost alternatives. Article 18
owns worker/data flow; the performance record owns detailed measurements.

The original Study is in `.local-data`; the independent native review copy is
`C:/workspace/FluvialGeomorph/.fg-audit`. On this workstation, original preview
port 8780 and review-copy port 8781 use normal saved Study navigation.
Open Cross Sections / 2019-12 / Study reference support, retain 400/200 m and
Keep equal-cost seam alternatives for human review, then Check to reopen.
The reviewer covers eight Reach seams and two tributary junctions. Shared
Flowline Points and an active Reach XS layout are unnecessary. Display clips,
map navigation and Save draft do not record alignment approval.

Study key: `85fbe60be7c1f957bf3d5f3e9e41f401`.
Saved review key: `ce3275e29488a06bcfcda0bacf6c25d265233a92896eb6185b972768cd459ffa`.
Its `channel-study-references/<key>/result.rds` SHA256 is
`a4fd5abf32040fc2caaed5a91c1c9319196f80b007a272933d23a4d113e97c5c`.
Original 45 definitions and seven draft GeoPackages remain unchanged. Preserve
R2 draft `24f8e28525bb0c4d940bcf3e7c273a8f`, Stream tabs, SVG rendering,
cache reuse, unsaved edits and adjacent-Reach zoom/reset.

## Verification and evidence

The full app suite passed 1,469 assertions, with ten opt-in fixture skips and two
dependency build-version warnings. App source build/check was Status: OK.
The checkpoint's affected backend suite passed 478 assertions. The broader
legacy `test_flowline_points.R` live-DEM case requires unavailable ArcGIS client
credentials; no authentication or legacy test behavior was changed to bypass it.
Backend package checking stops at a pre-existing DESCRIPTION/NAMESPACE mismatch:
eight namespace imports are declared only in Suggests. HEAD already contains
those imports and DESCRIPTION is unchanged. This checkpoint does not silently
fix that separate packaging issue or claim a clean full-backend package check.
All twenty native comparison widgets rendered from the unchanged saved report.
Browser verification covered saved-result reuse, the shared guide, selection,
Previous/Next, point focus, both tributaries and individual tied-route overlays.
Package/article/specification checks and the commit audit logs are retained in
ignored `dev/check-output/`; the published docs are regenerated from maintained
sources for this accepted checkpoint. No analyst data or caches belong in Git.

## Parked work and next action

The next task is the owner's separate fluvgeo bugfix. Do not advance reference
analysis until explicitly requested. When resumed, retain these limits:

- Both west R2/R3 equal-cost geometries and the review flag remain evidence.
- Mainstem upstream and west upstream have 0 m route context; west downstream
  has 263.371 m against the inspected 400 m proposal. Finite retained-cell
  terrain/REM/focal availability does not qualify terminal trend behavior.
- Reference postprocessing, a governed connected-centerline feature class,
  connected-frame XS stationing, calibration and frame publication remain open.
- Optional XS shape optimization stays parked. Existing Flowline station fields,
  Reach thresholds and separate Stream source/Hydro editions retain their meaning.
