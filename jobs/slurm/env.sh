# jobs/slurm/env.sh
# Sourced by every Slurm job. R 4.6.1 runs inside the Rocker container
# (Singularity or Apptainer). Stan's working files go to node-local /tmp,
# not to shared storage, which on many clusters is slow spinning disk.
module load singularity 2>/dev/null || module load apptainer 2>/dev/null || true
export SIF=$HOME/containers/r-ver_4.6.1.sif
export SINGULARITY_CACHEDIR=$HOME/.singularity
export APPTAINER_CACHEDIR=$SINGULARITY_CACHEDIR
export R_LIBS_USER=$HOME/R/bench-libs-4.6.1
export CMDSTAN=$HOME/cmdstan-4.6.1/cmdstan-2.36.0
export TMPDIR=/tmp/${USER}_${SLURM_JOB_ID:-interactive}_${SLURM_ARRAY_TASK_ID:-0}
mkdir -p "$TMPDIR" "$R_LIBS_USER" "$SINGULARITY_CACHEDIR" "$(dirname "$SIF")"
export RSCRIPT="singularity exec -B /tmp $SIF Rscript"
