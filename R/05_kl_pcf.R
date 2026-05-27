# 05_kl_pcf.R — second-order analysis: Ripley's K / L and pair correlation
# g(r), tested with Monte Carlo envelopes against TWO null models:
#   (A) homogeneous CSR             -> envelope(..., Kest/pcf)
#   (B) inhomogeneous Poisson       -> envelope(..., Kinhom/pcfinhom)
#
# The contrast (A) vs (B) is the project's central question: apparent
# clustering under (A) that vanishes under (B) is explained by spatially
# varying intensity, not point interaction.
#
# Output: figures/05_<slug>_{K,L,pcf}_csr.png
#         figures/05_<slug>_{K,pcf}_inhom.png
#         data/envelopes_<slug>.rds
#
# Run: docker run ... Rscript R/05_kl_pcf.R   (see Makefile)

suppressMessages(library(spatstat))

set.seed(20260519)               # reproducible Monte Carlo
NSIM <- 199                      # 199 -> 5% two-sided pointwise envelope
pp   <- readRDS("data/ppp_districts.rds")
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")

png_open <- function(f, w = 1200, h = 1000, r = 170)
  png(f, width = w, height = h, res = r)

for (d in names(pp)) {
  p    <- unmark(pp[[d]])
  slug <- SLUG[[d]]
  cat(sprintf("\n================ %s (n=%d) ================\n",
              d, npoints(p)))

  # ---- (A) against homogeneous CSR -------------------------------------
  E_K <- envelope(p, Kest, nsim = NSIM, correction = "Ripley",
                   verbose = FALSE)
  E_L <- envelope(p, Lest, nsim = NSIM, correction = "Ripley",
                   global = TRUE, verbose = FALSE)
  E_g <- envelope(p, pcf,  nsim = NSIM, verbose = FALSE)

  png_open(sprintf("figures/05_%s_K_csr.png", slug))
  plot(E_K, main = sprintf("%s — K(r) vs CSR", d), legend = FALSE)
  dev.off()
  png_open(sprintf("figures/05_%s_L_csr.png", slug))
  plot(E_L, . - r ~ r, main = sprintf("%s — L(r)-r vs CSR (global)", d),
       legend = FALSE)
  dev.off()
  png_open(sprintf("figures/05_%s_pcf_csr.png", slug))
  plot(E_g, main = sprintf("%s — g(r) vs CSR", d), legend = FALSE)
  dev.off()

  # ---- (B) against inhomogeneous Poisson -------------------------------
  # Kernel intensity (bw.scott = smooth, avoids over-fitting the trend).
  sig   <- bw.scott(p)
  lam   <- density(p, sigma = sig)
  Wpoly <- Window(p)               # keep simulated patterns polygonal so the
                                   # Ripley correction stays valid (rpoispp on
                                   # an image otherwise yields a mask window)

  E_Ki <- envelope(p, Kinhom, nsim = NSIM,
                    simulate = expression(rpoispp(lam)[Wpoly]),
                    funargs  = list(sigma = sig),
                    correction = "Ripley", verbose = FALSE)
  E_gi <- envelope(p, pcfinhom, nsim = NSIM,
                    simulate = expression(rpoispp(lam)[Wpoly]),
                    funargs  = list(sigma = sig),
                    verbose = FALSE)

  png_open(sprintf("figures/05_%s_K_inhom.png", slug))
  plot(E_Ki, main = sprintf("%s — Kinhom(r) vs inhom. Poisson", d),
       legend = FALSE)
  dev.off()
  png_open(sprintf("figures/05_%s_pcf_inhom.png", slug))
  plot(E_gi, main = sprintf("%s — g_inhom(r) vs inhom. Poisson", d),
       legend = FALSE)
  dev.off()

  saveRDS(list(K_csr = E_K, L_csr = E_L, g_csr = E_g,
               K_inhom = E_Ki, g_inhom = E_gi, sigma = sig),
          sprintf("data/envelopes_%s.rds", slug))

  # quick numeric read-out: where does observed leave the CSR envelope?
  outK <- with(E_K, r[which(obs > hi | obs < lo)])
  cat(sprintf("CSR K(r): observed outside envelope at r in [%.0f, %.0f] m\n",
              if (length(outK)) min(outK) else NA,
              if (length(outK)) max(outK) else NA))
  outKi <- with(E_Ki, r[which(obs > hi | obs < lo)])
  cat(sprintf("Inhom K(r): observed outside envelope at %d of %d radii\n",
              length(outKi), length(E_Ki$r)))
}

cat("\nSaved envelope figures and data/envelopes_*.rds\n")
