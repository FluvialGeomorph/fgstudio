# FG Studio in the FluvialGeomorph project

FluvialGeomorph supports repeatable analysis of stream geometry from
remotely sensed terrain, especially lidar. Its shared methods and
reports help analysts describe channels through maps, longitudinal
comparisons, cross-section metrics and profiles. **FG Studio is the
implementation-first browser workspace used to turn the open-source
replacement workflow into a coherent, reviewable study.** It currently
carries analysts from study definition through terrain-derived Flowlines
and Flowline Points, with an initial interactive inundation review for
the accepted cross-section layout MVP. Its next increments continue
toward Level 1 analysis and scientific deliverables using the project’s
shared R backend.

## Why the study comes before the analysis

A terrain file alone does not explain a study. An analyst needs to know
which question it serves, what area and stream corridor it represents,
how Reaches were defined, when observations were acquired, and which
reference systems and units make comparisons meaningful. These choices
influence every later calculation.

Historically, preparing those inputs has depended on highly trained GIS
analysts and knowledge that can be difficult to transfer. FG Studio aims
to make the work understandable and repeatable through visual feedback,
explicit choices and a retained study record. Scientific judgment
remains essential: discovering a dataset, downloading it or selecting a
CRS does not establish its fitness for an engineering question.

For example, a team assessing a stream corridor can define the Study
Area, Streams, and Reaches; inspect lidar acquisitions; retain original
DEM tiles; record analysis references; organize Survey Events; and
assemble aligned Stream DEMs. Hydro Modify retains visual review,
cutlines, and source-linked Hydro DEMs. Synthetic Stream extraction
derives a threshold-adjustable first-cut network.

Flowline then selects the reference-supported longest complete path and
saves a conservative smoothed candidate automatically. Optional stronger
smoothing reuses that path rather than repeating terrain processing or
tributary selection. Reach Flowlines retain exact input fingerprints.
Flowline Points combines every Stream and Reach into one
outlet-referenced, one-meter-default longitudinal profile while
preserving the complete legacy field contract. The intended continuation
is shared analysis and reports that another analyst or customer can
review without reconstructing the originating GIS session.

## Who this serves

| Reader | Value of FG Studio | Where to continue |
|----|----|----|
| Analyst defining a new study | Maps and guided inputs make scope, terrain sources and reference choices explicit; saved revisions support iterative work | [Working with a Study Area](https://fluvialgeomorph.github.io/fgstudio/articles/guide-study-workflow.md) |
| Technical lead or reviewer | The developing record ties intended scope to source evidence and makes unresolved choices visible | The capability boundaries below and the reporting requirements under Further reading |
| R, Shiny or GIS developer | A browser client exercises reusable contracts that can also serve desktop workflows | [Application lifecycle](https://fluvialgeomorph.github.io/fgstudio/articles/dev-02-application-lifecycle.md) and the numbered developer series |
| Maintainer investigating a change | Task routes, source/test references and bounded diagrams provide different entry points to the same implementation | [Code maps and dual-mode development](https://fluvialgeomorph.github.io/fgstudio/articles/dev-01-code-navigation.md) |

## Where it fits in the workspace

The project consists of independently maintained repositories. They have
different responsibilities; an implemented backend function is not
automatically an exposed FG Studio feature.

| Component | Role and relationship to FG Studio |
|----|----|
| **fgstudio** | Implementation-first Shiny workflow: interaction, reactive state, review of choices and orchestration of local saved studies used to prove replacement functions |
| **fluvgeo** | Reusable open-source scientific calculations, geospatial producers, compatibility checks, plots and reporting; FG Studio delegates shared methods here |
| **fg-qgis-toolbox** | Developing desktop access to shared R capabilities; interaction is designed alongside Shiny, with its own qualification and rollout |
| **FluvialGeomorph-toolbox** | Production legacy ArcPy implementation and historical output contract; its script tools are replaced stepwise by fluvgeo calls without breaking established datasets |
| **ohwm2** | Existing Shiny client that established the successful pattern of promoting reusable app geospatial work into fluvgeo; FG Studio extends that strategy |
| **FGDB** | Governed study identities, relationships, validation, compatibility and enterprise-loading contracts; grounded FG Studio results also inform its still-developing physical design |
| **RegionalCurve / fluvgeodata** | Regional hydraulic geometry capabilities and backend test/example fixtures, respectively |
| **FG-User-Manual / FG-Tech-Manual** | Project-wide user procedures and technical methods; prototype app guidance does not replace established production instructions |
| **FG-architecture** | Cross-repository context, ownership and accepted architectural decisions; member repositories retain implementation authority |

The migration is deliberately stepwise. Each legacy ArcPy workflow stage
is reviewed for opportunities to remove manual input, strengthen
validation, and adopt mature open-source geospatial methods. The
resulting reusable producer belongs in fluvgeo and is proven through FG
Studio; QGIS can provide desktop control over the same capability.
Client screens need not map one-to-one to backend functions.

This implementation work and FGDB design constrain one another. Accepted
FGDB invariants govern producers, while grounded app development can
expose missing GeoPackage, persistence, or interoperability requirements
that must be reconciled back into FGDB. A convenient local app schema
does not silently become FGDB authority.

Within that workflow, vector work uses **sf** and raster work uses
**terra** in the shared backend. CRS handling follows their geospatial
libraries rather than an independent app projection engine. The planned
NSRS transition makes explicit reference frames, coordinate epochs,
vertical references and exact units especially important. Present
metadata support is preparation for qualified operations, not a claim of
complete NATRF2022/NAPGD2022/SPCS2022 processing support.

## The workflow and its current boundary

The intended progression is **study question → study definition →
terrain development → analysis → reviewable results**. Analysts may
revisit earlier choices as scope and evidence develop; this is not a
rigid wizard.

| Stage | Useful result | Current FG Studio support |
|----|----|----|
| Define the study | Named Study Area with purpose, boundary, Streams and Reaches | Implemented, with local immutable revisions and supported hierarchy editing |
| Find and inspect observations | Retained acquisition choices, original DEMs and evidence about their contents | Survey Collection discovery, DEM selection/download and bounded inspection implemented |
| Specify analysis references | Explicit horizontal and vertical targets and units | Implemented as checked, saved specifications; no elevation conversion on save |
| Develop analysis terrain | One consistent Stream DEM per Survey Event, aligned grids and hierarchical masks | Event settings, chosen cell size, automatic masks, same-CRS bilinear assembly of mixed source grids and saved Stream editions implemented; cross-CRS integration remains open |
| Hydro-modify terrain | Saved cutlines and a derived DEM linked to its exact source and method | Map inspection, cutline editing/application, reopening and before/after review implemented locally |
| Extract a synthetic stream network | Contributing area, explicit channel threshold and a saved network linked to its DEM | Implemented locally with immutable Hydro-revision binding |
| Create Reach Flowlines | Automatic reference-constrained mainstem selection, selectable smoothing, deterministic Reach division and local save/reopen | Implemented locally; governed FGDB publication remains separate |
| Create Flowline Points | Terrain-sampled point profile across all connected Study Area Streams and ordered Reaches, referenced to one outlet with exact legacy fields and explicit units | Implemented locally for current/base events at one-meter default spacing; comparison-event calibration and governed FGDB publication remain separate |
| Lay out and review cross-section drafts | Select any saved Stream/Reach, review three polygon centerlines and automatically deconflicted channel-only, one-sided or full sections; optionally correct and save/reopen | Owner-accepted layout MVP; immutable local drafts use standard cross_section and explicit metadata; hydraulic acceptance, additions, legacy export and governed publication remain open |
| Analyze and report | Reach-level geometry evidence and a reviewable explanation of the study and its terrain | Shared backend capabilities and reporting designs inform the destination; app execution/report delivery remain future work |
| Govern and share accepted content | Qualified enterprise records and relationships | Eventual FGDB integration; no Enterprise connection in this app |

The current app is a local preview for a trusted single analyst. It is
useful for the implemented preparation tasks, but is not yet a complete
Level 1 execution environment or a shared hosted service. The [analyst
guide](https://fluvialgeomorph.github.io/fgstudio/articles/guide-study-workflow.md)
describes current buttons, persistence and operational limits.

Where a dataset overlaps a historical FluvialGeomorph-toolbox feature
class, producer compatibility is mandatory: preserve the layer name and
established field names, capitalization, types, units, and meaning. New
fields and stronger checks may be additive; existing fields are not
removed, renamed, or repurposed without an explicit reviewed migration
decision.

## A durable record across clients and time

Study Area, Stream and Reach definitions provide the spatial context for
Survey Events and their products. An app **Survey Collection** is
source-acquisition evidence; it is not an FGDB **Collection**, which
groups Study Areas, nor is selecting it the creation of a Survey Event.
Event identity and membership need their own explicit handling.

The accepted local delivery direction uses GeoPackages for
vectors/tables, external GeoTIFFs for analytical terrain, and links and
metadata within a related folder. FG Studio already retains context
revisions, source selections and download evidence locally. That does
not yet constitute a fully qualified analysis-delivery bundle or an
enterprise-accepted dataset. Back up the entire study folder; the newest
context alone is not all the evidence.

The wider project also supports a separate entry problem: reconstructing
legacy studies from surviving archives. New-project design and legacy
reconstruction should describe the same scientific relationships, but
have different evidence and uncertainty. FG Studio currently emphasizes
new-study definition; it is not an archive migration tool. The broader
reporting intent distinguishes Study Area, Terrain Development and
staging views without making four separate documents mandatory for every
user.

## Why this site documents both workflow and implementation

The analyst guide describes tasks, decisions, and outcomes. Developer
articles trace events, state, adapters, shared backend calls,
persistence, failures, and tests. Compact routes and generated maps
provide bounded entry points to the same maintained sources. Application
tests establish behavior; navigation aids do not. Neither an AI account
nor an agent is required to use or maintain the application.

## Further reading and authority

This orientation links the maintained workspace context. Current app
behavior comes from fgstudio’s implementation and tests; the following
documents explain the wider purpose and accepted direction. Their member
repositories own changes to those contracts.

- [Shiny-led new-project
  design](https://github.com/FluvialGeomorph/FG-architecture/blob/main/dev/decisions/adr-0008-shiny-led-new-project-design.md):
  browser/desktop roles and staged convergence.
- [Shared reporting
  intent](https://github.com/FluvialGeomorph/fluvgeo/blob/main/dev/goals/reporting-intent.md):
  the scientific record, accessibility and new-study versus legacy-study
  distinction.
- [Backend
  ecosystem](https://github.com/FluvialGeomorph/fluvgeo/blob/main/dev/architecture/backend-ecosystem.md):
  scientific ownership, client responsibilities and compatibility.
- [FGDB
  initiative](https://github.com/FluvialGeomorph/FGDB/blob/main/dev/goals/initiative-brief.md):
  governed relationships and enterprise goals.
- [QGIS toolbox](https://github.com/FluvialGeomorph/fg-qgis-toolbox):
  the parallel desktop development path.
- [User Manual](https://github.com/FluvialGeomorph/FG-User-Manual) and
  [Technical Manual](https://github.com/FluvialGeomorph/FG-Tech-Manual):
  project procedures and methods.
- [Deterministic user
  tooling](https://github.com/FluvialGeomorph/FG-architecture/blob/main/dev/decisions/adr-0006-deterministic-user-tooling.md):
  separation of AI-assisted development from runtime requirements.

Repository links refer to published copies and may lag local development
changes. In a workspace checkout, read the same repository-relative
paths for current evidence; this site does not publish or synchronize
sibling repositories.
