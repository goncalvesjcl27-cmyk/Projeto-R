# ============================================================
# create_results_table.R
# Planilha Excel formatada com metadata + resultados + status + notas
# ============================================================

library(here)
library(dplyr)
library(openxlsx)

# ----------------------------------------------------------
# 1. Definir o composto (altere aqui manualmente)
# ----------------------------------------------------------
compound <- "Astaxanthin" # <-- mude aqui para o composto desejado

# ----------------------------------------------------------
# 2. Ler metadados
# ----------------------------------------------------------
metadata_file <- here("Config", "metadata.csv")
if (!file.exists(metadata_file)) stop("Arquivo Config/metadata.csv não encontrado.")
metadata <- read.csv(metadata_file, stringsAsFactors = FALSE)
m <- setNames(metadata$Value, metadata$Field)

m["Table Generated"] <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")

# ----------------------------------------------------------
# 3. Obter abreviação do composto
# ----------------------------------------------------------
dict_file <- here("Config", "compound_dictionary.csv")
if (file.exists(dict_file)) {
  dict <- read.csv(dict_file, stringsAsFactors = FALSE)
  match_idx <- which(tolower(dict$Full_Name) == tolower(compound))
  comp_abbr <- if (length(match_idx) == 1) dict$Short[match_idx] else toupper(substr(compound, 1, 4))
} else {
  comp_abbr <- toupper(substr(compound, 1, 4))
}

# ----------------------------------------------------------
# 4. Ler arquivo de status dos experimentos (opcional)
# ----------------------------------------------------------
status_file <- here("Config", "experiment_status.csv")
status_data <- NULL

if (file.exists(status_file)) {
  status_data <- read.csv(status_file, stringsAsFactors = FALSE)
  colnames(status_data) <- c("Experiment_ID", "Status", "Exclusion_Category")
  status_data$Experiment_ID <- trimws(status_data$Experiment_ID)
} else {
  message("Arquivo Config/experiment_status.csv não encontrado. Todos os experimentos serão considerados 'Included'.")
}

# ----------------------------------------------------------
# 5. Ler dados processados
# ----------------------------------------------------------
processed_path <- here("Data", "Processed", "Cell Viability", "MTT", compound)
processed_files <- list.files(processed_path, pattern = "_processed\\.csv$", full.names = TRUE)
if (length(processed_files) == 0) stop("Nenhum arquivo processado encontrado para ", compound)

all_processed <- lapply(processed_files, function(f) {
  df <- read.csv(f, stringsAsFactors = FALSE)
  if (!"Experiment_ID" %in% names(df)) {
    df$Experiment_ID <- paste0(df$Compound, "_", df$Date)
  }
  return(df)
}) |> bind_rows()

all_processed <- all_processed %>%
  mutate(
    Concentration = case_when(
      Treatment == "DMSO" ~ 0,
      Treatment == "Control" ~ NA_real_,
      TRUE ~ suppressWarnings(as.numeric(Treatment))
    )
  ) %>%
  filter(!is.na(Concentration)) %>%
  select(Experiment_ID, Concentration, Viability)

# ----------------------------------------------------------
# 6. Tabela de status baseada no arquivo experiment_status.csv
# ----------------------------------------------------------
all_ids <- unique(all_processed$Experiment_ID)

if (!is.null(status_data)) {
  experiment_status_table <- data.frame(
    Experiment_ID = all_ids,
    stringsAsFactors = FALSE
  ) %>%
    left_join(status_data, by = "Experiment_ID") %>%
    mutate(
      Status = ifelse(is.na(Status), "Included", Status),
      Exclusion_Category = ifelse(is.na(Exclusion_Category), "-", Exclusion_Category)
    )
} else {
  experiment_status_table <- data.frame(
    Experiment_ID = all_ids,
    Status = "Included",
    Exclusion_Category = "-",
    stringsAsFactors = FALSE
  )
}

# ----------------------------------------------------------
# 7. Tabela resumo por concentração
# ----------------------------------------------------------
results_table <- all_processed %>%
  group_by(Concentration) %>%
  summarise(
    Replicates = paste(sprintf("%.2f", Viability), collapse = ", "),
    Mean = mean(Viability, na.rm = TRUE),
    SD = sd(Viability, na.rm = TRUE),
    N = n(),
    SEM = SD / sqrt(N),
    .groups = "drop"
  ) %>%
  mutate(
    Mean = sprintf("%.2f", Mean),
    SD = sprintf("%.2f", SD),
    SEM = sprintf("%.2f", SEM),
    Concentration = factor(Concentration, levels = sort(unique(Concentration)))
  ) %>%
  arrange(Concentration) %>%
  select(Concentration, `Replicates (%)` = Replicates, `Mean (%)` = Mean, SD, SEM, N)

# ----------------------------------------------------------
# 8. Criar workbook e estilos
# ----------------------------------------------------------
wb <- createWorkbook()
addWorksheet(wb, "Results & Metadata")

title_style <- createStyle(
  fontSize = 16, fontName = "Calibri", textDecoration = "bold",
  halign = "center", valign = "center"
)
label_style <- createStyle(
  fontSize = 11, fontName = "Calibri", textDecoration = "bold",
  halign = "left", valign = "center"
)
value_style <- createStyle(fontSize = 11, fontName = "Calibri", halign = "left", valign = "center")
table_header_style <- createStyle(
  fontSize = 11, fontName = "Calibri", textDecoration = "bold",
  fgFill = "#DCE6F1", border = "Bottom", borderColour = "black",
  halign = "center", valign = "center"
)
table_data_style <- createStyle(
  fontSize = 11, fontName = "Calibri",
  border = "TopBottom", borderColour = "grey80",
  halign = "center", valign = "center"
)
note_label_style <- createStyle(
  fontSize = 11, fontName = "Calibri", textDecoration = "bold",
  halign = "left", valign = "top"
)
note_box_style <- createStyle(
  fontSize = 11, fontName = "Calibri",
  border = "TopBottomLeftRight", borderColour = "black",
  valign = "top", wrapText = TRUE
)

# ----------------------------------------------------------
# 9. Preencher a planilha
# ----------------------------------------------------------

# Título
writeData(wb, "Results & Metadata", "Cell Viability", startRow = 1, startCol = 1)
mergeCells(wb, "Results & Metadata", cols = 1:6, rows = 1)
addStyle(wb, "Results & Metadata", title_style, rows = 1, cols = 1:6, gridExpand = TRUE)
setRowHeights(wb, "Results & Metadata", rows = 1, heights = 30)

# Função auxiliar
write_meta <- function(sheet, row, col_label, label, value, merge_cols = 1) {
  writeData(wb, sheet, label, startRow = row, startCol = col_label)
  addStyle(wb, sheet, label_style, rows = row, cols = col_label)
  writeData(wb, sheet, value, startRow = row, startCol = col_label + 1)
  addStyle(wb, sheet, value_style, rows = row, cols = col_label + 1)
  if (merge_cols > 1) {
    mergeCells(wb, sheet, cols = (col_label + 1):(col_label + merge_cols), rows = row)
  }
}

# Linha 3
write_meta("Results & Metadata", 3, 1, "Cell Line:", m["Cell Line"])
write_meta("Results & Metadata", 3, 3, "Culture Medium:", m["Culture Medium"])
write_meta("Results & Metadata", 3, 5, "Cell Density:", m["Cell Density"])

# Linha 4
write_meta("Results & Metadata", 4, 1, "Plate Type:", m["Plate Type"])
write_meta("Results & Metadata", 4, 3, "Assay:", m["Assay"])
write_meta("Results & Metadata", 4, 5, "Compound:", compound)

# Linha 5
write_meta("Results & Metadata", 5, 1, "Vehicle:", m["Vehicle"])
write_meta("Results & Metadata", 5, 3, "Incubation Time:", m["Incubation Time"])
write_meta("Results & Metadata", 5, 5, "Operator:", m["Operator"])

# Linha 6
write_meta("Results & Metadata", 6, 1, "Table Generated:", m["Table Generated"])
write_meta("Results & Metadata", 6, 3, "Script Version:", m["Script Version"])
write_meta("Results & Metadata", 6, 5, "", "")

setColWidths(wb, "Results & Metadata", cols = 1:6, widths = c(22, 28, 22, 28, 22, 28))

# --- Tabela de resultados ---
next_row <- 8
writeData(wb, "Results & Metadata", "Resultados por concentração", startRow = next_row, startCol = 1)
addStyle(wb, "Results & Metadata", label_style, rows = next_row, cols = 1)
mergeCells(wb, "Results & Metadata", cols = 1:6, rows = next_row)

tab_start <- next_row + 1
writeData(wb, "Results & Metadata", results_table, startRow = tab_start, rowNames = FALSE)

for (col in 1:ncol(results_table)) {
  addStyle(wb, "Results & Metadata", table_header_style, rows = tab_start, cols = col)
  if (nrow(results_table) > 0) {
    addStyle(wb, "Results & Metadata", table_data_style,
      rows = (tab_start + 1):(tab_start + nrow(results_table)), cols = col
    )
  }
}

# --- Tabela de status ---
status_row <- tab_start + nrow(results_table) + 2
writeData(wb, "Results & Metadata", "Status dos experimentos", startRow = status_row, startCol = 1)
addStyle(wb, "Results & Metadata", label_style, rows = status_row, cols = 1)
mergeCells(wb, "Results & Metadata", cols = 1:3, rows = status_row)

status_tab_start <- status_row + 1
writeData(wb, "Results & Metadata", experiment_status_table, startRow = status_tab_start, rowNames = FALSE)

for (col in 1:ncol(experiment_status_table)) {
  addStyle(wb, "Results & Metadata", table_header_style, rows = status_tab_start, cols = col)
  if (nrow(experiment_status_table) > 0) {
    addStyle(wb, "Results & Metadata", table_data_style,
      rows = (status_tab_start + 1):(status_tab_start + nrow(experiment_status_table)), cols = col
    )
  }
}

# --- Caixa de notas ---
note_row <- status_tab_start + nrow(experiment_status_table) + 2
writeData(wb, "Results & Metadata", "Notas:", startRow = note_row, startCol = 1)
addStyle(wb, "Results & Metadata", note_label_style, rows = note_row, cols = 1)

mergeCells(wb, "Results & Metadata", cols = 2:6, rows = note_row:(note_row + 3))
writeData(wb, "Results & Metadata", m["Notes"], startRow = note_row, startCol = 2)
addStyle(wb, "Results & Metadata", note_box_style, rows = note_row:(note_row + 3), cols = 2:6, gridExpand = TRUE)
setRowHeights(wb, "Results & Metadata", rows = note_row:(note_row + 3), heights = c(20, rep(25, 3)))

# ----------------------------------------------------------
# 10. Salvar com versão automática
# ----------------------------------------------------------
output_folder <- here("Results", compound, "MTT", "Tables")
dir.create(output_folder, recursive = TRUE, showWarnings = FALSE)

existing_files <- list.files(output_folder, pattern = paste0("^", comp_abbr, "_v\\d+_", m["Assay"], "\\.xlsx$"))
if (length(existing_files) == 0) {
  version <- 1
} else {
  versions <- as.numeric(gsub(paste0("^", comp_abbr, "_v(\\d+)_", m["Assay"], "\\.xlsx$"), "\\1", existing_files))
  version <- max(versions) + 1
}

file_name <- paste0(comp_abbr, "_v", version, "_", m["Assay"], ".xlsx")
output_file <- file.path(output_folder, file_name)
saveWorkbook(wb, output_file, overwrite = TRUE)
cat("Planilha salva em:", output_file, "\n")
