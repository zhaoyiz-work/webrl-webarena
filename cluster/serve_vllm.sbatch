#!/bin/bash
#SBATCH --job-name=webrl-vllm
#SBATCH --partition=q1
#SBATCH --nodes=1
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --mem=40G
#SBATCH --time=6:00:00
#SBATCH --output=vllm_serve_%j.log

source ~/miniconda3/etc/profile.d/conda.sh
conda activate vllm-serve

python -m vllm.entrypoints.openai.api_server \
  --model ~/models/webrl-llama-3.1-8b \
  --port 8000 \
  --max-model-len 16384 \
  --dtype bfloat16 \
  --trust-remote-code
