# container/setup_packages.R
# Installs the pinned package versions into R_LIBS_USER and builds CmdStan 2.36.0
# at CMDSTAN, inside the rocker/r-ver:4.6.1 container. Safe to rerun; it skips
# what is already there. Ends with SETUP OK when everything works.
lib <- Sys.getenv("R_LIBS_USER")
.libPaths(c(lib, .libPaths()))
# The container's own CRAN setting is a dated Posit snapshot with Ubuntu binaries.
options(Ncpus = 1)
cat("R", R.version.string, "\nLibrary", lib, "\nRepos", getOption("repos"), "\n\n")

if (!requireNamespace("remotes", quietly = TRUE)) install.packages("remotes", lib = lib)
have <- function(p, v) requireNamespace(p, quietly = TRUE) &&
  as.character(packageVersion(p)) == v

if (!have("brms", "2.23.0"))
  remotes::install_version("brms", version = "2.23.0", lib = lib, upgrade = "never")
if (!have("cmdstanr", "0.9.0"))
  remotes::install_github("stan-dev/cmdstanr@v0.9.0", lib = lib, upgrade = "never")
for (p in c("posterior", "loo"))
  if (!requireNamespace(p, quietly = TRUE)) install.packages(p, lib = lib)

cs <- Sys.getenv("CMDSTAN")
if (!file.exists(file.path(cs, "bin", "stanc"))) {
  dir.create(dirname(cs), showWarnings = FALSE, recursive = TRUE)
  cmdstanr::install_cmdstan(dir = dirname(cs), version = "2.36.0", cores = 1, quiet = FALSE)
}
cmdstanr::set_cmdstan_path(cs)

cat("\nInstalled versions\n")
print(c(R        = paste(R.version$major, R.version$minor, sep = "."),
        brms     = as.character(packageVersion("brms")),
        cmdstanr = as.character(packageVersion("cmdstanr")),
        cmdstan  = cmdstanr::cmdstan_version()))

# Smoke test. Compile and sample a tiny model.
library(brms)
d <- data.frame(y = rnorm(50))
f <- brm(y ~ 1, data = d, backend = "cmdstanr", chains = 1, iter = 400,
         refresh = 0, silent = 2, seed = 1)
cat("\nSmoke test mean", round(fixef(f)[1, 1], 3), "\nSETUP OK\n")
