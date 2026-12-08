library(brms)
dat <- readRDS("data/sim_rep001.rds")
t0  <- Sys.time()
fit <- brm(y ~ time + (time | id), data = dat, chains = 4, cores = 4,
           backend = "cmdstanr", seed = 1)
cat("Fit seconds", round(as.numeric(difftime(Sys.time(), t0, units = "secs"))), "\n")
saveRDS(fit, "results/first_fit.rds")
