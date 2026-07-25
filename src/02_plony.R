library(dplyr)
library(tidyr)

# Wczytanie danych
plony <- read.csv(file = "../data/raw/plony/pszenica/plony_z_1_ha.csv", sep = ";", dec = ",")

plony <- plony %>%
  select(1:(ncol(.) - 1)) %>%
  setNames(c("kod_wojewodztwa", "wojewodztwo", as.character(2003:2023))) %>%
  mutate(wojewodztwo = tolower(wojewodztwo))

# Przekształcenie do postaci długiej
plony_long <- plony %>%
  pivot_longer(
    cols = -c(kod_wojewodztwa, wojewodztwo),
    names_to = "rok",
    values_to = "plon",
    names_transform = list(rok = as.integer)
  )

# Zapis do pliku
# write.csv(x = plony_long, file = "../data/processed/plony_long.csv", row.names = FALSE)
