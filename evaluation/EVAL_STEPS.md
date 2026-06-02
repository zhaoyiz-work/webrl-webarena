# Evaluation Guide

Run WebRL pretrained checkpoints on the WebArena-Lite benchmark (165 tasks).

## Prerequisites

### 1. WebArena Docker containers

Five websites must be running on a host machine (e.g., a devserver):

| Service        | Port | Docker image |
|----------------|------|--------------|
| Shopping       | 7770 | `shopping_final_0712` |
| Shopping Admin | 7780 | `shopping_final_0712` (same container, `/admin` path) |
| GitLab         | 8023 | see `environment_docker/README.md` |
| Wikipedia      | 8888 | `ghcr.io/kiwix/kiwix-serve:3.3.0` with zim file |
| Reddit         | 9999 | `postmill-populated-exposed-withimg` |

See `environment_docker/README.md` for setup details.

### 2. Network access

The machine running the evaluation (the "eval node") must be able to reach the WebArena services at `localhost:<port>`. If services are on a different machine, use reverse SSH tunnels:

```bash
# From the machine hosting Docker, tunnel to the eval node:
ssh <eval-node> \
  -R 7770:localhost:7770 -R 7780:localhost:7780 -R 8023:localhost:8023 \
  -R 8888:localhost:8888 -R 9999:localhost:9999
```

Verify connectivity from the eval node:

```bash
for port in 7770 7780 8023 8888 9999; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://localhost:$port)
  echo "Port $port: HTTP $code"
done
```

### 3. Python environment

```bash
conda activate webrl
cd evaluation
pip install -e .
pip install playwright beartype tiktoken opencv-python-headless aiolimiter lxml \
    text-generation dashscope evaluate nltk scikit-image
playwright install chromium
python -c "import nltk; import ssl; ssl._create_default_https_context = ssl._create_unverified_context; nltk.download('punkt'); nltk.download('punkt_tab')"
```

### 4. Model checkpoint

Download a pretrained checkpoint:

```bash
pip install huggingface_hub[cli]
huggingface-cli download THUDM/webrl-llama-3.1-8b --local-dir ~/models/webrl-llama-3.1-8b
```

### 5. vLLM (for model serving)

Install in a separate conda env to avoid dependency conflicts:

```bash
conda create -n vllm-serve python=3.10 -y
conda activate vllm-serve
pip install vllm==0.5.5
pip install 'transformers>=4.40,<4.44'
```

## Running the Evaluation

### Step 1: Generate test config files

```bash
conda activate webrl
cd evaluation

export DATASET=webarena
export SHOPPING="http://localhost:7770"
export SHOPPING_ADMIN="http://localhost:7780/admin"
export REDDIT="http://localhost:9999"
export GITLAB="http://localhost:8023"
export WIKIPEDIA="http://localhost:8888/wikipedia_en_all_maxi_2022-05/A/User:The_other_Kiwix_guy/Landing"
export MAP="http://localhost:3000"
export HOMEPAGE="http://localhost:4399"

python scripts/generate_test_data.py
```

This creates 165 per-task JSON files in `config_files/wa/test_webarena_lite/`.

### Step 2: Obtain auto-login cookies

```bash
bash prepare.sh
```

Creates cookie files in `.auth/` for each website. Re-run this before each evaluation session.

### Step 3: Start the vLLM model server

On a GPU node (e.g., via Slurm):

```bash
conda activate vllm-serve
python -m vllm.entrypoints.openai.api_server \
  --model ~/models/webrl-llama-3.1-8b \
  --port 8000 \
  --max-model-len 16384 \
  --dtype bfloat16 \
  --trust-remote-code
```

Verify:

```bash
curl http://<gpu-node>:8000/v1/models
```

### Step 4: Run evaluation

From the eval node (must have access to WebArena services at localhost):

```bash
conda activate webrl
cd evaluation

export DATASET=webarena
export SHOPPING="http://localhost:7770"
export SHOPPING_ADMIN="http://localhost:7780/admin"
export REDDIT="http://localhost:9999"
export GITLAB="http://localhost:8023"
export WIKIPEDIA="http://localhost:8888/wikipedia_en_all_maxi_2022-05/A/User:The_other_Kiwix_guy/Landing"
export MAP="http://localhost:3000"
export HOMEPAGE="http://localhost:4399"
export OPENAI_API_KEY="EMPTY"

python run.py \
  --instruction_path agent/prompts/jsons/p_webrl.json \
  --test_start_idx 0 \
  --test_end_idx 165 \
  --result_dir results/webrl-llama-8b \
  --test_config_base_dir config_files/wa/test_webarena_lite \
  --provider openai \
  --mode completion \
  --model ~/models/webrl-llama-3.1-8b \
  --planner_ip "http://<gpu-node>:8000/v1" \
  --stop_token "<|eot_id|>" \
  --temperature 0.0 \
  --max_obs_length 0 \
  --max_tokens 2048 \
  --viewport_width 1280 \
  --viewport_height 720 \
  --action_set_tag webrl_id \
  --observation_type webrl
```

To run in parallel (7 processes, ~15 min instead of ~80 min):

```bash
for range in "0 24" "24 48" "48 72" "72 96" "96 120" "120 144" "144 165"; do
  start=$(echo $range | cut -d" " -f1)
  end=$(echo $range | cut -d" " -f2)
  nohup python run.py \
    --test_start_idx $start --test_end_idx $end \
    ... [same flags as above] ... \
    > eval_${start}_${end}.log 2>&1 &
done
```

### Step 5: Score results

```bash
python score.py results/webrl-llama-8b
```

## Results

### Where results are saved

All output goes to the `--result_dir` directory (e.g., `results/webrl-llama-8b/`):

```
results/webrl-llama-8b/
  config.json              # Run configuration
  actions/                 # Per-task results
    0.json                 # Task 0 result
    1.json                 # Task 1 result
    ...
  render_0.html            # Task 0 full trace (viewable in browser)
  render_1.html            # Task 1 full trace
  ...
  screehshots/             # Per-task, per-step browser screenshots
    0/                     # Task 0 screenshots
      0.png                # Step 0
      1.png                # Step 1
      ...
  traces/                  # Playwright trace files
  export.txt               # Per-task pass/fail for external analysis
```

### Result file format

Each `actions/<id>.json` contains:

```json
{
  "task_id": 0,
  "score": 1.0,
  "actions": [
    "do(action=\"Click\", element=\"7\")",
    "do(action=\"Click\", element=\"27\")",
    "exit(message=\"The answer is ...\")"
  ]
}
```

### Score meanings

| Score | Meaning |
|-------|---------|
| 1.0   | **PASS** -- agent completed the task correctly |
| 0.0   | **FAIL** -- agent completed but gave wrong answer or wrong action |
| -0.1  | **ERROR** -- agent failed to produce valid actions (parsing failures) |

### score.py output

`score.py` prints:

- **Partial accuracy** -- successes / tasks that produced results
- **Overall accuracy** -- successes / 165 (total tasks)
- **Per-site breakdown** -- success rate for each website (shopping, shopping_admin, gitlab, reddit, wikipedia)
- **Per-site success IDs** -- which original WebArena task IDs passed, grouped by site

### Render files

`render_<id>.html` files are self-contained HTML traces viewable in any browser. Each contains:

- Task description and ground truth
- Each step's URL and accessibility tree observation
- The model's action at each step
- Embedded screenshots

### Expected results

| Model | Overall Accuracy |
|-------|-----------------|
| WebRL-LLaMA-3.1-8B | ~27% |
| WebRL-GLM-4-9B | ~29% |
| WebRL-LLaMA-3.1-70B | ~33% |
