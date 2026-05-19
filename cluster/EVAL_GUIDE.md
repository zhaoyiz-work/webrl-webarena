# WebRL Evaluation Reproduction Guide

Reproduce the WebRL-LLaMA-3.1-8B evaluation on WebArena-Lite (165 tasks).
Expected result: ~26.9% success rate (per paper Table 1).

## What is already done

- [x] `webrl` conda env: torch 2.3.1, transformers 4.44.2, playwright, beartype, tiktoken, lxml
- [x] Playwright chromium browser installed
- [x] visualwebarena cloned and patched (`VAB-WebArena-Lite/visualwebarena/`)
- [x] VAB-WebArena-Lite installed as editable package
- [x] Checkpoint downloaded: `~/models/webrl-llama-3.1-8b/` (59 GB)
- [x] Test configs generated: 165 files in `VAB-WebArena-Lite/config_files/wa/test_webarena_lite/`
- [x] `~/projects/WebRL/serve_vllm.sbatch` — vLLM serving sbatch script
- [x] `~/projects/WebRL/run_eval.sh` — evaluation runner script
- [x] `vllm-serve` conda env with vLLM 0.21.0 installed

## What you need to do

### Step 1: Obtain auto-login cookies

The eval harness needs browser cookies to log into WebArena sites.
Make sure the reverse tunnels are up first (see Prerequisites below).

```bash
source ~/miniconda3/etc/profile.d/conda.sh
conda activate webrl
cd ~/projects/VisualAgentBench/VAB-WebArena-Lite
bash prepare.sh
```

### Step 2: Start the vLLM model server (sbatch)

```bash
export PATH=/opt/slurm/bin:$PATH
cd ~/projects/WebRL
sbatch serve_vllm.sbatch
```

Wait for the job to start, then find which node it landed on:

```bash
squeue --me
```

Note the NODELIST column (e.g. `a100-st-p4d24xlarge-2`).

Verify the server is up:

```bash
curl http://GPUNODE:8000/v1/models
```

You should see the model name in the response. If it fails, check the log:

```bash
cat ~/projects/WebRL/vllm_serve_JOBID.log
```

### Step 3: Run a smoke test (1 task)

Run from the submit node (where reverse tunnels are active):

```bash
cd ~/projects/WebRL
bash run_eval.sh GPUNODE 0 1
```

Replace `GPUNODE` with the node from Step 3. This runs a single task to
verify everything works end-to-end.

### Step 4: Run the full evaluation (165 tasks)

**Option A** — Sequential (simple, ~3-4 hours):

```bash
tmux new -s webrl-eval
cd ~/projects/WebRL
bash run_eval.sh GPUNODE 0 165
```

**Option B** — Parallel via tmux (faster, ~40 min):

```bash
tmux new -s webrl-eval
cd ~/projects/VisualAgentBench/VAB-WebArena-Lite
```

Edit `wa_parallel_run_webrl.sh` and fill in these fields:

```
result_dir='results/webrl-llama-8b'
provider='openai'
model='~/models/webrl-llama-3.1-8b'
planner_ip='http://GPUNODE:8000/v1'
SERVER='localhost'
MAP_SERVER='localhost'
OPENAI_API_KEY='EMPTY'
CONDA_ENV_NAME='webrl'
```

Then run:

```bash
bash wa_parallel_run_webrl.sh
```

### Step 5: Score the results

```bash
source ~/miniconda3/etc/profile.d/conda.sh
conda activate webrl
cd ~/projects/VisualAgentBench/VAB-WebArena-Lite
python score.py results/webrl-llama-8b
```

Output shows per-site breakdown and overall accuracy.

---

## Prerequisites (must be running)

### 1. SSH tunnel to cluster (from your laptop)

```bash
cloud_corp ssh rfai-research-cluster \
  zhaoyiz.submit.rfai-research.rfai.aws.metafb.cloud \
  -A -l zhaoyiz -L 2222:localhost:22
```

### 2. Reverse tunnels from devserver to cluster

Run this FROM the devserver (`devvm49918.atn0.facebook.com`):

```bash
eval $(ssh-agent)
cloud ssh rfai-research-cluster \
  zhaoyiz@zhaoyiz.submit.rfai-research.rfai.aws.metafb.cloud \
  -R 7770:localhost:7770 -R 7780:localhost:7780 -R 8023:localhost:8023 \
  -R 8888:localhost:8888 -R 9999:localhost:9999 -R 3000:localhost:3000
```

### 3. WebArena Docker containers (on devserver)

Ensure all containers are running. Refresh before each eval run:

```bash
# On devserver
bash refresh_website_docker.sh
```

### Checking tunnel and container health

From the cluster submit node:

```bash
# Check tunnels are listening
ss -tlnp | grep -E '7770|7780|8023|8888|9999|3000'

# Check containers respond
for port in 7770 7780 8023 8888 9999; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://localhost:$port)
  echo "Port $port: HTTP $code"
done
```

All ports should show HTTP 200 (GitLab/8023 may take a few minutes to start).

---

## File reference

| File | Purpose |
|---|---|
| `~/projects/WebRL/serve_vllm.sbatch` | Sbatch script to serve model via vLLM |
| `~/projects/WebRL/run_eval.sh` | Convenience script to run eval |
| `~/projects/VisualAgentBench/VAB-WebArena-Lite/run.py` | Main eval entry point |
| `~/projects/VisualAgentBench/VAB-WebArena-Lite/score.py` | Scoring script |
| `~/projects/VisualAgentBench/VAB-WebArena-Lite/wa_parallel_run_webrl.sh` | Parallel eval (tmux) |
| `~/models/webrl-llama-3.1-8b/` | Pretrained checkpoint |

## Expected results

| Model | WebArena-Lite Success Rate |
|---|---|
| **WebRL-LLaMA-3.1-8B** | **~26.9%** |
| WebRL-GLM-4-9B | ~29.1% |
| WebRL-LLaMA-3.1-70B | ~32.7% |
