# ============================================================
# .Rprofile - MTT Project
# Executado automaticamente ao iniciar o R na pasta do projeto
# ============================================================

# Carrega o pacote here (GPS do projeto)
library(here)

# Garante que o arquivo .here exista (âncora do here)
if (!file.exists(".here")) {
  file.create(".here")
}

# Opções globais do R
options(stringsAsFactors = FALSE)

# Cria as pastas do projeto se não existirem
# (supondo que você tenha a função setup_dirs em R/helpers.R)
if (file.exists(here("R", "helpers.R"))) {
  source(here("R", "helpers.R"))
  setup_dirs()
}

# Mensagem de boas-vindas
cat("\n[ Project R loaded ]\n")
