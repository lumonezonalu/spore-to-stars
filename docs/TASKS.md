# Spore to Stars（孢子星途：万物飞升）— 研发任务拆分与排期（TASKS）

> **配套文档**：[PRD.md](file:///home/antigravity/lumonezonalu/spore-to-stars/docs/PRD.md)  
> **协作原则**：严格遵守文件所有权隔离，**零 Autoload 架构**，跨模块接口 100% 对齐 `PRD.md` 第 6 节契约。

---

## 1. 并行协作波次与依赖拓扑

```text
Wave 1（可完全并行，零文件冲突）:
  ├── [DEV-CORE]     核心工程配置、数值表 GameConfig、存档 SaveManager、程序化音效 SoundSynth
  └── [ART]          Supercell 色板、矢量绘制工具、UITheme、扫光着色器、四大阶段渲染器与 VFXManager

Wave 2（依赖 Wave 1 接口落盘）:
  └── [DEV-GAMEPLAY] 实体数据模型、四阶段主控 StageController、场景驱动 GameManager、竖屏 HUDController、Main.tscn

Wave 3（依赖 Wave 2 完成）:
  └── [QA]           端到端自动化验证 tests/run_tests.gd、Headless 零报错零泄漏检查、视觉/布局审查与 QA_REPORT.md
```

---

## 2. 严格文件所有权矩阵（Zero Merge Conflicts）

| 负责角色 | 独占写入文件列表 | 禁止修改 |
|---|---|---|
| **`[DEV-CORE]`** | `project.godot`<br>`export_presets.cfg`<br>`.gitignore`<br>`README.md`<br>`scripts/core/GameConfig.gd`<br>`scripts/core/SaveManager.gd`<br>`scripts/core/SoundSynth.gd` | `scripts/art/*`、`scripts/entities/*`、`scripts/ui/*`、`scenes/*`、`tests/*` |
| **`[ART]`** | `scripts/art/ArtPalette.gd`<br>`scripts/art/SupercellDraw.gd`<br>`scripts/art/UITheme.gd`<br>`assets/shaders/gloss_sweep.gdshader`<br>`scripts/art/StageBackdropRenderer.gd`<br>`scripts/art/OrganismRenderer.gd`<br>`scripts/art/WorldEntityRenderer.gd`<br>`scripts/art/VFXManager.gd` | `project.godot`、`scripts/core/*`、`scripts/entities/*`、`scripts/ui/*`、`scenes/*` |
| **`[DEV-GAMEPLAY]`** | `scripts/entities/PlayerOrganism.gd`<br>`scripts/entities/StageEntity.gd`<br>`scripts/core/StageController.gd`<br>`scripts/core/GameManager.gd`<br>`scripts/ui/HUDController.gd`<br>`scenes/Main.tscn` | `scripts/art/*`、`scripts/core/GameConfig.gd`、`scripts/core/SaveManager.gd`、`scripts/core/SoundSynth.gd` |
| **`[QA]`** | `tests/run_tests.gd`<br>`docs/QA_REPORT.md` | 不得擅自篡改业务代码；发现 Bug 时清晰定位文件与行号回报协调者 |

---

## 3. 分角色详细任务与验收清单

### 模块 A：`[DEV-CORE]` 基础设施与配置层

#### 任务 A1：Godot 4.8 iOS 工程与导出配置
- **目标文件**：`project.godot`、`export_presets.cfg`、`.gitignore`、`README.md`
- **实施要点**：
  1. `project.godot`：
     - `config/name="Spore to Stars"`
     - `run/main_scene="res://scenes/Main.tscn"`
     - `config/features=PackedStringArray("4.8", "GL Compatibility")`
     - `config/icon="res://assets/icons/app_icon.png"`
     - 窗口竖屏配置：`viewport_width=390`、`viewport_height=844`、`handheld/orientation=1`（Portrait）、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`。
     - 渲染配置：`renderer/rendering_method="gl_compatibility"`、`renderer/rendering_method.mobile="gl_compatibility"`、`textures/vram_compression/import_etc2_astc=true`。
     - 输入配置：`input_devices/pointing/emulate_touch_from_mouse=true`。
     - **零 `[autoload]` 段落**！
  2. `export_presets.cfg`：配置 iOS Preset 0，Bundle ID `com.lumonezonalu.sporetostars`，导出路径 `export/ios/SporeToStars.ipa`，竖屏锁定，图标指向 `res://assets/icons/app_icon.png`。
  3. `.gitignore`：忽略 `.godot/`、`export/ios/*.ipa`、`.DS_Store`、`*.import`（保留资产源码）。
  4. `README.md`：简明中英文项目说明、玩法介绍、Godot 4.8 启动与 Mac Xcode 打包到个人 iPhone 步骤。

#### 任务 A2：`scripts/core/GameConfig.gd`
- **实施要点**：
  - 完整实现 `PRD.md` 第 3、4、6.2 节全部数值常量与查表函数：
    - `get_evolution_choices(pick_id)` 覆盖 `s1_mid`、`s1_end`、`s2_mid`、`s2_end`、`s3_end` 共 5 次进化、16 个节点。
    - `get_trait_def(trait_id)` 与 `get_form_def(form_id)` 支持快速反查名称、亲和轴、描述与配色键。
    - `get_building_def(building_type)` 覆盖 `solar_gen`、`laser_turret`、`starport`（Lv1/Lv2 费用、产出、伤害、冷却、射程）。
    - `get_alien_worlds_config()` 返回 4 颗异星坐标、配色与增益标签。
    - `get_stage_meta(stage)` 返回 1～4 阶段短名、标题与一行英文目标提示。

#### 任务 A3：`scripts/core/SaveManager.gd`
- **实施要点**：
  - 实现 `get_default_data()`、`load_save(path)`、`write_save(data, path)`、`record_run_result(...)`。
  - 容错处理：文件不存在、JSON 损坏、字段缺失时安全补全默认值，永不崩溃。
  - `unlocked_forms` 与 `unlocked_traits` 自动去重持久化，便于 Codex 展示。

#### 任务 A4：`scripts/core/SoundSynth.gd`
- **实施要点**：
  - 继承 `Node`，内部预生成或缓存轻量 PCM 16-bit 22050Hz `AudioStreamWAV` 音效，覆盖全部 10 个命名方法（`play_button`、`play_pickup`、`play_pulse`、`play_hit`、`play_build`、`play_evolve`、`play_stage_zoom`、`play_boss_laser`、`play_victory`、`play_defeat`）。
  - 使用 4～6 路循环 `AudioStreamPlayer` 池防止密集触发断音。
  - **Headless 安全与零 ObjectDB 泄漏**：检测 `DisplayServer.get_name() == "headless"` 时跳过播放；在 `_exit_tree()` 中停止并清空所有 `AudioStreamPlayer` 的 `stream` 引用与缓存字典。

- **`[DEV-CORE]` 验收标准**：
  - `GameConfig` 所有 5 个 `pick_id` 返回非空且字典键齐全；`SaveManager` 读写/合并单元测试通过；`SoundSynth` 在 headless 下实例化、调用全部音效并释放后 0 警告 0 泄漏。

---

### 模块 B：`[ART]` Supercell 视觉系统与程序化渲染器

#### 任务 B1：基础美术规范层
- **目标文件**：`scripts/art/ArtPalette.gd`、`scripts/art/SupercellDraw.gd`、`scripts/art/UITheme.gd`、`assets/shaders/gloss_sweep.gdshader`
- **实施要点**：
  1. `ArtPalette.gd`：完整实现 `PRD.md` 第 5、6.3 节色板常量及 `get_affinity_color()`、`get_stage_bg_colors()`。
  2. `SupercellDraw.gd`：实现厚描边圆（含高光月牙）、厚描边多边形、厚描边胶囊、进度圆弧、带描边血条。
  3. `UITheme.gd`：
     - **严格加载 `res://assets/fonts/DejaVuSans-Bold.ttf`**，严禁 `SystemFont`。
     - `style_button()` 实现 Supercell 果冻厚底 3D 按钮感（底部深色阴影边框 + 圆角 + 悬浮/按下态 + 可选扫光着色器）。
  4. `assets/shaders/gloss_sweep.gdshader`：兼容 `gl_compatibility` 的 2D `canvas_item` 斜向高光扫光 shader，不破坏按钮原有透明度。

#### 任务 B2：世界背景与无缝缩放渲染器（`scripts/art/StageBackdropRenderer.gd`）
- **实施要点**：
  - 严格实现 `set_stage_state(stage, camera_pos, anim_t, transition_t, from_stage, to_stage, arena_radius)`。
  - 绘制四大迥异世界：
    - Stage 1：深海潮汐渐变 + 漂浮半透明气泡 + 斜射阳光柱 + 柔和洋流圆形边界。
    - Stage 2：阳光草地大陆 + 地形斑块 + 远古石环 + 柔和大陆边界。
    - Stage 3：深空星空 + 蓝紫星云 + 轨道辅助虚线环（指挥舱巡航带）。
    - Stage 4：璀璨星云（紫/粉/青多层次柔和星云团）+ 闪烁视差群星 + 中央 Supernova Nexus 能量漩涡。
  - 当 `transition_t > 0.0` 时绘制 **1.2s 尺度跃迁特效**：多层向外扩散的 DNA 双螺旋波环 + 速度线 + 柔光过渡，清晰呈现“镜头拉远”的震撼视觉反馈。

#### 任务 B3：模块化生物与行星系统渲染器（`scripts/art/OrganismRenderer.gd`）
- **实施要点**：
  - 实现节点方法 `set_render_state(state)` 与静态方法 `draw_organism(...)`、`draw_planet_system(...)`。
  - **严格表现所有可见进化组合**：
    - Stage 1 孢子：半透明果冻细胞膜 + 发光细胞核 + 可爱大眼睛；装备 `whip_tail` 长出摆动绯红鞭毛、`gel_fin` 长出翡翠侧鳍、`ion_cilia` 环绕青色脉动纤毛。
    - Stage 2 陆地生物 + 3 名迷你部落随从：长出动态迈步小短腿；装备 `spike_fangs` 显示绯红背刺与巨颚、`shell_carapace` 显示翡翠六角龟甲、`ion_flagella` 显示青紫悬浮触须与光环；装备 `claw_pack`/`thorn_aura`/`prism_beam` 时分别绘制随从红金战纹 / 旋转翡翠荆棘环 / 头顶棱镜水晶。
    - Stage 3 旋转 2.5D 卡通星球 + 6 轨道槽位 + 指挥舱：
      - 旋转陆地板块 + 漂浮白云 + 大气层边缘光；按 `civ_trait`（`war_forge` / `bio_dome` / `arcane_spire`）叠加热熔脉络 / 翡翠生态穹顶 / 奥术星环！
      - 6 个槽位清晰区分空位（脉冲 `+` 圈）、`solar_gen`（金蓝光伏阵列）、`laser_turret`（炮台底座+炮管）、`starport`（停机坪+发光方舟船坞），Lv2 增加金色光环与双层细节；外围环绕实时生长的 **Star Ark 进度星环**。
    - Stage 4 **四大终极宇宙形态**（同时用于战局渲染与 Codex 弹窗微缩预览！）：
      - `star_dragon`：绯红鎏金双角龙头、脉动恒星火翼、多节发光龙尾。
      - `gaia_titan`：翡翠金冠母神核心、世界树水晶双翼、双层反向旋转生态金环。
      - `cyber_leviathan`：青钢流线鲸形战舰舰体、双侧离子推进喷焰、能量鱼雷舱。
      - `quantum_seraph`：紫青菱形核心、六片悬浮棱镜光翼、双重几何量子星环。
      - 支持 `locked_silhouette = true` 时绘制神秘暗蓝剪影 + 锁形徽章，供 Codex 未解锁卡片使用。

#### 任务 B4：实体与特效渲染器（`scripts/art/WorldEntityRenderer.gd`、`scripts/art/VFXManager.gd`）
- **实施要点**：
  - `WorldEntityRenderer.gd`：完整绘制 Stage 1 绿/金营养细胞、小型微生物、尖刺红掠食者；Stage 2 能量水晶、中央文明方尖碑（含能量充能柱与注入光束）、部落野兽与精英头目；Stage 3 小/重型红陨石、太空星碎；Stage 4 四颗风貌各异的异星（带采集进度环与星名标签）、虚空战机、**Void Dreadnought Boss**（含护盾光环、冲锋预警红线、二阶段狂暴红光）、全部友好/敌对弹幕，以及清晰的屏幕边缘指引箭头。
  - `VFXManager.gd`：实现轻量化对象池粒子爆炸、扩散冲击环、激光/能量光束、浮字（使用 `UITheme.get_bold_font()`）、进化庆典烟花光环；内部仅使用纯数据结构，零额外子节点泄漏。

- **`[ART]` 验收标准**：
  - 所有 8 个文件无编译错误、无 `SystemFont`、所有静态与实例签名严格匹配 `PRD.md` 第 6.3 节。

---

### 模块 C：`[DEV-GAMEPLAY]` 玩法逻辑、UI 与场景整合

#### 任务 C1：数据与仿真模型（`scripts/entities/PlayerOrganism.gd`、`scripts/entities/StageEntity.gd`）
- **实施要点**：
  - 完整实现 `PRD.md` 第 6.4 节全部属性与方法。
  - `PlayerOrganism.apply_evolution_choice()` 准确累加亲和点数、写入对应槽位、记录 `picked_trait_ids`、即时更新派生最大血量/护盾/冷却/移速并判定 `signature_bonus`。
  - `StageEntity.to_render_dict()` 导出完整绘图所需字段（`id`, `kind`, `pos`, `rot`, `radius`, `hp_ratio`, `state`, `telegraph_dir`, `hit_flash`, `phase2`, `shield_ratio` 等）。

#### 任务 C2：四阶段状态机核心（`scripts/core/StageController.gd`）
- **实施要点**：
  - 严格实现 `PRD.md` 第 4、6.4 节四阶段所有规则与防卡死保障：
    - **Stage 1**：营养细胞与微生物生成、吸收磁吸、`50 DNA` 触发 `s1_mid`、`100 DNA` 触发 `s1_end` → 选毕自动进入 `1.2s` 缩放转场至 Stage 2。
    - **Stage 2**：3 名随从弹性编队与自动战斗+倒下 6s 复活、水晶采集、背包能量靠近方尖碑自动光束注入+回血、`60 Energy` 触发 `s2_mid` + 刷新 `alpha_beast`、`120 Energy` 触发 `s2_end` → 选毕进入 `1.2s` 转场至 Stage 3。
    - **Stage 3**：6 槽位建造/升级/50% 拆除、电站产电、激光塔索敌射陨石、星港推进 Ark 进度+辅助防空、指挥舱拾取星碎与 `PULSE` 碎陨石、陨石波次递增、`Ark >= 100%` 触发 `s3_end`（4 选 1 终极飞升）→ 选毕进入 `1.2s` 转场至 Stage 4。
    - **Stage 4**：4 颗异星停留 `1.4s` 采集 Starlight Core 并即时生效 Buff + 削弱 Boss 虚空护盾、玩家自动开火 + 4 种形态专属 Nova Pulse、Void Dreadnought Boss 两阶段 AI（弹幕、预警冲锋、召唤战机）、击败 Boss 计算 `1★～3★` 并发出 `run_ended(true, summary)`。
  - `retry_current_stage()` 保留玩家进入本阶段前的已选特质与亲和，重置本阶段实体、血量与进度，提供顺滑重试体验。

#### 任务 C3：竖屏单手 UI 与弹窗（`scripts/ui/HUDController.gd`）
- **实施要点**：
  - 严格遵循 `PRD.md` 第 2 节 `390x844` 安全区布局（顶部 `y >= 52`，底部 `y <= 810`）。
  - 实现平滑**浮动虚拟摇杆**（处理 `InputEventScreenTouch` / `InputEventScreenDrag` 与鼠标事件，兼容键盘 `WASD`/方向键），且点击 UI 按钮或 Stage 3 行星槽位时不误触发摇杆。
  - 右下角发光 **`PULSE`** 按钮实时显示冷却弧与可释放脉动高亮。
  - **进化选择弹窗**：Pick 1～4 为 3 张大卡片；Pick 5（Stage 3→4）为 `2x2` 卡片网格，通过自定义轻量内部 `Control` 调用 `OrganismRenderer.draw_organism(...)` **实时动态绘制 4 种终极形态预览**，并在标志形态上突出 `SIGNATURE +15%` 金标！
  - **Codex 弹窗**：`2x2` 实时动态渲染 4 种终极形态（已解锁鲜活律动 / 未解锁神秘剪影）+ 统计徽章。
  - **Stage 3 Quick-Build 条**：选中槽位后平滑出现于底部中左，不遮挡 `PULSE` 键，显示实时费用与能量不足灰态。
  - 所有 UI 文本统一英文街机风格，所有控件统一调用 `UITheme`。

#### 任务 C4：主控节点与场景组装（`scripts/core/GameManager.gd`、`scenes/Main.tscn`）
- **实施要点**：
  - 按 `PRD.md` 第 6.1 节构建干净平坦的 `scenes/Main.tscn`。
  - `GameManager.gd` 连接所有信号、每帧驱动 `StageController.step()` 与 `VFXManager.step()`、同步数据到各渲染器与 `HUDController`、在 `1.2s` 阶段转场时同步驱动 `Camera2D.zoom` 缩放曲线（例如 `1.0 -> 0.55 -> 1.0`）制造震撼无缝尺度拉远体验，并在标题界面提供活灵活现的实时背景动态展示。
  - 胜负结算时调用 `SaveManager.record_run_result()` 与 `SaveManager.write_save()`。

- **`[DEV-GAMEPLAY]` 验收标准**：
  - `godot --headless --path . --quit` 零报错；完整从标题进入 Stage 1～4 并通关、打开 Codex、触发失败重试全部流程顺畅无报错。

---

### 模块 D：`[QA]` 自动化测试与质量报告

#### 任务 D1：全链路自动化测试套件（`tests/run_tests.gd`）
- **实施要点**：
  - 作为 `SceneTree` 脚本运行：`godot --headless --path . --script tests/run_tests.gd`。
  - 必须覆盖以下 9 项断言组：
    1. **配置与平衡校验**：`GameConfig` 5 次进化、16 个特质、3 种建筑、4 颗异星、4 种终极形态字段完整性。
    2. **存档与图鉴持久化**：向临时测试路径写入/读取/合并 `unlocked_forms` 与 `best_stars` 后清理临时文件。
    3. **无 Autoload 与字体/着色器静态合规**：校验 `project.godot` 无 `[autoload]`、开启 `gl_compatibility` + `import_etc2_astc` + `emulate_touch_from_mouse`、全局代码零 `SystemFont` 引用。
    4. **Stage 1 全流程模拟**：收集营养细胞与微生物 → `50 DNA` 触发 `s1_mid` → `100 DNA` 触发 `s1_end` → `1.2s` 缩放转场成功进入 Stage 2。
    5. **Stage 2 全流程模拟**：采集水晶与击杀野兽 → 靠近方尖碑注入能量 → `60 Energy` 触发 `s2_mid` + 精英怪出现 → `120 Energy` 触发 `s2_end` → `1.2s` 转场进入 Stage 3。
    6. **Stage 3 全流程与防卡死模拟**：建造 `solar_gen`、`laser_turret`、`starport` → 验证 `try_upgrade_slot` 与 `try_sell_slot` 50% 返还 → 抵御陨石并推进 `ark_progress` 至 `100%` → 触发 `s3_end` → 测试任选终极形态并验证 `signature_bonus` → `1.2s` 转场进入 Stage 4。
    7. **Stage 4 与 Boss 通关模拟**：飞抵并采集异星 Starlight Core（验证 Boss 护盾减伤下降与玩家 Buff 生效）→ 释放 Nova Pulse 并击败 Void Dreadnought Boss → 验证 Victory、`1★～3★` 计算及 Codex 解锁。
    8. **失败与本阶段重试模拟**：模拟 Stage 3 行星血量归零触发 Defeat → 调用 `retry_current_stage()` 验证特质保留且阶段状态干净重置。
    9. **主场景挂载与零泄漏校验**：加载实例化 `res://scenes/Main.tscn`、步进若干帧、切换全部渲染状态后 `queue_free()`，确保退出码 `0` 且无任何错误或 ObjectDB 泄漏。

#### 任务 D2：质量验收报告（`docs/QA_REPORT.md`）
- **实施要点**：
  - 记录所有命令执行结果、测试项通过表、性能与内存泄漏检查、iOS `390x844` 竖屏安全区核查结果以及任何已修复/遗留说明。

---

## 4. 全链路交付与 QA 验收勾选清单

- [x] **`[DEV-CORE]`** A1–A4：`project.godot`（390×844 竖屏、零 Autoload、GL Compatibility + ETC2/ASTC）、`export_presets.cfg`、`.gitignore`、`export/.gdignore`、`GameConfig.gd`、`SaveManager.gd`、`SoundSynth.gd`
- [x] **`[ART]`** B1–B4：`ArtPalette.gd`、`SupercellDraw.gd`、`UITheme.gd`（内置 `DejaVuSans-Bold.ttf` 零 `SystemFont`）、`gloss_sweep.gdshader`、`StageBackdropRenderer.gd`、`OrganismRenderer.gd`（已修复 Stage 3 `ark_ratio` 边界跳变）、`WorldEntityRenderer.gd`、`VFXManager.gd`
- [x] **`[DEV-GAMEPLAY]`** C1–C4：`PlayerOrganism.gd`、`StageEntity.gd`、`StageController.gd`（已修复 `start_new_run()` 跨阶段残留清零）、`HUDController.gd`（Dynamic Island 安全区 + 零每帧 `StyleBoxFlat` 分配）、`GameManager.gd`、`scenes/Main.tscn`
- [x] **`[QA]`** D1：`tests/run_tests.gd`（Suite 0–3 共 **519/519** 断言通过，含四阶段通关、4 大终极形态战斗渲染、失败重试、全量重开与 60 帧实景烟雾测试）
- [x] **`[QA]`** D2：`docs/QA_REPORT.md`（3 条 Godot 4.8 无头命令全 `exit 0`、0 错误、0 警告、0 ObjectDB 泄漏，QA 签核放行）

