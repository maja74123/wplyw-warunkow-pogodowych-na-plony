# Wpływ warunków pogodowych na plony

## Źródła danych

### Plony upraw
[Główny Urząd Statystyczny, Bank Danych Lokalnych](https://bdl.stat.gov.pl/bdl/start) 
- ścieżka: Dane -> Dane według dziedzin -> Rolnictwo -> Uprawy rolnicze -> Produkcja roślinna
- filtry:
    - lata: 2003-2023
    - typy upraw: pszenica
    - zakres przedmiotowy: powierzchnia w ha, plony z 1 ha, zbiory
    - rodzaje własności: ogółem
- format: CSV
- data pobrania: 2026-07-24

### Dane meteorologiczne
Źródłem pochodzenia danych jest [Instytut Meteorologii i Gospodarki Wodnej – Państwowy Instytut Badawczy](https://danepubliczne.imgw.pl/data/dane_pomiarowo_obserwacyjne/dane_meteorologiczne/miesieczne/). Dane Instytutu Meteorologii i Gospodarki Wodnej – Państwowego Instytutu Badawczego zostały przetworzone.
- zakres danych:
    - lata: 2003–2023 (dane miesięczne)
    - typy stacji: synop, klimat
- format: CSV
- data pobrania: 2026-07-20

### Metadane stacji
[Klimat IMGW-PIB](https://klimat.imgw.pl/pl/meta-dane/)
- m.in. informacje o lokalizacji stacji
- wykorzystane do przypisania lokalizacji stacji do województw
- format: JSON
- data pobrania: 2026-07-14

[Raport zawartości bazy danych ze stacji klimatologicznych](https://danepubliczne.imgw.pl/data/dane_pomiarowo_obserwacyjne/dane_meteorologiczne/mapa_zawartosci_klimat.pdf)
- dla stacji: Chrząstowo, Cieszanów
- format: PDF
- data pobrania: 2026-08-06

### Granice województw
[Geoportal, Państwowy Rejestr Granic (PRG)](https://www.geoportal.gov.pl/pl/dane/panstwowy-rejestr-granic-prg/)
- format: SHP
- data pobrania: 2026-07-13
