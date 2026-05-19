# WebRL + WebArena-Lite

WebRL training and evaluation for LLM web agents on the WebArena-Lite benchmark.

## Structure

- `webrl/` -- Core WebRL library (actor, critic, RL training loop)
- `scripts/` -- Training entry points and data processing
- `LLaMA-Factory/` -- Vendored LLaMA-Factory for SFT baseline training
- `evaluation/` -- WebArena-Lite evaluation harness (165 tasks)
- `cluster/` -- RFAI cluster scripts (vLLM serving, eval runner)

## Quick Start

### Training

See the [WebRL README](https://github.com/THUDM/WebRL) for training instructions.

```bash
pip install -e .

# SFT baseline
cd LLaMA-Factory && bash run.sh examples/train_full/llama3_full_policy_web.yaml

# WebRL RL training
bash run_multinode.sh
```

### Evaluation

See [cluster/EVAL_GUIDE.md](cluster/EVAL_GUIDE.md) for step-by-step evaluation instructions.
See [evaluation/WORKFLOW.md](evaluation/WORKFLOW.md) for how the evaluation pipeline works.

## Pretrained Checkpoints

| Model | HuggingFace | WebArena-Lite |
|---|---|---|
| WebRL-LLaMA-3.1-8B | [THUDM/webrl-llama-3.1-8b](https://huggingface.co/THUDM/webrl-llama-3.1-8b) | ~27% |
| WebRL-LLaMA-3.1-70B | [THUDM/webrl-llama-3.1-70b](https://huggingface.co/THUDM/webrl-llama-3.1-70b) | ~33% |
| WebRL-GLM-4-9B | [THUDM/webrl-glm-4-9b](https://huggingface.co/THUDM/webrl-glm-4-9b) | ~29% |

## Attribution

This repo contains code from multiple open-source projects. See [ATTRIBUTION.md](ATTRIBUTION.md) for licenses and citations.
