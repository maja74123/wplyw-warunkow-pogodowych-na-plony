library(dplyr)
library(readr)

# Wczytanie danych
plony <- read_csv("../data/processed/plony_long.csv")
pogoda <- read_csv("../data/processed/pogoda_wojewodztwa_rok.csv")

# Łączenie po roku i województwie
panel <- plony %>%
  inner_join(
    pogoda %>% select(rok, wojewodztwo, sr_temp, sr_suma_op, liczba_stacji_temp, liczba_stacji_opady),
    by = c("rok", "wojewodztwo")
  ) %>%
  select(rok, wojewodztwo, plon, sr_temp, sr_suma_op, liczba_stacji_temp, liczba_stacji_opady)

# Zapis do pliku
# write_csv(panel, "../data/processed/panel_wojewodztwo_rok.csv")
