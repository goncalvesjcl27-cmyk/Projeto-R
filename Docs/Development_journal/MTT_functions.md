# Development Journal
#### MTT_functions.R
---
## Propósito
Contém as três transformações essenciais do ensaio MTT:
1. Subtrair a absorbância do branco.
2. Balancear o número de réplicas entre os grupos.
3. Normalizar os dados em relação ao controle e calcular a viabilidade percentual.

Essas funções são o “coração” do processamento e são chamadas em sequência pelo script mestre.

## Dependências
- `dplyr` (manipulação de dados).
- `config_mtt.R` (constantes como `branco_label`, `col_tratamento`, etc.) – as constantes são usadas como valores padrão dos argumentos.
- `globals.R` para declarar as variáveis globais e evitar notas do `lintr`.

---

## Função `correct_blank`
```r
correct_blank <- function(df,
                          branco_label = branco_label,
                          col_trat = col_tratamento,
                          col_abs = col_OD) {
  blank_mean <- df %>%
    filter(.data[[col_trat]] == branco_label) %>%
    pull(.data[[col_abs]]) %>%
    mean(na.rm = TRUE)

  df %>%
    mutate(!!col_abs_corrigida := .data[[col_abs]] - blank_mean) %>%
    mutate(!!col_abs_corrigida := ifelse(.data[[col_abs_corrigida]] < 0, 0, .data[[col_abs_corrigida]]))
}
```

### O que faz?
Calcula a média da absorbância dos poços do branco e subtrai esse valor de todas as leituras. Cria a coluna OD_corrected. Valores negativos são substituídos por zero.

#### Estrutura linha a linha
- **branco_label = branco_label**: rótulo do branco (padrão "Blank").<br><br>

- **col_trat = col_tratamento**: coluna de tratamento ("Treatment").<br><br>

- **col_abs = col_OD**: coluna de absorbância bruta ("OD").<br><br>

- **blank_mean <- ...**: filtra o branco, extrai os valores e calcula a média.<br><br>

- **mutate(!!col_abs_corrigida := .data[[col_abs]] - blank_mean)**: cria OD_corrected subtraindo a média do branco.<br><br>

- **mutate(... ifelse(...))**: se o valor corrigido for negativo, substitui por zero.
---
## Função ``balance_groups`` (v2.0.0)
```r
balance_groups <- function(df,
                           control_compound = controle_label,
                           basal_control = basal_label,
                           blank_compound = branco_label,
                           col_trat = col_tratamento,
                           col_od = col_abs_corrigida) {

  min_n <- df %>%
    filter(.data[[col_trat]] != blank_compound) %>%
    count(.data[[col_trat]]) %>%
    pull(n) %>%
    min(na.rm = TRUE)

  select_nearest <- function(data, treatment_name) {
    grupo <- data %>% filter(.data[[col_trat]] == treatment_name)
    media <- mean(grupo[[col_od]], na.rm = TRUE)
    grupo %>%
      mutate(dist = abs(.data[[col_od]] - media)) %>%
      arrange(dist) %>%
      slice(1:min_n) %>%
      select(-dist)
  }

  veiculo_bal <- select_nearest(df, control_compound)
  basal_bal   <- select_nearest(df, basal_control)

  tratamentos_bal <- df %>%
    filter(!.data[[col_trat]] %in% c(control_compound, basal_control, blank_compound)) %>%
    group_by(.data[[col_trat]]) %>%
    slice_sample(n = min_n) %>%
    ungroup()

  bind_rows(tratamentos_bal, veiculo_bal, basal_bal) %>%
    arrange(.data[[col_trat]])
}
```
### O que faz? (v2.0.0)
Balanceamento completo de todos os grupos. Calcula o menor número de réplicas (min_n) entre todos os grupos (exceto branco). Os controles (DMSO, Control) são reduzidos escolhendo as min_n réplicas mais próximas da média do próprio grupo. Os tratamentos são reduzidos por amostragem aleatória (slice_sample). Ao final, todos os grupos têm exatamente min_n réplicas.

### Estrutura linha a linha
- **control_compound = controle_label**: controle tratado ("DMSO").<br><br>


- **basal_control = basal_label**: controle basal ("Control").<br><br>


- **blank_compound = branco_label**: branco ("Blank").<br><br>


- **col_trat = col_tratamento**: coluna de tratamento.<br><br>


- **col_od = col_abs_corrigida**: coluna de absorbância corrigida ("OD_corrected").<br><br>


- **min_n <- df %>% filter(... != blank_compound) %>% count(...) %>% pull(n) %>% min()**: calcula o menor número de réplicas considerando todos os grupos, exceto o branco.<br><br>


- **select_nearest**: função interna que seleciona as min_n réplicas mais próximas da média. Usada para os controles.<br><br>


- **veiculo_bal e basal_bal**: aplicam a seleção aos controles.<br><br>


- **tratamentos_bal**: para os grupos experimentais, agrupa por tratamento e amostra aleatoriamente min_n réplicas com slice_sample.<br><br>


- **bind_rows(...)**: junta os três conjuntos balanceados.<br><br>


- **arrange(.data[[col_trat]])**: ordena o dataframe final por tratamento.
---
## Função ``normalize_control``
```r
normalize_control <- function(df,
                              control_label = controle_label,
                              col_trat = col_tratamento,
                              col_od = col_abs_corrigida) {
  control_mean <- df %>%
    filter(.data[[col_trat]] == control_label) %>%
    pull(.data[[col_od]]) %>%
    mean(na.rm = TRUE)

  df %>%
    mutate(!!col_viabilidade := (.data[[col_od]] / control_mean) * 100) %>%
    filter(.data[[col_trat]] != branco_label)
}
```
### O que faz?
Calcula a viabilidade celular em porcentagem em relação ao controle (DMSO). Remove os poços do branco.

### Estrutura linha a linha
- **control_label = controle_label**: controle de referência ("DMSO").<br><br>


- **col_trat = col_tratamento**: coluna de tratamento.<br><br>


- **col_od = col_abs_corrigida**: coluna de absorbância corrigida.<br><br>


- **control_mean <- ...**: média do controle.<br><br>


- **mutate(!!col_viabilidade := ...)**: cria a coluna Viability = (OD_corrected / média controle) × 100.<br><br>


- **filter(... != branco_label)**: remove as linhas do branco.
---
# Resumo visual
```
mtt_functions.R
├── correct_blank()     → subtrai branco e zera negativos
├── balance_groups()    → v2.0.0: balanceamento completo (todos os grupos com min_n)
└── normalize_control() → calcula % viabilidade e remove branco
```
### Histórico de versões – balance_groups
| Versão | Data | Mudanças |
|----|------|----|
|v1.0.0	|2026-05-20	 | Balanceava apenas os controles (vehicle e basal) selecionando as réplicas mais próximas da média. Os grupos experimentais permaneciam inalterados.
|v2.0.0	|2026-05-23	 | Todos os grupos (exceto branco) são reduzidos ao mesmo número de réplicas. Controles mantêm seleção por proximidade da média; tratamentos usam amostragem aleatória.
