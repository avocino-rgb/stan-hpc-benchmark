# stan-hpc-benchmark

Benchmarking Bayesian model fits in R and Stan on a laptop, a university cluster and a national supercomputer.

Andrea Vocino, Deakin University. Companion code and data for the tutorial "Where should a Bayesian simulation study run? A laptop, a university cluster and a national supercomputer compared".

All data are simulated from fixed seeds. No real or personal data are used.

## The question

A simulation study can need thousands of Bayesian fits. Where should they run? We timed the same models, data and seeds on three machines.

| Machine | Processor | Used per fit | Software |
|---|---|---|---|
| MacBook Pro | Apple M4 Max | 4 physical cores | R 4.6.1, native |
| Deakin Central HPC | Intel Xeon Gold 6240R, 2.4 GHz | 4 CPUs = 2 physical cores with hyperthreading | R 4.6.1 in a container (Apptainer) |
| NCI Gadi | Intel Xeon Platinum 8274, 3.2 GHz | 4 physical cores | R 4.6.1 in a container (Singularity) |

Every machine used brms 2.23.0, cmdstanr 0.9.0 and CmdStan 2.36.0. Each fit runs 4 chains, one CPU per chain. The Deakin HPC nodes have 48 physical cores shown to Slurm as 96 CPUs, so a 4-CPU request gives 2 physical cores and their hyperthreads.

## Main results

- Per fit, the laptop was fastest. On a nonlinear location-scale model with 300 people over 30 days, the median fit took 9.9 minutes on the laptop, about 24 minutes on a Gadi node with room, and 44 to 58 minutes on cluster nodes running many fits at once.
- Filling a node slows every fit. On one Gadi node the same fit took 24 minutes with 1 or 4 fits running and 58 minutes with 12. Output rose only 21%, from 10.1 to 12.2 fits per node-hour.
- At the same load of 3 fits at once, the laptop ran 245 small-model fits an hour, Gadi 163 and the Deakin HPC 128. The clusters win on volume: a whole Gadi node ran 339 an hour with 12 fits at once. Per physical core, logged inside each job, the laptop and the Deakin HPC were close (20.4 against 17.6 fits per hour) and Gadi at 12 fits per node gave 7.1.
- A Slurm "CPU" may be a hyperthread. With `--hint=nomultithread` each Deakin HPC fit got 4 physical cores and ran about 23% faster (median 3,431 s against 4,428 s on the same three fits), but used twice the physical cores. For throughput the default is better; for turnaround on a few fits, ask for physical cores.
- How busy the node is can matter as much as the machine. With a whole idle node to itself (`--exclusive`), the same three Deakin HPC fits (reps 8 to 10) took 1,191 to 1,369 s, median 1,220 s. On shared nodes they had taken 2,165 to 4,563 s (median 4,428 s), so in these observed shared-node runs they took 1.8 to 3.6 times as long. With 1 to 4 fits per Gadi node they took 1,403 to 1,567 s, and on the laptop 565 to 753 s. On an idle node each chain can run on its own physical core, so this is the best case for that hardware.
- The same container gave the same stored posterior means and effective sample sizes on both HPC systems. For the laptop, 97 of 100 posterior-mean comparisons with the university cluster were within two combined Monte Carlo standard errors. These are descriptive checks of ten matched fits per machine.

## A full study in practice

The research model was then used for a full simulation study of 4,400 fits plus 387 refits at twice the iterations (386 with a recorded time). Replications 1 to 15 ran on Gadi, 12 fits per node, and the rest on the Deakin Central HPC as a Slurm array, 20 fits at a time.

| | Fits | Fit-hours | CPU-hours |
|---|---|---|---|
| NCI Gadi, first fits | 660 | 369 | 1,476 |
| Deakin Central HPC, first fits | 3,733 | 3,987 | 15,948 |
| Deakin Central HPC, refits | 386 | 734 | 2,936 |
| All timed fits | 4,779 | 5,090 | 20,360 |
| 7 timeouts at the 6-hour limit | 7 | 42 | 168 |
| Known total (one refit untimed) | | 5,132 | 20,528 |

- On the Deakin HPC the work took about 11 days of elapsed time at 20 fits at a time. Gadi took 31.8 node-hours (3,047 service units) for its share.
- The six model variants ranged from a median of 14 minutes per fit for the linear model to 81 minutes for the largest nonlinear model, and up to about 2.5 hours in the hardest design.
- 7 fits stopped at a 6-hour time limit and 387 needed a refit. Budget for both. A refit at twice the iterations took 1.5 to 3 times as long as a typical first fit, since the fits that fail are the hard ones.
- Gadi's billing matched the measured fit time closely (1,476 CPU-hours of fitting against 1,524 core-hours charged), so packed nodes wasted little.

- **Forecasting the workload.** Using 5 replications per condition (44 conditions, 220 fits) as a pilot, a simple forecast (mean fit time plus expected refits, divided by fits at once) predicted the remaining university-cluster work (3,520 first fits and their refits) about 1% high, 4,452 against 4,407 fit-hours. Over 500 random pilots drawn within this study the ratio of forecast to observed had a median of 1.00, with 90% between 0.92 and 1.09. Single conditions were much less reliable (ratios 0.56 to 2.15), because 5 fits rarely catch convergence failures. Forecast across all conditions together, not condition by condition.
- **Where the calendar time went.** The Deakin main run (4,075 jobs) took 11.2 days and the 20 slots were busy 88% of the time. Other users barely delayed it, since jobs started within seconds. The idle 12% came from splitting the study into four arrays with separate limits, and from one 15-hour pause between batches. One array with one limit, and chained follow-up jobs, would have kept the slots full.
- **Do the machines agree?** On 10 matched fits per machine (100 parameter comparisons per pair), each difference in posterior means was compared with the pair's combined Monte Carlo error. The two clusters, same container and seeds, gave the same stored summaries. For the laptop, 97 of 100 comparisons were inside twice the combined error. This is a descriptive check, not a formal test.

The files are in `results/full_study/` and `results/research_model/agreement_pair_tests.csv`.

To rerun these checks from the repository files alone, start R in the repository root and run

```r
source("analysis/forecast_check.R")   # Step 4, uses results/full_study/fit_times_full_study.csv
source("analysis/agreement_check.R")  # Step 5, uses results/research_model/agreement_inputs.csv
```

`fit_times_full_study.csv` has one row per fit attempt (model, condition, replication, machine, first fit or refit, fit hours, converged, timeout). It holds no estimates. `agreement_inputs.csv` has the posterior SD and bulk ESS of each matched fit, with posterior means centred across machines for each replication and parameter, which keeps every difference between machines exact. Models are labelled A to F and conditions by number.

`analysis/summarise_results.R` reproduces these figures from the files in `results/`.

## What is here

| Folder | Contents |
|---|---|
| `R/` | `bench_stan_lite.R`, the standard suite. Two Stan models written directly in Stan (a nonlinear location-scale model and a linear mixed model), timed on compile, one fit, one chain and several fits at once. Needs only cmdstanr. |
| `container/` | How to build the software environment, and `setup_packages.R`, which installs the pinned versions. |
| `jobs/gadi/` | PBS jobs for NCI Gadi. Setup, standard suite (also a version that logs CPU placement), and the 1, 4 and 12 fits per node packing test. |
| `jobs/slurm/` | Slurm jobs for a university cluster. Setup, standard suite (also a version that logs CPU placement), and an array job for many independent fits. |
| `results/standard_suite/` | Standard suite results. The figures reported in the tutorial are the laptop (November 2026, confirmed by a rerun on 8 December) and the two `_placement_logged` files for the clusters (8 and 9 December 2026, R 4.6.1 container, CPU placement logged). The earlier November cluster files are kept for reference. |
| `results/full_study/` | Run time of the full simulation study by machine, and by model variant on the Deakin HPC. |
| `results/research_model/` | Seconds per fit for 10 matched fits of the research model on each machine, the packing test, the hyperthreading test, and the idle-node test. |
| `examples/first_fit/` | The first cluster fit from Box 1 of the tutorial. An R script, a Slurm job, a script that simulates the example data, and a README listing what to install first. |
| `analysis/` | `summarise_results.R` summarises the benchmark results. `forecast_check.R` and `agreement_check.R` rerun the forecast and agreement checks from the files in `results/`. |

The code for the research model and for the six models in the full study is not included. The job scripts take any one-fit R script through `FIT_SCRIPT`.

## Running the standard suite

On a laptop, with R, cmdstanr and CmdStan installed,

```
Rscript R/bench_stan_lite.R
```

It takes about 10 to 30 minutes and writes a CSV to `~/stan_bench_lite/results`.

On a Slurm cluster, first set up the container once with `jobs/slurm/setup.sh`, then `sbatch jobs/slurm/standard_suite.slurm`.

On NCI Gadi every job is charged to an NCI project, so the Gadi jobs take your project code (for example `ab12`) when you submit them. From the repository folder,

```
qsub -P ab12 -l storage=scratch/ab12 -v PROJECT=ab12 jobs/gadi/setup.pbs
qsub -P ab12 -l storage=scratch/ab12 -v PROJECT=ab12 jobs/gadi/standard_suite.pbs
```

`-P` sets the project to charge, `-l storage` gives the job access to the project's scratch space where the container is kept, and `-v PROJECT` passes the code to the scripts.

## Practical points

- Benchmark your own model. Small models scale differently from large ones.
- Measure throughput, fits per hour for the whole study, not only seconds per fit.
- For large models, spread fits across nodes rather than filling one node.
- Keep Stan's working files in node-local `/tmp`, not on shared storage.
- Check what a Slurm CPU is on your cluster (`scontrol show node <name>`, ThreadsPerCore). If it is 2, a 4-CPU fit runs on 2 physical cores.
- Fix seeds and pin R and Stan versions so every fit can run on any machine and results can be merged.

## Licence

Code under the MIT licence. Result files under CC BY 4.0.

## How to cite

Vocino, A. (2026). *stan-hpc-benchmark: Code, job scripts and timing data for "Where should a Bayesian simulation study run?"* [Computer software]. Zenodo. https://doi.org/10.5281/zenodo.24968244

## Acknowledgements

This research was undertaken with the assistance of resources and services from the National Computational Infrastructure (NCI), which is supported by the Australian Government. It also used the Deakin University Central HPC. Thanks to Goce Mitreski and Julian Vreugdenburg for helpful discussions about the benchmarks and the university cluster.
