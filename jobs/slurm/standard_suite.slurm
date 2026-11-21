#!/bin/bash
#SBATCH --job-name=stan_bench_lite
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --ntasks-per-core=1
#SBATCH --mem=32G
#SBATCH --time=03:00:00
#SBATCH --output=%x_%j.out

# Standard suite (R/bench_stan_lite.R) on 16 CPUs of a Slurm node. On nodes with
# 2 threads per core that is 8 physical cores; add --hint=nomultithread for 16.
# Add --partition for your cluster. From the repository folder,
#   sbatch jobs/slurm/standard_suite.slurm
# Results go to ~/stan_bench_lite/results.
source jobs/slurm/env.sh
echo "Node $(hostname)  cores $SLURM_CPUS_PER_TASK"
$RSCRIPT R/bench_stan_lite.R
rm -rf "$TMPDIR"
