# First cluster fit (Box 1 of the tutorial)

One brms fit, taken from a laptop to a Slurm cluster. These are the files printed in Box 1.

## What you need first

- R 4.0 or later, on your laptop and on the cluster (or in a container on the cluster)
- the R packages brms and cmdstanr
- CmdStan, installed once with `cmdstanr::install_cmdstan()`
- a cluster account, and from your support team the partition name, the longest wall time, how many jobs you may run at once, and where large files should live

## Steps

1. Copy this folder to the cluster, for example into your scratch or project space.
2. In that folder, make the example data and the output folders.
   ```bash
   Rscript make_data.R
   mkdir -p logs results
   ```
3. Change `--partition=normal` in `first_fit.slurm` to your cluster's partition, then submit.
   ```bash
   sbatch first_fit.slurm        # prints the job ID
   squeue -u $USER               # PD means waiting, R means running
   cat logs/first_fit_<jobID>.out
   sacct -j <jobID> -o JobID,State,Elapsed,AllocCPUS,MaxRSS
   ```
4. The log shows the node, the CPUs the job was given, how many physical cores those are, and the fit time. `sacct` adds the scheduler's elapsed time and peak memory. The fitted model is in `results/first_fit.rds`.

To time the same fit on your laptop, run `Rscript make_data.R`, create a `results` folder, then `Rscript first_fit.R`.

If your cluster runs R in a container, replace the last line of `first_fit.slurm` with, for example, `singularity exec r-ver_4.6.1.sif Rscript first_fit.R`.
