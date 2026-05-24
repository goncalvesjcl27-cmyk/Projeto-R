# Development Journal
#### Run_mtt.R
---
## Propósito
Script mestre que orquestra o processamento completo de um ensaio MTT. Lê os dados brutos, padroniza os nomes das colunas, aplica as transformações (correção do branco, balanceamento de réplicas e normalização pelo controle) e gera dois arquivos de saída:
1. **Processado**: arquivo com as absorbâncias ajustadas (após subtração do branco) e a viabilidade normalizada pelo DMSO. Inclui também a coluna *Processed_At* com o timestamp do processamento.<br><br>
   
2. **Summary**: estatísticas descritivas por tratamento, contendo média, desvio padrão (SD) e erro padrão da média (SEM).  
   - O `Control` recebe Concentration = NA.  
   - O `DMSO` recebe Concentration = 0.  

## Dependências
- `here` (carregado pelo `.Rprofile`) – constrói caminhos seguros a partir da raiz do projeto.
- `dplyr` (carregado em `MTT_functions.R`) – manipulação dos dados.
- `Config/config_mtt.R` – constantes (rótulos e nomes de colunas).
- `Common/helpers.R` – funções utilitárias (`log_msg`, `read_csv2_file`, `write_csv_file`).
- `Functions/MTT_functions.R` – funções de processamento (`correct_blank`, `balance_groups`, `normalize_control`).

---

## Estrutura linha a linha

#### 1. Carregamento das dependências e configurações
```r
source(here::here("Config", "config_mtt.R"))
source(here::here("Common", "helpers.R"))
source(here::here("Functions", "MTT_functions.R"))
```
- Executa os arquivos que definem as constantes e funções necessárias para o pipeline. A ordem não é crítica, mas `config_mtt.R` é carregado primeiro por conter as definições de rótulos e sementes.


#### 2. Definição do experimento
```r
compound <- "perillyl_alcohol"
file_name <- "perillyl_alcohol_mtt_2026_05_08.csv"
```
- `compound`: nome do composto/condição experimental. Usado para construir os caminhos de entrada e saída.

- `file_name`: nome do arquivo CSV bruto localizado em Data/Raw/Cell Viability/MTT/`compound`/. <br>
  **Essas duas variáveis são as únicas que precisam ser alteradas para processar um novo experimento**.<br><br>

#### 3. Leitura dos dados brutos
```r
input_path <- here::here("Data", "Raw", "Cell Viability", "MTT", compound, file_name)
df <- read_csv2_file(input_path)
```
- `input_path`: caminho absoluto para o arquivo bruto, construído com here().<br><br>

- `read_csv2_file`: função definida em helpers.R que lê arquivos CSV com separador ponto‑e‑vírgula e registra a ação via log_msg. Se o arquivo usasse vírgula como separador, seria usada read_csv_file.

#### 4. Padronização dos nomes das colunas e limpeza
```r
df <- df |>
  rename(
    date      = Date,
    compound  = Compound,
    treatment = Treatment,
    replicate = Replicate,
    od        = OD
  ) |>
  mutate(treatment = trimws(as.character(treatment)))
rename(...)
``` 
- Converte os nomes originais (em maiúsculas) para minúsculas, padronizando a nomenclatura internamente. Isso evita erros caso arquivos futuros tenham pequenas variações de capitalização.

- `trimws(as.character(treatment))`: Remove espaços extras ao redor dos nomes dos tratamentos e garante que a coluna seja do tipo caractere (não fator). Essa limpeza é essencial para que as etapas seguintes (ordenação, criação da Concentration) funcionem sem gerar NA.

#### 5. Pipeline de processamento
```r
df <- df |>
  rename(Treatment = treatment, OD = od) |>
  correct_blank() |>
  balance_groups() |>
  normalize_control() |>
  rename(treatment = Treatment, od = OD) |>
  mutate(across(c(OD_corrected, Viability), ~ round(.x, 3)))
  ```
- As funções do MTT esperam as colunas Treatment e OD; por isso renomeamos temporariamente treatment/od para esses nomes.<br><br>

- `correct_blank()`: subtrai a média do branco, cria OD_corrected e zera valores negativos.<br><br>

- `balance_groups() (v2.0.0)`: reduz todos os grupos ao mesmo número de réplicas (exceto o branco, que é removido posteriormente).<br><br>

- `normalize_control()`: calcula a viabilidade percentual em relação ao controle (DMSO) e remove os poços do branco.<br><br>

- Após o processamento, as colunas voltam para os nomes minúsculos (treatment, od).<br><br>

- `mutate(across(...))`: arredonda OD_corrected e Viability para 3 casas decimais.

#### 6. Ordenação sem fator
```r
df <- df |>
  mutate(
    sort_key = case_when(
      treatment == "Control" ~ 0,
      treatment == "DMSO" ~ 1,
      TRUE ~ suppressWarnings(as.numeric(treatment))
    ),
    sort_key = ifelse(is.na(sort_key),
      10000 + match(treatment, sort(unique(treatment[!treatment %in% c("Control", "DMSO")]))),
      sort_key
    )
  ) |>
  arrange(sort_key) |>
  select(-sort_key)
  ```
- Cria uma coluna auxiliar numérica `(sort_key)` que define a ordem desejada:
  - Control = 0, DMSO = 1. 
  - Para os demais, tenta converter o nome para número (ex.: "50" → 50). Se a conversão for bem‑sucedida, o valor numérico serve como chave de ordenação.
  - Se a conversão falhar (valor NA), atribui um valor grande (10000) mais a posição alfabética do tratamento dentro da lista de nomes não numéricos. Isso garante que tratamentos com nome textual apareçam após os numéricos e em ordem alfabética.<BR><BR>

- `arrange(sort_key)`: ordena o dataframe por essa chave.<BR><BR>
- `select(-sort_key)`: remove a coluna auxiliar. Esse método nunca modifica a coluna treatment, evitando que valores virem NA por causa de fatores mal definidos.<BR><BR>

#### 7. Preparação do arquivo processado
```r
df_processed <- df |>
  rename(
    Date      = date,
    Compound  = compound,
    Treatment = treatment,
    Replicate = replicate,
    OD        = od
  ) |>
  mutate(Processed_At = format(Sys.time(), "%Y-%m-%d %H:%M:%S")) |>
  select(Date, Compound, Treatment, Replicate, OD, OD_corrected, Viability, Processed_At)
  ```
- Restaura os nomes originais (maiúsculos) para o arquivo de saída.<br><br>
- Adiciona a coluna `Processed_At` com a data e hora atuais, registrando o momento exato do processamento.<br><br>
- Seleciona e ordena as colunas finais: o arquivo processado não inclui SD nem SEM (esses valores aparecem apenas no summary).<br><br>

#### 8. Salvamento do arquivo processado
```r
output_folder <- here::here("Data", "Processed", "Cell Viability", "MTT", compound)
output_name <- sub("\\.csv$", "_processed.csv", file_name)
write_csv_file(df_processed, output_folder, output_name)
```
- `output_folder`: caminho que espelha a estrutura de Data/Raw, mas dentro de Data/Processed.<br><br>

- `output_name`: substitui a extensão .csv por _processed.csv.<br><br>

- `write_csv_file`: função de helpers.R que cria a pasta (se necessário) e salva o CSV, registrando a ação com log_msg.<br><br>

#### 9. Criação do summary
```r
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
  select(Date, Compound, Concentration, Mean_Viability, SD, SEM)
  ```

- `exp_date`: extrai a data do experimento (primeira linha do processado).<br><br>

- `treatment_order`: obtém a ordem única dos tratamentos a partir do dataframe processado, que já está corretamente ordenado.<br><br>

- `group_by(Treatment) %>% summarise(...)`: calcula as médias, desvio padrão e erro padrão da viabilidade para cada tratamento.<br><br>

- `mutate(...)`: adiciona Date, Compound e a coluna Concentration:
  - DMSO → 0
  - Control → NA
  - Demais tratamentos → conversão para número (se possível).<br><br>

- `factor(Treatment, levels = treatment_order)`: transforma Treatment em fator com os níveis na ordem exata do processado, garantindo que Control e DMSO apareçam primeiro.<br><br>

- `arrange(Treatment)`: ordena o summary por esses níveis.<br><br>

- `mutate(Treatment = as.character(Treatment))`: converte novamente para caractere, evitando comportamentos inesperados de fatores.<br><br>

- `select(...)`: mantém apenas as colunas Date, Compound, Concentration, Mean_Viability, SD, SEM.<br><br>

#### 10.  Salvamento do summary
```r
combined_folder <- here::here("Data", "Combined", "Cell Viability", "MTT", compound)
summary_name <- sub("\\.csv$", "_summary.csv", file_name)
write_csv_file(df_summary, combined_folder, summary_name)
```
- Salva o resumo na pasta Data/Combined/Cell Viability/MTT/`compound`/.<br><br>
- O nome do arquivo segue o padrão <nome_original>_summary.csv.<br><br>

#### 11. Mensagem final e pré‑visualização
```r
log_msg("Processing complete!")
cat("\n--- Processed data (first rows) ---\n")
print(head(df_processed))
cat("\n--- Summary ---\n")
print(df_summary)
```
- Registra o término do processamento com timestamp. <br><br>

- Exibe as primeiras linhas dos dois dataframes para inspeção rápida no console. <br><br>
---
# Resumo visual
```
run_mtt.R
├── Carrega config, helpers, funções MTT
├── Lê CSV com read_csv2_file()
├── Padroniza nomes das colunas e limpa Treatment
├── Pipeline:
│   ├── correct_blank()
│   ├── balance_groups()
│   └── normalize_control()
├── Arredonda valores (3 casas)
├── Ordena (Control, DMSO, numéricos) sem fator
├── Prepara e salva processado (com Processed_At)
├── Cria summary (com Concentration, SD, SEM)
├── Salva summary em Data/Combined/...
└── Exibe previews
```
----
# Observações importantes
- O separador padrão dos arquivos de entrada é ponto‑e‑vírgula `read_csv2_file`. Se o arquivo usar vírgula, basta trocar por `read_csv_file`.

- O branco é removido na etapa de normalização e não aparece nos arquivos de saída.

- O balanceamento usa a versão 2.0.0: todos os grupos (exceto o branco) ficam com o mesmo número de réplicas.

- A coluna Concentration no summary é construída sob medida para plotagem de curvas dose‑resposta.
