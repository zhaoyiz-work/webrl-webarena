# Attribution

This repository contains code from the following open-source projects, all under the MIT License.

## WebRL

**Source:** https://github.com/THUDM/WebRL
**License:** MIT
**Files:** `webrl/`, `scripts/`, `extras/`, `hparams/`, `setup.py`, `requirements.txt`, `run_multinode.sh`, `LLaMA-Factory/`

```bibtex
@article{qi2024webrl,
  title={WebRL: Training LLM Web Agents via Self-Evolving Online Curriculum Reinforcement Learning},
  author={Qi, Zehan and Liu, Xiao and Iong, Iat Long and Lai, Hanyu and Sun, Xueqiao and Yang, Xinyue and Sun, Jiadai and Yang, Yu and Yao, Shuntian and Zhang, Tianjie and others},
  journal={arXiv preprint arXiv:2411.02337},
  year={2024}
}
```

## VisualAgentBench / VAB-WebArena-Lite

**Source:** https://github.com/THUDM/VisualAgentBench
**License:** MIT
**Files:** `evaluation/` (agent, evaluation_harness, llms, config_files, run.py, score.py, etc.)

```bibtex
@article{liu2024visualagentbench,
  title={VisualAgentBench: Towards Large Multimodal Models as Visual Foundation Agents},
  author={Liu, Xiao and Zhang, Tianjie and Gu, Yu and Iong, Iat Long and Xu, Yifan and Song, Xixuan and Zhang, Shudan and Lai, Hanyu and Liu, Xinyi and Zhao, Hanlin and others},
  journal={arXiv preprint arXiv:2408.06327},
  year={2024}
}
```

## WebArena / VisualWebArena

**Source:** https://github.com/web-arena-x/webarena, https://github.com/web-arena-x/visualwebarena
**License:** MIT
**Files:** `evaluation/browser_env/` (forked from VisualWebArena, patched by VAB-WebArena-Lite)

```bibtex
@article{zhou2024webarena,
  title={WebArena: A Realistic Web Environment for Building Autonomous Agents},
  author={Zhou, Shuyan and Xu, Frank F and Zhu, Hao and Zhou, Xuhui and Lo, Robert and Sridhar, Abishek and Cheng, Xianyi and Bisk, Yonatan and Fried, Daniel and Alon, Uri and others},
  journal={ICLR},
  year={2024}
}

@article{koh2024visualwebarena,
  title={VisualWebArena: Evaluating Multimodal Agents on Realistic Visual Web Tasks},
  author={Koh, Jing Yu and Lo, Robert and Jang, Lawrence and Duvvur, Vikram and Lim, Ming Chong and Huang, Po-Yu and Neubig, Graham and Zhou, Shuyan and Salakhutdinov, Ruslan and Fried, Daniel},
  journal={arXiv preprint arXiv:2401.13649},
  year={2024}
}
```

## LLaMA-Factory

**Source:** https://github.com/hiyouga/LLaMA-Factory
**License:** Apache-2.0
**Files:** `LLaMA-Factory/` (vendored copy with WebRL-specific SFT config patches)

```bibtex
@inproceedings{zheng2024llamafactory,
  title={LlamaFactory: Unified Efficient Fine-Tuning of 100+ Language Models},
  author={Yaowei Zheng and Richong Zhang and Junhao Zhang and Yanhan Ye and Zheyan Luo and Zhangchi Feng and Yongqiang Ma},
  booktitle={Proceedings of the 62nd Annual Meeting of the Association for Computational Linguistics (Volume 3: System Demonstrations)},
  year={2024}
}
```
