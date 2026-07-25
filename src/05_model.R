library(fixest)

df <- read.csv(file = "../data/processed/panel_wojewodztwo_rok.csv")

df$wojewodztwo <- as.factor(df$wojewodztwo)
df$rok <- as.factor(df$rok)

model <- feols(
  plon ~ sr_temp + sr_suma_op | wojewodztwo + rok,
  data = df
)

etable(
  model,
  vcov = list(
    "Województwo" = ~wojewodztwo,
    "Rok" = ~rok,
    "Dwukierunkowe" = ~wojewodztwo + rok
  )
)
