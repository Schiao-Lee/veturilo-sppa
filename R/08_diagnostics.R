# 08_diagnostics.R — goodness-of-fit for the fitted inhomogeneous Poisson
# models (m_full per district):
#   * Kinhom envelope simulated FROM the fitted model  (does it reproduce
#     the second-order structure?)
#   * smoothed raw residual field + lurking variable plots
#   * Q-Q plot of residuals (Monte Carlo)
#
# A good fit: observed Kinhom inside the model envelope, residual field
# flat, no lurking trend, Q-Q within bands.
#
# Output: figures/08_<slug>_{gof_kinhom,residuals,lurking_*,qq}.png
#
# Run: docker run ... Rscript R/08_diagnostics.R   (see Makefile)

suppressMessages(library(spatstat))

set.seed(20260519)
NSIM <- 199
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")

for (d in names(SLUG)) {
  slug <- SLUG[[d]]
  obj  <- readRDS(sprintf("data/ppm_%s.rds", slug))
  fit  <- obj$m_full
  Z    <- obj$Z
  cat(sprintf("\n================ %s ================\n", d))

  # --- GoF: Kinhom envelope simulated from the fitted model ------------
  Eg <- envelope(fit, Kinhom, nsim = NSIM, correction = "Ripley",
                  verbose = FALSE)
  png(sprintf("figures/08_%s_gof_kinhom.png", slug),
      width = 1200, height = 1000, res = 170)
  plot(Eg, main = sprintf("%s — Kinhom GoF (sim. from fitted ppm)", d),
       legend = FALSE)
  dev.off()
  outg <- with(Eg, sum(obs > hi | obs < lo))
  cat(sprintf("Kinhom outside model envelope at %d / %d radii\n",
              outg, length(Eg$r)))

  # --- smoothed residual field ----------------------------------------
  png(sprintf("figures/08_%s_residuals.png", slug),
      width = 1200, height = 1000, res = 170)
  diagnose.ppm(fit, which = "smooth", type = "raw",
               main = sprintf("%s — smoothed raw residuals", d))
  dev.off()

  # --- lurking variable plots for each covariate ----------------------
  for (nm in names(Z)) {
    png(sprintf("figures/08_%s_lurking_%s.png", slug, nm),
        width = 1100, height = 800, res = 150)
    lurking(fit, Z[[nm]], type = "raw",
            main = sprintf("%s — lurking: %s", d, nm))
    dev.off()
  }

  # --- Monte Carlo Q-Q plot of residuals ------------------------------
  png(sprintf("figures/08_%s_qq.png", slug),
      width = 1000, height = 1000, res = 170)
  qqplot.ppm(fit, nsim = 39, type = "raw",
             main = sprintf("%s — residual Q-Q", d))
  dev.off()
}

cat("\nSaved diagnostic figures (08_*).\n")
