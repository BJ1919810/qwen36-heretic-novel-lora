# Qwen3.6-35B-A3B Heretic · 中文 RP 与小说续写去 AI 味 LoRA（v4.1）

专为 **`llmfan46/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved`** 训练的全 40 层中文长章续写与角色扮演（RP）LoRA 适配器。

> **核心效果**：挂载后对 **RP（角色扮演）与中文小说续写/创作有明显的「去 AI 味」效果**——大幅压制原版常见的 Markdown 粗体/引用框/系统提示腔、机械式段落总结、说教收尾与翻译腔，输出更贴近网文与轻小说的自然叙事、人物口吻和动作细节，同时通过 `eos_weight=0.35` 缓解早停，更适合长章连贯续写。

> 本仓库及 Release **不包含任何原始小说训练文本**，仅发布 LoRA 权重文件、配置、校验和与启动示例脚本。

---

## 一、底模与文件说明

### 1. 兼容底模（必须匹配 `qwen35moe` 同基座）

- **训练底模（BF16）**：`llmfan46/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved`
  - Revision：`ee29e647cf74bb9f5cdc7fa292f85f932f3c1e45`
- **推理底模（GGUF）**：`llmfan46/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-GGUF`
  - 实测主力：`Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-Q4_K_M.gguf`（约 `20.28 GiB`）
  - 可选视觉头：同仓库自带的 `mmproj-BF16.gguf`（约 `0.84 GiB`，建议加 `--no-mmproj-offload` 放 CPU；**勿混挂其他基座的 mmproj**）

### 2. 仓库与 Release `v4.1` 文件

| 文件 | 大小 | 用途 | 所在位置 |
|---|---:|---|---|
| `novel-v04-1-best.gguf` | `30.97 MB` | `llama.cpp` 直接挂载（F16，440 张量 / 220 对，`alpha=16.0`） | 仓库根目录 & Release `v4.1` |
| `adapter_model.safetensors` | `61.93 MB` | Hugging Face / PEFT / Transformers 格式权重 | Release `v4.1` |
| `peft/adapter_config.json` | `<1 KB` | PEFT 配置（配合 `adapter_model.safetensors` 使用） | 仓库 `peft/` & Release `v4.1` |
| `scripts/launch-llama-server.ps1` | — | Windows PowerShell 示例启动脚本（已规避路径冒号坑） | 仓库 `scripts/` |
| `SHA256SUMS.txt` | — | 全部权重与配置文件的 SHA-256 校验值 | 仓库根目录 & Release `v4.1` |

**SHA-256 校验**（完整见 [SHA256SUMS.txt](SHA256SUMS.txt)）：
- `novel-v04-1-best.gguf`：`ad156df38f1006afc1aa7e9511778198860aa15a6348006eabeb25028ea1bc99`
- `adapter_model.safetensors`：`bd73c140853f96f71339904f4f0b9f2eceb08a0b61ef1c4715a21588ea6e1f2a`

---

## 二、LoRA 强度（Scale）推荐

| Scale | 适用说明 |
|---:|---|
| `0.0` | 原版底模：AI 味较重，易出现 Markdown 粗体/系统框与总结腔 |
| **`0.5`（主力推荐）** | **RP 与中文小说综合甜点**：去 AI 味明显，同时兼顾人设/设定遵循与输出稳定性 |
| `0.6 – 0.8` | 文风牵引更强、更贴近长章网文节奏，可按题材与口味微调 |
| `1.0` | 原生满强度（训练时 `r=16, alpha=16`）；云端 HF 评测 3/3 零复读零英文泄露，但本机 `llama.cpp` 实测略偏硬、偶见极少格式标记，建议从 `0.5` 起步 |

---

## 三、`llama.cpp` 推理参数与采样配方

### 1. 推荐引擎版本

- 实测版本：**`llama.cpp b13710`**（Windows CUDA 12.4）
- 建议至少 **`b13435+`**，以启用 **`--moe-cache-fit`**（按可用显存自动分配 CPU 专家、GPU 热专家缓存与大 ubatch，在 8 GiB 卡上可把预填充速度提升约 3 倍）

### 2. 完整命令行示例

> **⚠️ Windows `--lora-scaled` 路径坑（必看）**：
> `llama.cpp` 的 `--lora-scaled` 按冒号 `:` 切两段解析 `FNAME:SCALE`。若传入 `D:\...\novel-v04-1-best.gguf:0.5`，盘符冒号会被切成三段导致参数报错秒退（换成正斜杠 `D:/...` 也一样）。
> **正确做法**：先 `cd` 到 LoRA 所在目录，只传**相对文件名** `novel-v04-1-best.gguf:0.5`。

**① 纯文本档（128K 上下文，推荐）**

```powershell
cd "D:\path\to\lora-dir"
D:\path\to\llama-b13710\llama-server.exe `
  -m "D:\path\to\Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved-Q4_K_M.gguf" `
  --alias qwen36-heretic-novel-v4-1 `
  --parallel 1 `
  -c 131072 `
  -fa on `
  --cache-type-k q8_0 --cache-type-v q8_0 `
  --threads 6 --threads-batch 6 `
  --prio 2 --prio-batch 2 `
  --jinja `
  --reasoning off `
  --reasoning-format deepseek `
  --no-reasoning-preserve `
  --load-mode none `
  --moe-cache-fit --fit-target 750 `
  --dry-sequence-breaker none `
  --lora-scaled "novel-v04-1-best.gguf:0.5" `
  --host 127.0.0.1 --port 8082
```

**② 挂 CPU 视觉头（128K + 识图）**

在上面命令中将 `--fit-target 750` 改为 **`--fit-target 900`**（为 CPU 视觉编码器预留额外 ~220 MiB 显存缓冲），并追加：

```powershell
  --mmproj "D:\path\to\mmproj-BF16.gguf" --no-mmproj-offload
```

也可直接使用仓库自带的 [scripts/launch-llama-server.ps1](scripts/launch-llama-server.ps1)。

### 3. 关键参数说明

| 参数 | 作用与注意事项 |
|---|---|
| `--parallel 1` | **必设**：`llama-server` 默认 4 槽，会直接把 128K KV 放大到 512K 爆显存 |
| `-c 131072 -fa on --cache-type-k q8_0 --cache-type-v q8_0` | 开启 Flash Attention 与 `q8_0` KV（因 Qwen3.6 是 30 层线性注意力 + 10 层全注意力混合架构，8 GiB 卡也能开 128K） |
| `--load-mode none` | 32 GB 内存装得下 Q4_K_M 时务必禁用磁盘 mmap，权重常驻内存可将预填充提升数倍 |
| `--moe-cache-fit --fit-target 750/900` | 自动分配 `-cmoe`、大 `-b/-ub`（如 4096）及热专家缓存，decode 期复用计算缓冲；**启用时不要同时传 `-ngl`、`-b`、`-ub`、`--n-cpu-moe`、`--moe-cache-mib`**（否则 fit 会中止） |
| `--threads 6 --threads-batch 6` | 对齐 R5 7600 的 6 个物理核（`auto` 同样选 `6/6`；其他 CPU 请按自身物理核数调整） |
| `--prio 2 --prio-batch 2` | 设为 high 优先级，减少 Windows 前后台调度抢占；`--poll` 保持默认 `50`（`100` 无额外收益且吃满 CPU） |
| `--reasoning off --reasoning-format deepseek --no-reasoning-preserve` | 写小说/RP 建议关闭思考，直接输出正文并剥离空 `<think></think>` 模板标签 |
| **关闭投机解码**（不传 `--spec-type`） | 中文创作场景下 `draft-mtp` 草稿接受率低（实测 ~37%，反而掉速 26%）；`ngram-mod` 易因自重复扰动正文 |

**如何验收 LoRA 真的挂上了？**
- 默认日志级别（`-lv 3`）**不打印** LoRA 加载行，`/props` 接口里的 `lora` 字段也恒为 `[]`（不能当判据）。
- 临时加上 **`-lv 5`** 启动，看到以下日志即证明已挂载：
  ```text
  llama_adapter_lora_init: loading lora adapter from 'novel-v04-1-best.gguf' ...
  ```

### 4. 推荐采样参数（DRY 防复读）

服务端已带 **`--dry-sequence-breaker none`**（默认断点 `\n : " *` 会切断跨段落匹配，写小说必须设为 `none`）。

客户端 / WebUI 推荐起步值：

| 参数 | 推荐值 | 说明 |
|---|---|---|
| `temperature` | `0.7 – 0.8` | RP 可取 `0.75–0.85`，长章续写建议 `0.7–0.8` |
| `top_p` | `0.95` | 常规核采样 |
| `top_k` | `40` | 轻度截断长尾噪声 |
| `DRY multiplier` | `0.8` | 起步值；若偶发复读可按 `0.8 → 1.1 → 1.5` 递增 |
| `DRY base` | `1.75` | 默认值 |
| `DRY allowed_length` | `2` | **不要低于 2**，否则正常短词会被罚碎 |
| `DRY penalty_last_n` | `1024`（或 `4096`） | 默认 64 太短；`llama.cpp` 不接受 `-1` |
| `repeat_penalty` | 关闭（或非 DRY 客户端轻开 `1.05`） | ⛔ 不要与 DRY 同时拉高，中文虚词与标点会受损 |
| `max_tokens` | `≥ 1000`（长章 `3000–4096`） | 给足篇幅预算 |

---

## 四、本机硬件配置与实测参考

### 推理机器配置

| 部件 | 规格 |
|---|---|
| GPU | NVIDIA GeForce RTX 3070 **8 GiB**（Ampere `sm_86`，PCIe 4.0 ×16） |
| CPU | AMD Ryzen 5 7600（6 核 12 线程） |
| 内存 | 32 GB DDR5-4800（2×16 GB） |
| 存储 | 1 TB NVMe SSD（致态 TiPlus7100） |
| 系统与驱动 | Windows 11 专业版 x64 · NVIDIA 驱动 621.14 |

### 实测速度与显存（128K `q8_0` KV）

| 测试场景 | 引擎与参数 | 4K Prefill / Decode | 32K Prefill / Decode | 32K 耗时 | 峰值 / 最小余量 VRAM |
|---|---|---:|---:|---:|---:|
| 底模基线（旧引擎） | `b12648`, `n=37, cache=1536, b/ub=512` | `568.1 / 38.0 t/s` | `568.8 / 36.3 t/s` | `62.96 s` | `7681 / 338 MiB` |
| 底模优化（新引擎） | `b13710`, `--moe-cache-fit -fitt 700, t/tb=6, prio=2` | **`2042.1 / 43.6 t/s`** | **`1920.6 / 43.5 t/s`** | **`22.50 s`** | `7546 / 473 MiB` |
| 挂 v4.1 LoRA（纯文本） | `b13710`, `--moe-cache-fit -fitt 750, t/tb=6, prio=2` | 热态短测 decode **`~45.8 t/s`**（加载 ~17.7s） | — | — | **`7437 / 582 MiB`** |

> 注：以上 `[1]` 底模与 `v4.1` 纯文本数字均为本机实测；挂 `mmproj-BF16` 时使用 `-fitt 900`（`[2]` 同基座视觉档实测峰值 `7373 MiB / 余 646 MiB`、`448×448` 图 `224 tok` 识别正确；**`v4.1 LoRA + 视觉头` 同开尚待停服后单独长测确认显存余量**）。

---

## 五、训练规格与验收指标（v4.1）

- **训练硬件**：RTX 4080 SUPER 32 GiB（冻结路由专家 NF4 双重量化，主干 BF16，峰值 reserved `26.42 GiB`）
- **LoRA 结构**：覆盖全部 40 层 `self_attn.{q,k,v,o}_proj` + `linear_attn.{in_proj_qkv,out_proj}` + `mlp.shared_expert.{gate,up,down}_proj`（**220 对 / 440 张量 / 16,220,160 可训参数**，有效缓解只挂中层 attention 引发的 induction head 复读）
- **训练超参**：`r=16`, `lora_alpha=16`, `lora_dropout=0.05`, `lr=8e-6`（cosine + 6% warmup, `min_lr_ratio=0.1`）, `weight_decay=0.01`, `max_grad_norm=1.0`, `grad_accum=4`, `epochs=1`（`132 opt steps`）, `max_tokens=8192`, `eos_weight=0.35`, `supervise_mode=last`
- **数据规模（仅说明统计，不含文本）**：两轮自动化审计清洗 + 人工复核与跨章反扫（共清除/修正 `1,738` 处隐蔽水印、PS 与脏行）；训练集 **527** 条（19 位独立作者，目标中位 `2,891` 字 / `1,936` tok），跨作者留出验证集 **99** 条（4 位未见作者，零书目/作者/章节重叠）
- **验证集曲线**：
  - `BASELINE`：`val_loss = 3.07242` / `ppl = 21.594`
  - `Step 32`：`3.04168` / `20.940`
  - `Step 64`：`3.00908` / `20.269`
  - `Step 96`：`2.99868` / `20.059`
  - `Step 128`：`2.99546` / `19.995`
  - **`FINAL (Step 132)`：`2.99528` / `ppl = 19.991`（loss `-0.07714`，ppl `-7.4%`）**
- **跨进程重载验证**：`440` 张量全有限、`220` 个 `lora_B` 全非零，跨进程复算 `abs_diff_vs_ref = 0.0`（比特级一致）

---

## 六、PEFT / Transformers 用法

从 [Release `v4.1`](https://github.com/BJ1919810/qwen36-heretic-novel-lora/releases/tag/v4.1) 下载 `adapter_model.safetensors`，与仓库内 `peft/adapter_config.json` 放在同一目录即可加载：

```python
from peft import PeftModel
# base_model 为 llmfan46/Qwen3.6-35B-A3B-uncensored-heretic-Native-MTP-Preserved
model = PeftModel.from_pretrained(base_model, "./peft")
```

> 说明：`adapter_config.json` 中 `base_model_name_or_path` 为 `null`，需显式加载对应底模后再挂载。

---

## 七、使用与免责声明

- 本适配器仅发布低秩参数增量，依赖对应底模运行；请遵守上游底模许可证与所在地区法律法规。
- 仓库不包含任何受版权保护的小说原文或训练数据集；请勿将输出用于侵权、违法或不当用途。
