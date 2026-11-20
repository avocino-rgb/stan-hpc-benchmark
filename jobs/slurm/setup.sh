#!/bin/bash
# jobs/slurm/setup.sh
# One-off setup on a Slurm cluster. Run inside an interactive session in tmux,
# from the repository folder, for example
#   tmux new -s setup
#   srun --cpus-per-task=4 --mem=16G --time=02:00:00 --pty bash
#   bash jobs/slurm/setup.sh 2>&1 | tee setup.log
# Pulls the container, installs the pinned packages and builds CmdStan.
# Ends with SETUP OK. Safe to rerun.
set -e
source jobs/slurm/env.sh
echo "Node $(hostname)   TMPDIR $TMPDIR"
if [ ! -f "$SIF" ]; then
  singularity pull "$SIF" docker://rocker/r-ver:4.6.1
fi
sha256sum "$SIF"
$RSCRIPT container/setup_packages.R
rm -rf "$TMPDIR"
