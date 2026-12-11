# Run FluvialGeomorph Studio locally

Run FluvialGeomorph Studio locally

## Usage

``` r
run_app(
  data_dir = file.path(getwd(), ".local-data"),
  port = NULL,
  launch.browser = interactive()
)
```

## Arguments

- data_dir:

  Local server-side storage directory. This initial app is for a
  trusted, single-analyst workstation, not a shared hosted service.

- port:

  Local port, or NULL to select an available port.

- launch.browser:

  Open the application in a browser?

## Value

Runs the application until stopped, invisibly returning Shiny's result.
