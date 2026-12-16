# Developer documentation: paired human and agent maintenance

Trigger: a capability, call path, adapter, state transition, backend boundary,
data entity, input/output contract, ownership relationship or physical storage
representation changes. Apply ADR 0006 with reproducibleai's narrow-artifact/proportionality rules.

## Maintained inputs

- `README.md`: concise project/audience landing page, rendered as the site home.
  The build derives ignored `pkgdown/index.md`, translating vignette source links
  to site article links. Edit README only; use the build helper to keep both current.
- `vignettes/fgstudio.Rmd`: project role, ecosystem responsibilities and current versus intended outcomes.
- `vignettes/guide-study-workflow.Rmd`: single maintained home for analyst procedures moved from README.
- `vignettes/guide-connected-centerlines.Rmd`: illustrated connected-reference
  method and review guide. Its shared `inst/guides/connected-centerlines.html`
  fragment supplies the same explanation and diagrams inside the app.

- `vignettes/dev-01-...` onward: human explanations, source/test routes and bounded flow diagrams.
- `_pkgdown.yml`: ordered article navigation and public API reference.
- `dev/architecture/agent-routes.md`: short task-to-source routing table.
- `dev/architecture/reviewed-call-bridges.json`: only important indirect connections
  missed by package-local static analysis, with verifiable source anchors.
- `R/`, tests and backend contracts: evidence of actual behavior, not generated prose.

## Describe the system, not the development session

After an implementation settles, rewrite its standing documentation in present
tense around behavior, ownership, contracts, failure handling and verification
routes. Organize numbered articles by the functioning workflow. Put unmounted
diagnostics and standalone tools in a separate reference, not between workflow
steps. Update titles, filenames, navigation and links together.

Remove superseded proposals, per-turn test counts, old preview URLs, debugging
narratives and repeated "now/next/formerly" updates. Do not preserve a transcript
by moving it wholesale into an archive. Retain necessary compatibility rules,
accepted decision rationale and compact reproducible measurement evidence in
their owning documents. Keep unresolved scientific choices explicit; hindsight
must not turn an implementation assumption into author approval. Checkpoints hold
only information needed to resume unfinished work.

## Function and data documentation

Pair function flow with domain data flow: name the FGDB object or local preparation
asset read/created/modified, its ownership link, and its GeoPackage layer/table or
GeoTIFF representation. Use storage-model.Rmd for the common crosswalk and concise
operation tables in the workflow articles. Keep internal staging/revision details
in schemas. Do not promote draft adapters or local artifacts to governed FGDB
objects. Verify mappings against FGDB contracts and actual readers/writers.

For a dataset historically produced by `FluvialGeomorph-toolbox`, also apply
`legacy-derived-feature-compatibility.md`. Document the legacy feature-class/
layer name and fields as the production output contract, not merely as optional
aliases. Keep that contract distinct from a normalized future FGDB base table;
link the applicable compatibility profile and identify additive fields clearly.

### Completion check

For an affected operation, a developer must be able to answer from the maintained
article and crosswalk:

- Which domain object or preparation asset does the function read, create or modify?
- Which stable identity, parent or shared-asset association connects it to consumers?
- Is its representation a GeoPackage feature layer/table, external GeoTIFF, or
  transient output, and which reader/writer implements that boundary?
- What is implemented, what is intended, and which FGDB binding remains unresolved?
- Does the change preserve applicable legacy representations and provenance?
- If it replaces an ArcPy output, are its exact legacy names, capitalization,
  types, units and meanings still present, and which validator/test enforces
  them?

Update `vignettes/storage-model.Rmd` when a shared mapping changes and the affected
article's Data objects and storage table when its operation changes. Maintain
exact structural contracts in the owning schema. Record material app/specification
differences explicitly and route the needed decision to the owning FGDB contract;
do not silently promote a local implementation to an accepted FGDB rule.

For terrain, account for both shared Stream DEMs used by Reach analyses and
archived Reach-Survey-Event hydro DEMs retained at their actual extent. Legacy
compatibility must not depend on reconstructing an unavailable Stream DEM.

Check the mapping against source and governing schemas, rebuild changed published
documentation with pkgdown, and verify local links. State any remaining mismatch
in the task result. Unaffected mappings need no edits, new report or redundant
raster processing. The check is part of completing the change, not a separate
analyst approval gate.

## Procedure

1. Update the relevant article and route together. Extend an existing article for
   refinements; add the next numbered article for a new cohesive capability.
2. Explain callback/worker/writer boundaries and saved-output effects explicitly.
   If a human cannot trace them, simplify or discuss the design; do not hide it
   behind a larger graph. Avoid manually documenting every base-R dependency.
3. For a full documentation build, use `./dev/scripts/build-docs.ps1` in a fresh
   process with the isolated backend library. The existing R helper installs only
   the exact app snapshot into an ignored documentation library, translates README
   links into ignored `pkgdown/index.md`, calls `pkgdown::build_site()`, then builds
   and checks the specification book before running `check-docs.R`.
   These snapshot/link-preparation gaps justify the bounded helper; rendering uses
   the standard package functions. It never installs or replaces the shared backend
   and never publishes. Regenerate/check the code map only when explicitly selected
   with `-CodeMap` (or `--code-map` for the R helper). Review changed articles and links.
4. Inspect articles, reference links and diagrams. Regenerate/check the code map
   when its tracked inputs change and it is needed for the task; do not require
   graph analysis for routine prose edits. Check graph freshness before use.
5. Record actual checks and limits in the feature record; do not claim measured
   context savings without comparing real navigation tasks.

The build is separate from the app/test processes. flow, pkgnet and pkgdown are
development/Suggests tools, not runtime Imports. No analyst data or public service
analysis is used to build the articles. pkgdown may fetch public documentation
metadata. `docs/`, including `docs/spec/`, is tracked generated output for deliberate
review. Keep it excluded from R source builds and preserve its exact bytes through
`.gitattributes` for specification-book integrity checks. Tracking local output
does not authorize a commit or public deployment. Publish only explicitly reviewed
sources and generated pages; a working-tree preview may describe unfinished work
that has not been accepted for publication. Keep caches, installed libraries,
analyst data and diagnostic reports ignored. When publication is authorized, serve
the reviewed prebuilt site through GitHub Pages from branch `main`, folder `/docs`.
Retain tracked `docs/.nojekyll` to prevent Jekyll/Liquid processing of source
snapshots. GitHub's Pages deployment serves these files without running R or Quarto.

Use filenames beginning `dev-01-`, `dev-02-`, etc. for the developer series;
purpose/analyst articles use descriptive names. Numeric-only prefixes fail R's
installed-document filename checks. Titles retain the visible sequence numbers.
pkgdown also supplies `docs/llms.txt` and article Markdown for text-based access;
reuse these instead of maintaining a second full prose corpus. Article menu labels
come from vignette titles through pkgdown's native article groups; retain the
numbered developer reading order rather than copying titles into another menu.

## Agent queries

From the fgstudio root with the workstation Rscript executable:

```text
Rscript --vanilla dev/scripts/query-code-map.R --check
Rscript --vanilla dev/scripts/query-code-map.R fluvgeo::split_study_reach
Rscript --vanilla dev/scripts/query-code-map.R fgstudio::fgstudio_app
```

The map labels pkgnet static edges separately from reviewed indirect bridges.
Hashes detect changes in its tracked inputs, not semantic correctness. Regeneration
does not prove a human article is up to date: review remains necessary. The scope
is FG Studio plus named backend boundaries, not every repository/function in FG.
Do not use a missing edge as evidence that a dependency is absent.

## Future improvements

The pkgdown landing page and navigation must serve analysts as well as maintainers.
Keep purpose, implemented user outcomes and planned integration distinct. Route
scientific/backend ownership to workspace authorities without duplicating their
contracts. Current analyst procedures belong in the analyst guide, and internal
call paths belong in the developer series. Update article 01 when navigation
experiments produce new evidence; do not advertise unmeasured efficiency gains.

The [first navigation pilot](../governance/navigation-pilot-2026-09-19.md) supports
keeping concise routes and shared human articles, not a claim of speed/context
savings. Start with a task route and source/tests; consult articles when intent
or indirection is unclear. Use the generated graph only for a specific dependency
question, not as mandatory context. Resume functional work rather than repeating
benchmarks routinely; compare again when a real navigation problem warrants it.

Expand the route set only when navigation tasks demonstrate a missing connection.
Compare correctness and source files required for a known task before and after
using the map. Promote successful conventions to reproducibleai only after repeated
evidence; this pilot changes no upstream templates or shared package runtime.


## Specification book

The optional specification book exposes the current dev artifacts for detailed
SME review; it complements the package reference and developer articles.
Setup/build/check use the installed reproducibleai functions use_spec_book(),
build_spec_book(), and check_spec_book(). The presentation files are owned here.

Build the main site with pkgdown first when needed, then rebuild the owned
docs/spec subtree with reproducibleai::build_spec_book("."). Check freshness
with reproducibleai::check_spec_book(".", strict = TRUE) after source edits.
Specification-only edits can use those two book functions directly; they do not
require rebuilding unchanged pkgdown articles or regenerating a code map.
The Specification book navbar entry points to spec/index.html. Local builds do
not publish, upgrade existing agent instructions, or change scientific behavior.

This repository and its book function independently of sibling checkouts/books.
Cross-repository relationships remain labeled unbundled/unassessed reference
records; no sibling build or publication order is required. Preserve drafts,
accepted scope, source authority, and known implementation gaps. Condensation
or deduplication is separate expert-reviewed maintenance.

## Manual publication and working previews

Review the publication scope, commit the approved sources and generated `docs/`
tree, then push `main`. Verify both the package homepage and `/spec/` entry point.
Building locally alone does not publish or approve specification content.

Keep previews of unfinished working-tree material local until that publication
scope is accepted. When publishing a maintenance change alongside unrelated work,
build from the committed baseline plus the approved changes in an isolated
checkout, and preserve the fuller working preview locally. The book bundles source
snapshots, so excluding original R files from a commit alone does not exclude their
working text from generated pages. Preserve drafts and their stated acceptance
status; hosting a draft is not scientific or implementation acceptance.
