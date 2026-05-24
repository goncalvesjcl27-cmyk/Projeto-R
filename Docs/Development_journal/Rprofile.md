# Development Journal – .Rprofile

## O que é o .Rprofile?
É um arquivo especial do R. Toda vez que você abre o R dentro da pasta do projeto, o R lê esse arquivo e executa tudo o que está nele automaticamente.  
É como um ritual matinal: você chega, o R já prepara o café (carrega pacotes, cria pastas) e te dá bom dia.

---

## Conteúdo do meu .Rprofile (linha por linha)

### `library(here)`
- **O que é `library`?**
  `library` é uma função do R que carrega um pacote. Um pacote é um conjunto de funções prontas, como uma caixa de ferramentas.  
  Exemplo: o pacote `dplyr` tem ferramentas para manipular tabelas; o pacote `ggplot2` tem ferramentas para fazer gráficos.

- **O que é `here`?**  
  `here` é um pacote que descobre automaticamente qual é a raiz do seu projeto (a pasta principal, `PROJETO R/`).  
  Ele olha para um arquivo marcador chamado `.here` (que a gente cria mais abaixo) e usa isso como referência.  
  Assim, você nunca mais precisa escrever caminhos longos como `"C:/Users/Gonçalves/Documentos/..."`. Você só escreve `here("Data", "Raw", "placa.csv")` e ele acha o caminho certinho.

- **Por que está aqui?**  
  Porque o `here` é tão útil que a gente quer que ele esteja disponível **em toda sessão**, sem precisar digitar `library(here)` em cada script.

---

### `if (!file.exists(".here")) {`
- **O que é `if`?**  
  `if` é uma estrutura de decisão. Em português: "se uma condição for verdadeira, faça algo".  
  Tradução dessa linha: "Se o arquivo `.here` não existir, então..."

- **O que é `!`?**  
  O ponto de exclamação é o operador **NÃO**. `!file.exists(...)` significa "o arquivo **NÃO** existe".

- **O que é `file.exists(...)`?**  
  É uma função que verifica se um arquivo ou pasta existe. Retorna `TRUE` (verdadeiro) se existe, `FALSE` (falso) se não existe.

- **O que é `.here`?**  
  É um arquivo invisível (começa com ponto) que serve como bandeirinha para o pacote `here`. Quando o `here` vê esse arquivo, ele fala: "Achei! A raiz do projeto é esta pasta onde o `.here` está."

---

### `file.create(".here")`
- Cria o arquivo `.here` caso ele não exista.  
  É como cravar uma estaca no chão: "Aqui é a raiz do projeto".

---

### `}`
- Fecha o bloco do `if`. Tudo entre `{` e `}` é executado somente se a condição for verdadeira.

---

### `options(stringsAsFactors = FALSE)`
- `options` é uma função que configura o comportamento do R.
- `stringsAsFactors = FALSE` desliga uma mania antiga do R de transformar colunas de texto em fatores automaticamente.  
  Sem essa opção, toda vez que você lesse um CSV, as palavras viravam "categorias numeradas" por baixo dos panos, o que é confuso. Com `FALSE`, elas continuam sendo texto normal.

---

### `if (file.exists(here("R", "helpers.R"))) {`
- Verifica se o arquivo `R/helpers.R` existe (usando o `here` para achar o caminho).  
  Por que a verificação? Porque se o arquivo não existir, tentar carregá-lo daria erro. Aqui a gente evita o erro.

---

### `source(here("R", "helpers.R"))`
- `source` é uma função que executa um script R inteiro.  
  É como se você copiasse e colasse todo o conteúdo do arquivo `helpers.R` no console.  
  Nesse caso, ele carrega suas funções auxiliares (ex.: `log_msg`, `setup_dirs`).

---

### `setup_dirs()`
- Chama a função `setup_dirs` (que está dentro do `helpers.R`) para **criar automaticamente** as pastas do projeto, como `Data/Raw`, `Data/Processed`, etc.  
  Isso garante que a estrutura de pastas esteja sempre pronta, mesmo que você tenha acabado de baixar o projeto em um computador novo.

---

### `}`
- Fecha o segundo bloco `if`.

---

### `cat("\n[ MTT Project loaded ]\n")`
- `cat` imprime uma mensagem no console.
- `\n` é uma quebra de linha (para deixar a mensagem bonita).
- `[ MTT Project loaded ]` é a frase que aparece.  
  É puro charme: quando você abre o R, ele te cumprimenta e você sabe que o `.Rprofile` foi executado com sucesso.

---

## Resumo visual
