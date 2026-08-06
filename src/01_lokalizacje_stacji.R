library(jsonlite)
library(dplyr)
library(sf)
library(leaflet)

# Wczytanie i przygotowanie metadanych stacji synoptycznych
stacje_synop_raw <- fromJSON("../data/raw/pogoda/metadane_stacji_pomiarowych/stacje_imgw_synop.json", flatten = TRUE)
names(stacje_synop_raw)[names(stacje_synop_raw) == ""] <- "kolumna_bez_nazwy"
stacje_synop_raw <- stacje_synop_raw[-31, ]

stacje_synop <- stacje_synop_raw %>%
  mutate(
    data_od = as.Date(data_od),
    data_do = as.Date(data_do)
  ) %>%
  # Filtrowanie stacji
  # - data rozpoczęcia działania ma być nie późniejsza niż 2023-01-01
  # - data zakończenia ma być pusta albo nie wcześniejsza niż 2003-12-31
  filter(
    data_od <= as.Date("2023-01-01"),
    is.na(data_do) | data_do >= as.Date("2003-12-31")
  ) %>%
  # Zostawienie jednej obserwacji dla każdego 9-znakowego kodu stacji
  # (chodzi o uzyskanie współrzędnych, zostaje najnowszy wpis)
  arrange(`kod 9-znakowy`, desc(is.na(data_do)), desc(data_do)) %>%
  group_by(`kod 9-znakowy`) %>%
  slice(1) %>%
  ungroup() %>%
  # Wybór i zmiana nazw kolumn
  select(
    nazwa_stacji   = `nazwa stacji`,
    kod_9_znakowy  = `kod 9-znakowy`,
    rodzaj_stacji  = `rodzaj stacji`,
    longitude,
    latitude,
    data_od,
    data_do
  ) %>%
  # Zamiana przecinka na kropkę i konwersja na liczby
  mutate(
    longitude = as.numeric(gsub(",", ".", longitude)),
    latitude  = as.numeric(gsub(",", ".", latitude)),
    kod_9_znakowy = as.numeric(kod_9_znakowy),
    zrodlo = "synop"  # oznaczenie źródła danych (do legendy na mapie)
  )

# Wczytanie i przygotowanie metadanych stacji klimatologicznych
stacje_klimat_raw <- fromJSON("../data/raw/pogoda/metadane_stacji_pomiarowych/stacje_imgw_klimat.json", flatten = TRUE)

stacje_klimat <- stacje_klimat_raw %>%
  mutate(
    # trzeba zwracać uwagę na format daty
    data_od = as.Date(data_od, format = "%d.%m.%Y"),
    data_do = as.Date(data_do, format = "%d.%m.%Y")
  ) %>%
  # Filtrowanie stacji
  # - data rozpoczęcia działania ma być nie późniejsza niż 2023-01-01
  # - data zakończenia ma być pusta albo nie wcześniejsza niż 2003-12-31
  filter(
    data_od <= as.Date("2023-01-01"),
    is.na(data_do) | data_do >= as.Date("2003-12-31")
  ) %>%
  # Zostawienie jednej obserwacji dla każdego 9-znakowego kodu stacji
  # (chodzi o uzyskanie współrzędnych, zostaje najnowszy wpis)
  arrange(`kod 9-znakowy`, desc(is.na(data_do)), desc(data_do)) %>%
  group_by(`kod 9-znakowy`) %>%
  slice(1) %>%
  ungroup() %>%
  # Wybór i zmiana nazw kolumn
  select(
    nazwa_stacji   = `nazwa stacji`,
    kod_9_znakowy  = `kod 9-znakowy`,
    rodzaj_stacji  = `rodzaj stacji`,
    longitude,
    latitude,
    data_od,
    data_do
  ) %>%
  # Zamiana przecinka na kropkę i konwersja na liczby
  mutate(
    longitude = as.numeric(gsub(",", ".", longitude)),
    latitude  = as.numeric(gsub(",", ".", latitude)),
    kod_9_znakowy = as.numeric(kod_9_znakowy),
    zrodlo = "klimat"  # oznaczenie źródła danych (do legendy na mapie)
  )

# Funkcja do przeliczania współrzędnych geograficznych
# (ze stopni, minut i sekund (DMS) na stopnie dziesiętne (DD))
# kierunek jest ignorowany, bo współrzędne w Polsce są tylko N i E
dms_na_dd <- function(stopnie, minuty, sekundy) {
  dd <- stopnie + (minuty / 60) + (sekundy / 3600)

  return(dd)
}

# Dopisanie stacji, dla których nie było danych w plikach JSON
chrzastowo <- list(
  nazwa_stacji = "Chrząstowo",
  kod_9_znakowy = 253170210,
  rodzaj_stacji = "klimatologiczna",
  longitude = dms_na_dd(17, 35, 0),
  latitude = dms_na_dd(53, 11, 0),
  data_od = "1981-01-01",
  data_do = NA,
  zrodlo = "klimat" 
)

cieszanow <- list(
  nazwa_stacji = "Cieszanów",
  kod_9_znakowy = 250230160,
  rodzaj_stacji = "klimatologiczna",
  longitude = dms_na_dd(23, 7, 5),
  latitude = dms_na_dd(50, 14, 1),
  data_od = "2004-01-01",
  data_do = NA,
  zrodlo = "klimat"
)

stacje_dodatkowe <- bind_rows(
  chrzastowo,
  cieszanow
) %>%
  mutate(
    data_od = as.Date(data_od),
    data_do = as.Date(data_do)
  )

# Połączenie danych ze stacji synoptycznych i klimatologicznych w jeden zbiór
stacje_all <- bind_rows(
  stacje_synop,
  stacje_klimat,
  stacje_dodatkowe
)

# Wczytanie granic województw z pliku shapefile
wojewodztwa <- st_read("../data/raw/granice_wojewodztw/A01_Granice_wojewodztw.shp") %>%
  # Ustawienie układu współrzędnych na WGS84 (EPSG:4326) - pasuje do leaflet
  st_transform(crs = 4326) %>%
  # Wybór potrzebnych kolumn i zmiana nazw
  select(kod_wojewodztwa = JPT_KOD_JE,
         wojewodztwo = JPT_NAZWA_)

# Zamiana tabeli stacji na obiekt sf z geometrią punktową
stacje_sf <- st_as_sf(
  stacje_all,
  coords = c("longitude", "latitude"),
  crs = 4326,
  remove = FALSE
)

# Przypisanie stacji do województw
stacje_z_woj <- st_join(stacje_sf, wojewodztwa)

# Zapis do pliku
stacje_df <- st_drop_geometry(stacje_z_woj)
# write.csv(stacje_df, "../data/processed/stacje_z_wojewodztwem.csv", row.names = FALSE)

# Mapa interaktywna
mapa_stacji <- leaflet() %>%
  # Dodanie mapy bazowej
  addProviderTiles("OpenStreetMap") %>%
  # Dodanie granic województw
  addPolygons(
    data = wojewodztwa,
    weight = 1,
    color = "black",
    fillOpacity = 0.1
  ) %>%
  # Dodanie punktów stacji (kolor czerwony = synop, niebieski = klimat)
  addCircleMarkers(
    data = stacje_z_woj,
    radius = 3,
    color = ~ifelse(zrodlo == "synop", "red", "blue"),
    fillColor = ~ifelse(zrodlo == "synop", "red", "blue"),
    fillOpacity = 0.7,
    popup = ~paste(
      "Nazwa stacji:", "<strong>", nazwa_stacji, "</strong><br>",
      "Kod stacji (9-znakowy):", kod_9_znakowy, "<br>"
    )
  ) %>%
  # Dodanie legendy
  addLegend(
    position = "bottomright",
    colors = c("red", "blue"),
    labels = c("synop", "klimat"),
    title = "Typ stacji",
    opacity = 0.7
  )

# Zapis do pliku
# htmlwidgets::saveWidget(widget = mapa_stacji, file = "../results/mapa_stacji.html")
