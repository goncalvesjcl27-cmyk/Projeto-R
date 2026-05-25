# Development Journal
#### run_mtt.R (v3.0.0)
---
## Propósito
Script mestre que processa um ensaio MTT a partir do arquivo bruto.  
Ele automaticamente:
- Extrai o nome do composto a partir do nome do arquivo.
- Gera um identificador único do experimento (`Experiment_ID`) no formato [COMPOUND]_ [CELLLINE]_ [TIME]_ [DATE]_ [ASSAY], utilizando o dicionário de compostos e os metadados fixos.
- Aplica as transformações (correção do branco, balanceamento de réplicas, normalização pelo controle).
- Gera dois arquivos de saída nomeados com o `Experiment_ID`:
  1. `[ID]_processed.csv` – réplicas individuais com timestamp.
  2. `[ID]_summary.csv` – estatísticas descritivas por concentração (média, SD, SEM, `Concentration`).

## Dependências
- `here` – caminhos seguros.
- `dplyr` – manipulação de dados.
- `Config/config_mtt.R` – constantes (rótulos e colunas).
- `Common/helpers.R` – funções utilitárias (`log_msg`, `read_csv2_file`, `write_csv_file`).
- `Functions/MTT_functions.R` – funções de processamento (`correct_blank`, `balance_groups`, `normalize_control`).
- `Config/metadata.csv` – campos fixos: `Cell Line`, `Incubation Time`, `Assay`.
- `Config/compound_dictionary.csv` – mapeamento `Full_Name` → `Short` (abreviação).

---

## Estrutura linha a linha

### 1. Carregamento das dependências
```r
source(here::here("Config", "config_mtt.R"))
source(here::here("Common", "helpers.R"))
source(here::here("Functions", "MTT_functions.R"))
O que faz?

source(): executa o conteúdo de um arquivo R no ambiente atual, carregando funções e variáveis.

here::here(): monta um caminho absoluto a partir da raiz do projeto (pasta que contém o .Rproj ou o arquivo .here).
Esses comandos disponibilizam as constantes do projeto, as funções auxiliares (I/O, log) e as transformações do ensaio.

2. Definição do experimento
r
file_name <- "perillaldehyde_mtt_2026_04_29.csv"
compound  <- sub("_mtt.*", "", file_name)
O que faz?

file_name: único campo que você precisa alterar manualmente.

sub("_mtt.*", "", file_name): a função sub() substitui a primeira ocorrência de um padrão.

Padrão "_mtt.*": tudo que começa com _mtt seguido de qualquer caractere (. = qualquer caractere, * = zero ou mais vezes).

Substitui por "" (vazio), extraindo o nome do composto. Ex.: "perillaldehyde_mtt_2026_04_29.csv" → "perillaldehyde".

compound: recebe o nome do composto, que será usado para acessar as pastas de dados.

3. Leitura dos dados brutos
r
input_path <- here::here("Data", "Raw", "Cell Viability", "MTT", compound, file_name)
df <- read_csv2_file(input_path)
O que faz?

read_csv2_file() (definida em helpers.R): lê um arquivo CSV que usa ponto‑e‑vírgula (;) como separador.
Retorna um data.frame e registra a ação no console (via log_msg).

3.1 Geração automática do Experiment_ID
r
metadata_file <- here::here("Config", "metadata.csv")
if (!file.exists(metadata_file)) stop("Arquivo Config/metadata.csv não encontrado.")
metadata <- read.csv(metadata_file, stringsAsFactors = FALSE)
m <- setNames(metadata$Value, metadata$Field)
O que faz?

file.exists(): verifica se o arquivo existe; caso contrário, stop() interrompe o script com uma mensagem.

read.csv(): lê um arquivo CSV com separador vírgula e retorna um data.frame. stringsAsFactors = FALSE evita que textos virem fatores.

setNames(): cria uma lista nomeada. Aqui, os nomes vêm da coluna Field e os valores da coluna Value. Ex.: m["Cell Line"] retorna "4T1".

r
exp_date <- unique(df$Date)[1]
exp_date_id <- gsub("-", "", exp_date)
O que faz?

unique(): retorna os valores únicos de uma coluna.

[1]: seleciona o primeiro valor (toda a placa tem a mesma data).

gsub(): substitui todas as ocorrências de um padrão (diferente de sub(), que substitui só a primeira). Aqui remove todos os hífens: "2026-04-29" → "20260429".

r
compound_name <- compound
Apenas armazena o nome do composto para a busca no dicionário.

Busca no dicionário de compostos
r
dict_file <- here::here("Config", "compound_dictionary.csv")
if (file.exists(dict_file)) {
  dict <- read.csv(dict_file, stringsAsFactors = FALSE)
  clean_text <- function(x) trimws(tolower(gsub("[^\x20-\x7E]", "", x)))
  compound_clean <- clean_text(compound_name)
  full_names_clean <- clean_text(dict$Full_Name)
  match_idx <- which(full_names_clean == compound_clean)
  if (length(match_idx) == 1) {
    comp_abbr <- dict$Short[match_idx]
  } else {
    comp_abbr <- toupper(substr(compound_name, 1, 4))
    message(...)
  }
} else {
  comp_abbr <- toupper(substr(compound_name, 1, 4))
}
O que faz?

clean_text(): função interna que limpa textos.

gsub("[^\x20-\x7E]", "", x): remove caracteres não ASCII (mantém apenas os caracteres imprimíveis básicos, códigos 32 a 126).

trimws(): remove espaços no início e no fim.

tolower(): converte para minúsculas.

which(): retorna os índices onde a condição é verdadeira.

length(match_idx) == 1: se houver exatamente uma correspondência no dicionário, usa a abreviação (Short).

toupper(substr(...)): fallback – pega as 4 primeiras letras do nome e as coloca em maiúsculo.

message(): emite uma mensagem no console sem interromper o script.

Montagem do ID
r
cell_line <- m["Cell Line"]
time <- gsub(" ", "", m["Incubation Time"])
assay <- m["Assay"]
experiment_id <- paste(comp_abbr, cell_line, time, exp_date_id, assay, sep = "_")
df$Experiment_ID <- experiment_id
O que faz?

gsub(" ", "", ...): remove todos os espaços (ex.: "24 h" → "24h").

paste(... , sep = "_"): concatena os elementos usando _ como separador. Ex.: "PER", "4T1", "24h", "20260429", "MTT" → "PER_4T1_24h_20260429_MTT".

df$Experiment_ID <- experiment_id: adiciona a coluna ao data.frame com o valor do ID.

4. Padronização dos nomes das colunas
r
df <- df %>%
  rename(
    date      = Date,
    compound  = Compound,
    treatment = Treatment,
    replicate = Replicate,
    od        = OD,
    Experiment_ID = Experiment_ID
  ) %>%
  mutate(treatment = trimws(as.character(treatment)))
O que faz?

%>% (pipe do dplyr): passa o resultado da esquerda como primeiro argumento da função seguinte.

rename(): troca os nomes das colunas (nome novo = nome antigo). Aqui padronizamos tudo para minúsculas e mantemos Experiment_ID.

mutate(): cria ou modifica colunas. Neste caso, treatment = trimws(as.character(treatment)):

as.character(): garante que a coluna seja texto (não fator).

trimws(): remove espaços em branco nas extremidades.

5. Pipeline de processamento
r
df <- df %>%
  rename(Treatment = treatment, OD = od) %>%
  correct_blank() %>%
  balance_groups() %>%
  normalize_control() %>%
  rename(treatment = Treatment, od = OD) %>%
  mutate(across(c(OD_corrected, Viability), ~ round(.x, 3)))
O que faz?

correct_blank(): função de MTT_functions.R – subtrai a média do branco, zera valores negativos e cria a coluna OD_corrected.

balance_groups(): iguala o número de réplicas entre os grupos.

normalize_control(): calcula a viabilidade percentual em relação ao veículo (DMSO) e remove os poços do branco.

rename(): as funções internas esperam Treatment e OD; aqui renomeamos temporariamente e depois voltamos para minúsculas.

mutate(across(...)):

across(c(OD_corrected, Viability), ~ round(.x, 3)): aplica a função round() às colunas listadas, arredondando para 3 casas decimais. O ~ .x é uma fórmula lambda do dplyr.

6. Ordenação sem fator
r
df <- df %>%
  mutate(
    sort_key = case_when(
      treatment == "Control" ~ 0,
      treatment == "DMSO"    ~ 1,
      TRUE                   ~ suppressWarnings(as.numeric(treatment))
    ),
    sort_key = ifelse(is.na(sort_key),
                      10000 + match(treatment, sort(unique(treatment[!treatment %in% c("Control", "DMSO")]))),
                      sort_key)
  ) %>%
  arrange(sort_key) %>%
  select(-sort_key)
O que faz?

case_when(): avalia condições em ordem; a primeira verdadeira define o valor.

suppressWarnings(): executa uma operação (ex.: as.numeric()) sem mostrar avisos.

as.numeric(): converte para número.

ifelse(): vetorizado: se sort_key for NA, substitui por um valor alto (10000 + posição alfabética), senão mantém o número.

match(treatment, ...): retorna a posição de cada elemento de treatment em um vetor ordenado dos não‑controles.

arrange(sort_key): ordena as linhas pela coluna sort_key.

select(-sort_key): remove a coluna auxiliar (o sinal - exclui a coluna).

7. Preparação do arquivo processado
r
df_processed <- df %>%
  rename(
    Date      = date,
    Compound  = compound,
    Treatment = treatment,
    Replicate = replicate,
    OD        = od
  ) %>%
  mutate(Processed_At = format(Sys.time(), "%Y-%m-%d %H:%M:%S")) %>%
  select(Date, Compound, Treatment, Replicate, OD, OD_corrected, Viability, Processed_At, Experiment_ID)
O que faz?

rename(): restaura os nomes originais em maiúsculas para a saída.

mutate(Processed_At = ...):

Sys.time(): obtém a data/hora do sistema.

format(..., "%Y-%m-%d %H:%M:%S"): formata no estilo ISO.

select(): escolhe e ordena as colunas que farão parte do arquivo final.

8. Salvamento do processado
r
output_folder <- here::here("Data", "Processed", "Cell Viability", "MTT", compound)
output_name   <- paste0(experiment_id, "_processed.csv")
write_csv_file(df_processed, output_folder, output_name)
O que faz?

paste0(): concatena textos sem separador (diferente de paste padrão, que usa espaço).

write_csv_file() (helpers.R): cria a pasta destino se necessário e salva o data.frame em CSV.

9. Criação do summary
r
exp_date <- unique(df_processed$Date)[1]
treatment_order <- unique(df_processed$Treatment)

df_summary <- df_processed %>%
  group_by(Treatment) %>%
  summarise(
    Mean_OD           = round(mean(OD, na.rm = TRUE), 3),
    Mean_OD_corrected = round(mean(OD_corrected, na.rm = TRUE), 3),
    Mean_Viability    = round(mean(Viability, na.rm = TRUE), 3),
    SD                = round(sd(Viability, na.rm = TRUE), 3),
    SEM               = round(SD / sqrt(n()), 3),
    Experiment_ID     = first(Experiment_ID),
    .groups = "drop"
  ) %>%
  mutate(
    Date          = exp_date,
    Compound      = compound,
    Concentration = case_when(
      Treatment == "DMSO"    ~ 0,
      Treatment == "Control" ~ NA_real_,
      TRUE                   ~ suppressWarnings(as.numeric(Treatment))
    ),
    Treatment = factor(Treatment, levels = treatment_order)
  ) %>%
  arrange(Treatment) %>%
  mutate(Treatment = as.character(Treatment)) %>%
  select(Date, Compound, Concentration, Mean_Viability, SD, SEM, Experiment_ID)
O que faz?

group_by(Treatment): agrupa as linhas por tratamento para as operações seguintes.

summarise(): reduz cada grupo a uma única linha, calculando as estatísticas:

mean(): média (com na.rm = TRUE para ignorar NAs).

sd(): desvio padrão.

n(): conta o número de observações no grupo.

first(Experiment_ID): retorna o primeiro ID do grupo (todos são iguais).

sqrt(): raiz quadrada.

mutate(): adiciona as colunas Date, Compound e Concentration; transforma Treatment em fator com níveis ordenados.

arrange(): ordena pela ordem dos níveis do fator.

mutate(Treatment = as.character(...)): converte novamente para texto.

select(): define as colunas finais do summary.

10. Salvamento do summary
r
combined_folder <- here::here("Data", "Combined", "Cell Viability", "MTT", compound)
summary_name    <- paste0(experiment_id, "_summary.csv")
write_csv_file(df_summary, combined_folder, summary_name)
11. Mensagem final e pré‑visualização
r
log_msg("Processing complete!")
cat("\n--- Processed data (first rows) ---\n")
print(head(df_processed))
cat("\n--- Summary ---\n")
print(df_summary)
O que faz?

log_msg(): imprime uma mensagem com timestamp (definida em helpers.R).

cat(): imprime texto no console.

head(): exibe as primeiras 6 linhas de um data.frame.

print(): mostra o objeto no console.

Resumo visual
text
run_mtt.R (v3.0.0)
├── Carrega dependências
├── Extrai compound do nome do arquivo
├── Lê CSV bruto
├── Gera Experiment_ID (dicionário + metadata + data do arquivo)
├── Padroniza colunas e preserva Experiment_ID
├── Pipeline MTT (correct_blank → balance_groups → normalize_control)
├── Ordena (Control, DMSO, numéricos)
├── Prepara e salva [ID]_processed.csv
├── Cria e salva [ID]_summary.csv
└── Exibe preview
Histórico de versões
Versão	Data	Mudanças
v1.0.0	2026-05-20	Versão inicial: pipeline básico, nomes de arquivo baseados no nome original.
v2.0.0	2026-05-23	Adicionado arredondamento, ordenação, Processed_At, summary com Concentration, salvamento em Data/Combined.
v3.0.0	2026-05-24	Implementado Experiment_ID automático: extração do composto pelo nome do arquivo, busca da abreviação no dicionário (compound_dictionary.csv), uso de metadados fixos (metadata.csv). Arquivos de saída nomeados com o ID.