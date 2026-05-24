# helpers.R - General utility functions

log_msg <- function(msg) {
  timestamp <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  cat(sprintf("[%s] %s\n", timestamp, msg))
}

setup_dirs <- function() {
  dirs <- c("Data/Raw", "Data/Processed", "Data/Combined", "Results/Figures", "Results/Tables") # nolint
  for (dir_path in dirs) {
    full_path <- here::here(dir_path)
    if (!dir.exists(full_path)) {
      dir.create(full_path, recursive = TRUE)
      log_msg(paste("Directory created:", dir_path))
    }
  }
  log_msg("Directory structure verified.")
}

read_csv_file <- function(path) {
  log_msg(paste("Reading:", path))
  read.csv(path, stringsAsFactors = FALSE)
}

read_csv2_file <- function(path) {
  log_msg(paste("Reading (csv2):", path))
  read.csv2(path, stringsAsFactors = FALSE) # nolint
}

write_csv_file <- function(df, folder, filename) {
  full_path <- here::here(folder, filename)
  dir.create(here::here(folder), showWarnings = FALSE, recursive = TRUE)
  write.csv(df, full_path, row.names = FALSE)
  log_msg(paste("Saved:", full_path))
}
