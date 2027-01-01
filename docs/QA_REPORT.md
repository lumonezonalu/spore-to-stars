# Spore to Stars（孢子星途：万物飞升）— V2.0 QA 质量验收报告

> **版本**：v2.0（Stage 1 深度海洋生态进化史诗 + 全中文界面 + Android/iOS 双端兼容）  
> **引擎版本**：Godot `4.8-stable`（`GL Compatibility`，零 `[autoload]`）  
> **主字体**：`res://assets/fonts/NotoSansSC-Bold.otf`（思源黑体 SC Bold 子集，零 `SystemFont`）  
> **目标平台**：iOS & Android `390x844` 竖屏单手操作（Bundle ID：`com.lumonezonalu.sporetostars`）  
> **测试脚本**：[tests/run_tests.gd](file:///home/antigravity/spore-to-stars/tests/run_tests.gd)  
> **QA 验收结论**：**PASS — 100% 通过（906 / 906 断言，连续 5 次稳定性复测 100% 通过），签核放行（READY FOR RELEASE）**

---

## 1. 验收总览

| 维度 | 实测结果 | 状态 |
|---|---|---|
| **Headless 资源导入（`--import --quit`）** | 退出码 `0`，0 解析错误，0 警告 | PASS |
| **Headless 主场景 30 帧烟雾运行（`--quit-after 30`）** | 退出码 `0`，0 运行时错误，0 警告，0 泄漏 | PASS |
| **V2.0 全链路自动化测试套件（`-s res://tests/run_tests.gd`）** | **906 / 906 断言通过（0 失败）**，退出码 `0`，0 错误，0 警告，0 ObjectDB 泄漏 | PASS |
| **稳定性压力复测（连续 5 次完整运行）** | **5 / 5 全通过（每轮均 906 / 906）**，零随机抖动与竞态问题 | PASS |
| **静态合规、中文字体与双着色器审计（Suite 0）** | 零 `[autoload]`、零 `SystemFont`、`NotoSansSC-Bold.otf` 51 项 ASCII/符号/核心汉字字形完备、双着色器加载正常、HUD 热路径零每帧 `StyleBoxFlat` 分配 | PASS |
| **V2.0 海洋生态 → 登岸 → 四阶段通关与返回键生命周期（Suite 3）** | 3 代谢 / 7 器官 / 8 亚种繁衍 / 海藻隐蔽 / 阳光光合与蓄能 / 同类声呐委托与确认 / 3 好朋友合围破盾击败深渊利维坦 / 自主登岸 / S2→S3→S4 `3★` 通关 / Android 返回键全状态机 / 60 帧实景烟雾全部通过 | PASS |
| **源码缺陷数（Gameplay / Art / Core）** | **0 处阻塞/功能缺陷** | PASS |

---

## 2. Godot 4.8 Headless 命令执行记录

全部三条强制无头命令及 5 次连续回归压力测试均以退出码 `0` 零报错通过：

| 命令 | 退出码 | 错误 / 警告 | ObjectDB 泄漏 | 结果 |
|---|---|---|---|---|
| `~/.local/bin/godot --headless --path /home/antigravity/spore-to-stars --import --quit` | `0` | `0 / 0` | `0` | PASS |
| `~/.local/bin/godot --headless --path /home/antigravity/spore-to-stars --quit-after 30` | `0` | `0 / 0` | `0` | PASS |
| `~/.local/bin/godot --headless --path /home/antigravity/spore-to-stars -s res://tests/run_tests.gd` | `0` | `0 / 0` | `0` | PASS（906 / 906） |

---

## 3. V2.0 自动化测试套件验收矩阵（906 项断言）

### Suite 0 — 静态工程、中文字体与双着色器合规审计
- **`project.godot` 核查**：确认 `viewport_width=390`、`viewport_height=844`、`window/handheld/orientation=1`、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`、`pointing/emulate_touch_from_mouse=true`、桌面与移动端 `gl_compatibility`、`textures/vram_compression/import_etc2_astc=true`、`run/main_scene="res://scenes/Main.tscn"`，且**零 `[autoload]` 配置段落**。
- **零 `SystemFont` 与 `NotoSansSC-Bold.otf` 完备性校验**：全量递归扫描 `scripts/` 与 `scenes/`，`SystemFont` 命中 `0` 处；验证 `res://assets/fonts/NotoSansSC-Bold.otf` 存在、正常加载，且 [UITheme.gd](file:///home/antigravity/spore-to-stars/scripts/art/UITheme.gd) `get_bold_font()` 返回该字体；经 `Font.has_char()` 逐一验证 51 项核心字形，完整覆盖 ASCII、符号（`★`、`•`、`→`、`×`）以及全部核心中文 UI 字形（`孢子星途海洋进化繁衍突变亚种声呐委托确认好朋友利维坦登岸虚空无畏舰图鉴开始`）。
- **双着色器校验**：验证 `res://assets/shaders/gloss_sweep.gdshader` 与 `res://assets/shaders/water_caustics.gdshader` 均存在且作为 `Shader` 干净加载。
- **导出配置与图标校验**：`export/.gdignore` 存在、`.gitignore` 合规、`export_presets.cfg` 竖屏与 Bundle ID 合规、`assets/icons/app_icon.png` 为有效 `1024×1024` PNG。
- **HUD 安全区与零每帧 `StyleBoxFlat` 分配审计**：确认 [HUDController.gd](file:///home/antigravity/spore-to-stars/scripts/ui/HUDController.gd) 调用 `DisplayServer.get_display_safe_area()`，并在 `_process()`、`update_hud()`、`_update_stage1_ocean_hud()`、`_update_stage3_quick_build()` 四大热路径中**零每帧 `StyleBoxFlat` 分配**。

### Suite 1 — V2.0 配置、3 代谢、7 器官、8 亚种、利维坦护盾与 Stage 2–4 完整性
- **6 进化池（19 节点）与 3 大代谢路线**：验证 `get_all_pick_ids()` 返回 `["s1_metabolism", "s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"]`，`s1_metabolism` 精确包含 `heterotroph`、`autotroph`、`mixotroph` 且 `slot == "metabolism"`。
- **7 大可筛选器官池**：验证 `STAGE1_ORGANS` 全部 7 项（`organ_jaws`, `organ_spines`, `organ_scales`, `organ_jets`, `organ_streamline`, `organ_vision`, `organ_nerves`）及 `get_organ_def()` / `get_trait_def()` / `ALL_TRAIT_IDS` 双向映射一致；验证 `get_organ_choices()` 在未拥有时抽取 3 项不重复器官、已拥有 5 项时返回 2 项未拥有 + 1 项进阶强化（`upgraded == true`）。
- **8 大突变亚种**：验证 `STAGE1_SUBSPECIES` 与 `ALL_SUBSPECIES_IDS`（8 项）完整匹配，`get_subspecies_def()` 及 `get_random_subspecies(rng, exclude_id)` 排除逻辑精确。
- **Stage 1 环境与利维坦护盾曲线**：验证 4 类任务模板（`collect_algae`, `hunt_threat`, `sun_charge`, `pulse_demo`）、4 处阳光光柱、6 处海藻林（半径 `82.0`）、3 条海底暖流（宽 `66.0`、推力 `135.0`）、北方登岸浅滩 `Vector2(0, -790)`（半径 `120.0`），以及 `get_leviathan_shield_ratio(0..3)` 严格为 **`[0.65, 0.40, 0.15, 0.0]`**。
- **Stage 2–4 回归校验**：完整保留 4 大终极形态、`get_signature_form()` 亲和映射、Stage 3 六槽位费用 / `arcane_spire` 10% 向下取整折扣 / 50% 拆解返还 / 陨石间隔、Stage 4 四异星坐标 / Boss 护盾 `40%→0%` / `1★～3★` 星级边界校验。

### Suite 2 — SaveManager 亚种持久化与 SoundSynth 17 路合成音效
- **SaveManager 隔离存档校验**：使用临时路径 `user://qa_spore_stars_save.json`（测试结束后彻底清理），验证 `unlocked_subspecies` 默认为空、旧 7 参调用 100% 向后兼容、失败局亦记录已发现亚种并过滤非法 ID、多局写入/重载后全部 4 大终极形态与 8 大亚种精确去重保留、损坏 JSON 自动安全回退默认值。
- **SoundSynth 17 路 PCM 音效校验**：验证全部 17 路音频流（原 14 路 + V2.0 新增 `"sonar"`, `"dash"`, `"mutate"`）均为 16-bit 22050Hz 单声道有效 PCM `AudioStreamWAV`，静音切换与 headless 调用全部安全无异常，退出场景树后 `_exit_tree()` 彻底释放 `_players` 与 `_streams`（0 泄漏）。

### Suite 3 — `Main.tscn` V2.0 全链路通关、Android 返回键与 60 帧实景烟雾测试
- **标题界面与图鉴弹窗**：验证初始进入 `TITLE`，图鉴弹窗正常渲染 **4 张终极形态卡 + 8 枚海洋亚种芯片**，且通过 `handle_android_back()` 返回 `"close_codex"` 干净关闭。
- **Stage 1 海洋生态 V2.0 专项验证**：
  - **Tier 0 缩放与海藻隐蔽**：开局 Tier 0（`原始细菌`）相机缩放 `zoom.x > 1.15`（`1.32`）；游入海藻丛 `in_kelp_stealth == true` 并同步至 HUD 快照，离开即清除。
  - **阳光光合与混养蓄能**：专项验证 `autotroph` 光柱内自动产 DNA 与回血；专项验证 `mixotroph` 光柱内 `bio_energy` 充能与产 DNA。
  - **器官能力与雷达预警**：验证 `organ_vision` 扩大视野（目标缩放 `-0.08`，实景相机平滑拉远）并填充 `radar_pings`（涵盖 `kin` / `danger` / `sunbeam`）；验证 `organ_jaws` 撕咬倍增；验证 `organ_nerves` 冷却 `-20%` 及受击触发免伤神经闪避（设定 `4.5s` CD 并减速攻击者）。
  - **器官筛选、繁衍突变与好朋友合围捕猎**：
    - `s1_metabolism`（`35 DNA`）→ `s1_organ_1` / `s1_organ_2` / `s1_organ_3`（每次均提供 3 项不重复器官并成功装备）。
    - 满 `100` 繁衍能量调用 `trigger_reproduction()` 进入 `mutation_pick`，依次验证 `resolve_mutation("inherit")`（更新主体亚种并记录图鉴）与 `resolve_mutation("offspring")`（保留主体并孵化 `brood_allies` 护卫幼体并记录图鉴）。
    - 靠近可用 `ocean_kin` → `communicate_with_kin()` 接取委托 → 实景完成 3 项同类委托 → 逐一调用 `confirm_quest(qid)` → `buddies` 依次增长 `1 → 2 → 3`，实测深渊利维坦护盾实时呈 **`[0.65, 0.4, 0.15, 0.0]`** 归零！
    - 3 好朋友合围击败 `abyssal_leviathan` → `ocean_boss_defeated == true`、`ocean_tier == 4`、`landfall_ready == true` → 主动调用 `trigger_landfall()` → `s1_end`（`spike_fangs`）→ `1.2s` 无缝缩放进入 Stage 2（3 名部落随从就位）。

| 阶段 / 指标（典型实测） | 实测值 | 验证要点 |
|---|---|---|
| **Stage 1（深海生态进化 V2.0）** | `18.4s ~ 25.8s` | 代谢分化、3 次器官筛选、2 种繁衍突变、3 委托确认、利维坦护盾 `[0.65, 0.4, 0.15, 0.0]` 破盾击杀、自主登岸与 `1.2s` 缩放转场 |
| **Stage 2（陆地与部落）** | `7.4s ~ 12.0s` | 3 随从就位，能量注入方尖碑，`s2_mid`（`claw_pack` + `alpha_beast`）、`s2_end`（`war_forge`）与 `1.2s` 转场 |
| **Stage 3（星球文明与方舟）** | `24.4s ~ 25.2s`（星球血量 `200/200`） | 能量不足/已占拦截、建造/升级/50% 精准拆解返还、方舟 `100%`、`s3_end` 标志形态 `star_dragon`（`+15%` 加成） |
| **Stage 4（宇宙飞升）** | `13.8s ~ 16.2s` | 4 异星核心全采集、Boss 护盾 `[0.4, 0.3, 0.2, 0.1, 0.0]`、2 架浮游炮、Phase 2 狂暴、击败 Boss → **`3★` 胜利**（得分 `3655 ~ 4120`），`unlocked_forms` 与 `unlocked_subspecies` 均持久化落盘 |
| **四大终极形态战斗与渲染** | `4 / 4 PASS` | `star_dragon`、`gaia_titan`、`cyber_leviathan`、`quantum_seraph` 全部通过实景渲染与实弹伤害断言 |
| **失败、重试与 Android 返回键生命周期** | `PASS` | Stage 3 失败文案 `"行星被摧毁"`、`RETRY STAGE` 保留特质与亲和满血重试；`handle_android_back()` 覆盖 `codex` / `playing` / `paused` / `evolution_pick` / `mutation_pick` / `victory` / `defeat` / `title` 全状态 |
| **全量重开与 60 帧实景烟雾** | `PASS`（0 err, 0 warn, 0 leaks） | `start_new_run()` 彻底清零全部 Stage 1 V2.0 与 Stage 2–4 字段；真实 `_process` 跑满 60 帧后 `queue_free()` 零泄漏 |

---

## 4. QA 最终签核

- **测试通过率**：`906 / 906`（`100.0%`），连续 5 轮稳定性回归 `5 / 5` 通过
- **严重 / 阻塞缺陷**：`0`
- **内存与资源泄漏**：`0 ObjectDB leaks`
- **签核状态**：**APPROVED — Spore to Stars V2.0 全部质量闸门通过，可放行发布与移动端导出**
