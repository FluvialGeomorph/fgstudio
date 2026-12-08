# Specification book

These presentation files are repository-owned. Edit the introductions and
`book.json` reading parts, path overrides, role labels, and exclusions as needed;
requirements and authority remain in AGENTS and dev. Setup preserves existing files.

```r
reproducibleai::build_spec_book(".")
reproducibleai::check_spec_book(".")
```

The default output is the managed subtree `docs/spec/`. Build pkgdown first,
then the specification book. Add a Specification navigation link to
`spec/index.html` through a reviewed edit to the existing pkgdown configuration.
These commands build local files; they do not publish or install dependencies.

Rendering needs Quarto plus the optional R packages openssl, xml2, and yaml.
Set `REPRODUCIBLEAI_QUARTO` or the `quarto` argument when Quarto is not on PATH.
Source documents and developer code are not executed. Referenced local code/assets
are included as snapshots. External links are not fetched or validated.

Each repository/book builds and checks independently; sibling checkouts and books
are never required. Outside-repository links become explicit unbundled/unassessed
reference records without traversing those paths. Optional declared destinations can use `external_references` in book.json. Keys
are `source/path.md::original-link-target`; values contain a `note` and optionally a verified HTTP(S) `url`. These become visibly external
reference records, not implicit filesystem imports or accepted authorities.

Freshness checks compare inventory, inputs, reference snapshots, renderer
version, and output bytes. Fresh does not mean scientifically correct, complete,
accepted, or implemented. Rebuild after relevant changes and inspect failures;
never refresh baselines merely to hide drift.
