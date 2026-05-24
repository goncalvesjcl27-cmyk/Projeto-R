# Development Journal
#### helpers.R
---
## Propósito
Este arquivo contém funções utilitárias usadas em todo o projeto: registrar mensagens com data/hora, criar a estrutura de pastas e ler/salvar arquivos CSV. Ele é carregado automaticamente pelo `.Rprofile` (que chama `setup_dirs()`) e também pode ser carregado por qualquer script mestre.

---

## Função `log_msg`
```r
log_msg <- function(msg) {
  timestamp <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  cat(sprintf("[%s] %s\n", timestamp, msg))
}
```

### O que faz?
Imprime uma mensagem no console com um carimbo de data/hora.
*Exemplo:* log_msg("Iniciando processamento") imprime:
[2026-05-23 14:30:00] Iniciando processamento

#### Estrutura linha a linha
- **log_msg <- function(msg) { ... }**: Define uma nova função chamada log_msg que recebe um argumento msg (a mensagem de texto).<br><br>
- **Sys.time:** Obtém a data/hora atual.<br><br>
- **format (...)** Converte essa data/hora para um formato legível: ano-mês-dia hora:minuto:segundo.
*Exemplo:* "2026-05-23 14:30:00".<br><br>
```r
cat(sprintf("[%s] %s\n", timestamp, msg))
```
- **sprintf**: monta uma string formatada: [timestamp] mensagem. %s são placeholders substituídos pelos valores de timestamp e msg. \n adiciona uma quebra de linha. cat imprime o resultado no console.
---
## Função ``setup_dirs``
```r
setup_dirs <- function() {
  dirs <- c("Data/Raw", "Data/Processed", "Data/Combined", "Results/Figures", "Results/Tables")

  for (dir_path in dirs) {
    full_path <- here::here(dir_path)
    if (!dir.exists(full_path)) {
      dir.create(full_path, recursive = TRUE)
      log_msg(paste("Directory created:", dir_path))
    }
  }

  log_msg("Directory structure verified.")
}
```

### O que faz?
Cria as pastas principais do projeto (se ainda não existirem). É chamada automaticamente pelo .Rprofile e também pode ser usada em scripts para garantir que a estrutura está pronta.

#### Estrutura linha a linha
- **setup_dirs <- function() { ... }**: Define a função sem argumentos. <br><br>
- **dirs <- c("Data/Raw", "Data/Processed", "Data/Combined", "Results/Figures", "Results/Tables")**: Cria um vetor com os caminhos relativos das pastas que precisam existir.<br><br>

- **for (dir_path in dirs) { ... }**: Inicia um loop: para cada caminho em dirs, repete as instruções dentro das chaves.<br><br>

- **full_path <- here::here(dir_path)**: Converte o caminho relativo em absoluto usando o pacote here. Exemplo: "Data/Raw" vira "C:/Users/Lumi/Documents/MTT_Project/Data/Raw".<br><br>

- **if (!dir.exists(full_path)) { ... }**: Verifica se a pasta não existe (! é o operador **"NÃO"**). Se não existir, executa o bloco.<br><br>
- **dir.create(full_path, recursive = TRUE)**: Cria a pasta. ``recursive = TRUE`` garante que subpastas intermediárias também sejam criadas se necessário (*ex.: se Data também não existir*). <br><br>

- **log_msg(paste("Directory created:", dir_path))**: Registra no console que a pasta foi criada. ``Paste`` junta as strings. <br><br>

- **log_msg("Directory structure verified.")**: Fora do loop, confirma que a verificação terminou.
---
## Função ``read_csv_file``
```r
read_csv_file <- function(path) {
  log_msg(paste("Reading:", path))
  read.csv(path, stringsAsFactors = FALSE)
}
```
### O que faz?
Lê um arquivo CSV e retorna um data.frame. Registra a ação com log_msg.

#### Estrutura linha a linha
- **read_csv_file <- function(path) { ... }**: A função recebe um argumento path (caminho do arquivo).<br><br>

- **log_msg(paste("Reading:", path))**: Informa no console qual arquivo está sendo lido.<br><br>

- **read.csv(path, stringsAsFactors = FALSE)**: Lê o CSV. ``stringsAsFactors = FALSE`` evita que colunas de texto virem fatores.
---
## Função ``write_csv_file``
```r
write_csv_file <- function(df, folder, filename) {
  full_path <- here::here(folder, filename)
  dir.create(here::here(folder), showWarnings = FALSE, recursive = TRUE)
  write.csv(df, full_path, row.names = FALSE)
  log_msg(paste("Saved:", full_path))
}
```
### O que faz?
Salva um data.frame como CSV em uma pasta, criando a pasta se necessário.

#### Estrutura linha a linha
- **write_csv_file <- function(df, folder, filename) { ... }**: Recebe o data.frame df, o nome da pasta (folder) e o nome do arquivo (filename).<br><br>

- **full_path <- here::here(folder, filename)**: Monta o caminho absoluto juntando a pasta e o nome do arquivo.<br><br>

- **dir.create(here::here(folder), showWarnings = FALSE, recursive = TRUE)**: Cria a pasta destino se ela não existir. ``showWarnings = FALSE`` silencia avisos *(ex.: se a pasta já existir)*. ``recursive = TRUE`` cria subpastas se necessário.<br><br>

- **write.csv(df, full_path, row.names = FALSE)** Salva o CSV sem incluir o número da linha como coluna extra.<br><br>

- **log_msg(paste("Saved:", full_path))**: Confirma onde o arquivo foi salvo.<br><br>

## Resumo visual
```
helpers.R
├── log_msg()        → carimbo + mensagem
├── setup_dirs()     → cria pastas (chamado pelo .Rprofile)
├── read_csv_file()  → lê CSV com aviso
└── write_csv_file() → salva CSV com aviso
```

---