# Spore to Stars（孢子星途：万物飞升）— QA 质量验收报告

> **版本**：v1.0（Plan A：四阶段无缝缩放进化史诗 MVP）  
> **引擎版本**：Godot `4.8-stable`（`GL Compatibility`）  
> **目标平台**：iOS `390x844` 竖屏（iPhone 单手操作，Bundle ID：`com.lumonezonalu.sporetostars`）  
> **测试脚本**：[tests/run_tests.gd](file:///home/antigravity/lumonezonalu/spore-to-stars/tests/run_tests.gd)  
> **QA 验收结论**：**PASS — 100% 通过，签核放行（READY FOR iOS XCODE EXPORT）**

---

## 1. 验收总览

| 维度 | 实测结果 | 状态 |
|---|---|---|
| **Headless 资源导入（`--import --quit`）** | 退出码 `0`，0 解析错误，0 警告 | PASS |
| **Headless 主场景 30 帧烟雾运行（`--quit-after 30`）** | 退出码 `0`，0 运行时错误，0 警告，0 泄漏 | PASS |
| **全链路自动化测试套件（`-s res://tests/run_tests.gd`）** | **519 / 519 断言通过（0 失败）**，退出码 `0`，0 错误，0 警告，0 ObjectDB 泄漏 | PASS |
| **iOS 竖屏工程与静态合规（Suite 0）** | 零 `[autoload]`、零 `SystemFont`、`DejaVuSans-Bold.ttf` 字形完备、`export_presets.cfg` 与 `1024x1024` 图标合规 | PASS |
| **四阶段无缝缩放端到端通关与重开（Suite 3）** | S1 → S2 → S3 → S4 全程通关（`3★`）、四大终极形态战斗渲染通过、失败重试与全量重开零残留 | PASS |
| **QA 发现并修复的缺陷数** | **2 处**（均已完成手术级修复并回归复测通过） | FIXED |

---

## 2. Godot 4.8 Headless 命令执行记录

全部三条强制无头命令在修复后回归执行，均以退出码 `0` 无报错退出：

| 命令 | 退出码 | 错误 / 警告 | ObjectDB 泄漏 | 结果 |
|---|---|---|---|---|
| `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/spore-to-stars --import --quit` | `0` | `0 / 0` | `0` | PASS |
| `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/spore-to-stars --quit-after 30` | `0` | `0 / 0` | `0` | PASS |
| `~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/spore-to-stars -s res://tests/run_tests.gd` | `0` | `0 / 0` | `0` | PASS |

---

## 3. 自动化测试套件验收矩阵（519 项断言）

### Suite 0 — Portrait iOS 4.8 与静态合规审计
- **`project.godot` 核查**：确认 `viewport_width=390`、`viewport_height=844`、`window/handheld/orientation=1`、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`、`pointing/emulate_touch_from_mouse=true`、桌面与移动端 `gl_compatibility`、`textures/vram_compression/import_etc2_astc=true`、`run/main_scene="res://scenes/Main.tscn"`，且**零 `[autoload]` 配置段落**。
- **零 `SystemFont` 与字体字形校验**：全量递归扫描 `scripts/` 与 `scenes/`（16 个源码与场景文件），`SystemFont` 命中 `0` 处；`res://assets/fonts/DejaVuSans-Bold.ttf` 正常加载，且经 `Font.has_char()` 验证完整支持 ASCII 字符及 UI 使用的 `•`（`U+2022`）、`★`（`U+2605`）符号。
- **着色器与导出配置校验**：`assets/shaders/gloss_sweep.gdshader` 成功加载；`export/.gdignore` 存在且 `.gitignore` 正确忽略 `.godot/`、`export/*`、`*.import` 并保留 `!export/.gdignore`；`export_presets.cfg` 准确配置 `export/ios/SporeToStars.ipa`、`app_store_team_id="YOUR_TEAM_ID"`、`bundle_identifier="com.lumonezonalu.sporetostars"` 及竖屏锁定。
- **App 图标校验**：校验 `assets/icons/app_icon.png` PNG 文件头魔数与 `IHDR` 尺寸，确认有效 `1024×1024` PNG。
- **HUD 安全区与性能防抖审计**：确认 [HUDController.gd](file:///home/antigravity/lumonezonalu/spore-to-stars/scripts/ui/HUDController.gd) 调用 `DisplayServer.get_display_safe_area()` 适配 iPhone Dynamic Island 与 Home Indicator（`y ∈ [52, 810]`），且 `_process()`、`update_hud()`、`_update_stage3_quick_build()` 内**零每帧 `StyleBoxFlat` 分配**。

### Suite 1 — 配置、进化树、星球建造与 Boss 护盾完整性
- **5 次进化与 16 个节点**：`s1_mid`（3）、`s1_end`（3）、`s2_mid`（3）、`s2_end`（3）、`s3_end`（4）全部字段齐全、ID 唯一，且 `get_trait_def()` / `get_form_def()` 双向查询一致。
- **4 大终极形态与标志亲和映射**：验证 `star_dragon`、`gaia_titan`、`cyber_leviathan`、`quantum_seraph` 属性完整，且 `get_signature_form()` 严格满足：`apex` 严格最高 → `star_dragon`、`titan` 严格最高 → `gaia_titan`、`quantum` 严格最高 → `quantum_seraph`、并列或均衡 → `cyber_leviathan`。
- **Stage 3 经济与防卡死数学**：6 轨道槽位角度 `0°..300°`、半径 `124.0`；`solar_gen (40/55)`、`laser_turret (45/60)`、`starport (60/75)` 费用精确；`arcane_spire` 10% 向下取整折扣精确（`36/49`、`40/54`、`54/67`）；Lv1/Lv2 拆解严格返还 `50%`（含 `arcane_spire` 折后基数）；陨石生成间隔由 `3.4s` 线性缩短至 `1.85s`。
- **Stage 4 异星、Boss 护盾与星级阈值**：4 颗异星（`ignis_prime`、`verdant_eden`、`chrono_prism`、`aether_forge`）四象限坐标 `(±330, ±330)` 准确；Boss 护盾随 `0..4` 颗核心严格呈 `40% → 30% → 20% → 10% → 0%`；`1★～3★` 评价边界条件全部命中。

### Suite 2 — SaveManager 图鉴持久化与 SoundSynth 验证
- **隔离存档路径**：全程使用 `user://qa_spore_stars_save.json` 并在结束时彻底删除清理，不污染正式存档。
- **多局图鉴与去重**：验证默认存档字段、失败局不解锁终极形态不加通关次数、连续 5 局解锁全部 4 大终极形态与 12 项特质且重复通关自动去重、`best_stars`/`high_score` 单调递增、坏 JSON 损毁自动回退默认值。
- **SoundSynth 14 路合成音效**：验证全部 14 路流（`button`, `error`, `pickup`, `dna_chime`, `pulse`, `hit`, `meteor_smash`, `build`, `evolve`, `stage_zoom`, `boss_laser`, `boss_hit`, `victory`, `defeat`）均为 16-bit 22050Hz 单声道有效 PCM `AudioStreamWAV`，静音切换正常，headless 下调用全部播放与触觉接口安全无异常，退出场景树后 `_exit_tree()` 彻底清空 `_players` 与 `_streams`（0 泄漏）。

### Suite 3 — `Main.tscn` 全四阶段通关、多形态与 60 帧实景烟雾测试
- **标题界面与图鉴弹窗**：验证主场景默认进入 `TITLE`、Codex 弹窗正常开关并渲染全部 4 张终极形态预览卡。
- **全四阶段无缝缩放端到端仿真指标**：

| 阶段 / 指标 | 实测值 | 验证要点 |
|---|---|---|
| **Stage 1（Tidepool Spore）** | `7.23s`（AI 寻路仿真） | `50 DNA` 触发 `s1_mid`（`whip_tail`），`100 DNA` 触发 `s1_end`（`spike_fangs`），`1.2s` 缩放镜头 `zoom < 0.70` 进入 Stage 2 |
| **Stage 2（Land & Tribe）** | `11.93s` | 3 名随从就位，采集水晶并向方尖碑注入能量，`60 Energy` 触发 `s2_mid`（`claw_pack`）+ 刷出 `alpha_beast`，`120 Energy` 触发 `s2_end`（`war_forge`），`1.2s` 缩放进入 Stage 3 |
| **Stage 3（Planetary Civ）** | `24.07s`（行星剩余血量 `200/200`） | 验证能量不足拦截、已占槽位拦截、依次建造 `solar_gen` / `laser_turret` / `starport`、升级 Lv2、拆解精确返还 `50%`（`+47 E`）、抵御陨石并推进 Star Ark 至 `100%` → `s3_end` 选择标志形态 **`star_dragon`** 激活 `+15%` 标志加成 → `1.2s` 缩放进入 Stage 4 |
| **Stage 4（Cosmic Voyage）** | `16.20s` | 依次采集 4 颗异星核心，实测 Boss 护盾严格下降 **`[0.4, 0.3, 0.2, 0.1, 0.0]`**，Aether Forge 激活 `2` 架浮游炮，触发 Boss **Phase 2 狂暴（`HP <= 50%`）** 并击败 Boss → **`VICTORY`（`3★`，总分 `2550`）** + `star_dragon` 永久写入图鉴存档 |
| **四大终极形态战斗与渲染** | `4/4 PASS` | `star_dragon`（灼烧）、`gaia_titan`（回血+护盾）、`cyber_leviathan`（追踪鱼雷）、`quantum_seraph`（减速奇点）全部通过实景渲染与实弹伤害断言 |
| **失败、本阶段重试与全量重开** | `PASS` | Stage 3 行星血量归零触发 `DEFEAT`（`PLANET DESTROYED`）→ `RETRY STAGE` 保留全部特质/亲和并满血重置本阶段 → `start_new_run()` 彻底清零返回 Stage 1（零实体/状态残留） |
| **60 帧实景烟雾运行** | `60 frames, 0 err, 0 warn, 0 leaks` | 真实引擎 `_process` 步进 60 帧（含移动与 Pulse）后干净 `queue_free()`，退出时 0 ObjectDB 泄漏 |

---

## 4. QA 发现与修复的缺陷清单

### Bug #1：Stage 3 行星 Star Ark 进度环在 `0% ~ 1%` 区间出现视觉跳变
- **定位**：[OrganismRenderer.gd](file:///home/antigravity/lumonezonalu/spore-to-stars/scripts/art/OrganismRenderer.gd#L250)
- **复现步骤**：进入 Stage 3 建造首座 `starport` 后的前 `0.38s` 内，`ark_progress` 处于 `(0.0, 1.0]`（即 `0%~1%`）。原代码使用 `ark_progress / 100.0 if ark_progress > 1.0 else ark_progress`，导致 `ark_progress = 0.8` 时被误判为 `80%` 进度（星环几乎拉满且飞船完全升起），下一帧超过 `1.0` 时突然回跳到 `1%`。
- **修复方案**：统一按百分比上限归一化：`var ark_ratio: float = clampf(ark_progress / GameConfig.STAGE3_TARGET_ARK, 0.0, 1.0)`。
- **验证状态**：已修复并回归通过。

### Bug #2：`start_new_run()` 全量重开未清理上一局 Stage 2/3/4 残留状态
- **定位**：[StageController.gd](file:///home/antigravity/lumonezonalu/spore-to-stars/scripts/core/StageController.gd#L94-L127)
- **复现步骤**：通关 Stage 4（此时 `harvested_cores == 4`、`followers` 含 3 条记录、`alien_worlds` 含 4 条记录、`ark_progress == 100.0`、`obelisk_energy == 120.0`）后点击 `PLAY AGAIN`（调用 `start_new_run()`），上述跨阶段字段未被清零，导致 Stage 1 的 `get_hud_snapshot()["harvested_cores"]` 仍残留为 `4`、`followers` 与 `alien_worlds` 保留旧局数据。
- **修复方案**：在 `StageController.start_new_run()` 中显式清零并重置所有跨阶段状态数组、数值、槽位、转场计时器与里程碑标记。
- **验证状态**：已修复并新增 Suite 3 重开清零专项断言，回归 100% 通过。

---

## 5. QA 最终签核

- **测试通过率**：`519 / 519`（`100.0%`）
- **严重/阻塞问题**：`0`
- **内存与资源泄漏**：`0 ObjectDB leaks`
- **签核状态**：**APPROVED — 可直接提交 GitHub 并在 Mac + Xcode 导出部署至 iPhone 真机**
