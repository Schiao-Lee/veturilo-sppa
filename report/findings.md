# Spatial Point Pattern Analysis of Veturilo Stations — Findings

**Study:** Do Warsaw Veturilo bike-sharing stations cluster, and which urban
covariates drive their intensity? Test whether an inhomogeneous Poisson
process explains the pattern.
**Design:** Two contrasting districts (teacher constraint — not whole
Warsaw): **Śródmieście** (dense historic core) vs. **Mokotów** (large,
mixed/peripheral).
**Data:** Mendeley `pxp72h4wdg/1` (2023, CC BY 4.0); Warsaw dzielnice
boundaries (static GeoJSON). CRS EPSG:2180 (metric). Tools: R 4.5.2 +
spatstat 3.5.1 in a pinned Docker image.

## 1. Data & windows

| District | n stations | Area (km²) | Intensity (/km²) | Median NN dist (m) |
|---|---|---|---|---|
| Śródmieście | 70 | 15.6 | 4.49 | 246 |
| Mokotów | 35 | 35.6 | 0.98 | 607 |

379/383 stations matched to a district (4 outside all polygons).

## 2. Exploratory (KDE + quadrat)

- Both density surfaces are strongly non-uniform. Śródmieście: a central
  intensity mound (peak ≈10/km²) declining toward the SE river escarpment.
  Mokotów: a steep **west→east gradient** (high SW ≈5/km² → ≈0 east).
- Quadrat χ² test of CSR: Śródmieście p = 0.031 (reject homogeneity);
  Mokotów p = 0.085 (not rejected — *but* small expected counts make this
  test unreliable; KDE clearly shows inhomogeneity). Lesson: quadrat tests
  are low-power; Monte-Carlo K/L needed.

## 3. Second-order analysis (K / L / pcf, 199 sims)

| | Śródmieście (n=70) | Mokotów (n=35) |
|---|---|---|
| K vs **homogeneous** CSR | Observed **above** envelope for r ≳ 560 m → apparent clustering | Inside envelope (no detectable departure — low power at n=35) |
| K vs **inhomogeneous** Poisson | Inside envelope at **all 513 radii** → clustering explained by varying intensity | Inside envelope at all radii |

**Key result:** Śródmieście's apparent clustering is *not* point
interaction — it disappears once spatially varying intensity is accounted
for. The pattern is an inhomogeneous Poisson process.

## 4. Covariate analysis (rhohat)

- Distance-to-centre surface reconstructed **exactly** by multilateration
  (RMSE 0.0 m). Other covariates kernel-interpolated (proxies — caveat).
- Śródmieście: intensity ρ falls monotonically with distance to centre
  (≈2×10⁻⁵ at centre → below mean beyond ~2 km). Clear driver.
- Mokotów: centre effect flat/weak (CI spans the null) — population-type
  gradient dominates instead.
- Collinearity flagged: Mokotów d_city_cen↔pop_2023 r = −0.75;
  Śródmieście several covariates ~0.5 (interpret ppm coefficients with care).

## 5. Inhomogeneous Poisson models (ppm)

Models: `~1` (CSR) → `~d_city_cen_km` → `~d_city_cen_km + d_metro_km + pop_k`.

**Śródmieście (n=70):**
- LRT CSR → +centre: deviance 13.0, **p = 0.0003**; → +metro+pop: **p = 0.0096**.
- Full model: **`d_metro_km` dominant** (β = −1.91, p < 0.01 → intensity
  ↓ ≈85% per km from metro). Centre significant alone but absorbed by
  metro (correlated). AIC 1866 → 1855 → 1850.

**Mokotów (n=35):**
- LRT only borderline (p = 0.083, 0.070 — sig. at 10%, not 5%).
- `d_metro_km` marginally significant (β = −0.48, p < 0.05); centre &
  population not. Weak inhomogeneity; pattern near-Poisson.

## 6. Diagnostics

- Kinhom envelope simulated **from the fitted ppm**: observed inside at
  **0/513 radii** for *both* districts → models adequately reproduce the
  second-order structure.
- Śródmieście smoothed residuals show a mild residual N–S trend (≈±10% of
  mean) — the interpolated metro/population proxies do not fully capture
  the large-scale trend.

## 7. Conclusions

1. Veturilo station placement is **not random** and **not self-clustering**.
   In Śródmieście it is well-described by an **inhomogeneous Poisson
   process** whose intensity is driven primarily by **metro proximity**
   (and, collinearly, distance to centre).
2. Mokotów, with far fewer stations, shows only weak/borderline
   inhomogeneity and no detectable second-order structure — effectively
   consistent with a (mildly inhomogeneous) Poisson process; small sample
   limits power.
3. The two-district contrast is the substantive finding: planners place
   stations to track transit/demand in the core, while the periphery has a
   sparser, less covariate-structured roll-out.

## 8. Limitations

- Metro/transit/population covariates reconstructed by kernel interpolation
  of point-sampled values (proxies), not exact rasters → residual trend in
  Śródmieście; coefficients are indicative, not definitive.
- Mokotów n=35 limits statistical power (K-function, LRT).
- Edge effects in small district windows; a few quadrature points dropped
  at covariate-image borders.
- Future work: true OSM metro/rail layers and a gridded population raster;
  add a spatial trend term; consider kppm/Gibbs if residual structure
  appeared (it did not, beyond mild first-order trend).

## Reproduce

```sh
make build && make smoke
for s in 02 03 04 05 06 07 08; do
  docker run --rm --platform=linux/amd64 -v "$PWD":/project -w /project \
    veturilo-sppa:4.5.2 Rscript R/${s}_*.R
done
```
Outputs: `figures/`, `report/ppm_summary.txt`, `data/*.rds`.
