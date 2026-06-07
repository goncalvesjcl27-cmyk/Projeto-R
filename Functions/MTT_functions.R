library(dplyr)

# ============================================================
# 1. correct_blank
# ============================================================
correct_blank <- function(df,
                          br_label = "Blank",
                          trat_col = "Treatment",
                          abs_col = "OD") {
  df <- df |>
    mutate(
      OD_num = suppressWarnings(as.numeric(.data[[abs_col]]))
    )

  blank_mean <- df |>
    filter(.data[[trat_col]] == br_label) |>
    pull(OD_num) |>
    mean(na.rm = TRUE)

  df |>
    mutate(
      OD_corrected = ifelse(
        is.na(OD_num),
        0,
        OD_num - blank_mean
      ),
      OD_corrected = ifelse(
        OD_corrected < 0,
        0,
        OD_corrected
      )
    ) |>
    select(-OD_num)
}

# ============================================================
# 2. balance_groups (v2.0.0)
# ============================================================
balance_groups <- function(df,
                           ctrl_comp = "DMSO",
                           basal_ctrl = "Control",
                           blank_comp = "Blank",
                           trat_col = "Treatment",
                           od_col = "OD_corrected") {
  min_n <- df |>
    filter(.data[[trat_col]] != blank_comp) |>
    count(.data[[trat_col]]) |>
    pull(n) |>
    min(na.rm = TRUE)

  select_nearest <- function(data, treatment_name) {
    grupo <- data |> filter(.data[[trat_col]] == treatment_name)
    media <- mean(grupo[[od_col]], na.rm = TRUE)
    grupo |>
      mutate(dist = abs(.data[[od_col]] - media)) |>
      arrange(dist) |>
      slice(1:min_n) |>
      select(-dist)
  }

  veiculo_bal <- select_nearest(df, ctrl_comp)
  basal_bal <- select_nearest(df, basal_ctrl)

  tratamentos_bal <- df |>
    filter(!.data[[trat_col]] %in% c(ctrl_comp, basal_ctrl, blank_comp)) |>
    group_by(.data[[trat_col]]) |>
    slice_sample(n = min_n) |>
    ungroup()

  bind_rows(tratamentos_bal, veiculo_bal, basal_bal) |>
    arrange(.data[[trat_col]])
}

# ============================================================
# 3. normalize_control
# ============================================================
normalize_control <- function(df,
                              ctrl_label = "DMSO",
                              trat_col = "Treatment",
                              od_col = "OD_corrected") {
  control_mean <- df |>
    filter(.data[[trat_col]] == ctrl_label) |>
    pull(.data[[od_col]]) |>
    mean(na.rm = TRUE)

  df |>
    mutate(Viability := (.data[[od_col]] / control_mean) * 100) |> # nolint
    filter(.data[[trat_col]] != "Blank")
}
