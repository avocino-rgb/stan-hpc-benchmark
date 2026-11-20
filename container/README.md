# Software environment

Every machine runs R 4.6.1, brms 2.23.0, cmdstanr 0.9.0 and CmdStan 2.36.0.

On the two HPC systems everything runs inside the Rocker image `rocker/r-ver:4.6.1` (Ubuntu, gcc), pulled with Singularity or Apptainer:

```
singularity pull r-ver_4.6.1.sif docker://rocker/r-ver:4.6.1
```

The image used here has the labels `org.opencontainers.image.version = R-4.6.1` and `org.opencontainers.image.revision = 211aa050ba52cd98ad617b2093730ae034f7ac72` (source github.com/rocker-org/rocker-versioned2). Check yours with

```
singularity inspect --labels r-ver_4.6.1.sif
```

Packages and CmdStan are installed into the home folder, outside the image, by `setup_packages.R`. The setup jobs in `jobs/gadi/setup.pbs` and `jobs/slurm/setup.sh` pull the image and run it.

On the laptop R 4.6.1 runs natively with the same package versions.

## What was identical and what was not

With the same container and seeds, the two HPC systems gave identical posterior means to full stored precision. Only posterior means were compared, not the draws.

Between the laptop (Apple silicon, clang) and the HPCs (Intel, gcc) the draws differ, so posterior summaries differ slightly. Over 10 fits of the research model (100 paired posterior means), the median difference was 0.013 to 0.018 posterior SDs and the largest was 0.098.
