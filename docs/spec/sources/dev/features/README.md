# Features

Describe cohesive user-visible or cross-cutting capabilities here when their behavior spans more than one implementation file. Link to authoritative decisions and schemas instead of duplicating them.

Before implementation, write the expert's intended outcome, scope, domain
meaning, invariants/constraints, missing or invalid-input behavior, unresolved
choices, and concrete acceptance examples here or in linked owners. Retain
source authority where relevant. Mark proposals and present the governing draft
for human acceptance; a feature description inferred from code is not approval.
After implementation, link verification and keep remaining drift explicit.

## Current features

- [Stream DEM files](stream-dem-files.md): Stream-scoped, metadata-only source file discovery and shared-map review.

- [Survey Collections](survey-collections.md): catalog discovery and saved selection intent, not Survey Events.

- [Developer documentation](developer-documentation.md): paired human articles,
  pkgdown reference and bounded agent navigation with verified tool limitations.

- [Reach selection](reach-selection.md): checked Stream segments form one Reach, with inherited buffer settings.

- [Drainage exploration](drainage-exploration.md): snap to a nearby mapped stream and compare reference areas/channels before deciding project geometry.

- [Study Area draft](study-area-draft.md): create and reopen the first local definition.
- [Initial Streams](study-streams.md): names-only and spatial inventory boundaries.
- [Hierarchy names and ordering](hierarchy-editing.md): rename saved records, Stream-first Reach name lists, downstream-to-upstream candidates, map identification and nested inventory.
- [Reach splitting](reach-splitting.md): map-selected snapped cuts, inherited extents and versioned piece assignments.

- [Stream DEM processing](dem-mosaic-design.md): input, grid, method and output contract.
- [Terrain execution qualification](terrain-gis-remediation.md): bounded workload measurements and verification limits.

- [Flowline Points](flowline-points.md): implemented current/base-event creation
  from all saved Study Area Reach Flowlines with one-meter default spacing,
  automatic outlet/confluence stationing, exact legacy fields, immutable
  network review candidates, and a staged path to later comparison-event
  calibration.
