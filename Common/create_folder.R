# ============================================================
# create_folders.R
# Cria automaticamente a estrutura de pastas do projeto MTT
# ============================================================

library(here)

# ----------------------------------------------------------
# 1. Pastas base do projeto
# ----------------------------------------------------------
base_dirs <- c(
  "Data/Raw",
  "Data/Processed",
  "Data/Combined",
  "Results/Figures",
  "Results/Tables",
  "R",
  "Scripts",
  "Config",
  "Docs",
  "Tests"
)

for (dir_path in base_dirs) {
  full_path <- here(dir_path)
  if (!dir.exists(full_path)) {
    dir.create(full_path, recursive = TRUE)
    cat("Criada:", dir_path, "\n")
  } else {
    cat("Já existe:", dir_path, "\n")
  }
}

cat("\nEstrutura base verificada.\n\n")

# ----------------------------------------------------------
# 2. Pastas para cada composto (ajuste a lista conforme necessário)
# ----------------------------------------------------------
compounds <- c(
  "astaxanthin",
  "perillyl_alcohol",
  "limonene",
  "nerolidol",
  "perillaldehyde",
  "menthone",
  "perillic_acid"
)

for (comp in compounds) {
  comp_dirs <- c(
    paste0("Data/Processed/Cell Viability/MTT/", comp),
    paste0("Data/Combined/Cell Viability/MTT/", comp),
  )

  for (d in comp_dirs) {
    full_path <- here(d)
    if (!dir.exists(full_path)) {
      dir.create(full_path, recursive = TRUE)
      cat("Criada:", d, "\n")
    } else {
      cat("Já existe:", d, "\n")
    }
  }
}

cat("\nPastas dos compostos verificadas.\n")
