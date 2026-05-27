# 09_compare.R — single composite figure summarising the two-district
# contrast: rows = districts, cols = {KDE+points, K vs CSR, Kinhom vs
# inhomogeneous Poisson}.
#
# Output: figures/09_comparison.png
#
# Run: docker run ... Rscript R/09_compare.R   (see Makefile)

suppressMessages(library(spatstat))

pp   <- readRDS("data/ppp_districts.rds")
SLUG <- c(`Śródmieście` = "srodmiescie", `Mokotów` = "mokotow")

png("figures/09_comparison.png", width = 2100, height = 1500, res = 170)
op <- par(mfrow = c(2, 3), mar = c(4, 4, 3, 2))

for (d in names(pp)) {
  p  <- unmark(pp[[d]])
  E  <- readRDS(sprintf("data/envelopes_%s.rds", SLUG[[d]]))

  plot(density(p, sigma = bw.scott(p)),
       main = sprintf("%s — intensity + stations", d))
  plot(p, add = TRUE, pch = 20, cex = 0.5, cols = "white")

  plot(E$K_csr, main = sprintf("%s — K(r) vs CSR", d), legend = FALSE)
  plot(E$K_inhom, main = sprintf("%s — Kinhom vs inhom. Poisson", d),
       legend = FALSE)
}

par(op); dev.off()
cat("Saved figures/09_comparison.png\n")
