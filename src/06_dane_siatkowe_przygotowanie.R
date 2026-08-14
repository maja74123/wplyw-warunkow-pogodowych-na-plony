library(terra) # pakiet do obsługi danych przestrzennych i plików NetCDF (.nc)

# Dane w formacie .nc (duże pliki, nie znajdują się na GitHub) pobrano ze strony
# https://surfobs.climate.copernicus.eu/dataaccess/access_eobs_chunks.php
# opis w README

polska_prostokat <- ext(13.5, 25.0, 48.5, 55.5)

tg_czesc1 <- crop(rast("../data/raw/pogoda/dane_siatkowe/tg_ens_mean_0.1deg_reg_1995-2010_v33.0e.nc"), polska_prostokat)
tg_czesc2 <- crop(rast("../data/raw/pogoda/dane_siatkowe/tg_ens_mean_0.1deg_reg_2011-2025_v33.0e.nc"), polska_prostokat)

tg_czesc1_filtered <- tg_czesc1[[time(tg_czesc1) >= as.Date("2003-01-01")]]
tg_czesc2_filtered <- tg_czesc2[[time(tg_czesc2) <= as.Date("2023-12-31")]]

tg_calosc <- c(tg_czesc1_filtered, tg_czesc2_filtered)

writeCDF(tg_calosc, "../data/processed/eobs_polska_TG_2003_2023.nc", varname = "tg", overwrite = TRUE)

rr_czesc1 <- crop(rast("../data/raw/pogoda/dane_siatkowe/rr_ens_mean_0.1deg_reg_1995-2010_v33.0e.nc"), polska_prostokat)
rr_czesc2 <- crop(rast("../data/raw/pogoda/dane_siatkowe/rr_ens_mean_0.1deg_reg_2011-2025_v33.0e.nc"), polska_prostokat)

rr_czesc1_filtered <- rr_czesc1[[time(rr_czesc1) >= as.Date("2003-01-01")]]
rr_czesc2_filtered <- rr_czesc2[[time(rr_czesc2) <= as.Date("2023-12-31")]]

rr_calosc <- c(rr_czesc1_filtered, rr_czesc2_filtered)

writeCDF(rr_calosc, "../data/processed/eobs_polska_RR_2003_2023.nc", varname = "rr", overwrite = TRUE)
