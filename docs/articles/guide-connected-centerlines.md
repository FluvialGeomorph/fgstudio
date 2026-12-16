# Connected centerlines: method and review

This is the reading entry point for the connected-reference increment.
The same method explanation and schematic diagrams are available inside
Cross Sections under **Centerline method and review guide**. Read the
method, inspect individual connections, then interpret computational
support. Engineering checks do not replace scientific acceptance.

### From a channel polygon to a connected reference

This method produces a review candidate. Its purpose is to connect
polygon-derived channel centerlines while preserving Reach-specific
channel levels and counting each owned length once. A reproducible,
continuous line still requires scientific review. The bankfull
interpretation of the chosen polygon, terminal trend behavior and final
reference postprocessing remain unqualified.

#### 

1.  Keep the objects separate

The **Flowline** is the construction and direction guide used to prepare
the relative elevation model (REM). The **channel polygon** follows the
Reach’s selected REM threshold and channel-preparation recipe. The
**channel centerline** is derived from that polygon; it is not a renamed
Flowline. The **connected reference** reconciles those centerlines
across Reach seams and declared tributary junctions.

![](data:image/svg+xml;base64,PHN2ZyB2aWV3Ym94PSIwIDAgODQwIDE2MCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsPSJGbG93bGluZSBhbmQgdGVycmFpbiBwcmVwYXJlIHRoZSBSRU07IGEgc2VsZWN0ZWQgY2hhbm5lbCBsZXZlbCBwcm9kdWNlcyBhIHBvbHlnb24sIHRoZW4gYSBzZXBhcmF0ZSBjZW50ZXJsaW5lLCB0aGVuIGNvbm5lY3Rpb25zIiBzdHlsZT0id2lkdGg6MTAwJTttYXgtd2lkdGg6ODQwcHg7YmFja2dyb3VuZDojZmZmO2NvbG9yOiMxNzJkM2MiPjxnIGZpbGw9IiNlZWY1ZjciIHN0cm9rZT0iIzQ4NmE3YSIgc3Ryb2tlLXdpZHRoPSIyIj48cmVjdCB4PSI4IiB5PSIzMCIgd2lkdGg9IjE2MCIgaGVpZ2h0PSIxMDAiIHJ4PSI4IiAvPjxyZWN0IHg9IjIxNiIgeT0iMzAiIHdpZHRoPSIxNjAiIGhlaWdodD0iMTAwIiByeD0iOCIgLz48cmVjdCB4PSI0MjQiIHk9IjMwIiB3aWR0aD0iMTg0IiBoZWlnaHQ9IjEwMCIgcng9IjgiIC8+PHJlY3QgeD0iNjU2IiB5PSIzMCIgd2lkdGg9IjE3NiIgaGVpZ2h0PSIxMDAiIHJ4PSI4IiAvPjwvZz48ZyBzdHJva2U9IiM0ODZhN2EiIHN0cm9rZS13aWR0aD0iMyIgZmlsbD0ibm9uZSI+PHBhdGggZD0iTTE2OCA4MEgyMDdsLTktNm05IDZsLTkgNk0zNzYgODBoMzlsLTktNm05IDZsLTkgNk02MDggODBoMzlsLTktNm05IDZsLTkgNiIgLz48L2c+PGcgZmlsbD0iIzE3MmQzYyIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTYiIHRleHQtYW5jaG9yPSJtaWRkbGUiPjx0ZXh0IHg9Ijg4IiB5PSI2NiI+VGVycmFpbgorIEZsb3dsaW5lPC90ZXh0Pjx0ZXh0IHg9Ijg4IiB5PSI5NCI+cHJlcGFyZQpSRU08L3RleHQ+PHRleHQgeD0iMjk2IiB5PSI2NiI+U2VsZWN0ZWQKbGV2ZWw8L3RleHQ+PHRleHQgeD0iMjk2IiB5PSI5NCI+Y2hhbm5lbApwb2x5Z29uPC90ZXh0Pjx0ZXh0IHg9IjUxNiIgeT0iNjYiPlBvbHlnb24Kc2tlbGV0b248L3RleHQ+PHRleHQgeD0iNTE2IiB5PSI5NCI+Y2hhbm5lbApjZW50ZXJsaW5lPC90ZXh0Pjx0ZXh0IHg9Ijc0NCIgeT0iNjYiPlNlYW1zICsKanVuY3Rpb25zPC90ZXh0Pjx0ZXh0IHg9Ijc0NCIgeT0iOTQiPnJldmlldyBjYW5kaWRhdGU8L3RleHQ+PC9nPjwvc3ZnPg==)

A reference needs evidence beyond its owned Reach. Processing context
provides that evidence; it does not confer ownership. The inspected
Spencer proposal uses 400 m of reference context and a further 200 m
source margin. These are recorded proposal values, not universal
scientific minimums. Missing terrain in the requested buffers is
reported separately from missing support along the retained centerline.

#### 

2.  Derive a centerline within each Reach

The existing threshold, hole-filling and channel-preparation operations
produce the channel footprint. Boundary samples feed the native Voronoi
skeleton: a branching network derived from polygon boundaries. The
longitudinal route is selected using the construction guide. Raw
geometry and accepted simplification/smoothing remain separate evidence.
Boundary sampling distance and smoothing passes affect this geometry;
cross-section spacing does not.

The supported component rule requires exactly one connected channel
component containing both owned construction endpoints and a complete
native reference spanning their context-route measures. It does not
require every internal point of the smoothed Flowline to remain in the
polygon. Spencer east R1 illustrates why: its Flowline shortcuts an
inside bend while the channel remains continuous. Those excursions are
retained for review. Endpoint membership allows only one micrometre of
numerical boundary error; this is not permission to bridge a physical
gap. Missing cores, disconnected routes and partial-skeleton fallbacks
fail.

#### 

3.  Join adjacent Reaches using shared channel evidence

Each Reach retains its own threshold and source edition. Their polygon
**intersection** is the area supported by both editions. A union would
allow a transition through an area admitted by only one Reach, so the
implemented candidate uses the intersection. One connected,
positive-area shared polygon without competing holes is required.
Missing or fragmented shared evidence fails explicitly.

![](data:image/svg+xml;base64,PHN2ZyB2aWV3Ym94PSIwIDAgODQwIDI0MCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsPSJTY2hlbWF0aWMgUmVhY2ggc2VhbTogc2VwYXJhdGUgb3ZlcmxhcHBpbmcgaW5wdXQgbGluZXMgYXJlIHJlcGxhY2VkIGxvY2FsbHkgYnkgb25lIHNoYXJlZCB0cmFuc2l0aW9uIGFuZCBkaXZpZGVkIGF0IG9uZSBwcm9qZWN0ZWQgY3V0IiBzdHlsZT0id2lkdGg6MTAwJTttYXgtd2lkdGg6ODQwcHg7YmFja2dyb3VuZDojZmZmIj48ZyBmb250LWZhbWlseT0ic2Fucy1zZXJpZiIgZm9udC1zaXplPSIxNyIgZmlsbD0iIzE3MmQzYyI+PHRleHQgeD0iMTgiIHk9IjI1Ij5CZWZvcmU6Cm92ZXJsYXBwaW5nIHJlZmVyZW5jZSBlbmRzPC90ZXh0Pjx0ZXh0IHg9IjQzOCIgeT0iMjUiPkFmdGVyOiBvbmUgc2hhcmVkCnRyYW5zaXRpb24gYW5kIGN1dDwvdGV4dD48L2c+PGcgZmlsbD0iI2Q5ZjBlZCIgc3Ryb2tlPSIjMTU4MDkzIiBzdHJva2Utd2lkdGg9IjIiPjxyZWN0IHg9IjEwOCIgeT0iNjAiIHdpZHRoPSIyMDgiIGhlaWdodD0iMTEyIiByeD0iMjciIC8+PHJlY3QgeD0iNTI4IiB5PSI2MCIgd2lkdGg9IjIwOCIgaGVpZ2h0PSIxMTIiIHJ4PSIyNyIgLz48L2c+PGcgZmlsbD0ibm9uZSIgc3Ryb2tlLXdpZHRoPSI1Ij48cGF0aCBkPSJNMjAgMTM2UTEyNSAxMTAgMjY4IDEwNCIgc3Ryb2tlPSIjMTY4MTQzIiAvPjxwYXRoIGQ9Ik0xNTAgMTM1UTI2MCAxNDMgNDAyIDg1IiBzdHJva2U9IiNkMjc1MDAiIC8+PHBhdGggZD0iTTQ0MCAxMzZRNDgyIDEyNSA1NDggMTIxIiBzdHJva2U9IiMxNjgxNDMiIC8+PHBhdGggZD0iTTcxNiAxMTFRNzYwIDEwOCA4MjIgODUiIHN0cm9rZT0iI2QyNzUwMCIgLz48cGF0aCBkPSJNNTQ4IDEyMVE2MjAgMTEzIDcxNiAxMTEiIHN0cm9rZT0iI2IwMDBhOCIgLz48L2c+PGcgZmlsbD0id2hpdGUiIHN0cm9rZT0iYmxhY2siIHN0cm9rZS13aWR0aD0iMiI+PGNpcmNsZSBjeD0iMjA4IiBjeT0iMTkzIiByPSI3Ij48L2NpcmNsZT48Y2lyY2xlIGN4PSI2MjgiIGN5PSIxOTMiIHI9IjciPjwvY2lyY2xlPjwvZz48cGF0aCBkPSJNNjI4IDE4NVYxMjEiIHN0cm9rZT0iIzU1NSIgc3Ryb2tlLWRhc2hhcnJheT0iNSA1IiAvPjxjaXJjbGUgY3g9IjYyOCIgY3k9IjExNSIgcj0iNyIgZmlsbD0iI2IwMDBhOCI+PC9jaXJjbGU+PGcgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTUiIGZpbGw9IiMxNzJkM2MiPjx0ZXh0IHg9IjExOCIgeT0iODEiPlNoYXJlZApwb2x5Z29uPC90ZXh0Pjx0ZXh0IHg9IjUzOCIgeT0iODEiPlNoYXJlZApwb2x5Z29uPC90ZXh0Pjx0ZXh0IHg9Ijg5IiB5PSIyMjQiPlNhdmVkIGNvbnN0cnVjdGlvbgpib3VuZGFyeTwvdGV4dD48dGV4dCB4PSI0ODciIHk9IjIyNCI+U2F2ZWQgYm91bmRhcnkgcHJvamVjdHMgdG8gb25lCnNoYXJlZCBjdXQ8L3RleHQ+PC9nPjwvc3ZnPg==)

The exact downstream entry and upstream exit of the replacement interval
provide anchors. Already continuous shared linework is retained when
possible. Otherwise a skeleton is derived inside the shared polygon.
Anchors attach to nearest skeleton nodes only through contained
segments. Complete native paths are compared by physical length,
including the attachment segments. The replacement joins the unchanged
outside linework at exact controls; it does not snap two unsupported
endpoints together.

The saved construction boundary projects uniquely into the transition to
form a new shared centerline cut. The saved point itself is unchanged.
The transition is divided at that cut and counted once. The replacement
can span hundreds of metres through the shared polygon; it is not
necessarily a small endpoint edit. Inspect the whole transition as well
as the cut close-up. For an intermediate Reach, both incident
transitions must agree with its unchanged canonical interior; assembly
preserves that interior rather than blending the entire line.

#### 

4.  Understand equal-cost alternatives

**Cost means path length**, not hydraulic performance or similarity to a
surveyed thalweg. The initial strict approach rejected a tie at the
nearest skeleton attachment. The current method evaluates combinations
of equally nearest contained attachments as complete native paths: a
locally tied attachment can still yield a unique shortest complete
route. It does not enumerate every possible centerline method or graph
path.

Distinct complete paths whose lengths tie within the numerical
comparison tolerance (10^(b7) m) fail in default strict mode. With the
explicit **Keep equal-cost seam alternatives for human review** option,
the result retains tied geometries, lengths, IDs and a review flag.
Stable geometry-hash ordering chooses the displayed candidate only. It
conveys no scientific preference. This exception applies to Reach seams;
it does not generally relax tributary-junction ambiguity checks.

At Spencer west R2/R3, two approximately 1,358.834 m transitions differ
by at most 0.5 m at a corner on the 1 m grid. Both remain available. The
development compared strict attachment uniqueness, complete-path
comparison, strict rejection of complete ties and flagged display. It
did not conduct a formal scientific comparison against averaging, gap
snapping, polygon union or other centerline algorithms.

#### 

5.  Resolve a tributary junction

Saved Stream parentage declares which Stream joins which parent.
Existing Flowline mouth offsets do not determine the new centerline
junction. The intersection of the parent and tributary channel polygons
supplies shared evidence. The parent must cross it as one continuous
interval. Its downstream and upstream crossings establish controls D and
P. The tributary’s unique most-upstream exit supplies control T; earlier
crossings of disposable downstream context are retained and counted as
evidence.

![](data:image/svg+xml;base64,PHN2ZyB2aWV3Ym94PSIwIDAgODQwIDI0MCIgcm9sZT0iaW1nIiBhcmlhLWxhYmVsPSJTY2hlbWF0aWMgdHJpYnV0YXJ5IGp1bmN0aW9uOiBwYXRocyBmcm9tIEQgdG8gUCBhbmQgRCB0byBUIHNoYXJlIGEgZG93bnN0cmVhbSBicmFuY2ggZW5kaW5nIGF0IGV4YWN0IGp1bmN0aW9uIEo7IHBhcmVudCBvd25zIHRoYXQgYnJhbmNoIG9uY2UiIHN0eWxlPSJ3aWR0aDoxMDAlO21heC13aWR0aDo4NDBweDtiYWNrZ3JvdW5kOiNmZmYiPjxwYXRoIGQ9Ik0xODAgMTc3UTI2MCAxOTYgMzE1IDE3N0w0MzIgNDBMNDgzIDYyTDM2NSAxODBMNjY4IDczTDY5OCAxMTlMMzkwIDIyMlEyODUgMjMyIDE4MCAyMjBaIiBmaWxsPSIjZDlmMGVkIiBzdHJva2U9IiMxNTgwOTMiIHN0cm9rZS13aWR0aD0iMiIgLz48ZyBmaWxsPSJub25lIiBzdHJva2Utd2lkdGg9IjUiPjxwYXRoIGQ9Ik04MCAxOThIMzMwTDY4MCA5OCIgc3Ryb2tlPSIjMTY4MTQzIiAvPjxwYXRoIGQ9Ik0zMzAgMTk4TDQ1OCA1NSIgc3Ryb2tlPSIjZDI3NTAwIiAvPjxwYXRoIGQ9Ik04NSAxODRIMzIyIiBzdHJva2U9IiM3NzciIHN0cm9rZS1kYXNoYXJyYXk9IjYgNiIgLz48L2c+PGNpcmNsZSBjeD0iMzMwIiBjeT0iMTk4IiByPSI3IiBmaWxsPSIjYjAwMGE4Ij48L2NpcmNsZT48ZyBmaWxsPSJ3aGl0ZSIgc3Ryb2tlPSIjMTcyZDNjIiBzdHJva2Utd2lkdGg9IjIiPjxjaXJjbGUgY3g9IjE4MCIgY3k9IjE5OCIgcj0iNSI+PC9jaXJjbGU+PGNpcmNsZSBjeD0iNjgwIiBjeT0iOTgiIHI9IjUiPjwvY2lyY2xlPjxjaXJjbGUgY3g9IjQ1OCIgY3k9IjU1IiByPSI1Ij48L2NpcmNsZT48L2c+PGcgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTciIGZpbGw9IiMxNzJkM2MiPjx0ZXh0IHg9IjI1IiB5PSIyMjQiPkQ6CnBhcmVudCBkb3duc3RyZWFtPC90ZXh0Pjx0ZXh0IHg9IjYwOSIgeT0iNzUiPlA6IHBhcmVudAp1cHN0cmVhbTwvdGV4dD48dGV4dCB4PSIzOTQiIHk9IjM1Ij5UOiB0cmlidXRhcnkKdXBzdHJlYW08L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIyMzAiPko8L3RleHQ+PHRleHQgeD0iMjAiIHk9IjI3Ij5EYgoKCgoKCiAgPC90ZXh0PjwvZz48L3N2Zz4=)
