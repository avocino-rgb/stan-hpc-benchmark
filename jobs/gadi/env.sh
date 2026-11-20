# jobs/gadi/env.sh
# Sourced by every Gadi job. R 4.6.1 runs inside the Rocker container.
# Set PROJECT to your NCI project code before submitting.
module purge
module load singularity
export SIF=/scratch/$PROJECT/$USER/containers/r-ver_4.6.1.sif
export SINGULARITY_CACHEDIR=/scratch/$PROJECT/$USER/.singularity
export R_LIBS_USER=$HOME/R/bench-libs-4.6.1
export CMDSTAN=$HOME/cmdstan-4.6.1/cmdstan-2.36.0
export RSCRIPT="singularity exec -B /scratch $SIF Rscript"
mkdir -p "$R_LIBS_USER" "$SINGULARITY_CACHEDIR" "$(dirname "$SIF")"
