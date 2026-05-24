# ============================================================
# create_results_table.R
# Planilha Excel formatada com metadata + resultados + notas
# ============================================================

library(here)
library(dplyr)
library(openxlsx)

# 1. Escolha do composto
compound <- "perillaldehyde"

# 2. Ler metadados
metadata_file <- here("Config", "metadata.csv")
if (!file.exists(metadata_file)) stop("Arquivo de metadados não encontrado.")
metadata <- read.csv(metadata_file, stringsAsFactors = FALSE)
m <- setNames(metadata$Value, metadata$Field)
m["Table Generated"] <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

# 3. Ler lista de excluídos e filtrar pelo composto
excluded_file <- here("Config", "excluded_experiments.txt")
excluded_experiments <- character(0)
excluded_for_compound <- character(0)
if (file.exists(excluded_file)) {
  raw_lines <- readLines(excluded_file, warn = FALSE)
  clean_lines <- trimws(raw_lines)
  clean_lines <- clean_lines[clean_lines != "" & !grepl("^#", clean_lines)]
  if (length(clean_lines) > 0) {
    excluded_experiments <- tolower(clean_lines)
    prefix <- paste0(compound, "_")
    excluded_for_compound <- grep(paste0("^", prefix), excluded_experiments, value = TRUE)
  }
}

# 4. Ler processados e criar Concentration
processed_path <- here("Data", "Processed", "Cell Viability", "MTT", compound)
processed_files <- list.files(processed_path, pattern = "_processed\\.csv$", full.names = TRUE)
if (length(processed_files) == 0) stop("Nenhum processado encontrado para ", compound)

all_processed <- lapply(processed_files, function(f) {
  df <- read.csv(f, stringsAsFactors = FALSE)
  df$Experiment <- paste0(df$Compound, "_", df$Date)
  return(df)
}) |> bind_rows()

all_processed <- all_processed |>
  mutate(
    Concentration = case_when(
      Treatment == "DMSO"    ~ 0,
      Treatment == "Control" ~ NA_real_,
      TRUE                   ~ suppressWarnings(as.numeric(Treatment))
    )
  ) |>
  filter(!is.na(Concentration)) |>
  select(Experiment, Concentration, Viability)

# 5. Experimentos incluídos e excluídos (por composto)
all_experiments <- unique(all_processed$Experiment)
excluded_found <- intersect(all_experiments, excluded_for_compound)
included_experiments <- setdiff(all_experiments, excluded_found)

m["Excluded Replicates"] <- if (length(excluded_found) > 0) paste(excluded_found, collapse = "; ") else "None"
included_text <- if (length(included_experiments) > 0) paste(included_experiments, collapse = "; ") else "No experiments found"

# 6. Tabela resumo
results_table <- all_processed |>
  group_by(Concentration) |>
  summarise(
    Replicates = paste(sprintf("%.2f", Viability), collapse = ", "),
    Mean = mean(Viability, na.rm = TRUE),
    SD = sd(Viability, na.rm = TRUE),
    N = n(),
    SEM = SD / sqrt(N),
    .groups = "drop"
  ) |>
  mutate(
    Mean = sprintf("%.2f", Mean),
    SD   = sprintf("%.2f", SD),
    SEM  = sprintf("%.2f", SEM),
    Concentration = factor(Concentration, levels = sort(unique(Concentration)))
  ) |>
  arrange(Concentration) |>
  select(Concentration, `Replicates (%)` = Replicates, `Mean (%)` = Mean, SD, SEM, N)

# 7. Criar workbook e estilos (mesmo código)
wb <- createWorkbook()
addWorksheet(wb, "Results & Metadata")
# ... (estilos idênticos ao script anterior, apenas replicar)