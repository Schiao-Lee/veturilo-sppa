# 06_rhohat.R — covariate analysis: nonparametric intensity-vs-covariate
# relationships rho(Z) via rhohat, for both districts.
#
# Covariate SURFACES (rhohat/ppm need covariates defined over the window,
# but the Mendeley data only samples them at stations):
#   * d_city_cen : reconstructed EXACTLY. The city-centre coordinate is
#       recovered by least-squares multilateration from station (x,y) and
#       their recorded distance-to-centre, then distfun() gives an exact
#       distance field.
#   * d_metro_st, d_bus_tram, d_railway, pop_2023 : only sampled at points,
#       so reconstructed by kernel interpolation (Smooth.ppp). Distance-to-
#       nearest-feature is itself a smooth field, so this is a reasonable
#       PROXY — flagged as such; not an exact covariate raster.
#
# Output: figures/06_rhohat_<slug>_<cov>.png, data/covariates_<slug>.rds,
#         data/covariate_correlations.csv
#
# Run: docker run ... Rscript R/06_rhohat.R   (see Makefile)

suppressMessages({
  library(sf)
  library(spatstat)
})

EPSG_PL <- 2180
pp   <- readRDS("data/ppp_districts.rds")
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")
INTERP_COVS <- c("d_metro_st", "d_bus_tram", "d_railway", "pop_2023")

# --- recover the city-centre coordinate by multilateration ---------------
allst <- st_read("data/bike_stations_with_attributes.geojson", quiet = TRUE) |>
  st_transform(EPSG_PL)
xy_all <- st_coordinates(allst)
d0     <- allst$d_city_cen
sse <- function(c) sum((sqrt((xy_all[, 1] - c[1])^2 +
                             (xy_all[, 2] - c[2])^2) - d0)^2)
opt <- optim(colMeans(xy_all), sse, method = "BFGS")
centre <- opt$par
# residual sanity: how well does the recovered point reproduce d_city_cen?
rec_d  <- sqrt((xy_all[,1]-centre[1])^2 + (xy_all[,2]-centre[2])^2)
cat(sprintf("Recovered centre (EPSG2180): %.0f, %.0f  | RMSE vs d_city_cen: %.1f m\n",
            centre[1], centre[2], sqrt(mean((rec_d - d0)^2))))

cor_rows <- list()

for (d in names(pp)) {
  p    <- pp[[d]]
  slug <- SLUG[[d]]
  W    <- Window(p)
  cat(sprintf("\n================ %s (n=%d) ================\n",
              d, npoints(p)))

  # exact distance-to-centre field
  centre_ppp <- ppp(centre[1], centre[2],
                     window = owin(range(c(centre[1], W$xrange)),
                                   range(c(centre[2], W$yrange))))
  Dcenter <- distfun(centre_ppp)

  covs <- list(d_city_cen = as.im(Dcenter, W = W))

  # interpolated proxy surfaces for the point-sampled covariates
  for (cv in INTERP_COVS) {
    pm <- p; marks(pm) <- as.numeric(marks(p)[[cv]])
    covs[[cv]] <- Smooth(pm, sigma = bw.scott(unmark(p)),
                         dimyx = 256, edge = TRUE)
  }

  # --- rhohat per covariate --------------------------------------------
  for (cv in names(covs)) {
    rh <- rhohat(unmark(p), covs[[cv]], confidence = 0.95)
    png(sprintf("figures/06_rhohat_%s_%s.png", slug, cv),
        width = 1100, height = 850, res = 150)
    plot(rh, main = sprintf("%s — rho( %s )", d, cv),
         xlab = cv, legend = FALSE)
    dev.off()
  }

  # --- collinearity among covariates at the points ---------------------
  np   <- npoints(p)
  vals <- vapply(names(covs),
                 function(cv) safelookup(covs[[cv]], p),
                 numeric(np))
  colnames(vals) <- names(covs)
  cmat <- cor(vals, use = "complete.obs")
  cat("Covariate correlation matrix (at station locations):\n")
  print(round(cmat, 2))
  cr <- as.data.frame(as.table(cmat)); cr$district <- d
  cor_rows[[d]] <- cr

  saveRDS(list(covs = covs, centre = centre,
               cor = cmat),
          sprintf("data/covariates_%s.rds", slug))
}

write.csv(do.call(rbind, cor_rows),
          "data/covariate_correlations.csv", row.names = FALSE)
cat("\nSaved rhohat figures, data/covariates_*.rds, correlations CSV\n")
