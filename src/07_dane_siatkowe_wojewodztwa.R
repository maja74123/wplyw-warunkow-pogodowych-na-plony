library(terra) # uwaga na konflikty nazw funkcji
library(tidyr)
library(dplyr)
library(sf)
library(ggplot2)

# Używane tutaj pliki .nc nie znajdują się na GitHub (duży rozmiar plików)

# Granice województw
wojewodztwa_sf <- st_read("../data/raw/granice_wojewodztw/A01_Granice_wojewodztw.shp") %>%
  st_transform(crs = 4326)

nazwy_wojewodztw <- wojewodztwa_sf$JPT_NAZWA_

# Konwersja obiektu klasy sf na SpatVector wymagany przez pakiet terra
wojewodztwa <- vect(wojewodztwa_sf)

# Dane przestrzenne dla temperatury (TG)
tg_raster <- rast("../data/processed/eobs_polska_TG_2003_2023.nc")

# Wektor prawdziwych dat z pliku NetCDF
dates_vec <- time(tg_raster)

# Dane dla województw z wagami powierzchniowymi
extracted_tg <- terra::extract(tg_raster, wojewodztwa, fun = "mean", exact = TRUE, na.rm = TRUE)
extracted_tg$ID <- nazwy_wojewodztw
colnames(extracted_tg)[1] <- "wojewodztwo"
colnames(extracted_tg)[-1] <- as.character(dates_vec)

# Przekształcenie do formatu długiego
df_tg_long <- extracted_tg %>%
  pivot_longer(cols = -wojewodztwo, 
               names_to = "data_tekst", 
               values_to = "TG") %>%
  mutate(data = as.Date(data_tekst)) %>%
  dplyr::select(wojewodztwo, data, TG)

# Dane przestrzenne dla opadów (RR)
rr_raster <- rast("../data/processed/eobs_polska_RR_2003_2023.nc")

# Dane dla województw z wagami powierzchniowymi
extracted_rr <- terra::extract(rr_raster, wojewodztwa, fun = "mean", exact = TRUE, na.rm = TRUE)
extracted_rr$ID <- nazwy_wojewodztw
colnames(extracted_rr)[1] <- "wojewodztwo"
colnames(extracted_rr)[-1] <- as.character(dates_vec)

# Przekształcenie do formatu długiego
df_rr_long <- extracted_rr %>%
  pivot_longer(cols = -wojewodztwo, 
               names_to = "data_tekst", 
               values_to = "RR") %>%
  mutate(data = as.Date(data_tekst)) %>%
  dplyr::select(wojewodztwo, data, RR)

# Połączenie temperatury i opadów w jedną tabelę
dane_dzienne <- inner_join(df_tg_long, df_rr_long, by = c("wojewodztwo", "data"))

# Dodanie kolumny roku
dane_dzienne <- dane_dzienne %>%
  mutate(rok = lubridate::year(data))

# Agregacja roczna: dla TG średnia roczna, dla RR suma roczna
dane_roczne <- dane_dzienne %>%
  group_by(wojewodztwo, rok) %>%
  summarize(
    TG_srednia_roczna = mean(TG, na.rm = TRUE),
    RR_suma_roczna  = sum(RR, na.rm = TRUE),
    .groups = "drop"
  )

# Zapis wyników do csv
# write.csv(dane_roczne, "../data/processed/eobs_wojewodztwa_roczne.csv", row.names = FALSE)

eobs_rok <- dane_roczne %>%
  dplyr::rename(
    temp_eobs = TG_srednia_roczna,
    opad_eobs = RR_suma_roczna
  )

# Wczytanie pliku z danymi pogodowymi ze stacji IMGW
imgw <- readr::read_csv("../data/processed/pogoda_wojewodztwa_rok.csv")

imgw_rok <- imgw %>%
  dplyr::rename(
    temp_imgw = sr_temp,
    opad_imgw = sr_suma_op
  )

porownanie_rok <- dplyr::inner_join(eobs_rok, imgw_rok, by = c("wojewodztwo", "rok"))

# Wykresy porównawcze
wykres_zbiorczy_temp <- ggplot(porownanie_rok, aes(x = rok)) +
  geom_line(aes(y = temp_imgw, color = "IMGW"), linewidth = 0.8) +
  geom_line(aes(y = temp_eobs, color = "E-OBS"), linewidth = 0.8, linetype = "dashed") +
  
  geom_point(aes(y = temp_imgw, color = "IMGW"), size = 1.5) +
  geom_point(aes(y = temp_eobs, color = "E-OBS"), size = 1.5) +

  facet_wrap(~wojewodztwo, scales = "free_y", ncol = 4) +
  
  scale_color_manual(values = c("IMGW" = "blue", "E-OBS" = "red")) +
  
  labs(
    title = "Porównanie średnich rocznych temperatur",
    x = "Rok",
    y = "Średnia roczna temperatura [°C]",
    color = "Źródło danych"
  )

print(wykres_zbiorczy_temp)
# ggsave("../results/porownanie_temperatur.png", plot = wykres_zbiorczy_temp, width = 12, height = 10, dpi = 300)

wykres_zbiorczy_opad <- ggplot(porownanie_rok, aes(x = rok)) +
  geom_line(aes(y = opad_imgw, color = "IMGW"), linewidth = 0.8) +
  geom_line(aes(y = opad_eobs, color = "E-OBS"), linewidth = 0.8, linetype = "dashed") +
  
  geom_point(aes(y = opad_imgw, color = "IMGW"), size = 1.5) +
  geom_point(aes(y = opad_eobs, color = "E-OBS"), size = 1.5) +

  facet_wrap(~wojewodztwo, scales = "free_y", ncol = 4) +
  
  scale_color_manual(values = c("IMGW" = "blue", "E-OBS" = "red")) +
  labs(
    title = "Porównanie rocznych sum opadów",
    x = "Rok",
    y = "Roczna suma opadów [mm]",
    color = "Źródło danych"
  )

print(wykres_zbiorczy_opad)
# ggsave("../results/porownanie_opadow.png", plot = wykres_zbiorczy_opad, width = 12, height = 10, dpi = 300)
