# ============================================================
# plot_mtt_experiments.R
# Plota gráficos dose-resposta por composto
# Gráfico 1: linhas individuais por experimento (usa _summary.csv)
# Gráfico 2: barras + pontos individuais + SEM (usa _processed.csv)
# ============================================================

library(here)
library(ggplot2)
library(dplyr)

# Pasta de figuras raiz
results_root <- here::here("Results")

# Exclusão de experimentos da média (com comentários #)
excluded_file <- here::here("Config", "excluded_experiments.txt")
excluded_experiments <- character(0)
if (file.exists(excluded_file)) {
  raw_lines <- readLines(excluded_file, warn = FALSE)
  clean_lines <- trimws(raw_lines)
  clean_lines <- clean_lines[clean_lines != "" & !grepl("^#", clean_lines)]
  if (length(clean_lines) > 0) {
    excluded_experiments <- tolower(clean_lines)
    cat("Experimentos excluídos da média:", paste(excluded_experiments, collapse = ", "), "\n")
  }
}

# Listar compostos
combined_root <- here::here("Data", "Combined", "Cell Viability", "MTT")
compounds <- list.dirs(combined_root, full.names = FALSE, recursive = FALSE)

if (length(compounds) == 0) stop("Nenhum composto encontrado.")

cat("Compostos encontrados:", paste(compounds, collapse = ", "), "\n\n")

for (comp in compounds) {
  cat("--- Processando composto:", comp, "---\n")

  # Pasta de figuras do composto
  comp_fig_folder <- file.path(results_root, comp, "Figures")
  if (!dir.exists(comp_fig_folder)) dir.create(comp_fig_folder, recursive = TRUE)

  # ----------------------------------------------------------
  # Gráfico 1: Todos os experimentos (linhas)
  # ----------------------------------------------------------
  comp_combined_path <- file.path(combined_root, comp)
  summary_files <- list.files(comp_combined_path, pattern = "_summary\\.csv$", full.names = TRUE)

  if (length(summary_files) > 0) {
    summary_data <- lapply(summary_files, function(f) {
      df <- read.csv(f, stringsAsFactors = FALSE)
      # Fallback para arquivos antigos sem Experiment_ID
      if (!"Experiment_ID" %in% names(df)) {
        df$Experiment_ID <- paste0(df$Compound, "_", df$Date)
      }
      return(df)
    }) %>% bind_rows()

    plot_summary <- summary_data %>%
      filter(!is.na(Concentration)) %>%
      mutate(Concentration = as.numeric(Concentration))

    # Ordenar os IDs pela ordem de aparição (ou alfabética)
    plot_summary$Experiment_ID <- factor(plot_summary$Experiment_ID,
      levels = unique(plot_summary$Experiment_ID)
    )

    p1 <- ggplot(
      plot_summary,
      aes(
        x = Concentration, y = Mean_Viability,
        color = Experiment_ID, group = Experiment_ID
      )
    ) +
      geom_line(linewidth = 1.2) +
      geom_point(size = 4) +
      scale_x_continuous(
        limits = c(0, max(plot_summary$Concentration, na.rm = TRUE) * 1.05),
        breaks = sort(unique(plot_summary$Concentration))
      ) +
      scale_y_continuous(limits = c(0, NA)) +
      labs(
        title = paste("MTT Assay -", comp, "- Todos os experimentos"),
        subtitle = "Independent experiments",
        x = "Concentration (µM)",
        y = "Cell viability (%)",
        color = "Experiment ID"
      ) +
      theme_minimal(base_size = 14) +
      theme(
        plot.title = element_text(face = "bold", hjust = 0.5, size = 18),
        plot.subtitle = element_text(hjust = 0.5, size = 12),
        axis.title = element_text(face = "bold"),
        legend.title = element_text(face = "bold"),
        panel.grid.minor = element_blank(),
        panel.grid.major = element_line(linewidth = 0.2)
      )

    ggsave(file.path(comp_fig_folder, paste0(comp, "_all_experiments.tiff")),
      plot = p1, width = 8, height = 6, dpi = 300
    )
    cat("  Gráfico 1 salvo.\n")
  }

  # ----------------------------------------------------------
  # Gráfico 2: Barras + pontos + SEM (processados)
  # ----------------------------------------------------------
  comp_processed_path <- here::here("Data", "Processed", "Cell Viability", "MTT", comp)
  processed_files <- list.files(comp_processed_path,
    pattern = "_processed\\.csv$", full.names = TRUE
  )

  if (length(processed_files) > 0) {
    all_processed <- lapply(processed_files, function(f) {
      df <- read.csv(f, stringsAsFactors = FALSE)
      if (!"Experiment_ID" %in% names(df)) {
        df$Experiment_ID <- paste0(df$Compound, "_", df$Date)
      }
      return(df)
    }) %>% bind_rows()

    # Criar Concentration e filtrar
    all_processed <- all_processed %>%
      mutate(
        Concentration = case_when(
          Treatment == "DMSO" ~ 0,
          Treatment == "Control" ~ NA_real_,
          TRUE ~ suppressWarnings(as.numeric(Treatment))
        )
      ) %>%
      filter(!is.na(Concentration))

    # Excluir experimentos (comparação case insensitive)
    plot_individuals <- all_processed %>%
      filter(!tolower(Experiment_ID) %in% excluded_experiments)

    # Média e SEM
    mean_stats <- plot_individuals %>%
      group_by(Concentration) %>%
      summarise(
        Mean = mean(Viability, na.rm = TRUE),
        SEM = sd(Viability, na.rm = TRUE) / sqrt(n()),
        .groups = "drop"
      ) %>%
      mutate(Concentration = factor(Concentration,
        levels = sort(unique(Concentration))
      ))

    p2 <- ggplot() +
      geom_jitter(
        data = plot_individuals,
        aes(
          x = factor(Concentration, levels = sort(unique(Concentration))),
          y = Viability
        ),
        width = 0.1, alpha = 0.6, color = "grey50", size = 3
      ) +
      geom_col(
        data = mean_stats,
        aes(x = Concentration, y = Mean),
        fill = "#b4467d", alpha = 0.5, width = 0.7
      ) +
      geom_errorbar(
        data = mean_stats,
        aes(x = Concentration, ymin = Mean - SEM, ymax = Mean + SEM),
        width = 0.2, color = "#8346b4"
      ) +
      scale_y_continuous(limits = c(0, NA)) +
      labs(
        title = paste("MTT Assay -", comp, "- Média dos experimentos"),
        subtitle = "Mean ± SEM (points = individual replicates)",
        x = "Concentration (µM)",
        y = "Cell viability (%)"
      ) +
      theme_minimal(base_size = 14) +
      theme(
        plot.title = element_text(face = "bold", hjust = 0.5, size = 18),
        plot.subtitle = element_text(hjust = 0.5, size = 12),
        axis.title = element_text(face = "bold"),
        legend.title = element_text(face = "bold"),
        panel.grid.minor = element_blank(),
        panel.grid.major = element_line(linewidth = 0.2)
      )

    ggsave(file.path(comp_fig_folder, paste0(comp, "_mean_experiments.tiff")),
      plot = p2, width = 8, height = 6, dpi = 300
    )
    cat("  Gráfico 2 salvo.\n\n")
  }
}

cat("Todos os gráficos foram gerados.\n")
