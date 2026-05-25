# ============================================================
# run_mtt.R - MTT data processing pipeline
# ============================================================

source(here::here("Config", "config_mtt.R"))
source(here::here("Common", "helpers.R"))
source(here::here("Functions", "MTT_functions.R"))

# 2. Definir o arquivo (o composto será extraído automaticamente)
file_name <- "perillic_acid_mtt_2026_05_08.csv"
compound <- sub("_mtt.*", "", file_name) # extrai nome do composto

# 3. Ler dados brutos
input_path <- here::here("Data", "Raw", "Cell Viability", "MTT", compound, file_name) # nolint
df <- read_csv2_file(input_path)

# 3.1 Experiment_ID automático
metadata_file <- here::here("Config", "metadata.csv")
if (!file.exists(metadata_file)) stop("Arquivo Config/metadata.csv não encontrado.") # nolint
metadata <- read.csv(metadata_file, stringsAsFactors = FALSE)
m <- setNames(metadata$Value, metadata$Field)

exp_date <- unique(df$Date)[1]
exp_date_id <- gsub("-", "", exp_date)

compound_name <- compound

dict_file <- here::here("Config", "compound_dictionary.csv")
if (file.exists(dict_file)) {
  dict <- read.csv(dict_file, stringsAsFactors = FALSE)
  clean_text <- function(x) trimws(tolower(gsub("[^\x20-\x7E]", "", x)))
  compound_clean <- clean_text(compound_name)
  full_names_clean <- clean_text(dict$Full_Name)
  match_idx <- which(full_names_clean == compound_clean)
  comp_abbr <- if (length(match_idx) == 1) dict$Short[match_idx] else toupper(substr(compound_name, 1, 4)) # nolint
} else {
  comp_abbr <- toupper(substr(compound_name, 1, 4))
}

cell_line <- m["Cell Line"]
time <- gsub(" ", "", m["Incubation Time"])
assay <- m["Assay"]
experiment_id <- paste(comp_abbr, cell_line, time, exp_date_id, assay, sep = "_") # nolint
df$Experiment_ID <- experiment_id

# 4. Padronizar nomes
df <- df |>
  rename(
    date = Date, compound = Compound, treatment = Treatment,
    replicate = Replicate, od = OD, Experiment_ID = Experiment_ID
  ) |>
  mutate(treatment = trimws(as.character(treatment)))

# 5. Pipeline
df <- df |>
  rename(Treatment = treatment, OD = od) |>
  correct_blank() |>
  balance_groups() |>
  normalize_control() |>
  rename(treatment = Treatment, od = OD) |>
  mutate(across(c(OD_corrected, Viability), ~ round(.x, 3)))

# 6. Ordenação
df <- df |>
  mutate(
    sort_key = case_when(
      treatment == "Control" ~ 0,
      treatment == "DMSO" ~ 1,
      TRUE ~ suppressWarnings(as.numeric(treatment))
    ),
    sort_key = ifelse(is.na(sort_key),
      10000 + match(treatment, sort(unique(treatment[!treatment %in% c("Control", "DMSO")]))), # nolint
      sort_key
    )
  ) |>
  arrange(sort_key) |>
  select(-sort_key)

# 7. Preparar processado
df_processed <- df |>
  rename(
    Date = date, Compound = compound, Treatment = treatment,
    Replicate = replicate, OD = od
  ) |>
  mutate(Processed_At = format(Sys.time(), "%Y-%m-%d %H:%M:%S")) |>
  select(Date, Compound, Treatment, Replicate, OD, OD_corrected, Viability, Processed_At, Experiment_ID) # nolint

# 8. Salvar processado
output_folder <- here::here("Data", "Processed", "Cell Viability", "MTT", compound) # nolint
output_name <- paste0(experiment_id, "_processed.csv")
write_csv_file(df_processed, output_folder, output_name)

# 9. Criar summary
exp_date <- unique(df_processed$Date)[1]
treatment_order <- unique(df_processed$Treatment)

df_summary <- df_processed |>
  group_by(Treatment) |>
  summarise(
    Mean_OD = round(mean(OD, na.rm = TRUE), 3),
    Mean_OD_corrected = round(mean(OD_corrected, na.rm = TRUE), 3),
    Mean_Viability = round(mean(Viability, na.rm = TRUE), 3),
    SD = round(sd(Viability, na.rm = TRUE), 3),
    SEM = round(SD / sqrt(n()), 3),
    Experiment_ID = first(Experiment_ID),
    .groups = "drop"
  ) |>
  mutate(
    Date = exp_date,
    Compound = compound,
    Concentration = case_when(
      Treatment == "DMSO" ~ 0,
      Treatment == "Control" ~ NA_real_,
      TRUE ~ suppressWarnings(as.numeric(Treatment))
    ),
    Treatment = factor(Treatment, levels = treatment_order)
  ) |>
  arrange(Treatment) |>
  mutate(Treatment = as.character(Treatment)) |>
  select(Date, Compound, Concentration, Mean_Viability, SD, SEM, Experiment_ID)

# 10. Salvar summary
combined_folder <- here::here("Data", "Combined", "Cell Viability", "MTT", compound) # nolint
summary_name <- paste0(experiment_id, "_summary.csv")
write_csv_file(df_summary, combined_folder, summary_name)

# 11. Final
log_msg("Processing complete!")
cat("\n--- Processed (head) ---\n")
print(head(df_processed))
cat("\n--- Summary ---\n")
print(df_summary)
