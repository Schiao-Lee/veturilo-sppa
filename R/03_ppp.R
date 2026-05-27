# 03_ppp.R — build spatstat ppp/owin for Śródmieście and Mokotów,
# carrying urban covariates as marks for later rhohat / ppm.
#
# Output: data/ppp_districts.rds  (named list of ppp objects)
#         figures/03_ppp_<slug>.png
#
# Run: docker run ... Rscript R/03_ppp.R   (see Makefile)

suppressMessages({
  library(sf)
  library(spatstat)
  library(dplyr)
})

EPSG_PL  <- 2180                              # metric CRS (metres)
TARGETS  <- c("Śródmieście", "Mokotów")
SLUG     <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")
# Urban covariates kept as point marks (all distances in metres)
COVARS   <- c("d_city_cen", "d_metro_st", "d_bus_tram",
              "d_railway", "pop_2023")

stations <- st_read("data/bike_stations_with_attributes.geojson",
                    quiet = TRUE) |>
  st_transform(EPSG_PL)

districts <- st_read("data/warszawa_dzielnice.gpkg", quiet = TRUE) |>
  st_transform(EPSG_PL) |>
  st_make_valid()

build_ppp <- function(dname) {
  poly <- districts[districts$name == dname, ]
  w    <- as.owin(poly)                       # spatstat.geom sf method

  pin  <- stations[st_intersects(stations, poly, sparse = FALSE)[, 1], ]
  xy   <- st_coordinates(pin)
  marks_df <- st_drop_geometry(pin)[, COVARS, drop = FALSE]

  p <- ppp(xy[, 1], xy[, 2], window = w, marks = marks_df,
           checkdup = FALSE)

  dup <- duplicated(p)
  if (any(dup)) {
    message(sprintf("  %s: removing %d duplicated point(s)",
                    dname, sum(dup)))
    p <- p[!dup]
  }
  rej <- attr(p, "rejects")
  if (!is.null(rej))
    message(sprintf("  %s: %d point(s) outside window rejected",
                    dname, npoints(rej)))
  p
}

pp <- lapply(TARGETS, build_ppp)
names(pp) <- TARGETS

cat("\n================ ppp summary ================\n")
for (d in TARGETS) {
  p <- pp[[d]]
  a_km2 <- area.owin(Window(p)) / 1e6
  nn    <- nndist(p)
  cat(sprintf(
    "%-12s  n=%-3d  area=%6.2f km^2  intensity=%6.2f /km^2\n",
    d, npoints(p), a_km2, npoints(p) / a_km2))
  cat(sprintf(
    "%-12s  nearest-neighbour dist (m): min=%.1f  median=%.1f  max=%.1f\n",
    "", min(nn), median(nn), max(nn)))
}

saveRDS(pp, "data/ppp_districts.rds")

for (d in TARGETS) {
  png(sprintf("figures/03_ppp_%s.png", SLUG[[d]]),
      width = 1400, height = 1400, res = 200)
  plot(unmark(pp[[d]]), main = sprintf("Veturilo stations — %s", d),
       pch = 20, cex = 0.9, cols = "steelblue")
  dev.off()
}
cat("\nSaved data/ppp_districts.rds and figures/03_ppp_*.png\n")
