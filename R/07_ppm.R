# 07_ppm.R — fit inhomogeneous Poisson process models (ppm) per district
# and test them against the homogeneous baseline.
#
# Models (kept parsimonious; Mokotów has only n=35 -> few parameters):
#   m_hom  : ~ 1                                  (homogeneous Poisson / CSR)
#   m_cen  : ~ d_city_cen_km                      (exact covariate)
#   m_full : ~ d_city_cen_km + d_metro_km + pop_k (centre + transit + pop)
#
# Covariates rescaled for readable coefficients:
#   *_km  = metres / 1000      pop_k = population / 1000
#
# Output: data/ppm_<slug>.rds, report/ppm_summary.txt
#
# Run: docker run ... Rscript R/07_ppm.R   (see Makefile)

suppressMessages(library(spatstat))

pp   <- readRDS("data/ppp_districts.rds")
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")

sink("report/ppm_summary.txt", split = TRUE)
cat("=== Inhomogeneous Poisson models (ppm) ===\n")
cat("Generated:", format(Sys.time(), "%Y-%m-%d %H:%M"), "\n")

for (d in names(pp)) {
  slug <- SLUG[[d]]
  p    <- unmark(pp[[d]])
  cv   <- readRDS(sprintf("data/covariates_%s.rds", slug))$covs

  # rescaled covariate images
  Z <- list(
    d_city_cen_km = cv$d_city_cen / 1000,
    d_metro_km    = cv$d_metro_st / 1000,
    pop_k         = cv$pop_2023   / 1000
  )

  m_hom  <- ppm(p ~ 1)
  m_cen  <- ppm(p ~ d_city_cen_km, covariates = Z)
  m_full <- ppm(p ~ d_city_cen_km + d_metro_km + pop_k, covariates = Z)

  cat(sprintf("\n\n################ %s (n=%d) ################\n",
              d, npoints(p)))

  cat("\n--- m_full coefficients ---\n")
  cse <- coef(summary(m_full))
  num <- sapply(cse, is.numeric)
  cse[num] <- lapply(cse[num], round, 4)
  print(cse)

  cat("\n--- AIC ---\n")
  print(data.frame(
    model = c("m_hom", "m_cen", "m_full"),
    AIC   = round(c(AIC(m_hom), AIC(m_cen), AIC(m_full)), 1),
    df    = c(length(coef(m_hom)), length(coef(m_cen)),
              length(coef(m_full)))))

  cat("\n--- LRT: homogeneous vs +centre vs +full ---\n")
  lrt <- anova(m_hom, m_cen, m_full, test = "LRT")
  print(lrt)

  # Precompute report-ready tables so the write-up never refits models.
  aic_df <- data.frame(
    model = c("~1", "~centre", "~centre+metro+pop"),
    AIC   = round(c(AIC(m_hom), AIC(m_cen), AIC(m_full)), 1),
    npar  = c(length(coef(m_hom)), length(coef(m_cen)),
              length(coef(m_full))))

  saveRDS(list(m_hom = m_hom, m_cen = m_cen, m_full = m_full,
               Z = Z, coef_full = cse, aic = aic_df,
               lrt = as.data.frame(lrt)),
          sprintf("data/ppm_%s.rds", slug))
}
sink()
cat("\nSaved data/ppm_*.rds and report/ppm_summary.txt\n")
