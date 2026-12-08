#!/bin/bash
#SBATCH --job-name=first_fit
#SBATCH --partition=normal
#SBATCH --cpus-per-task=4
#SBATCH --mem=6G
#SBATCH --time=02:00:00
#SBATCH --output=logs/first_fit_%j.out

CPUS=$(grep Cpus_allowed_list /proc/self/status | cut -f2)
echo "Node $(hostname)  CPUs $CPUS"
lscpu -p=CPU,CORE,SOCKET | grep -v '^#' | awk -F, -v a="$CPUS" \
  'BEGIN{n=split(a,p,",");for(i=1;i<=n;i++){m=split(p[i],r,"-");
   if(m==2){for(j=r[1];j<=r[2];j++)ok[j]=1}else ok[r[1]]=1}}
   ok[$1]{c[$3"-"$2]=1} END{k=0;for(x in c)k++;print "Physical cores",k}'
export TMPDIR=/tmp/$SLURM_JOB_ID && mkdir -p "$TMPDIR"
Rscript first_fit.R
