# Veturilo Spatial Point Pattern Analysis

Spatial point pattern analysis of Warsaw's Veturilo bike-sharing stations,
comparing **two Warsaw districts** (to be selected). R + `spatstat`.

## Reproducible environment

The analysis runs in a pinned Docker image so it reproduces bit-for-bit.

- **Image:** `rocker/geospatial:4.5.2` (R 4.5.2, frozen CRAN snapshot,
  pre-compiled GDAL/GEOS/PROJ, `sf`/`terra`/`sp`/`stars`, RStudio Server)
  plus `spatstat`, `osmdata`, `renv`.
- **Architecture:** the base image is amd64-only; on Apple Silicon it runs
  via Rosetta 2 emulation. Acceptable here — patterns are district-sized
  (~30–150 points), so Monte Carlo envelopes stay fast.
- **`renv.lock`:** human-auditable manifest of the exact versions (82
  packages) baked into the image. The image is the reproducibility
  mechanism; the lockfile documents it. No renv project isolation is used.

### Verified versions

`spatstat 3.5.1` · `sf 1.1.0` · `osmdata 0.3.0` · `GDAL 3.8.4` · R 4.5.2

## Usage

```sh
make build      # build the image (one-time; pull is large)
make smoke      # verify the spatial stack loads
make r          # interactive R console in the container
make rstudio    # RStudio Server at http://localhost:8787 (rstudio / veturilo)
make bash       # shell in the container
make renv-lock  # regenerate renv.lock from the image
```

The project directory is mounted into the container, so edits on the host
are visible inside and outputs (figures, report) land back on the host.

## Layout

```
data/      raw + processed data (Mendeley Veturilo, Warsaw district boundaries)
R/         analysis scripts, one per workflow stage
figures/   generated plots
report/    write-up
```

## Analysis workflow (planned)

ppp/owin construction → KDE → Ripley's K / L / pcf (homogeneous &
inhomogeneous) → covariate analysis (`rhohat`) → inhomogeneous Poisson
model (`ppm`) → diagnostics (envelopes, residuals, Q-Q) → two-district
comparison.
