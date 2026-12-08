# =============================================================================
# analysis/forecast_check.R
#
# Step 4 of the paper. Does a forecast built from a small pilot predict the
# computing workload of the rest of a simulation study?
# Reads results/full_study/fit_times_full_study.csv (one row per fit attempt).
# Uses the university cluster's part of the study, replications 16 to 100.
#
# Pilot     replications 16 to 20 of every condition
# Held out  replications 21 to 100, with their refits
# Forecast  per condition, n held out x mean first-fit hours
#                 + n held out x pilot failure rate x mean refit hours
#           A first fit that stopped at the 6 h limit counts as a failure of 6 h.
#           A condition whose pilot had no failures is forecast to need no refits.
#           Mean refit hours come from the pilot's own refits. A condition with
#           none uses its mean first-fit hours times the pooled ratio of refit
#           to first-fit time across all pilot refits.
# Also      500 random pilots of 5 replications per condition.
# Run from the repository root:  source("analysis/forecast_check.R")
# =============================================================================
ft <- read.csv("results/full_study/fit_times_full_study.csv", stringsAsFactors = FALSE)
timeout_h  <- 6
pilot_reps <- 16:20
hold_reps  <- 21:100
set.seed(20261202)

ft$cell <- paste(ft$model, ft$condition, sep = "_")
first <- ft[ft$stage == "first" & ft$rep %in% c(pilot_reps, hold_reps), ]
refit <- ft[ft$stage == "refit" & ft$rep %in% c(pilot_reps, hold_reps), ]
first$hours <- ifelse(first$timeout, timeout_h, first$fit_hours)
first$hours[is.na(first$hours)] <- 0          # a fit that stopped with an error used little time
refit$hours <- refit$fit_hours
cat(sprintf("First-fit attempts %d (timeouts %d). Refits %d.\n",
            nrow(first), sum(first$timeout), nrow(refit)))

p_ref <- refit[refit$rep %in% pilot_reps, ]
key   <- function(d) paste(d$cell, d$rep)
p_fst <- first[key(first) %in% key(p_ref), ]
ratio_pool <- mean(p_ref$hours, na.rm = TRUE) / mean(p_fst$hours[p_fst$hours < timeout_h])
cat(sprintf("Pooled pilot refit / first-fit time ratio: %.2f\n", ratio_pool))

forecast_cell <- function(cl, reps_pilot) {
  pf <- first[first$cell == cl & first$rep %in% reps_pilot, ]
  pr <- refit[refit$cell == cl & refit$rep %in% reps_pilot, ]
  fail <- mean(!pf$converged)
  mean_first <- mean(pf$hours)
  mean_refit <- if (sum(!is.na(pr$hours))) mean(pr$hours, na.rm = TRUE) else mean_first * ratio_pool
  n_hold <- sum(first$cell == cl & !(first$rep %in% reps_pilot))
  c(forecast = n_hold * mean_first + n_hold * fail * mean_refit, pilot_fail = fail, n_hold = n_hold)
}
observed_cell <- function(cl, reps_pilot) {
  hf <- first[first$cell == cl & !(first$rep %in% reps_pilot), ]
  hr <- refit[refit$cell == cl & !(refit$rep %in% reps_pilot), ]
  c(observed = sum(hf$hours) + sum(hr$hours, na.rm = TRUE), obs_refits = nrow(hr))
}

cells <- unique(first$cell)
res <- do.call(rbind, lapply(cells, function(cl) {
  f <- forecast_cell(cl, pilot_reps); o <- observed_cell(cl, pilot_reps)
  data.frame(model = sub("_.*", "", cl), condition = as.integer(sub(".*_", "", cl)),
             held_out_fits = f[["n_hold"]], pilot_failure_rate = round(f[["pilot_fail"]], 2),
             refits_observed = o[["obs_refits"]],
             forecast_fit_hours = round(f[["forecast"]], 1),
             observed_fit_hours = round(o[["observed"]], 1),
             forecast_over_observed = round(f[["forecast"]] / o[["observed"]], 2))
}))
res <- res[order(res$model, res$condition), ]
print(res, row.names = FALSE)

by_model <- aggregate(cbind(forecast_fit_hours, observed_fit_hours) ~ model, data = res, FUN = sum)
by_model$forecast_over_observed <- round(by_model$forecast_fit_hours / by_model$observed_fit_hours, 2)
cat("\nBy model\n"); print(by_model, row.names = FALSE)

tot_f <- sum(res$forecast_fit_hours); tot_o <- sum(res$observed_fit_hours)
cat(sprintf("\nOverall  forecast %.0f fit-hours (%.0f allocated CPU-hours), observed %.0f (%.0f). Ratio %.2f.\n",
            tot_f, 4 * tot_f, tot_o, 4 * tot_o, tot_f / tot_o))
cat(sprintf("At 20 fits at a time  forecast %.1f days, observed fitting time %.1f days.\n",
            tot_f / 20 / 24, tot_o / 20 / 24))
cat(sprintf("Conditions with no pilot failures  %d of %d.\n",
            sum(res$pilot_failure_rate == 0), nrow(res)))

all_reps <- c(pilot_reps, hold_reps)
draws <- replicate(500, {
  f <- o <- 0
  for (cl in cells) {
    rp <- sample(all_reps, 5)
    f <- f + forecast_cell(cl, rp)[["forecast"]]
    o <- o + observed_cell(cl, rp)[["observed"]]
  }
  f / o
})
cat(sprintf("\nRandom pilots (500)  median ratio %.2f, 90%% between %.2f and %.2f.\n",
            median(draws), quantile(draws, 0.05), quantile(draws, 0.95)))
