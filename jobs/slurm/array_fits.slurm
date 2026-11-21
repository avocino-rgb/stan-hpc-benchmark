#!/bin/bash
#SBATCH --job-name=bench_fits
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --ntasks-per-core=1
#SBATCH --mem=6G
#SBATCH --time=04:00:00
#SBATCH --output=logs/bench_%A_%a.out

# Many independent fits as a Slurm array, one fit per task, 4 CPUs each (one
# per chain). On nodes with 2 threads per core that is 2 physical cores with
# their hyperthreads, which gives the most fits per core. For faster single
# fits add  #SBATCH --hint=nomultithread  to get 4 physical cores per fit. FIT_SCRIPT takes the array index as its
# replication number. Add --partition for your cluster. From the repository folder,
#   mkdir -p logs
#   sbatch --array=1-10%20 --export=ALL,FIT_SCRIPT=<script.R> jobs/slurm/array_fits.slurm
# Large arrays may exceed the cluster's MaxArraySize (check with
#   scontrol show config | grep -i MaxArraySize); split the list into parts.
source jobs/slurm/env.sh
: "${FIT_SCRIPT:?set FIT_SCRIPT}"
$RSCRIPT "$FIT_SCRIPT" "$SLURM_ARRAY_TASK_ID"
rm -rf "$TMPDIR"
