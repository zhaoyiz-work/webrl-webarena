#!/bin/bash
# WebRL Evaluation Script
# Run this on the submit node (in tmux) after starting vLLM via sbatch.
# Usage: bash run_eval.sh <vllm_node> [start_idx] [end_idx]
# Example: bash run_eval.sh a100-st-p4d24xlarge-2 0 165

VLLM_NODE="${1:?Usage: bash run_eval.sh <vllm_node> [start_idx] [end_idx]}"
START_IDX="${2:-0}"
END_IDX="${3:-165}"

source ~/miniconda3/etc/profile.d/conda.sh
conda activate webrl

export DATASET=webarena
export SHOPPING="http://localhost:7770"
export SHOPPING_ADMIN="http://localhost:7780/admin"
export REDDIT="http://localhost:9999"
export GITLAB="http://localhost:8023"
export WIKIPEDIA="http://localhost:8888/wikipedia_en_all_maxi_2022-05/A/User:The_other_Kiwix_guy/Landing"
export MAP="http://localhost:3000"
export HOMEPAGE="http://localhost:4399"
export OPENAI_API_KEY="EMPTY"

cd ~/projects/VisualAgentBench/VAB-WebArena-Lite

python run.py \
  --instruction_path agent/prompts/jsons/p_webrl.json \
  --test_start_idx ${START_IDX} \
  --test_end_idx ${END_IDX} \
  --result_dir results/webrl-llama-8b \
  --test_config_base_dir config_files/wa/test_webarena_lite \
  --provider openai \
  --mode completion \
  --model ~/models/webrl-llama-3.1-8b \
  --planner_ip "http://${VLLM_NODE}:8000/v1" \
  --stop_token "<|eot_id|>" \
  --temperature 0.0 \
  --max_obs_length 0 \
  --max_tokens 2048 \
  --viewport_width 1280 \
  --viewport_height 720 \
  --action_set_tag webrl_id \
  --observation_type webrl
