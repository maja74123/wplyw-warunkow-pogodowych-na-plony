library(readr)
library(dplyr)
library(tidyr)
library(sf)

# Zakres lat
lata <- 2003:2023

# Nagłówki
naglowki_smd <- read.csv(file = "../data/raw/pogoda/dane_meteorologiczne/miesieczne/synop/s_m_d_nagłówek.csv")
naglowki_kmd <- read.csv(file = "../data/raw/pogoda/dane_meteorologiczne/miesieczne/klimat/k_m_d_nagłówek.csv")

# Funkcje wczytujące dane
wczytaj_rok_synop <- function(rok) {
  sciezka <- file.path(
    "../data/raw/pogoda/dane_meteorologiczne/miesieczne/synop",
    paste0(rok, "_m_s"),
    paste0("s_m_d_", rok, ".csv")
  )
  
  read.csv(
    file = sciezka,
    header = FALSE,
    col.names = names(naglowki_smd),
    fileEncoding = "CP1250",
    stringsAsFactors = FALSE
  ) %>%
    mutate(
      zrodlo = "synop"
    ) %>%
    select(
      kod_stacji = NSP,
      nazwa_stacji = POST,
      rok = ROK,
      miesiac = MC,
      sr_temp_mc = STM,
      status_temp = WSTM,
      suma_op_mc = SUMM,
      status_opady = WSUMM,
      zrodlo)
}

wczytaj_rok_klimat <- function(rok) {
  sciezka <- file.path(
    "../data/raw/pogoda/dane_meteorologiczne/miesieczne/klimat",
    paste0(rok, "_m_k"),
    paste0("k_m_d_", rok, ".csv")
  )
  
  read.csv(
    file = sciezka,
    header = FALSE,
    col.names = names(naglowki_kmd),
    fileEncoding = "CP1250",
    stringsAsFactors = FALSE
  ) %>%
    mutate(
      zrodlo = "klimat"
    ) %>%
    select(
      kod_stacji = NSP,
      nazwa_stacji = POST,
      rok = ROK,
      miesiac = MC,
      sr_temp_mc = STM,
      status_temp = WSTM,
      suma_op_mc = SUMM,
      status_opady = WSUMM,
      zrodlo)
}

# Wczytanie danych ze wszystkich lat
dane_pogodowe_synop <- lapply(lata, wczytaj_rok_synop) %>% bind_rows()
dane_pogodowe_klimat <- lapply(lata, wczytaj_rok_klimat) %>% bind_rows()

# Połączenie w jeden zbiór
dane_pogodowe_all <- bind_rows(dane_pogodowe_synop, dane_pogodowe_klimat)

dane_pogodowe_all %>%
  count(status_temp, sort = TRUE)

dane_pogodowe_all %>%
  count(status_opady, sort = TRUE)

# Funkcja licząca dni w miesiącu
dni_w_miesiacu <- function(rok, miesiac) {
  if (miesiac == 2) {
    if ((rok %% 4 == 0 & rok %% 100 != 0) | (rok %% 400 == 0)) {
      29
    } else {
      28
    }
  } else if (miesiac %in% c(4, 6, 9, 11)) {
    30
  } else {
    31
  }
}

# Liczba dostępnych miesięcy dla każdej pary stacja–rok
liczba_miesiecy_stacja_rok <- dane_pogodowe_all %>%
  mutate(
    ok_temp  = is.na(status_temp),
    ok_opady = is.na(status_opady),
    ok_wszystko = ok_temp & ok_opady
  ) %>%
  filter(ok_wszystko) %>%
  distinct(kod_stacji, rok, miesiac) %>%
  group_by(kod_stacji, rok) %>%
  summarise(
    liczba_miesiecy = n(),
    .groups = "drop"
  )

dane_miesieczne_z_licznikiem <- dane_pogodowe_all %>%
  left_join(liczba_miesiecy_stacja_rok, by = c("kod_stacji", "rok"))

# Obliczanie danych rocznych na poziomie stacji (tylko dla stacji z 12 miesiącami)
dane_roczne_stacje <- dane_miesieczne_z_licznikiem %>%
  filter(liczba_miesiecy == 12) %>%
  mutate(dni = mapply(dni_w_miesiacu, rok, miesiac)) %>%
  group_by(kod_stacji, rok) %>%
  summarise(
    sr_temp_roczna = sum(sr_temp_mc * dni, na.rm = TRUE) / sum(dni, na.rm = TRUE),
    suma_op_roczna  = sum(suma_op_mc, na.rm = TRUE),
    .groups = "drop"
  )

# Dopisanie województwa
stacje_z_woj <- read.csv(file = "../data/processed/stacje_z_wojewodztwem.csv")

dane_roczne_stacje <- dane_roczne_stacje %>%
  inner_join(
    stacje_z_woj %>% 
      select(kod_stacji = kod_9_znakowy, kod_wojewodztwa, wojewodztwo),
    by = "kod_stacji"
  )

# Agregacja do województw
sr_wojewodztwa <- dane_roczne_stacje %>%
  group_by(rok, kod_wojewodztwa, wojewodztwo) %>%
  summarise(
    # Średnia z rocznych temperatur stacji w województwie
    sr_temp = mean(sr_temp_roczna, na.rm = TRUE),
    # Średnia z rocznych sum opadów stacji w województwie
    sr_suma_op = mean(suma_op_roczna, na.rm = TRUE),
    # Liczba stacji, które miały dane w tym roku i województwie
    liczba_stacji = n(),
    .groups = "drop"
  )

# Zapis do pliku
# write.csv(x = sr_wojewodztwa, file = "../data/processed/pogoda_wojewodztwa_rok.csv", row.names = FALSE)

# Dopisanie województwa do tabeli z liczbą miesięcy
liczba_miesiecy_stacja_rok <- liczba_miesiecy_stacja_rok %>%
  inner_join(
    stacje_z_woj %>%
      select(kod_stacji = kod_9_znakowy, kod_wojewodztwa, wojewodztwo),
    by = "kod_stacji"
  )

# Zestawienie liczby wszystkich i kompletnych stacji według roku i województwa
zestawienie_stacje_woj <- liczba_miesiecy_stacja_rok %>%
  group_by(rok, wojewodztwo) %>%
  summarise(
    liczba_wszystkich_stacji = n_distinct(kod_stacji),
    liczba_kompletnych_stacji = sum(liczba_miesiecy == 12),
    .groups = "drop"
  )

# Zapis do pliku
# write.csv(x = zestawienie_stacje_woj, file = "../data/processed/zestawienie_stacje_woj.csv", row.names = FALSE)

# Porównanie liczby stacji klimatologicznych w województwach w roku 2014 i 2017
# (po roku 2015 mocno spadła liczba uwzględnianych stacji)

klimat_2014 <- dane_pogodowe_all %>%
  filter(zrodlo == "klimat", rok == 2014)

klimat_2017 <- dane_pogodowe_all %>%
  filter(zrodlo == "klimat", rok == 2017)

stacje_meta <- stacje_z_woj %>%
  select(kod_stacji = kod_9_znakowy, wojewodztwo)

klimat_2014_woj <- klimat_2014 %>%
  inner_join(stacje_meta, by = "kod_stacji")

klimat_2017_woj <- klimat_2017 %>%
  inner_join(stacje_meta, by = "kod_stacji")

stacje_2014_woj <- klimat_2014_woj %>%
  group_by(wojewodztwo) %>%
  summarise(
    n_stacji = n_distinct(kod_stacji),
    .groups = "drop"
  )

stacje_2017_woj <- klimat_2017_woj %>%
  group_by(wojewodztwo) %>%
  summarise(
    n_stacji = n_distinct(kod_stacji),
    .groups = "drop"
  )

porownanie_woj <- full_join(
  stacje_2014_woj %>% rename(n_stacji_2014 = n_stacji),
  stacje_2017_woj %>% rename(n_stacji_2017 = n_stacji),
  by = "wojewodztwo"
) %>%
  mutate(
    diff = n_stacji_2017 - n_stacji_2014
  ) %>%
  arrange(diff)

print(porownanie_woj)
