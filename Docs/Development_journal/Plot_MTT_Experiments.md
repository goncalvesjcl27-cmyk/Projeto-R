# Development Journal
#### Plot_MTT_Experiments.R
---
## Propósito
Script que gera automaticamente dois gráficos de dose‑resposta para **todos os compostos** que possuem dados processados (Data/Combined/Cell Viability/MTT/).  
Para cada composto são criados:
1. **Gráfico de linhas** – uma linha colorida por experimento independente (usa os arquivos _summary.csv).
2. **Gráfico de barras** – barras representando a média ± SEM entre todos os experimentos (excluindo os listados em Config/excluded_experiments.txt), com pontos individuais das réplicas (lidos dos arquivos _processed.csv).

Os gráficos são salvos automaticamente em `Results/<composto>/Figures/`.

## Dependências
- `here` – constrói caminhos seguros a partir da raiz do projeto.
- `ggplot2` – criação dos gráficos.
- `dplyr` – manipulação dos dados (filtros, sumários).

---

## Estrutura do script

### 1. Configuração inicial
```r
library(here)
library(ggplot2)
library(dplyr)

results_root <- here::here("Results")
```
- `library()`: Carrega os pacotes necessários.<br><Br>
- `results_root`: define a pasta raiz onde os gráficos serão salvos.

### 2. Leitura da lista de experimentos excluídos (opcional)
```r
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
```

####  O que faz?
Carrega uma lista de identificadores de experimentos (Composto_Data, *ex.: astaxanthin_2026-04-29*) que devem ser removidos apenas do cálculo da média (Gráfico 2). O arquivo texto pode conter comentários (linhas iniciadas por #) e linhas em branco.

#### Estrutura linha a linha
- `excluded_file <- here::here("Config", "excluded_experiments.txt")`: caminho absoluto do arquivo de exclusão.<br><br>

- `excluded_experiments <- character(0)`: vetor vazio como padrão (caso o arquivo não exista).<br><br>

- `if (file.exists(excluded_file)) { ... }`: só processa se o arquivo existir.<br><br>

- `readLines(excluded_file, warn = FALSE)`: lê todas as linhas do arquivo.<br><br>

- `trimws(raw_lines)`: remove espaços em branco no início e no fim de cada linha.<br><br>


- `clean_lines[clean_lines != "" & !grepl("^#", clean_lines)]`: elimina linhas vazias e comentários (começam com #).<br><br>


- `tolower(clean_lines)`: converte para minúsculas para tornar a comparação insensível a maiúsculas/minúsculas.<br><br>


- `cat(...)`: exibe no console quais experimentos serão excluídos.

### 3. Identificação dos compostos
```r
combined_root <- here::here("Data", "Combined", "Cell Viability", "MTT")
compounds <- list.dirs(combined_root, full.names = FALSE, recursive = FALSE)

if (length(compounds) == 0) stop("Nenhum composto encontrado.")

cat("Compostos encontrados:", paste(compounds, collapse = ", "), "\n\n")
```
- `combined_root`: pasta que contém as subpastas de cada composto.<br><br>

- `list.dirs(..., recursive = FALSE)`: lista apenas os nomes das subpastas imediatas (cada uma corresponde a um composto).<br><br>

- `stop(...)`: interrompe a execução se não houver nenhum composto.<br><br>

- `cat(...)`: informa quais compostos foram encontrados.

### 4. Loop principal – para cada composto
```r
for (comp in compounds) {
  cat("--- Processando composto:", comp, "---\n")

  comp_fig_folder <- file.path(results_root, comp, "Figures")
  if (!dir.exists(comp_fig_folder)) dir.create(comp_fig_folder, recursive = TRUE)
  ```
#### O que faz?
Inicia o loop que processa um composto por vez.

#### Estrutura linha a linha
- `comp_fig_folder`: define a pasta Results/<composto>/Figures/.<br><br>

- `if (!dir.exists(...)) dir.create(...)`: cria a pasta se ela ainda não existir.<br>

## Gráfico 1 - Todas as replicatas biológicas
### 1. Leitura dos dados
```r
comp_combined_path <- file.path(combined_root, comp)
summary_files <- list.files(comp_combined_path, pattern = "_summary\\.csv$", full.names = TRUE)

if (length(summary_files) > 0) {
  summary_data <- lapply(summary_files, function(f) {
    df <- read.csv(f, stringsAsFactors = FALSE)
    df$Experiment <- paste0(df$Compound, "_", df$Date)
    return(df)
  }) |> bind_rows()
```

- `comp_combined_path`: caminho para a pasta Data/Combined/.../<composto>/.<br><br>

- `list.files(..., pattern = "_summary\\.csv$")`: lista todos os arquivos de sumário do composto.<br><br>

- `lapply(...)`: lê cada arquivo, adiciona a coluna Experiment (identificador único do experimento).<br><br>

- `bind_rows()`: junta todos os arquivos em um único data.frame.

### 2. Filtragem e ordenação
```r
  plot_summary <- summary_data |>
    filter(!is.na(Concentration)) |>
    mutate(Concentration = as.numeric(Concentration))

  plot_summary$Experiment <- factor(plot_summary$Experiment,
                                    levels = unique(plot_summary$Experiment))
``` 
- Remove as linhas do Control (onde Concentration é NA).

- Garante que Concentration seja numérica.

- Transforma Experiment em fator ordenado pela ordem de aparição nos dados, para manter a legenda consistente.

### 3. Criação do gráfico
```r
  p1 <- ggplot(plot_summary,
               aes(x = Concentration, y = Mean_Viability,
                   color = Experiment, group = Experiment)) +
    geom_line(linewidth = 1.2) +
    geom_point(size = 4) +
    scale_x_continuous(
      limits = c(0, max(plot_summary$Concentration, na.rm = TRUE) * 1.05),
      breaks = sort(unique(plot_summary$Concentration))
    ) +
    scale_y_continuous(limits = c(0, NA)) +
    labs(...) +
    theme_minimal(base_size = 14) + ...
```

- `geom_line`: conecta os pontos do mesmo experimento.<br><br>

- `geom_point`: destaca cada observação.<br><br>

- `scale_x_continuous`: ajusta o eixo X de 0 até a maior concentração + 5%, com marcas exatamente nas concentrações testadas.<br><br>

- `scale_y_continuous`: eixo Y começa em 0 e vai até o máximo necessário.<br><br>

- `labs`: título inclui o nome do composto.<br><br>

- `theme_minimal com personalizações`: títulos em negrito e centralizados, grade minimalista.

### 4. Salvamento
```r
  ggsave(file.path(comp_fig_folder, paste0(comp, "_all_experiments.tiff")),
         plot = p1, width = 8, height = 6, dpi = 300)
```
- Salva como TIFF de alta resolução na pasta do composto.<br>

## Gráfico 2 – Média com pontos individuais e SEM
### 1. Leitura dos dados processados
```r
  comp_processed_path <- here::here("Data", "Processed", "Cell Viability", "MTT", comp)
  processed_files <- list.files(comp_processed_path, pattern = "_processed\\.csv$", full.names = TRUE)

  if (length(processed_files) > 0) {
    all_processed <- lapply(processed_files, function(f) {
      df <- read.csv(f, stringsAsFactors = FALSE)
      df$Experiment <- paste0(df$Compound, "_", df$Date)
      return(df)
    }) |> bind_rows()
```
- Lê todos os arquivos _processed.csv do composto. <br><br>
- Cria a coluna Experiment como identificador. <br><br>
- Criação da coluna Concentration e filtro

```r
    all_processed <- all_processed |>
      mutate(
        Concentration = case_when(
          Treatment == "DMSO"    ~ 0,
          Treatment == "Control" ~ NA_real_,
          TRUE                   ~ suppressWarnings(as.numeric(Treatment))
        )
      ) |>
      filter(!is.na(Concentration))
```
- Atribui concentração 0 ao DMSO, NA ao Control e converte os demais tratamentos para número.<br><br>

- Remove o Control (que fica NA).<br>

### 2. Exclusão dos experimentos indesejados
```r
    plot_individuals <- all_processed |>
      filter(!tolower(Experiment) %in% excluded_experiments)
```
- Remove as linhas cujo experimento está na lista de exclusão. A comparação é case‑insensitive.

### 3. Cálculo da média e SEM
```r
    mean_stats <- plot_individuals |>
      group_by(Concentration) |>
      summarise(
        Mean = mean(Viability, na.rm = TRUE),
        SEM  = sd(Viability, na.rm = TRUE) / sqrt(n()),
        .groups = "drop"
      ) |>
      mutate(Concentration = factor(Concentration,
                                    levels = sort(unique(Concentration))))
```
- Agrupa por concentração.<br><br>
- Calcula a média e o erro padrão da média (SEM) da coluna Viability.<br><br>
- Converte Concentration para fator ordenado numericamente, para que as barras fiquem na ordem correta.<br>

### 4. Criação do gráfico
```r
    p2 <- ggplot() +
      geom_jitter(
        data = plot_individuals,
        aes(x = factor(Concentration, levels = sort(unique(Concentration))),
            y = Viability),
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
      labs(...) +
      theme_minimal(base_size = 14) + ...
```
- `geom_jitter`: plota cada réplica como um ponto semi‑transparente, com leve espalhamento horizontal para evitar sobreposição.<br><br>

- `geom_col`: barras da média, com cor roxa e transparência.<br><br>

- `geom_errorbar`: barras de erro representando ± SEM.<br><br>

- `scale_y_continuous`: eixo Y a partir de zero.<br><br>

- Temas e títulos seguem o mesmo padrão do Gráfico 1, mas sem legenda de cores.

### 5. Salvamento
```r
    ggsave(file.path(comp_fig_folder, paste0(comp, "_mean_experiments.tiff")),
           plot = p2, width = 8, height = 6, dpi = 300)
```
- Salva o gráfico de barras na mesma pasta do composto.
----
# Resumo visual
```
Plot_MTT_Experiments.R
├── Carrega bibliotecas (here, ggplot2, dplyr)
├── Lê arquivo de exclusão de experimentos (Config/excluded_experiments.txt)
├── Lista os compostos em Data/Combined/Cell Viability/MTT/
└── Para cada composto:
    ├── Cria pasta Results/<composto>/Figures/
    ├── Gráfico 1 (linhas):
    │   ├── Lê _summary.csv do composto
    │   ├── Filtra e ordena
    │   ├── Plota linhas + pontos por experimento
    │   └── Salva <composto>_all_experiments.tiff
    └── Gráfico 2 (barras):
        ├── Lê _processed.csv do composto
        ├── Cria coluna Concentration (DMSO=0)
        ├── Exclui experimentos indesejados
        ├── Calcula média ± SEM por concentração
        ├── Plota barras + pontos individuais + erro
        └── Salva <composto>_mean_experiments.tiff
```