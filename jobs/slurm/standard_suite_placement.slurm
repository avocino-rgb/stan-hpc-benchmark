#!/bin/bash
#SBATCH --job-name=stan_bench_lite
#SBATCH --partition=normal
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=16
#SBATCH --mem=32G
#SBATCH --time=02:00:00
#SBATCH --output=%x_%j.out

# Standard suite on the Deakin Central HPC, rerun for the BRM tutorial (Dec 2026).
# Same request as the November run (16 CPUs, 4 fits at once in Test 4), but
# inside the R 4.6.1 container like every other cluster fit in the paper, and
# logging which CPUs the job got and how many physical cores they are.
# Submit from ~/stan_bench_lite with   sbatch bench_lite_placement.slurm
# Takes about 40 minutes. Results go to ~/stan_bench_lite/results.
source ~/IE_Simulation/03_code/hpc/hpc_env.sh

placement () {
  CPUS=$(grep Cpus_allowed_list /proc/self/status | cut -f2)
  PHYS=$(lscpu -p=CPU,CORE,SOCKET | grep -v '^#' | awk -F, -v a="$CPUS" '
    BEGIN{n=split(a,p,",");for(i=1;i<=n;i++){m=split(p[i],r,"-");
      if(m==2){for(j=r[1];j<=r[2];j++)ok[j]=1}else ok[r[1]]=1}}
    ok[$1]{c[$3"-"$2]=1} END{k=0;for(x in c)k++;print k}')
  ALLOC=$(scontrol show node "$(hostname)" | grep -o 'CPUAlloc=[0-9]*')
  echo "PLACEMENT $1  node $(hostname)  CPUs $CPUS  physical cores $PHYS  node $ALLOC of 96"
}

placement start
$RSCRIPT ~/stan_bench_lite/bench_stan_lite.R
placement end
rm -rf "$TMPDIR"
