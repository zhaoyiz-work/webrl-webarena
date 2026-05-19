# WebArena-Lite Evaluation Workflow

## Overview

WebArena-Lite evaluates LLM web agents on 165 real-world web tasks across 5 self-hosted websites (Shopping, Shopping Admin, GitLab, Reddit, Wikipedia) plus a MAP service. The agent interacts with live websites through a browser, taking actions step-by-step until it either answers the question or hits a 30-step limit.

## Architecture

```
 Model (vLLM)             Eval Harness (run.py)              Browser (Playwright)
 +----------+             +-------------------+              +------------------+
 |          |<-- prompt --|                   |<-- observe --|                  |
 |  LLaMA   |             |  Agent Loop       |              |  Live Website    |
 |  8B/70B  |-- action -->|  (up to 30 steps) |-- execute -->|  (Docker)        |
 |          |             |                   |              |                  |
 +----------+             +---------+---------+              +------------------+
                                    |
                                    v
                          +---------------+
                          |  Evaluator    |
                          |  (score 0/1)  |
                          +---------------+
```

## Model Input

At each step, the model receives a **simplified HTML** representation of the current webpage. This is NOT the raw page source. A JavaScript script runs in the browser to:

1. Traverse the DOM
2. Keep only visible/interactive elements
3. Assign each element a numeric `id`
4. Annotate elements with `data-bbox` (bounding box) and `data-text` (visible text)

Example observation (Shopping Admin dashboard):

```html
<html data-bbox="0,0,1280,720">
  <body data-bbox="0,0,1280,1618">
    <img id="0" title="Magento Admin Panel" data-bbox="27,17,35,41">
    <span id="1" data-text="Dashboard" data-bbox="14,112,60,13"> Dashboard </span>
    <span id="2" data-text="Sales" data-bbox="30,174,28,13"> Sales </span>
    <span id="3" data-text="Catalog" data-bbox="22,236,44,13"> Catalog </span>
    <span id="7" data-text="REPORTS" data-bbox="14,484,60,13"> REPORTS </span>
    ...
  </body>
</html>
```

The model also receives:
- The task instruction (e.g., "What are the top-3 best-selling product in Jan 2023")
- Action history from previous steps (with simplified observations for earlier turns)

The prompt is constructed by `WebRLPromptConstructor` in `agent/prompts/prompt_constructor.py` using LLaMA-3 chat template tokens.

## Model Output

The model outputs a **structured action string** in one of these formats:

### Navigation actions

```python
do(action="Click", element="7")                                     # click element by id
do(action="Type", argument="search query", element="24")             # type into input field
do(action="Select Dropdown Option", argument="Month", element="22")  # select from dropdown
do(action="Hover", element="5")                                      # hover over element
do(action="Scroll Up")                                               # scroll the page
do(action="Scroll Down")
do(action="Press Enter")
do(action="Go Backward")                                            # browser back
do(action="Go Forward")                                             # browser forward
```

### Termination

```python
exit(message="The answer is XYZ")   # stop and provide final answer
```

The model can also prepend a comment line starting with `#` for chain-of-thought reasoning:

```python
# Element: the 'REPORTS' section on the left sidebar
do(action="Click", element="7")
```

## How Actions Are Executed

The action string is parsed by `create_webrl_id_based_action()` in `browser_env/actions.py`:

1. **Parse** -- the action string is parsed as a Python AST to extract the function name, action type, element id, and arguments
2. **Map to Playwright** -- each action type maps to a Playwright browser command:
   - `Click` -> `page.click(element_selector)`
   - `Type` -> `page.fill(element_selector, text)`
   - `Select Dropdown Option` -> `page.select_option(element_selector, value)`
   - `Scroll` -> `page.mouse.wheel(0, delta)`
   - `exit` -> stop the loop, record the message for evaluation
3. **Execute** -- Playwright performs the action on the live browser page
4. **Wait** -- the page loads/updates
5. **Re-observe** -- the new page state is captured as a fresh simplified HTML for the next step

If the model produces an unparseable action, it counts as a parsing failure. After `parsing_failure_th` (default 5) consecutive failures, the task terminates early with score -0.1.

## How Correctness Is Judged

Each task defines its evaluation criteria in the config JSON under the `eval` field. Multiple evaluators can be combined (all must pass for score=1.0).

### Evaluation types

**1. `string_match`** -- checks the agent's exit message for required strings

```json
{
  "eval_types": ["string_match"],
  "reference_answers": {
    "must_include": ["Impulse Duffle", "Overnight Duffle", "Hawkeye Yoga Short-32-Blue"]
  }
}
```

The agent's `exit(message="...")` must contain all required strings (case-insensitive).
Variants: `must_include` (all must appear), `exact_match` (exact string match).

**2. `url_match`** -- checks the browser's final URL

```json
{
  "eval_types": ["url_match"],
  "reference_url": "http://localhost:8023/byteblaze/a11yproject.com/-/merge_requests/new"
}
```

The browser must be on the expected URL when the agent terminates.

**3. `program_html`** -- runs JavaScript against the final page DOM

```json
{
  "eval_types": ["program_html"],
  "program_html": [
    {
      "url": "http://localhost:9999/f/food/...",
      "locator": "document.querySelector('.comment-body').textContent",
      "required_contents": { "must_include": ["Great recipe"] }
    }
  ]
}
```

Navigates to a URL, executes a JS locator to extract page content, and checks if the required content is present. This verifies side effects -- e.g., did the agent actually post a comment, change a setting, or create a merge request.

### Scoring

- **1.0** -- all evaluators pass
- **0.0** -- at least one evaluator fails (agent completed but wrong answer/action)
- **-0.1** -- agent failed to produce valid actions (parsing failures)

### Combined evaluation

Tasks can use multiple eval types simultaneously. For example, a task might require both navigating to the correct URL AND having specific content on the page. The final score is the product of all evaluator scores.

## Concrete Example: Task 0

**Task:** "What are the top-3 best-selling product in Jan 2023"
**Site:** Shopping Admin (Magento)
**Ground truth:** Impulse Duffle, Overnight Duffle, Hawkeye Yoga Short-32-Blue

```
Step 1: Agent sees admin dashboard sidebar
        -> do(action="Click", element="7")                              # click REPORTS

Step 2: Agent sees reports menu
        -> do(action="Click", element="27")                             # click Bestsellers

Step 3: Agent sees bestsellers report with date filters
        -> do(action="Select Dropdown Option", argument="Month", element="22")

Step 4: -> do(action="Type", argument="01/01/2023", element="24")       # From date
Step 5: -> do(action="Type", argument="01/31/2023", element="27")       # To date

Step 6: -> do(action="Click", element="18")                             # Show Report

Step 7: -> do(action="Scroll Down")                                     # see results

Step 8: -> exit(message="Top-3 bestselling products are Overnight Duffle,
           Hawkeye Yoga Short-32-Blue, and Impulse Duffle")

Evaluation: string_match with must_include
  - "Impulse Duffle" in message? YES
  - "Overnight Duffle" in message? YES
  - "Hawkeye Yoga Short-32-Blue" in message? YES
  -> Score: 1.0 (PASS)
```

## File Reference

- `run.py` -- Main eval loop: load task, launch browser, agent loop, evaluate
- `browser_env/processors.py` -- `TextObervationProcessorWebRL`: generates simplified HTML from live page
- `browser_env/actions.py` -- `create_webrl_id_based_action()`: parses model output to Playwright actions
- `agent/prompts/prompt_constructor.py` -- `WebRLPromptConstructor`: builds model prompt with history
- `evaluation_harness/evaluators.py` -- `StringEvaluator`, `URLExactEvaluator`, `HTMLContentExactEvaluator`
- `config_files/wa/test_webarena_lite.raw.json` -- All 165 task definitions with eval criteria
- `score.py` -- Aggregates per-task scores into final metrics
