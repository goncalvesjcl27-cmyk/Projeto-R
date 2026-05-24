balance_control_group <- function(df) {
  # contar replicatas
  treatment_counts <- table(
    df$treatment
  )

  # remover blank
  treatment_counts <- treatment_counts[
    names(treatment_counts) != "blank"
  ]

  # menor n
  target_n <- min(treatment_counts)

  # grupos
  groups <- unique(df$treatment)

  # remover blank
  groups <- groups[
    groups != "blank"
  ]

  # lista
  balanced_list <- list()

  # loop
  for (group in groups) {
    # selecionar grupo
    group_df <- df[
      df$treatment == group,
    ]

    # média
    group_mean <- mean(
      group_df$abs_corrected,
      na.rm = TRUE
    )

    # distância
    group_df$distance <- abs(
      group_df$abs_corrected -
        group_mean
    )

    # ordenar
    group_df <- group_df[
      order(group_df$distance),
    ]

    # selecionar n
    group_selected <- head(
      group_df,
      target_n
    )

    # remover coluna auxiliar
    group_selected <- group_selected[
      ,
      names(group_selected) != "distance"
    ]

    # guardar
    balanced_list[[group]] <- group_selected
  }

  # juntar
  balanced_df <- do.call(
    rbind,
    balanced_list
  )

  balanced_df
}
