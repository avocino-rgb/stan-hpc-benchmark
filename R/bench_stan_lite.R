# =============================================================================
# bench_stan_lite.R
# Speed test for Stan model fitting that works on older R (4.0 or later)
#
# Purpose
#   Measure how fast a machine compiles and fits Bayesian multilevel models
#   with CmdStan. It needs only the cmdstanr package, not brms, so it runs on
#   older R versions (4.0 or later).
#   Run the same script on every machine you want to compare.
#
# The models are written directly in Stan. All data are simulated from fixed
# seeds. No real or personal data are used.
#
# What it does
#   Setup   installs cmdstanr and CmdStan 2.36.0 if missing (into your own
#           library and home folder, never upgrading anything)
#   Test 1  compiles two Stan models
#   Test 2  one fit, 4 chains in parallel, 3 seeds, for each model
#   Test 3  one chain only, 3 seeds (single-core speed)
#   Test 4  several fits at once, 4 chains each (simulation throughput)
#
# On a Slurm cluster it uses only the cores allocated to the job
# (SLURM_CPUS_PER_TASK), not every core on the node.
#
# Results are saved in ~/stan_bench_lite/results
# =============================================================================

# ---- Setup ---------------------------------------------------------------------

repos_now <- getOption("repos")
if (is.null(repos_now) || !("CRAN" %in% names(repos_now)) ||
    repos_now[["CRAN"]] %in% c("@CRAN@", "")) {
  options(repos = c(CRAN = "https://cloud.r-project.org"))
}

user_lib <- Sys.getenv("R_LIBS_USER")
if (nzchar(user_lib)) {
  dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
  .libPaths(c(user_lib, .libPaths()))
}

if (!requireNamespace("cmdstanr", quietly = TRUE)) {
  cat("Installing cmdstanr\n")
  install.packages("cmdstanr", lib = .libPaths()[1],
                   repos = c("https://stan-dev.r-universe.dev", getOption("repos")))
}
if (!requireNamespace("cmdstanr", quietly = TRUE)) {
  stop("cmdstanr could not be installed. Check the internet connection.")
}
suppressPackageStartupMessages(library(cmdstanr))

cmdstan_ok <- tryCatch({ cmdstan_path(); TRUE },
                       error = function(e) FALSE, warning = function(w) FALSE)
n_cores <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK",
                                 parallel::detectCores(logical = FALSE)))
if (!cmdstan_ok) {
  cat("Installing CmdStan 2.36.0. This takes 5 to 15 minutes.\n")
  install_cmdstan(version = "2.36.0", cores = n_cores, quiet = TRUE)
}

# ---- Settings ------------------------------------------------------------------

local_dir   <- path.expand("~/stan_bench_lite")
results_dir <- file.path(local_dir, "results")
for (d in c("models", "output", "results")) {
  dir.create(file.path(local_dir, d), recursive = TRUE, showWarnings = FALSE)
}

stamp   <- format(Sys.time(), "%Y%m%d_%H%M")
machine <- Sys.info()[["nodename"]]
seeds   <- c(11L, 21L, 31L)

cpu_name <- tryCatch({
  if (Sys.info()[["sysname"]] == "Darwin") {
    system2("sysctl", c("-n", "machdep.cpu.brand_string"), stdout = TRUE)[1]
  } else if (.Platform$OS.type == "windows") {
    trimws(system2("powershell", c("-NoProfile", "-Command",
      "(Get-CimInstance Win32_Processor).Name"), stdout = TRUE)[1])
  } else {
    sub(".*: ", "", grep("model name", readLines("/proc/cpuinfo"), value = TRUE)[1])
  }
}, error = function(e) NA_character_)

v_cmdstan <- as.character(cmdstan_version())
cat("Stan speed test (lite)\n")
cat("Machine  ", machine, "\n")
cat("CPU      ", cpu_name, "\n")
cat("Cores    ", n_cores, "available to this run\n")
cat("R        ", R.version.string, "\n")
cat("CmdStan  ", v_cmdstan, "\n\n")

results <- data.frame()
record <- function(test, run, seconds, chain_min = NA, chain_max = NA, detail = "") {
  row <- data.frame(machine = machine, cpu = cpu_name, date = stamp,
                    r = paste(R.version$major, R.version$minor, sep = "."),
                    cmdstan = v_cmdstan, cores = n_cores,
                    test = test, run = run, seconds = round(seconds, 1),
                    chain_min_s = round(chain_min, 1), chain_max_s = round(chain_max, 1),
                    detail = detail)
  results <<- rbind(results, row)
  ch <- if (is.na(chain_max)) "" else sprintf("  chains %5.1f to %5.1f s", chain_min, chain_max)
  cat(sprintf("  %-42s run %s %8.1f s%s\n", test, run, seconds, ch))
}

# ---- Stan models -----------------------------------------------------------------

stan_nl <- "
data {
  int<lower=1> N;
  int<lower=1> J;
  array[N] int<lower=1, upper=J> id;
  vector[N] time;
  vector[N] y;
}
parameters {
  real b0;
  real b1;
  real<lower=0> lambda;
  real s0;
  vector<lower=0>[2] sd_u;
  cholesky_factor_corr[2] L;
  matrix[2, J] z;
}
transformed parameters {
  matrix[J, 2] u = (diag_pre_multiply(sd_u, L) * z)';
}
model {
  vector[N] mu = b0 + u[id, 1] + b1 * exp(-lambda * time);
  vector[N] sigma = exp(s0 + u[id, 2]);
  b0 ~ normal(2.5, 2);
  b1 ~ normal(0, 1);
  lambda ~ normal(0.5, 0.5);
  s0 ~ normal(-0.5, 1);
  sd_u ~ student_t(3, 0, 2.5);
  L ~ lkj_corr_cholesky(1);
  to_vector(z) ~ std_normal();
  y ~ normal(mu, sigma);
}
"

stan_lmm <- "
data {
  int<lower=1> N;
  int<lower=1> J;
  array[N] int<lower=1, upper=J> id;
  vector[N] time;
  vector[N] y;
}
parameters {
  real a;
  real b;
  real<lower=0> sigma;
  vector<lower=0>[2] sd_u;
  cholesky_factor_corr[2] L;
  matrix[2, J] z;
}
transformed parameters {
  matrix[J, 2] u = (diag_pre_multiply(sd_u, L) * z)';
}
model {
  vector[N] mu = a + u[id, 1] + (b + u[id, 2]) .* time;
  a ~ student_t(3, 3, 2.5);
  b ~ normal(0, 2);
  sigma ~ student_t(3, 0, 2.5);
  sd_u ~ student_t(3, 0, 2.5);
  L ~ lkj_corr_cholesky(1);
  to_vector(z) ~ std_normal();
  y ~ normal(mu, sigma);
}
"

f_nl  <- file.path(local_dir, "models", "lite_nl_location_scale.stan")
f_lmm <- file.path(local_dir, "models", "lite_linear_mixed.stan")
writeLines(stan_nl, f_nl)
writeLines(stan_lmm, f_lmm)

# ---- Simulated data (identical on every machine) ---------------------------------

sim_nonlinear <- function(n_people, n_days, seed) {
  set.seed(seed)
  id   <- rep(seq_len(n_people), each = n_days)
  time <- rep(0:(n_days - 1), times = n_people)
  u0   <- rnorm(n_people, 0, 0.84)
  us   <- rnorm(n_people, 0, 0.35)
  mu   <- 2.5 + u0[id] + 0.5 * exp(-0.29 * time)
  y    <- rnorm(length(mu), mu, exp(-0.75 + us[id]))
  list(N = length(y), J = n_people, id = id, time = time, y = y)
}

sim_lmm <- function(n_people, n_days, seed) {
  set.seed(seed)
  id   <- rep(seq_len(n_people), each = n_days)
  time <- rep(0:(n_days - 1), times = n_people) / 10
  u0   <- rnorm(n_people, 0, 1)
  u1   <- rnorm(n_people, 0, 0.3)
  y    <- 3 + u0[id] + (0.4 + u1[id]) * time + rnorm(length(id), 0, 1)
  list(N = length(y), J = n_people, id = id, time = time, y = y)
}

d_nl  <- sim_nonlinear(300, 10, seed = 2026)
d_lmm <- sim_lmm(500, 20, seed = 2027)

fit_timed <- function(mod, dat, chains, seed, adapt_delta = 0.95) {
  wall <- system.time(
    fit <- mod$sample(data = dat, chains = chains, parallel_chains = chains,
                      iter_warmup = 1000, iter_sampling = 1000, seed = seed,
                      adapt_delta = adapt_delta, refresh = 0,
                      show_messages = FALSE,
                      output_dir = file.path(local_dir, "output"))
  )[["elapsed"]]
  ch <- tryCatch(fit$time()$chains$total, error = function(e) NA_real_)
  list(wall = wall, chain_min = min(ch), chain_max = max(ch))
}

# ---- Test 1. Compile ---------------------------------------------------------------

cat("Test 1. Compile Stan models\n")
t <- system.time(mod_nl <- cmdstan_model(f_nl, force_recompile = TRUE, quiet = TRUE))[["elapsed"]]
record("1a Compile nonlinear location-scale", 1, t, detail = "C++ compile")
t <- system.time(mod_lmm <- cmdstan_model(f_lmm, force_recompile = TRUE, quiet = TRUE))[["elapsed"]]
record("1b Compile linear mixed model", 1, t, detail = "C++ compile")

# ---- Test 2. One fit, 4 chains in parallel, 3 seeds -----------------------------------

cat("Test 2. One model fit, 4 chains in parallel, 3 seeds each\n")
for (k in seq_along(seeds)) {
  r <- fit_timed(mod_nl, d_nl, 4, seeds[k])
  record("2a Nonlinear location-scale, 300 x 10", k, r$wall, r$chain_min, r$chain_max,
         "4 chains, 1000+1000 iter")
}
for (k in seq_along(seeds)) {
  r <- fit_timed(mod_lmm, d_lmm, 4, seeds[k], adapt_delta = 0.8)
  record("2b Linear mixed model, 500 x 20", k, r$wall, r$chain_min, r$chain_max,
         "4 chains, 1000+1000 iter")
}

# ---- Test 3. One chain only, 3 seeds -----------------------------------------------------

cat("Test 3. One chain only (single-core speed), 3 seeds\n")
for (k in seq_along(seeds)) {
  r <- fit_timed(mod_nl, d_nl, 1, seeds[k])
  record("3 Nonlinear location-scale, 1 chain", k, r$wall, r$chain_min, r$chain_max,
         "1 chain, 1000+1000 iter")
}

# ---- Test 4. Several fits at once -----------------------------------------------------------

throughput <- function(k, seed_base) {
  run_one <- function(j) {
    mod_nl$sample(data = d_nl, chains = 4, parallel_chains = 4,
                  iter_warmup = 1000, iter_sampling = 1000, seed = seed_base + j,
                  adapt_delta = 0.95, refresh = 0, show_messages = FALSE,
                  output_dir = file.path(local_dir, "output"))
    NULL
  }
  if (.Platform$OS.type == "windows") {
    system.time(lapply(seq_len(k), run_one))[["elapsed"]]
  } else {
    system.time(parallel::mclapply(seq_len(k), run_one, mc.cores = k))[["elapsed"]]
  }
}

cat("Test 4. Several fits at once, 4 chains each\n")
w <- throughput(3, seed_base = 100)
record("4a 3 fits at once (12 chains)", 1, w,
       detail = sprintf("%.0f fits per hour", 3 * 3600 / w))
k_max <- max(1, floor(n_cores / 4))
if (k_max > 3) {
  w <- throughput(k_max, seed_base = 200)
  record(sprintf("4b %d fits at once (%d chains)", k_max, 4 * k_max), 1, w,
         detail = sprintf("%.0f fits per hour", k_max * 3600 / w))
}

# ---- Summary and save ---------------------------------------------------------------------

cat("\nMedians\n")
for (tt in unique(results$test)) {
  cat(sprintf("  %-42s median %8.1f s\n", tt,
              stats::median(results$seconds[results$test == tt])))
}
out_one <- file.path(results_dir, paste0("lite_bench_", machine, "_", stamp, ".csv"))
utils::write.csv(results, out_one, row.names = FALSE)
cat("\nDone. Results saved to", out_one, "\n")
