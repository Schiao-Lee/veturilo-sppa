# 04_eda_kde.R — exploratory analysis: kernel density (intensity) surfaces
# with several bandwidths, plus a quadrat test of homogeneous Poisson (CSR).
#
# This is descriptive evidence of (in)homogeneity, before formal K/L tests.
#
# Output: figures/04_kde_<slug>.png, figures/04_quadrat_<slug>.png
#         data/eda_quadrat.rds
#
# Run: docker run ... Rscript R/04_eda_kde.R   (see Makefile)

suppressMessages(library(spatstat))

pp   <- readRDS("data/ppp_districts.rds")
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")

quad_res <- list()

for (d in names(pp)) {
  p <- unmark(pp[[d]])
  slug <- SLUG[[d]]

  # --- KDE with three bandwidth selectors -------------------------------
  bw_d <- bw.diggle(p)   # minimises MISE for a Poisson-ish process
  bw_p <- bw.ppl(p)      # likelihood cross-validation
  bw_s <- bw.scott(p)    # rule-of-thumb (smooth, used later as ppm offset)

  png(sprintf("figures/04_kde_%s.png", slug),
      width = 1800, height = 650, res = 150)
  op <- par(mfrow = c(1, 3), mar = c(1, 1, 3, 2))
  plot(density(p, sigma = bw_d), main = sprintf("%s — bw.diggle", d))
  plot(p, add = TRUE, pch = 20, cex = 0.5, cols = "white")
  plot(density(p, sigma = bw_p), main = sprintf("%s — bw.ppl", d))
  plot(p, add = TRUE, pch = 20, cex = 0.5, cols = "white")
  plot(density(p, sigma = bw_s), main = sprintf("%s — bw.scott", d))
  plot(p, add = TRUE, pch = 20, cex = 0.5, cols = "white")
  par(op); dev.off()

  # --- quadrat test of CSR (homogeneous Poisson) ------------------------
  # Coarse 3x3 grid: crude but a quick first CSR check.
  qt <- quadrat.test(p, nx = 3, ny = 3)
  quad_res[[d]] <- qt

  png(sprintf("figures/04_quadrat_%s.png", slug),
      width = 1200, height = 1200, res = 180)
  plot(p, pch = 20, cols = "steelblue",
       main = sprintf("%s — quadrat counts (3x3)", d))
  plot(qt, add = TRUE, cex = 0.9, col = "red")
  dev.off()

  cat(sprintf("\n=== %s ===\n", d))
  cat(sprintf("bandwidths (m): diggle=%.0f  ppl=%.0f  scott=%.0f / %.0f\n",
              bw_d, bw_p, bw_s[1], bw_s[2]))
  print(qt)
}

saveRDS(quad_res, "data/eda_quadrat.rds")
cat("\nSaved figures/04_kde_*.png, figures/04_quadrat_*.png\n")
