# Create the FluvialGeomorph Studio application

Create the FluvialGeomorph Studio application

## Usage

``` r
fgstudio_app(data_dir = file.path(getwd(), ".local-data"))
```

## Arguments

- data_dir:

  Local server-side storage directory. This initial app is for a
  trusted, single-analyst workstation, not a shared hosted service.

## Value

A Shiny application object. Constructing it initializes the data folder.
