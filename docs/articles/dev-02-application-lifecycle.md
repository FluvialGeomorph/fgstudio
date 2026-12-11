# 02. Application lifecycle and durable study state

This developer series explains **why calls occur**, not just which names
appear in source. For project purpose and analyst outcomes, begin with
the [project
overview](https://fluvialgeomorph.github.io/fgstudio/articles/fgstudio.md)
and [analyst
guide](https://fluvialgeomorph.github.io/fgstudio/articles/guide-study-workflow.md).
For a first developer orientation, read articles in numeric order; for a
specific task, use the routes in [article
01](https://fluvialgeomorph.github.io/fgstudio/articles/dev-01-code-navigation.md).
Internal functions are implementation seams, not a supported public R
API. The app remains a single-analyst local preview; it does not yet run
L1 analysis or connect to Enterprise.

## Entry and ownership

[`fgstudio_app()`](https://fluvialgeomorph.github.io/fgstudio/reference/fgstudio_app.md)
applies Bootstrap 5 with the Bootswatch **Flatly** theme through bslib.
All tabsets use the theme’s standard tab style, including New/Open in
the Study Workspace sidebar, the main Study tabs, Analysis CRS,
Collections and Stream DEMs. Do not add module-specific tab colors or
mix pill navigation into these tabsets. The main tabset begins with
Overview. Reopening a saved Study selects it so the persisted definition
is reviewed before any editor. Creating a new Study instead selects
Study Structure, preserving the direct initial-definition workflow.
Overview renders the saved Study Area, Stream and Reach polygons on a
read-only Leaflet map through the same current context used by the
hierarchy tables; it does not create another geometry representation.

| Call or registration | Responsibility | Source |
|----|----|----|
| [`run_app()`](https://fluvialgeomorph.github.io/fgstudio/reference/run_app.md) → [`fgstudio_app()`](https://fluvialgeomorph.github.io/fgstudio/reference/fgstudio_app.md) | Bind the Shiny app to loopback | `R/app.R` |
| [`fgstudio_app()`](https://fluvialgeomorph.github.io/fgstudio/reference/fgstudio_app.md) → `local_study_store()` | Construct a server-owned storage adapter | `R/study_store.R` |
| [`fgstudio_app()`](https://fluvialgeomorph.github.io/fgstudio/reference/fgstudio_app.md) → `mod_study_ui()` | Build the workspace form | `R/mod_study.R` |
| Shiny session callback → `mod_study_server()` | Create session-local reactive state | `R/mod_study.R` |
| Current-revision observer → `mod_boundary_server()` and `mod_streams_server()` | Create isolated editors for the opened revision | `R/mod_study.R` |

An arrow describes a call or explicitly identified callback. Shiny
observers are registered during setup and run later in response to
invalidation; this is not a single synchronous sequence. Merely
constructing the app can create its data directory, so this article does
not launch it during package builds.

``` r

sort(getNamespaceExports("fgstudio"))
```

    ## [1] "fgstudio_app" "run_app"

The public entry points are `fgstudio_app` and `run_app`. The storage
object is a list of closures created by `local_study_store`; a call such
as `store$create()` cannot be understood by looking only for a top-level
function named `create`.

## Create, reopen, revise

| Action | App/adapter route | Backend and result |
|----|----|----|
| Create Study Area | create observer → `store$create` | [`fluvgeo::start_study_context`](https://fluvialgeomorph.github.io/fluvgeo/reference/start_study_context.html); reread persisted context |
| Open study | open observer → `store$read` | [`fluvgeo::read_study_context`](https://fluvialgeomorph.github.io/fluvgeo/reference/read_study_context.html); highest numbered local revision |
| Reload saved study | one-time URL observer → `restore_study` → `store$read` | Same validated read path; no new revision |
| Review saved definition | Overview renderer → current context, collection-selection path and Survey Event overview | Read-only summary; no new revision or derived computation |
| Edit Study Area name/Purpose | modal save → `store$rename` / `store$set_purpose` → local `revise` | [`fluvgeo::revise_study_context`](https://fluvialgeomorph.github.io/fluvgeo/reference/revise_study_context.html); new immutable revision |
| Save drawn boundary | `mod_boundary_server` → `store$save_boundary` | Containment check, then context revision |
| Rename Stream/Reach | `study_feature_names` → `store$rename_feature` → local `revise` | [`fluvgeo::rename_study_feature`](https://fluvialgeomorph.github.io/fluvgeo/reference/rename_study_feature.html); identity and geometry retained |
| Select Flowline smoothing | Flowline module → `store$flowline_publish` | The default or explicitly selected smoothing is validated and saved automatically as an exact-input local child revision; no Study context revision or governed FGDB publication |

`revise` accepts a **function-valued writer**. Its default is
[`fluvgeo::revise_study_context`](https://fluvialgeomorph.github.io/fluvgeo/reference/revise_study_context.html),
but Stream and Reach operations inject other writers. It checks the
expected source path, chooses a new destination, invokes
`writer(source, destination, ...)`, then rereads the result. Treating
every call to `revise` as the default backend function would
misrepresent this architecture.

The opaque folder key is not the Study Area UUID. Both are
server-generated. Files named `study.gpkg` and `revision-000001.gpkg`
are context snapshots; companion GeoPackages carry source evidence. Back
up the entire study folder. Publication is not a multi-file transaction,
and an error can leave unreferenced evidence.

## Editor lifetime and unsaved work

Successful saves call `on_saved`, update `current`, destroy old
observers and construct a new revision-specific editor. Inactive editors
cannot save. Same-study revisions can retain selected draft inputs, but
previews must be recomputed. Explicit reopen clears transient work even
if the revision has not changed. Workspace New protects unfinished work
with a discard confirmation; it does not delete saved studies.

Create/Open place the opaque key in the current tab’s `study` query
parameter using Shiny’s replace-history update. A new session reads it
once, after initial inputs, through the normal validated store; no
global last-opened study is shared between sessions. Other query
parameters are retained. Invalid or missing-on-disk keys produce the
normal open error, not a guessed fallback. Workspace New clears the key.
This is a local resume link, not portable data or access control.

Reload restores only the latest persisted revision, not navigation tabs,
drafts, validation results or previews. Both CRS forms show saved
definitions and status; their local messages distinguish failed
validation from a completed save. Test `test-study-reload.R` uses a
fresh storage adapter and session against saved files. The restoration
route deliberately selects Overview rather than the last visited tab.
The overview does not duplicate editors: it summarizes saved choices and
routes the analyst to the owning detail tab. Name/Purpose and
feature-renaming actions remain available under **Change names or
purpose** in the persistent Study header.

Opening a saved Study Area, including restoration from the opaque URL
key, uses the delayed app-wide working overlay because the workspace is
not usable until that synchronous load completes. Ordinary tab changes
and task actions do not invoke the overlay. Long-running module work
instead retains its local status text and blue activity bar until the
associated background job actually finishes, so the application never
presents two progress indicators for the same operation.

Some workflow assets have their own immutable revision trees rather than
becoming Study context layers. Hydro output owns synthetic-network
revisions, and each network revision owns local Flowline candidate
revisions. Opening Flowline recomputes the deterministic previews, then
`flowline_read()` restores the newest candidate whose Study, event
setting, Hydro, network, reference and Reach-mapping fingerprints all
match. A mismatched candidate remains preserved but is not shown as
current. Article 16 documents this child-asset lifecycle.

Boundary saves reject exclusion of existing child areas; they do not
automatically move children. Name/Purpose saves do not authorize
scientific or geometry changes. Stream/Reach rename lists display names
for selection but submit stable IDs.

## Where to investigate a failure

| Symptom | First source | Focused tests |
|----|----|----|
| Wrong study/revision after save | `R/mod_study.R`, `R/study_store.R` | `test-study-module.R`, `test-study-store.R` |
| Unsaved work lost on task change | `R/mod_boundary.R` | `test-task-navigation.R` |
| Name save or sorting wrong | `R/study_feature_names.R`, `R/saved_feature_display.R` | `test-feature-names.R`, `test-saved-feature-display.R` |
| Boundary publication rejected | `store$check_boundary` and fluvgeo containment | `test-boundary.R` |
| Saved Flowline not reopened or rejected as changed | `R/flowline_store.R`, then Article 16 input bindings | `test-flowline-store.R` |

Test files live under `tests/testthat`. Never start the analyst preview
in an R process that ran mocked tests. Use `dev/scripts/run-dev.ps1` for
a fresh process. Next: **03. Discovery and Stream construction**.

## Data objects and storage

See [Data objects and local
storage](https://fluvialgeomorph.github.io/fgstudio/articles/storage-model.md)
for the FGDB ownership and physical representation crosswalk.

| Operation | Data object read or changed | Physical representation |
|----|----|----|
| Store `create` -\> `start_study_context()` | Creates local Study Area identity/name/Purpose | GeoPackage `study_area` and context metadata; geometry can be added during definition |
| Store `read` -\> `read_study_context()` | Reads Study Area, Streams, Reaches and available reference/Event records | GeoPackage hierarchy feature layers/tables with explicit parent IDs |
| Store `revise` -\> context writer | Updates the selected object while retaining identity and other context | New local GeoPackage context revision; this is the implementation of a logical update, not a new FGDB entity |
| Store `flowline_publish` -\> local Flowline writer | Creates one chosen raw/smoothed Stream path and one line per current Reach | Network-revision-local immutable GeoPackage plus RDS/JSON index; preparation asset, not a context revision or governed Flowline |

FGDB Collection membership and full delivery conformance are separate
from local Study creation. Session state and map previews are not
geodatabase objects.
