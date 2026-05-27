# Veturilo spatial point pattern analysis — reproducible environment
#
# Base: rocker/geospatial pins R 4.5.2 + a frozen CRAN snapshot and ships
# GDAL/GEOS/PROJ already compiled, plus sf/terra/sp/stars and RStudio Server.
# It is amd64-only; on Apple Silicon it runs via Rosetta 2 (acceptable for
# the small district-sized patterns in this project).
#
# For maximum rigor you may pin by digest instead of tag, e.g.:
#   FROM rocker/geospatial:4.5.2@sha256:fac4aff763c7daee894ee689f767f1ef187c8f3d5dc088119686b979b5bd453e
# Platform is selected by `docker build --platform=linux/amd64` (see Makefile),
# so it is intentionally NOT hardcoded on the FROM line.
FROM rocker/geospatial:4.5.2

# Packages not included in the geospatial image.
# Versions resolve against the image's frozen CRAN snapshot, so they are
# reproducible; renv.lock (created after build) records the exact resolution.
RUN install2.r --error --skipinstalled \
      spatstat \
      osmdata \
      renv \
    && rm -rf /tmp/downloaded_packages

# LaTeX packages required by rmarkdown's default pdf_document template
# (rocker/geospatial ships TinyTeX but not these). Quarto bundled its own
# subset, so they were not needed when the report was a .qmd.
RUN tlmgr install amsfonts unicode-math booktabs framed titling \
      euenc filehook fontspec l3packages lualatex-math tipa xunicode

WORKDIR /project

# RStudio Server (inherited from rocker) listens on 8787.
EXPOSE 8787
