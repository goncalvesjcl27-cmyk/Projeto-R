# ============================================================
# check_normality.R
# Verifica normalidade APENAS nos experimentos NÃO pendentes
# (exclui apenas os com Follow_Up_Action = REPEAT, VALIDATE ou CONFIRM)
# ============================================================

library(here)
library(dplyr)
library(car) # qqPlot (não é estritamente necessário aqui, mas mantido)
library(openxlsx) # salvar Excel

# ----------------------------------------------------------
# 1. Escolher composto
# ----------------------------------------------------------
compound <- "perillaldehyde" # ajuste aqui

# ----------------------------------------------------------
# 2. Ler status dos experimentos e definir critérios de exclusão
# ----------------------------------------------------------
status_file <- here("Config", "experiment_status.csv")
if (!file.exists(status_file)) {
  warning("Arquivo experiment_status.csv não encontrado. Todos os experimentos serão incluídos.")
  status <- NULL
} else {
  status <- read.csv(status_file, stringsAsFactors = FALSE)
  colnames(status) <- c(
    "Experiment_ID", "Experiment_Type", "Experiment_Design",
    "QC_Status", "Exclusion_Reason", "Follow_Up_Action"
  )
}

# Ações que indicam pendência (experimento ainda não finalizado)
pending_actions <- c("REPEAT", "VALIDATE", "CONFIRM")

if (!is.null(status)) {
  excluded_ids <- status |>
    filter(Follow_Up_Action %in% pending_actions) |>
    pull(Experiment_ID)

  cat("Experimentos excluídos (pendentes):\n")
  if (length(excluded_ids) == 0) {
    cat("  Nenhum.\n")
  } else {
    cat(paste(excluded_ids, collapse = "\n"), "\n")
  }
} else {
  excluded_ids <- character(0)
}

# ----------------------------------------------------------
# 3. Ler todos os dados processados
# ----------------------------------------------------------
processed_path <- here("Data", "Processed", "Cell Viability", "MTT", compound)
processed_files <- list.files(processed_path, pattern = "_processed\\.csv$", full.names = TRUE)
if (length(processed_files) == 0) stop("Nenhum processado encontrado para ", compound)

df <- lapply(processed_files, read.csv) |> bind_rows()

# Garantir coluna Experiment_ID
if (!"Experiment_ID" %in% names(df)) {
  df$Experiment_ID <- paste0(df$Compound, "_", df$Date)
}

# Filtrar removendo os pendentes
df <- df |>
  filter(!Experiment_ID %in% excluded_ids) |>
  filter(!is.na(Viability))

# Criar coluna Concentration
df <- df |>
  mutate(
    Concentration = case_when(
      Treatment == "DMSO" ~ 0,
      Treatment == "Control" ~ NA_real_,
      TRUE ~ suppressWarnings(as.numeric(Treatment))
    )
  ) |>
  filter(!is.na(Concentration)) |>
  mutate(Concentration = factor(Concentration, levels = sort(unique(Concentration))))

# ----------------------------------------------------------
# 4. Shapiro‑Wilk por grupo
# ----------------------------------------------------------
cat("\n=== Shapiro‑Wilk normality test (official dataset) ===\n")

norm_results <- df |>
  group_by(Concentration) |>
  summarise(
    n = n(),
    W = if (n() >= 3) round(shapiro.test(Viability)$statistic, 3) else NA_real_,
    p.value = if (n() >= 3) round(shapiro.test(Viability)$p.value, 3) else NA_real_,
    passed = if (n() >= 3) ifelse(shapiro.test(Viability)$p.value > 0.05, "Yes", "No") else "N too small",
    summary = if (n() >= 3) ifelse(passed == "Yes", "ns", "*") else "N too small",
    .groups = "drop"
  ) |>
  mutate(
    W = ifelse(is.na(W), "N too small", sprintf("%.3f", W)),
    p.value = ifelse(is.na(p.value), "N too small", sprintf("%.3f", p.value))
  )

print(norm_results, n = Inf)

# ----------------------------------------------------------
# 5. Salvar tabela Excel
# ----------------------------------------------------------
table_folder <- here("Results", compound, "MTT", "Tables")
dir.create(table_folder, recursive = TRUE, showWarnings = FALSE)

wb <- createWorkbook()
addWorksheet(wb, "Normality")
writeData(wb, "Normality", norm_results)
saveWorkbook(wb, file.path(table_folder, "normality_test_official.xlsx"), overwrite = TRUE)
cat("\nTabela oficial salva em", file.path(table_folder, "normality_test_official.xlsx"), "\n")

# ----------------------------------------------------------
# 6. Q‑Q plot único monocromático
# ----------------------------------------------------------
qq_folder <- here("Results", compound, "MTT", "Figures")
dir.create(qq_folder, recursive = TRUE, showWarnings = FALSE)

concs <- levels(df$Concentration)
palette <- gray.colors(length(concs), start = 0.2, end = 0.8)

qq_all <- qqnorm(df$Viability, plot.it = FALSE)
teorico <- qq_all$x
observado <- qq_all$y

qq_df <- data.frame(
  teorico = teorico,
  observado = observado,
  Concentration = df$Concentration[order(df$Viability)]
)

tiff(file.path(qq_folder, "qqplot_viability_official.tiff"),
  width = 8, height = 6, units = "in", res = 300
)

plot(observado ~ teorico,
  data = qq_df, type = "n",
  main = paste("Q-Q Plot -", compound, "(Official dataset)"),
  xlab = "Theoretical Quantiles", ylab = "Sample Quantiles"
)

for (i in seq_along(concs)) {
  sub <- subset(qq_df, Concentration == concs[i])
  points(sub$teorico, sub$observado, col = palette[i], pch = 19, cex = 0.8)
}

qqline(df$Viability, col = "grey30", lwd = 2)

legend("topleft", legend = concs, col = palette, pch = 19, cex = 0.8)

dev.off()
cat("Q-Q plot oficial salvo em", file.path(qq_folder, "qqplot_viability_official.tiff"), "\n")
