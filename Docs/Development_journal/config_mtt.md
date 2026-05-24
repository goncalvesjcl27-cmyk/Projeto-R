# Development Journal
#### config_mtt.R
---
## Propósito
Centraliza todas as constantes usadas no processamento do MTT: rótulos dos grupos experimentais e nomes das colunas. Com isso, qualquer alteração (ex: mudar “blank” para “branco”) é feita em um só lugar, e todos os scripts a utilizam automaticamente.

## Dependências
- Nenhum pacote externo. Apenas R base.
- É carregado via `source(here::here("Config", "config_mtt.R"))` no início dos scripts mestres.
---
## Estrutura linha a linha
```r
branco_label <- "Blank"
controle_label <- "DMSO"
basal_label <- "Control"
```
- **branco_label:** Define o texto que identifica o grupo “branco” na coluna de tratamento. Usado em ```correct_blank()``` e ```balance_groups()``` para isolar poços que contêm apenas meio de cultura. <br><br>

- **controle_label**: Define o grupo controle (veículo) usado como referência para normalização. Em ```normalize_control()```, a média da absorbância corrigida desse grupo é o denominador da viabilidade percentual. <br><br>

- **basal_label**: Define um possível controle basal (células não tratadas, sem veículo).
É utilizado em balance_groups() para tratar esse grupo de forma especial, assim como o controle e o branco.

```r
col_tratamento <- "Treatment"
col_OD <- "OD"
col_abs_corrigida <- "OD_corrected"
col_viabilidade <- "Viability"
# Seed for reproducibility
set.seed(123)
```

- **col_tratamento**: Nome da coluna que contém os identificadores dos grupos/tratamentos. Todas as funções de processamento acessam essa coluna para filtrar e agrupar. <br><br>

- **col_OD**: Nome da coluna com os valores brutos de absorbância lidos do leitor de placa. Usado em ``correct_blank()`` para obter os valores antes da correção. <br><br>

- **col_OD_corrigida**: Nome da coluna que armazena a absorbância após subtração do branco. É gerada por ``correct_blank()`` e usada subsequentemente em ``balance_groups()`` e ``normalize_control()``. <br><br>
  
- **col_viabilidade**: Nome da coluna criada por ``normalize_control()`` com os valores finais de viabilidade em porcentagem. <br><br>

- **set.seed(123)**: Fixa a semente do gerador de números aleatórios para que qualquer etapa que envolva amostragem (ex: balanceamento aleatório) seja reprodutível. O valor 123 é arbitrário; o importante é estar documentado. <br><br>