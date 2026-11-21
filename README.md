# stan-hpc-benchmark

Benchmarking Bayesian model fits in R and Stan on a laptop, a university cluster and a national supercomputer.

Andrea Vocino, Julian Vreugdenburg and Goce Mitreski. Presented at eResearch Australasia 2027.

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
- The clusters win on volume. A Gadi node ran 332 small-model fits an hour against 245 on the laptop.
- A Slurm "CPU" may be a hyperthread. With `--hint=nomultithread` each Deakin HPC fit got 4 physical cores and ran about 23% faster (median 3,431 s against 4,428 s on the same three fits), but used twice the physical cores. For throughput the default is better; for turnaround on a few fits, ask for physical cores.
- The same container gave identical posterior means on both HPC systems. The laptop agreed with them within 0.1 posterior SDs.

`analysis/summarise_results.R` reproduces these figures from the files in `results/`.

## What is here

| Folder | Contents |
|---|---|
| `R/` | `bench_stan_lite.R`, the standard suite. Two Stan models written directly in Stan (a nonlinear location-scale decay model and a linear mixed model), timed on compile, one fit, one chain and several fits at once. Needs only cmdstanr. |
| `container/` | How to build the software environment, and `setup_packages.R`, which installs the pinned versions. |
| `jobs/gadi/` | PBS jobs for NCI Gadi. Setup, standard suite, and the 1, 4 and 12 fits per node packing test. |
| `jobs/slurm/` | Slurm jobs for a university cluster. Setup, standard suite, and an array job for many independent fits. |
| `results/standard_suite/` | Standard suite results for the three machines. |
| `results/research_model/` | Seconds per fit for 10 matched fits of the research model on each machine, the packing test, and the hyperthreading test. |
| `analysis/` | Script that summarises the results. |

The research model itself (data generation and model code) belongs to a simulation study in progress and will be added when that study is published. The job scripts take any one-fit R script through `FIT_SCRIPT`.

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

## Acknowledgements

This work used the NCI Gadi supercomputer and the Deakin University Central HPC.
