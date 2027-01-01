# Spore to Stars（孢子星途：万物飞升）— V2.0 海洋生态进化史诗与全中文界面 PRD

> **版本**：v2.0（Stage 1 深度海洋进化大修 + 全中文 UI + Android/iOS 双端兼容）
> **引擎**：Godot `4.8-stable`（`GL Compatibility`，零 `[autoload]`）
> **主字体**：`res://assets/fonts/NotoSansSC-Bold.otf`（开源思源黑体 SC Bold 子集，完整覆盖 GB2312 全部 6763 汉字 + 游戏专字 + ASCII + 符号，严禁 `SystemFont`）

---

## 1. 核心架构与严格文件所有权

保持严格的零 `[autoload]` 与文件隔离：
- **`[DEV-CORE]`**：`scripts/core/GameConfig.gd`、`scripts/core/SaveManager.gd`、`scripts/core/SoundSynth.gd`、`README.md`
- **`[ART]`**：`assets/shaders/water_caustics.gdshader`、`scripts/art/ArtPalette.gd`、`scripts/art/UITheme.gd`、`scripts/art/StageBackdropRenderer.gd`、`scripts/art/OrganismRenderer.gd`、`scripts/art/WorldEntityRenderer.gd`、`scripts/art/VFXManager.gd`
- **`[DEV-GAMEPLAY]`**：`scripts/entities/PlayerOrganism.gd`、`scripts/entities/StageEntity.gd`、`scripts/core/StageController.gd`、`scripts/core/GameManager.gd`、`scripts/ui/HUDController.gd`
- **`[QA]`**：`tests/run_tests.gd`、`docs/QA_REPORT.md`

---

## 2. Stage 1：海洋生态进化史诗（Oceanic Evolution 2.0）数值与玩法契约

### 2.1 海域尺度与环境区域（`GameConfig.gd` 只读常量）
- `ARENA_RADIUS[1] = 880.0`，`WORLD_VIEW_SIZE[1] = Vector2(1900.0, 1900.0)`
- `STAGE1_TARGET_DNA := 320`
- 进化里程碑 DNA 阈值：
  - `STAGE1_METABOLISM_DNA := 35`（Tier 0 → Tier 1，弹出 `s1_metabolism` 代谢分化 3 选 1）
  - `STAGE1_ORGAN1_DNA := 95`（Tier 1 → Tier 2，弹出 `s1_organ_1` 从 7 维器官池抽 3 选 1，解锁同类通信与繁衍）
  - `STAGE1_ORGAN2_DNA := 175`（Tier 2 → Tier 3，弹出 `s1_organ_2` 3 选 1，并刷出海洋霸主 `abyssal_leviathan`）
  - `STAGE1_ORGAN3_DNA := 260`（弹出 `s1_organ_3` 3 选 1）
  - 兼容常量：`STAGE1_MID_DNA := 35`
- **阳光透射区（`STAGE1_SUNBEAMS`）**：4 处确定性阳光光柱区域：
  - `{"id": "sun_nw", "pos": Vector2(-290.0, -300.0), "radius": 115.0}`
  - `{"id": "sun_ne", "pos": Vector2(300.0, -240.0), "radius": 115.0}`
  - `{"id": "sun_sw", "pos": Vector2(-240.0, 220.0), "radius": 110.0}`
  - `{"id": "sun_se", "pos": Vector2(310.0, 250.0), "radius": 115.0}`
- **海藻林隐蔽区（`STAGE1_KELP_PATCHES`）**：6 处摇曳海藻丛（`radius = 82.0`）：
  - `(-460, -120)`, `(440, -60)`, `(-70, -390)`, `(80, 380)`, `(-430, 340)`, `(470, 350)`
  - 玩家处于 `ocean_tier <= 2` 且位于任意海藻丛内时进入 `in_kelp_stealth = true`，掠食鱼与大鱼丢失仇恨！
- **海底洋流带（`STAGE1_CURRENTS`）**：3 条暖流通道，各含 `start: Vector2`, `end: Vector2`, `width: float (66.0)`, `boost: float (135.0)`：
  - `(-640, -180) -> (640, -180)`
  - `(580, 140) -> (-580, 140)`
  - `(-180, 560) -> (-180, -560)`
- **阳光登岸浅滩（`STAGE1_SHORE_POS := Vector2(0.0, -790.0)`, `STAGE1_SHORE_RADIUS := 120.0`）**：
  - 击败 `abyssal_leviathan` 后 `ocean_boss_defeated = true`、`landfall_ready = true`、`ocean_tier = 4`，登岸浅滩发出金色浅海光环，HUD 同时弹出 **`登岸进化`** 按钮。
  - 玩家游入浅滩或点击 **`登岸进化`**（调用 `controller.trigger_landfall()`）触发 `s1_end`（登陆躯体形态 3 选 1）→ `1.2s` 缩放进入 Stage 2！

### 2.2 海洋 5 级体型阶梯（`ocean_tier: 0..4`）
- `0`: **原始细菌**（`radius 13..16`, `camera zoom 1.32`）
- `1`: **多细胞浮游体**（`radius 17..20`, `camera zoom 1.14`）
- `2`: **浅海猎手**（`radius 21..25`, `camera zoom 0.98`）
- `3`: **深海领主**（`radius 26..30`, `camera zoom 0.86`）
- `4`: **海洋终极霸主**（`radius 33`, `camera zoom 0.78`）
- 若装备 `organ_vision`（深海复眼），`camera zoom` 额外 `-0.08`（视野更宽）。

### 2.3 三大早期代谢路线（`pick_id = "s1_metabolism"`, `slot = "metabolism"`）
1. `heterotroph`（**掠食动物系** · `apex +1`）：吞噬活体 DNA `+35%`、击杀回血 `+12`、撕咬与脉冲伤害 `+25%`
2. `autotroph`（**光合植物系** · `titan +1`）：阳光光柱内自动光合产 DNA `+4.0/s` 且回血 `+4.5/s`；最大生命 `+35`；受击释放麻痹毒孢减速攻击者
3. `mixotroph`（**混养共生系** · `quantum +1`）：阳光光柱内蓄积生物光能（`bio_energy 0..100`）+ `+2.0 DNA/s`；离开光柱自动消耗光能获得 `+18%` 移速、电光脉冲增伤并磁吸浮游生物；脉冲冷却 `-15%`

### 2.4 七大可筛选器官进化池（`GameConfig.STAGE1_ORGANS`）
每次 `s1_organ_1` / `s1_organ_2` / `s1_organ_3` 从尚未拥有的 7 大器官中随机抽取 3 个不重复选项（测试与玩家均可任选其一，存入 `player.organs: Array[String]` 并在 `OrganismRenderer` 实时长在角色身上）：
1. `organ_jaws`（**锋利锯齿颚** · `apex +1`）：撕咬伤害 `+40%`，可**越级啃咬**比自身高 1 级的生物并附带流血
2. `organ_spines`（**骨刺尖棘** · `apex +1`）：受撞反弹 `24` 伤害并破甲，脉冲附带尖刺穿刺伤害
3. `organ_scales`（**叠片防卫鳞甲** · `titan +1`）：最大生命 `+45`，全伤害减免 `25%`，击退减免 `70%`
4. `organ_jets`（**涡流推进鳍** · `titan +1`）：释放脉冲时触发强力涡流冲刺并获得 `24` 护盾，移速 `+14%`
5. `organ_streamline`（**流线型躯干** · `quantum +1`）：移速 `+24%`，无视逆流阻力，脱战回血翻倍
6. `organ_vision`（**深海复眼** · `quantum +1`）：视野扩大、雷达预警大鱼/同类/光柱，暴击伤害 `+25%`
7. `organ_nerves`（**超导神经反应** · `quantum +1`）：脉冲冷却 `-20%`，受大鱼攻击时触发**神经闪避**（免伤 + 瞬步弹开 + 敌方减速，`CD 4.5s`）

### 2.5 繁衍与随机基因突变 → 8 大亚种（`GameConfig.STAGE1_SUBSPECIES`）
- Stage 1 中吞噬营养/猎物同时充能 `repro_energy`（`0..100`，满 `100` 即可触发）。
- 调用 `controller.trigger_reproduction()` 后进入 `phase = "mutation_pick"`，发出信号 `mutation_requested(mutation_def: Dictionary)`。
- 8 种亚种：`luminous_eel`（荧光电鳗亚种）、`venom_coral`（毒棘珊瑚亚种）、`abyss_maw`（深渊巨口亚种）、`solar_crystal`（晶壳光合亚种）、`phantom_ray`（幽灵鳐鱼亚种）、`iron_nautilus`（重甲鹦鹉螺亚种）、`sonic_dolphin`（声呐海豚亚种）、`crimson_shark`（赤鳍猎鲨亚种）。
- 玩家调用 `controller.resolve_mutation(mode: String)`：
  - `mode == "inherit"`：主体直接继承进化为该亚种（更新 `player.subspecies`、外观花纹、专属词条，并记入 `discovered_subspecies` 写入图鉴）。
  - `mode == "offspring"`：保留当前主体，孵化 1 只继承该突变的**亚种护卫幼体**（`brood_allies`，上限 2 只，自动协助采食和袭扰敌人），同样记入图鉴。

### 2.6 同类声呐通信、任务列表确认与「好朋友队列」合围捕猎
- **海域同类实体**：`ocean_kin`（3～4 只，状态 `"available"` / `"quest_given"` / `"buddy"`）。
- **通信接取任务**：
  - 玩家靠近 `"available"` 同类（`<= 135px`）时，HUD 弹出 **`声呐通信`** 按钮（或停留 `<= 95px` 满 `0.65s` 自动建立通信）；调用 `controller.communicate_with_nearest_kin()` 发出青色声呐波，生成 1 条 `active_quests` 任务：
    - 字典结构：`{"id": String, "kin_id": int, "kin_name": String, "type": String, "title": String, "progress": float, "target": float, "status": String}`（`status`: `"active"` / `"completed"` / `"claimed"`）。
    - 4 类任务：`collect_algae`（采集 5 份浮游营养）、`hunt_threat`（驱逐 2 只水母/掠食鱼）、`sun_charge`（阳光光柱沐浴 3 秒）、`pulse_demo`（释放 2 次生物脉冲）。
- **任务列表手动确认 → 远距通知 → 加入好朋友队列**：
  - 当任务 `progress >= target` 时，`status` 变为 `"completed"`，HUD 右侧任务列表该项高亮显示 **`确认通知`** 按钮。
  - 玩家点击后调用 `controller.confirm_quest(quest_id)`：
    1. 发射跨海金色声呐通知波（`vfx_event: "sonar_notify"`、`sfx_event: "sonar"`）。
    2. 对应同类收到通知，立即转为 **好朋友（`buddies` 数组，上限 3 名）**，游向玩家并加入好朋友队列（HUD 显示 `好朋友 X/3`）。
- **合围捕猎（Pack Hunt）**：
  - 海洋生物梯度：`nutrient_green`（微粒）→ `nutrient_gold`（金藻簇）→ `plankton_diatom`（硅藻，T0 可食）→ `microbe_small`（磷虾/小鱼，T1 可食）→ `sting_jelly`（毒刺水母，T2 可食或脉冲击杀）→ `microbe_predator`（浅海掠食鱼，T2 可越级咬/T3 可食）→ `reef_stalker`（巨型猎鱼，T3 或 2 同伴合围可猎）→ **`abyssal_leviathan`**（深渊利维坦海洋终极 Boss，`max_hp = 520`，基础护盾 `65%`，每有 1 名好朋友削减至 `40% / 15% / 0%`，3 名好朋友激活**合围锁链破盾 + 侧翼撕咬增伤**！）。
  - 击败 `abyssal_leviathan` 后爆出大量 DNA，玩家晋升 Tier 4 并开启 `landfall_ready = true`！

### 2.7 新增接口契约汇总（向后兼容旧接口）
- **`GameConfig.gd`**：
  - 新增：`STAGE1_SUNBEAMS`, `STAGE1_KELP_PATCHES`, `STAGE1_CURRENTS`, `STAGE1_SHORE_POS`, `STAGE1_SHORE_RADIUS`, `STAGE1_ORGANS`, `STAGE1_SUBSPECIES`, `STAGE1_QUEST_POOL`, `ALL_SUBSPECIES_IDS`
  - 新增静态查询：`get_organ_choices(owned_organs: Array, rng: RandomNumberGenerator = null) -> Array[Dictionary]`、`get_organ_def(organ_id: String) -> Dictionary`、`get_subspecies_def(sub_id: String) -> Dictionary`、`get_random_subspecies(rng: RandomNumberGenerator = null, exclude_id: String = "") -> Dictionary`、`get_leviathan_shield_ratio(buddy_count: int) -> float`
  - 全量中文化名称/描述（Stage 1~4 阶段标题、建筑、异星、进化卡、终极形态、星级文案）。
- **`SaveManager.gd`**：
  - 默认存档新增 `"unlocked_subspecies": Array[String]` 字段，在 `record_run_result(...)` 增加可选参数 `discovered_subspecies: Array = []`（保持旧 7 参调用 100% 兼容！）。
- **`SoundSynth.gd`**：
  - 新增 `play_sonar()`（清脆水下声呐叮咚）、`play_dash()`（水流喷射音）、`play_mutate()`（奇异基因突变和弦），并在 `play_by_name()` 中支持 `"sonar"`, `"dash"`, `"mutate"`。
- **`StageBackdropRenderer.gd`**：
  - 新增 `assets/shaders/water_caustics.gdshader`（`GL Compatibility` 兼容水面焦散折射着色器）并在 Stage 1 渲染焦散波纹、丁达尔斜射阳光光柱（对齐 `GameConfig.STAGE1_SUNBEAMS`）、分层随流摇曳海藻林（对齐 `GameConfig.STAGE1_KELP_PATCHES`）、海底洋流气泡通道（对齐 `GameConfig.STAGE1_CURRENTS`）、深浅海色彩梯度与北方阳光登岸浅滩（`landfall_ready` 时金光闪烁）。
  - 扩展 `set_stage_state(..., extra_state: Dictionary = {})`（默认空字典，100% 兼容旧签名）。
- **`OrganismRenderer.gd`**：
  - 升级 `_draw_stage1_spore()`：随 `ocean_tier (0..4)` 展现从细菌 → 浮游体 → 浅海猎手 → 深海巨兽的体态跃迁，完整绘制 3 种代谢特征、7 种器官部件（尖刺/流线尾迹/开合利齿/发光复眼/神经脉络/叠片鳞甲/喷水推进鳍）、8 种亚种花纹、海藻隐蔽半透明态，并绘制 `buddies`（好朋友队列）与 `brood_allies`（亚种护卫幼体）及合围锁链！
- **`WorldEntityRenderer.gd`**：
  - 完整绘制新增海洋实体：`plankton_diatom`、`sting_jelly`、`reef_stalker`、`ocean_kin`（带青色声呐环与任务感叹号/心形徽章）、`abyssal_leviathan`（深渊利维坦巨兽含护盾环、冲锋红线、狂暴态）、热泉喷口事件，以及强化视觉雷达标记（大鱼危险红标/同类青标/光柱金标）。
- **`StageController.gd`**：
  - 新增信号：`mutation_requested(mutation_def: Dictionary)`
  - 新增公共方法：`trigger_reproduction() -> bool`、`resolve_mutation(mode: String) -> bool`、`communicate_with_nearest_kin() -> bool`、`confirm_quest(quest_id: String) -> bool`、`trigger_landfall() -> bool`
  - 阶段 1 HUD 快照新增：`ocean_tier`, `ocean_tier_name`, `metabolism`, `organs`, `subspecies`, `subspecies_name`, `bio_energy`, `repro_energy`, `repro_ready`, `in_sunbeam`, `in_kelp_stealth`, `buddies_count`, `buddies_max`, `active_quests`, `nearby_kin_available`, `ocean_boss_active`, `ocean_boss_hp_ratio`, `ocean_boss_shield`, `ocean_boss_defeated`, `landfall_ready`, `ocean_event_label`。
- **`GameManager.gd` & `HUDController.gd`**：
  - 接入全部新信号与操作按钮（`繁衍突变`、`声呐通信`、`登岸进化`、右上折叠任务列表与 `确认通知` 按钮、好朋友 `X/3` 徽章、突变二选一弹窗）。
  - 全游戏中文 UI（标题、图鉴含亚种收集计数、四阶段 HUD、进化卡、暂停、胜负结算）。
  - 同步内置 Android 返回键与切后台自动暂停适配（`handle_android_back()`、`is_codex_open()`、`hide_codex()`），让 `main` 与 `android` 合并零冲突！
