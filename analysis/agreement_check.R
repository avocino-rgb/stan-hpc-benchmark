# =============================================================================
# analysis/agreement_check.R
#
# Step 5 of the paper. Do two machines give the same posterior means, judged
# against the pair's own Monte Carlo error?
# Reads results/research_model/agreement_inputs.csv: 10 matched fits of the
# research model per machine (same data and seeds). Posterior means are
# centred on the average across machines for each replication and parameter,
# which leaves every difference between machines unchanged.
#
# For each parameter and replication, on machines a and b
#   MCSE    = posterior SD / sqrt(bulk ESS)
#   ratio   = |mean_a - mean_b| / sqrt(MCSE_a^2 + MCSE_b^2)
# A comparison passes when the ratio is below 2. If two machines agree, about
# 95% of comparisons should pass by chance.
# Run from the repository root:  source("analysis/agreement_check.R")
# =============================================================================
ag <- read.csv("results/research_model/agreement_inputs.csv", stringsAsFactors = FALSE)
cat("Fits per machine\n"); print(table(unique(ag[, c("machine", "rep")])$machine))

pair <- function(a, b) {
  d <- merge(ag[ag$machine == a, ], ag[ag$machine == b, ], by = c("rep", "variable"),
             suffixes = c(".a", ".b"))
  comb <- sqrt((d$sd.a / sqrt(d$ess_bulk.a))^2 + (d$sd.b / sqrt(d$ess_bulk.b))^2)
  diff <- d$mean_centred.a - d$mean_centred.b
  data.frame(pair = paste(a, "vs", b), rep = d$rep, variable = d$variable,
             diff = diff, diff_in_sd = abs(diff) / d$sd.a,
             ess_a = d$ess_bulk.a, ess_b = d$ess_bulk.b,
             combined_mcse_in_sd = comb / d$sd.a, ratio = abs(diff) / comb)
}
res <- rbind(pair("laptop", "university_cluster"),
             pair("laptop", "university_cluster_outside_container"),
             pair("laptop", "national_supercomputer"),
             pair("national_supercomputer", "university_cluster"))
res$pass <- res$ratio < 2

for (p in unique(res$pair)) {
  d <- res[res$pair == p, ]
  cat(sprintf("\n%s  %d comparisons, %d pass, %.1f failures expected by chance\n",
              p, nrow(d), sum(d$pass, na.rm = TRUE), 0.0455 * nrow(d)))
  cat(sprintf("  median difference %.3f SD, largest %.3f SD, largest absolute difference %.3g\n",
              median(d$diff_in_sd), max(d$diff_in_sd), max(abs(d$diff))))
  f <- d[which(!d$pass), ]
  if (nrow(f)) print(f[, c("variable", "rep", "diff_in_sd", "ess_a", "ess_b", "ratio")],
                     row.names = FALSE, digits = 3)
}
