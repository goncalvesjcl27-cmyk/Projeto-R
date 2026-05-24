source("test/balance_groups.R")

test_df <- data.frame(
  treatment = c(
    "blank", "blank",
    "vehicle", "vehicle", "vehicle", "vehicle",
    "control", "control", "control",
    "5", "5",
    "10", "10"
  ),
  abs_corrected = c(
    0.00, 0.01,
    0.70, 0.68, 0.72, 0.90,
    0.80, 0.82, 1.20,
    0.50, 0.52,
    0.40, 0.41
  )
)

balanced_df <- balance_control_group(
  test_df
)

print(balanced_df)
