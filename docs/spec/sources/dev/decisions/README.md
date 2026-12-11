# Decisions

Use architectural decision records for consequential choices that should remain understandable after the implementation changes.

- Give each ADR a stable identifier.
- Record context, decision, consequences, and status.
- After acceptance, follow `../workflows/maintain-specification-consistency.md`:
  consolidate the governing owner and affected references, retire resolved
  questions, and retain only genuinely pending choices.
- Supersede accepted ADRs with a new ADR instead of rewriting history.

- Relate decisions to governing purpose and requirements. Record rationale,
  alternatives, authority, and consequential assumptions before implementation.
- Proposed or superseded records are not standing instructions; acceptance is
  not proof that the associated capability is implemented.

## Current decisions

- [FGDB ADR-0027: two cross-section methods and reference families](../../../FGDB/dev/decisions/adr-0027-two-cross-section-methods-and-reference-families.md): governing cross-repository decision; RAS-style/centerline for new work and rework, simple/Flowline for legacy compatibility. Follow the [implementation plan](../goals/cross-section-implementation-plan.md).

- [NSRS modernization and explicit elevation operations](adr-0009-nsrs-modernization-and-explicit-vertical-operations.md): modernization readiness, epochs, exact units and analyst-controlled vertical changes.

- [Study Area analysis CRS and terrain masks](adr-0008-study-analysis-crs-and-terrain-masks.md): analysis CRS, Event output cell size, shared grid and hierarchical-mask requirements.

- [Iterative terrain acquisition](adr-0007-iterative-terrain-acquisition.md): shared coverage map, resolution versus suitability, and multiple source collections per Survey Event.

- [Dual-mode developer documentation](adr-0006-dual-mode-developer-documentation.md): human maintainability and agent navigation evolve together; pkgdown is the documentation surface.

- [Independent local-first Studio](adr-0001-independent-local-first-studio.md).
- [Geospatial tools and boundary inputs](adr-0002-geospatial-tools-and-boundary-inputs.md).
- [Reach segments and inherited Stream buffers](adr-0003-reach-segments-and-inherited-buffers.md).
- [Multi-segment Reach selection](adr-0004-multi-segment-reach-selection.md): supersedes the one-segment restriction.
- [Custom segment editing](adr-0005-custom-segment-editing.md): shared piece model; saved-Reach splitting implemented, pre-assembly and Stream cuts remain future work.
