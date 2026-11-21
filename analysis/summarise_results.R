# analysis/summarise_results.R
# Reproduces the headline figures from the result files in results/.
# Run from the repository folder:  Rscript analysis/summarise_results.R
# Base R only.

# ---- Standard suite ------------------------------------------------------------
files <- list.files("results/standard_suite", pattern = "\\.csv$", full.names = TRUE)
lite  <- do.call(rbind, lapply(files, read.csv))
cat("Standard suite, median seconds by test and machine\n")
med <- aggregate(seconds ~ test + machine, data = lite, FUN = median)
print(reshape(med, idvar = "test", timevar = "machine", direction = "wide"), row.names = FALSE)

# ---- Research model, 10 matched fits per machine --------------------------------
fits <- read.csv("results/research_model/fit_times_by_machine.csv")
cat("\nResearch model, seconds per fit (10 fits per machine)\n")
s <- aggregate(fit_s ~ machine, data = fits, FUN = function(x) c(median = median(x), min = min(x), max = max(x)))
print(do.call(data.frame, s), row.names = FALSE, digits = 4)
cat("All converged:", all(fits$converged), "\n")
cat("Same simulated data on every machine:",
    all(tapply(fits$checksum, fits$rep, function(x) length(unique(round(x, 6))) == 1)), "\n")
mac <- median(fits$fit_s[fits$machine == "macbook_pro_m4max"])
cat("Median time relative to the laptop\n")
print(round(tapply(fits$fit_s, fits$machine, median) / mac, 2))

# ---- Packing test on one Gadi node -------------------------------------------------
pk <- read.csv("results/research_model/packing_test_gadi.csv")
cat("\nPacking test, one 48-core Gadi node, 4 cores per fit\n")
p <- aggregate(fit_seconds ~ fits_at_once, data = pk, FUN = median)
p$minutes <- round(p$fit_seconds / 60, 1)
p$fits_per_node_hour <- round(3600 / p$fit_seconds * p$fits_at_once, 1)
print(p, row.names = FALSE)
r8 <- pk$fit_seconds[pk$rep == 8][order(pk$fits_at_once[pk$rep == 8])]
cat("Same fit (rep 8) alone, with 4, with 12:", round(r8), "s\n")

# ---- Hyperthreading test on the Deakin HPC ----------------------------------------
ht <- read.csv("results/research_model/hyperthreading_test_deakin_hpc.csv")
cat("\nDeakin HPC, same three fits, 4 CPUs (2 physical cores) against 4 physical cores\n")
h <- aggregate(fit_s ~ setting + physical_cores_per_fit, data = ht, FUN = median)
h$core_seconds_per_fit <- h$fit_s * h$physical_cores_per_fit
print(h, row.names = FALSE)
