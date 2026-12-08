# Simulates the example dataset for Box 1: 100 people observed on 20 days,
# with a random intercept and a random slope for time. Fixed seed.
set.seed(2026)
n_people <- 100; n_days <- 20
id   <- rep(seq_len(n_people), each = n_days)
time <- rep(0:(n_days - 1), times = n_people) / 10
u0   <- rnorm(n_people, 0, 1)
u1   <- rnorm(n_people, 0, 0.3)
y    <- 1 + u0[id] + (0.5 + u1[id]) * time + rnorm(length(id), 0, 0.8)
dir.create("data", showWarnings = FALSE)
saveRDS(data.frame(id = id, time = time, y = y), "data/sim_rep001.rds")
cat("Wrote data/sim_rep001.rds\n")
