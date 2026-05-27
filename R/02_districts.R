# 02_districts.R — load Warsaw dzielnice, count Veturilo stations per
# district, report area/intensity to inform the two-district choice.
#
# District boundaries: static GeoJSON (andilabs/warszawa-dzielnice-geojson),
# used instead of live Overpass which hung on the admin_level=9 query.
#
# Run: docker run ... Rscript R/02_districts.R   (see Makefile)

suppressMessages({
  library(sf)
  library(dplyr)
})

EPSG_PL <- 2180  # PL-1992, metric CRS for Warsaw — required for areas/intensity

# --- stations -------------------------------------------------------------
stations <- st_read("data/bike_stations_with_attributes.geojson", quiet = TRUE) |>
  st_transform(EPSG_PL)
message(sprintf("Stations loaded: %d", nrow(stations)))

# --- districts ------------------------------------------------------------
districts <- st_read("data/warszawa_dzielnice_raw.geojson", quiet = TRUE) |>
  filter(name != "Warszawa") |>          # drop whole-city outline
  select(name) |>
  st_transform(EPSG_PL) |>
  st_make_valid()
message(sprintf("Districts loaded: %d", nrow(districts)))

st_write(districts, "data/warszawa_dzielnice.gpkg",
         quiet = TRUE, delete_dsn = TRUE)

# --- count stations per district -----------------------------------------
joined <- st_join(stations, districts["name"], join = st_within)

counts <- joined |>
  st_drop_geometry() |>
  filter(!is.na(name)) |>
  count(name, name = "n_stations")

areas <- districts |>
  mutate(area_km2 = as.numeric(st_area(geometry)) / 1e6) |>
  st_drop_geometry() |>
  select(name, area_km2)

summary_tbl <- counts |>
  left_join(areas, by = "name") |>
  mutate(intensity_per_km2 = round(n_stations / area_km2, 2),
         area_km2          = round(area_km2, 2)) |>
  arrange(desc(n_stations))

n_unmatched <- sum(is.na(joined$name))
cat("\n================ Stations per Warsaw district ================\n")
print(as.data.frame(summary_tbl), row.names = FALSE)
cat(sprintf("\nUnmatched (outside any district): %d\n", n_unmatched))
cat(sprintf("Total matched: %d / %d\n",
            sum(summary_tbl$n_stations), nrow(stations)))

saveRDS(summary_tbl, "data/district_station_counts.rds")
write.csv(summary_tbl, "data/district_station_counts.csv", row.names = FALSE)
