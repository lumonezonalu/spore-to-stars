# Spore to Stars（孢子星途：万物飞升）— 产品需求文档（PRD）

> **版本**：v1.0（Plan A：四阶段无缝缩放进化史诗 MVP）  
> **目标平台**：iOS 竖屏（iPhone 单手操作，逻辑分辨率 `390x844`，`gl_compatibility`）  
> **引擎版本**：Godot `4.8-stable`  
> **Bundle ID**：`com.lumonezonalu.sporetostars`  
> **导出产物**：`export/ios/SporeToStars.ipa`  
> **代码仓库**：`https://github.com/lumonezonalu/spore-to-stars`

---

## 1. 产品愿景与核心体验

### 1.1 一句话定位
**《Spore to Stars（孢子星途：万物飞升）》**是一款 Supercell 卡通风格的竖屏单手进化动作策略游戏。玩家在 **5～6 分钟**的紧凑单局中，亲历生命从**微观深海孢子 → 大陆生物与部落 → 星球文明与星港 → 宇宙航行与终极飞升**的四大无缝缩放时代，通过 **3 大亲和演化轴 + 模块化程序化躯体变形**，最终飞升为 **4 种标志性终极宇宙形态**并永久点亮主界面**进化图鉴（Evolution Codex）**。

### 1.2 核心创新卖点
1. **统一单手手感（Unified One-Hand Feel）**：四大阶段共享同一套低学习成本操作——下半屏**浮动虚拟摇杆**控制移动 + 右下角拇指区发光 **`PULSE` 技能键** + 场景化底部卡片（进化三选一 / 星港快速建造条），全程无需双手或复杂子菜单。
2. **1.2 秒无缝尺度拉远转场（Seamless Scale Zoom-Out）**：每次完成时代目标，触发 `1.2s` 镜头拉远、DNA 庆典光环与时代地貌无缝切换（潮汐水滴 → 阳光大陆 → 轨道行星 → 璀璨星域），带来震撼的“宏观跃迁”史诗感。
3. **模块化程序化生物骨骼（Modular Procedural Creature Rig）**：玩家拥有 `4` 个可视化形态槽位（`trait_locomotion`、`trait_body`、`trait_offense`、`trait_ascension`）与 `1` 个文明特质槽（`trait_civ`），搭配 **3 条亲和演化轴**：
   - **APEX（掠食巨兽 / 绯红鎏金）**：尖刺、利爪、巨颚 → 标志终极形态 **`STAR DRAGON`（星辰巨龙）**
   - **TITAN（装甲生态 / 翡翠精钢）**：六边形生物甲壳、叶晶护盾、生态羽翼 → 标志终极形态 **`GAIA TITAN`（生态母神）**
   - **QUANTUM（灵能机械 / 青蓝紫电）**：等离子尾翼、奥术光环、赛博推进器 → 标志终极形态 **`CYBER LEVIATHAN`（赛博星舰）** / **`QUANTUM SERAPH`（量子星灵）**
4. **可重复游玩与永久进化图鉴（Evolution Codex）**：每次进化选择实时改变角色外观与脉冲技能；通关后永久解锁该终极形态与已选基因特质，主界面 **`CODEX (X/4)`** 弹窗通过 `OrganismRenderer` 实时动态渲染已解锁的微缩终极形态。

### 1.3 字体与多语言渲染规范（关键工程约束）
- 项目严格使用内置字体 `res://assets/fonts/DejaVuSans-Bold.ttf`，**严禁使用 `SystemFont`**，确保 iOS 真机与 Linux Headless 渲染一致。
- 由于 `DejaVuSans-Bold.ttf` 仅完整覆盖拉丁字母、数字与常用符号，**所有游戏内 UI 按钮、HUD 标签、卡片标题、浮字与弹窗文案统一使用简洁明快的 Supercell 街机英文文案**（如 `SPORE TO STARS`、`PLAY`、`CODEX`、`PULSE`、`EVOLVE!`、`STAR ARK 72%`），避免出现中文缺字方块（Tofu）。文档、注释与沟通使用中文。

---

## 2. 竖屏 iPhone 单手 UX 与界面布局规范（390×844）

### 2.1 屏幕安全区与区域划分（Logical 390×844）
| 区域 | Y 坐标范围 | 高度 | 内容与交互规范 |
|---|---|---|---|
| **顶部安全区（Notch / Dynamic Island）** | `0 .. 52` | `52px` | 纯背景延伸，不放置可点击按钮 |
| **顶部 HUD 信息栏** | `52 .. 124` | `72px` | 左：时代徽章 + 阶段名称（如 `S1 TIDEPOOL`）；中：阶段主进度条（DNA / OBELISK / STAR ARK / BOSS HP）与当前分数；右：静音键（`36x36`）+ 暂停键（`36x36`） |
| **HP / 亲和迷你状态条** | `124 .. 154` | `30px` | 左：血条（玩家 HP 或 Stage 3 星球 HP）；右：三亲和徽章计数（`A` / `T` / `Q`）+ 阶段专属次级提示（如 Stage 2 `CARRIED: 20`、Stage 3 `ENERGY: 85`、Stage 4 `CORES: 2/4`） |
| **主游戏视口区（Playfield）** | `154 .. 670` | `516px` | 角色居中跟随镜头（Stage 3 锁定行星中心）；支持 Stage 3 直接点击 6 个轨道建造槽位（命中半径 `34px`） |
| **拇指主操区（Thumb Zone）** | `670 .. 810` | `140px` | 左半区（`x: 0..260, y: 154..810` 任意非按钮处按下生成）为**浮动虚拟摇杆**（底座半径 `56px`，摇杆头半径 `24px`，死区 `8px`）；右下角固定主技能按钮 **`PULSE`**（中心 `(330, 742)`，直径 `76px`，带发光环形冷却弧与按键反馈）。Stage 3 选中槽位时，底部中左弹出紧凑 **Quick-Build 条**（3 枚 `76x64` 按钮），不遮挡 `PULSE` 键 |
| **底部 Home Indicator 安全区** | `810 .. 844` | `34px` | 留白缓冲，不放置交互热区 |

### 2.2 核心界面与弹窗清单
1. **标题主界面（Title Overlay）**：
   - 背景实时渲染动态深海微光 + 中央展示当前最高阶解锁形态（默认展示动态孢子）。
   - 顶部厚描边 Supercell 风格大标题 **`SPORE TO STARS`** + 副标题 **`4-STAGE EVOLUTION EPIC`**。
   - 中下部主按钮 **`PLAY`**（亮绿果冻按钮 `220x62`）+ 次按钮 **`CODEX (X/4)`**（金紫按钮 `180x48`）+ 最高分/最高星级徽章 + 顶部右上角静音按钮。
2. **进化选择弹窗（Evolution Picker Modal）**：
   - 触发时自动暂停世界模拟（`time_scale = 0`），播放 `play_evolve()` 音效。
   - 普通进化（Pick 1～4）：纵向排列或紧凑三张卡片（`336x116` 每张），包含：左侧亲和色图标徽章（`APEX` 红金 / `TITAN` 绿钢 / `QUANTUM` 青紫）、名称、视觉变化标签与数值说明，点击即刻应用并关闭。
   - 终极飞升选择（Pick 5，Stage 3→4）：`2x2` 四卡网格（每张 `166x168`），**实时内嵌 `OrganismRenderer` 微缩预览**四大终极形态；匹配玩家最高亲和轴的形态带有发光 **`SIGNATURE +15%`** 皇冠角标，同时允许任选 4 种形态以收集图鉴。
3. **进化图鉴弹窗（Evolution Codex Modal）**：
   - `2x2` 卡片展示 4 种终极形态（`STAR DRAGON`、`GAIA TITAN`、`CYBER LEVIATHAN`、`QUANTUM SERAPH`）。已解锁形态以实色+动态呼吸动画由 `OrganismRenderer` 实时绘制；未解锁形态以剪影锁形显示解锁提示。底部展示累计通关次数、已收集特质数 `X/12`、最高分与最佳星级。
4. **阶段转场横幅（Stage Transition Banner）**：
   - `1.2s` 无缝缩放期间顶部弹出时代标题横幅（例如 `STAGE 2: LAND & TRIBE`）与简短一行目标提示（如 `FEED 120 ENERGY TO OBELISK`）。
5. **暂停弹窗（Pause Modal）**：`RESUME`、`RETRY STAGE`、`RESTART RUN`、`TITLE`、`MUTE`。
6. **胜负结算弹窗（Victory / Defeat Modal）**：
   - **胜利**：展示 `1★～3★` 动画星级、终极形态实时预览、总分、通关用时、新解锁图鉴徽章（`NEW FORM UNLOCKED!`），提供 `PLAY AGAIN` 与 `TITLE`。
   - **失败**：提示失败原因（如 `ORGANISM DEFEATED` 或 `PLANET DESTROYED`），提供 **`RETRY STAGE`**（保留当前已获基因与亲和，重开本阶段，杜绝挫败感）与 **`NEW RUN`**。

### 2.3 桌面与自动化测试输入兼容
- 移动：虚拟摇杆 + 键盘 `WASD` / 方向键。
- 脉冲技能：`PULSE` 按钮 + 键盘 `Space` / `Enter`。
- 暂停：右上角暂停按钮 + 键盘 `Esc`。
- 鼠标模拟触控：`input_devices/pointing/emulate_touch_from_mouse = true`。

---

## 3. 核心系统：模块化进化树与数值表

### 3.1 三大亲和轴（Affinity Axes）
| 亲和键 | 展示名 | 主题色 | 核心玩法偏向 | 标志终极形态 |
|---|---|---|---|---|
| `apex` | `APEX` | 绯红 `#FF4757` + 鎏金 `#FFC312` | 高爆发伤害、突进与攻击范围 | `star_dragon`（星辰巨龙） |
| `titan` | `TITAN` | 翡翠 `#2ED573` + 钢蓝 `#57606F` | 高生命、护盾、回血与防御反击 | `gaia_titan`（生态母神） |
| `quantum` | `QUANTUM` | 青蓝 `#00D2D3` + 灵紫 `#9B59B6` | 冷却缩减、磁吸、连锁闪电与经济增速 | `quantum_seraph`（量子星灵） / `cyber_leviathan`（赛博星舰） |

> **标志形态判定规则（`get_signature_form()`）**：
> - 若 `apex` 严格最高 → `star_dragon`
> - 若 `titan` 严格最高 → `gaia_titan`
> - 若 `quantum` 严格最高 → `quantum_seraph`
> - 若出现并列最高（或三轴均衡，例如 `quantum` 与 `apex`/`titan` 持平）→ `cyber_leviathan`（赛博星舰为均衡/科技混合标志形态！）

### 3.2 全流程 5 次进化节点与 16 个可选节点表

#### Pick 1：Stage 1 中期适应（`50 DNA`，槽位 `locomotion`）
| ID | 名称 | 亲和 | 视觉变化 | 数值效果 |
|---|---|---|---|---|
| `whip_tail` | `WHIP TAIL` | `apex +1` | 尾部生出绯红摆动鞭毛与拖尾粒子 | 移速 `+22%`，Pulse 伤害 `+25%` |
| `gel_fin` | `GEL FIN` | `titan +1` | 两侧生出半透明翡翠凝胶侧鳍 | 最大生命 `+30`，受击击退减免 `50%` |
| `ion_cilia` | `ION CILIA` | `quantum +1` | 周身环绕青色发光纤毛脉冲圈 | 拾取磁吸半径 `+35%`，Pulse 冷却 `-15%` |

#### Pick 2：Stage 1→2 登陆蜕变（`100 DNA`，槽位 `body`，决定 Stage 2 脉冲技能）
| ID | 名称 | 亲和 | 视觉变化 | 解锁脉冲技能与属性 |
|---|---|---|---|---|
| `spike_fangs` | `SPIKE FANGS` | `apex +2` | 躯体长出尖刺背脊、绯红利爪与巨颚 | **`APEX BITE WAVE`**：`155px` 扇形撕咬冲击，`44 DMG` + `0.5s` 眩晕；基础移速 `+8%` |
| `shell_carapace` | `SHELL CARAPACE` | `titan +2` | 躯体覆盖翡翠六边形重甲壳与角质脚爪 | **`TITAN SHELL SLAM`**：`145px` 范围重踏，`34 DMG` + 击退 `150px` + 获得 `28` 护盾（持续 `3.2s`）；最大生命 `+35` |
| `ion_flagella` | `ION FLAGELLA` | `quantum +2` | 躯体浮现青紫等离子触须与悬浮足环 | **`QUANTUM ARC ZAP`**：`200px` 内连锁电击最多 `4` 名敌人，各 `36 DMG` + 减速 `40%`（`2.0s`）；Pulse CD `-10%` |

#### Pick 3：Stage 2 中期部落强化（`60 Energy`，槽位 `offense`）
| ID | 名称 | 亲和 | 视觉变化 | 数值效果 |
|---|---|---|---|---|
| `claw_pack` | `CLAW PACK` | `apex +1` | 3 名迷你部落随从长出尖角与红金战纹 | 随从攻击力 `+45%`（`8 -> 12`）、移速 `+20%` |
| `thorn_aura` | `THORN AURA` | `titan +1` | 主角与随从外围出现旋转翡翠荆棘叶环 | 每 `0.7s` 对 `82px` 内敌人造成 `10 DMG` 并减速 `25%`，减伤 `15%` |
| `prism_beam` | `PRISM BEAM` | `quantum +1` | 主角头顶悬浮青紫棱镜水晶 | 每 `1.35s` 自动向 `220px` 内最近野兽发射棱镜激光（`26 DMG`） |

#### Pick 4：Stage 2→3 行星文明建制（`120 Energy`，槽位 `civ`）
| ID | 名称 | 亲和 | 视觉变化 | Stage 3 行星文明加成 |
|---|---|---|---|---|
| `war_forge` | `WAR FORGE` | `apex +2` | 行星表面呈现赤金熔炉脉络与重炮装饰 | 防御激光塔伤害 `+35%`，轨道指挥舰 Pulse 伤害 `+25%` |
| `bio_dome` | `BIO DOME` | `titan +2` | 行星覆盖发光翡翠生态穹顶保护膜 | 行星最大 HP `+40`（`200 -> 240`），行星自动回血 `+2.2 HP/s` |
| `arcane_spire` | `ARCANE SPIRE` | `quantum +2` | 行星环绕青紫奥术星环与晶体尖塔 | 行星能量总产出 `+30%`，建筑建造与升级费用 `-10%`（向下取整） |

#### Pick 5：Stage 3→4 终极宇宙飞升（`100% Star Ark`，槽位 `ascension`，4 选 1 任选）
| ID | 名称 | 对应亲和 | 视觉造型（程序化绘制） | 普攻形态 | 终极 Nova Pulse（CD `3.4s`） |
|---|---|---|---|---|---|
| `star_dragon` | `STAR DRAGON` | `apex` | 绯红鎏金有角星龙、双展恒星火翼、发光龙尾 | 高速双联恒星火球（`24 DMG` x2 / `0.42s`） | **Solar Flare Breath**：`215px` 烈焰新星，`130 DMG` + 灼烧 `30 DMG` |
| `gaia_titan` | `GAIA TITAN` | `titan` | 翡翠金冠世界树巨神、双层生态星环、晶体翼 | 贯穿翡翠生态光弹（`38 DMG` / `0.40s`） | **Sanctuary Bloom**：`205px` 生命冲击，`98 DMG` + 回复 `48 HP` + `40` 护盾 |
| `cyber_leviathan` | `CYBER LEVIATHAN` | 均衡 / 混合 | 青钢流线赛博巨鲸星舰、双轨电磁引擎与导弹舱 | 三发散射电磁炮（`19 DMG` x3 / `0.42s`） | **Railgun Salvo**：齐射 `8` 枚追踪等离子鱼雷（每枚 `28 DMG`） |
| `quantum_seraph` | `QUANTUM SERAPH` | `quantum` | 紫青几何多环量子炽天使、六翼棱镜光环 | 高频追踪灵能箭（`26 DMG` / `0.30s`） | **Prismatic Singularity**：`225px` 灵能奇点，`118 DMG` + 敌方与弹幕减速 `50%`（`2.5s`） |

> **标志亲和奖励（Signature Affinity Bonus）**：若选择的终极形态等于 `get_signature_form()`，额外获得 **`+15%` 最大生命** 与 **`+15%` 武器与 Nova 伤害**！

---

## 4. 四大无缝阶段详细玩法与数值平衡表

单局目标总时长：**300～360 秒（5～6 分钟）**，全程无死锁（Zero Soft-Lock）。

### 4.1 Stage 1: TIDEPOOL SPORE（微观深海孢子期，预计 `60–75s`）
- **场景**：阳光穿透的浅海潮汐池，圆形柔和洋流边界半径 `420px`（`900x900` 视野），漂浮气泡、流动光柱与悬浮 DNA 双螺旋装饰。
- **目标**：吸收绿色营养细胞与捕食小型微生物，收集 **`100 DNA`**。
  - 达到 `50 DNA`：弹出 **Pick 1（`locomotion`）**。
  - 达到 `100 DNA`：弹出 **Pick 2（`body`）** → 触发 `1.2s` 从水滴拉远至陆地的缩放转场。
- **玩家初始属性**：`max_hp = 100`，`speed = 205 px/s`，`pickup_radius = 46 px`，`radius = 16 px`（随 DNA 成长至 `24 px`），脱离战斗 `3.0s` 后回血 `+1.8 HP/s`。
- **Stage 1 Pulse 技能（Bio-Pulse）**：冷却 `3.2s`，范围 `155px`，击退敌方微生物 `135px`，造成 `20 DMG`，同时将 `175px` 内营养细胞向玩家拉近。
- **实体数值表**：

| 实体类型 | 场上上限 | 刷新间隔 | HP | 移速 | 碰撞半径 | 交互与奖励 |
|---|---|---|---|---|---|---|
| `nutrient_green` | `26` | `0.85s` | — | `12`（缓漂） | `10` | 接触吸收：`+5 DNA`，`+3 HP`，`+15 分` |
| `nutrient_gold` | `4` | `5.8s` | — | `18` | `14` | DNA 螺旋簇：`+14 DNA`，`+10 HP`，`+50 分` |
| `microbe_small` | `6` | `3.5s` | `20` | `86`（逃避） | `14` | DNA≥25 可直接撞食或 Pulse 击杀：`+12 DNA`，`+8 HP`，`+40 分` |
| `microbe_predator` | `3` | `7.5s` | `56` | `116`（220px 追击） | `21` | 接触造成 `15 DMG`（玩家获 `0.65s` 无敌帧）；可用 Pulse 击杀：`+22 DNA`，`+90 分` |

- **防卡死验证**：营养细胞低于上限即按 `0.85s` 持续刷新；即便完全不击杀掠食者，仅采集绿色与金色营养细胞也可在 `~65s` 内稳定达到 `100 DNA`。

---

### 4.2 Stage 2: LAND CREATURE & TRIBE（大陆生物与部落期，预计 `75–90s`）
- **场景**：生机勃勃的阳光大陆（边界半径 `460px`，`1000x1000`），草地纹理、远古石环、水晶矿簇与中心 **`(0, 0)` 文明方尖碑（Civilization Obelisk）**（光环传输半径 `165px`）。
- **目标**：带领进化后的陆地生物与 **3 名迷你部落随从**采集能量水晶、击败敌对部落野兽，向中央方尖碑注入 **`120 Energy`**。
  - 达到 `60 Energy` 注入：弹出 **Pick 3（`offense`）** 并刷新 `1` 只精英头目 `alpha_beast`。
  - 达到 `120 Energy` 注入：弹出 **Pick 4（`civ`）** → 触发 `1.2s` 升空至行星轨道的缩放转场。
- **玩家与随从属性**：
  - 玩家：`max_hp = 140`（加继承加成），`speed = 215 px/s`，`carry_cap = 45 Energy`，`pulse_cd = 2.8s`（释放 Pick 2 对应的进化脉冲技能）。
  - 收集机制：玩家或随从接触/击碎水晶获得 `+10 Energy` 进入背包；当玩家位于方尖碑 `175px` 内时，背包能量以 `45 Energy/s` 自动以金色光束注入方尖碑（同时每秒为玩家和随从回复 `10 HP`）。当背包 `>= 20` 或 `obelisk + carried >= 120` 时，屏幕出现指向方尖碑的金色指引箭头。
  - **3 名迷你部落随从**：弹性编队跟随玩家，自动攻击 `135px` 内最近野兽（基础 `8 DMG / 0.85s`，`hp = 55`）；若倒下，`6.0s` 后在方尖碑自动复活，永不永久减员。
- **实体数值表**：

| 实体类型 | 场上上限 | 刷新间隔 | HP | 移速 | 接触伤害 | 奖励与掉落 |
|---|---|---|---|---|---|---|
| `energy_crystal` | `14` | `2.1s` | `16`（靠近 `0.3s` 或 Pulse 瞬采） | `0` | `0` | `+10 Energy`（进背包），`+25 分` |
| `tribal_beast` | `5` | `5.0s` | `72` | `108`（210px 警戒） | `14` | `+18 Energy`（进背包），全队回血 `+10`，`+80 分` |
| `alpha_beast` | `1`（60 Energy 触发） | 仅 1 只 | `175` | `118` | `20` | `+32 Energy`（进背包），`+180 分` |

- **防卡死验证**：水晶持续刷新且靠近即可采集；在方尖碑附近安全回血；随从可自动复活；`carried` 达到上限时玩家靠近方尖碑 1 秒内倾倒完毕。

---

### 4.3 Stage 3: PLANETARY CIVILIZATION（星球文明与星港期，预计 `75–90s`）
- **场景**：深空轨道视角，画面中心 `(0, 0)` 为旋转的 **2.5D 卡通星球**（视觉半径 `94px`），外围分布 **6 个等距轨道地表槽位**（半径 `124px`，角度 `0°, 60°, 120°, 180°, 240°, 300°`），玩家驾驶进化生物所在的**轨道指挥舱**在半径 `155px–235px` 区域自由巡航。
- **核心操作（双模态无障碍单手体验）**：
  - 摇杆控制轨道指挥舱巡航拾取太空碎晶（`+12 Energy`），点击 `PULSE` 释放 `160px` 轨道电磁冲击（`CD 2.4s`，对陨石造成 `58 DMG` 并向外击退 `90px`）。
  - **点击任意轨道槽位**（点击判定半径 `36px`）即可选中该槽位，并在底部拇指区弹出 **Quick-Build 条**：
    - 空槽位：`GEN 40` / `TURRET 45` / `STARPORT 60`
    - 已有建筑：`UPGRADE`（Lv1→Lv2）/ `SELL`（返还 50% 能量，确保永远可腾出槽位建造星港！）
- **星球与建筑数值表**：
  - 行星基础血量：`200`（`bio_dome` 为 `240` + `2.2 HP/s` 回血）。
  - 初始行星能量：`75`；基础自然产电：`+4.5 Energy/s`（`arcane_spire` 总体 `+30%`）。
  - 胜利条件：**Star Ark 建造进度达到 `100%`** 且 `planet_hp > 0` → 弹出 **Pick 5（4 大终极形态飞升选择）** → 触发 `1.2s` 跃迁至深空星域的缩放转场！

| 建筑类型 | ID | Lv1 费用 | Lv2 升级费 | Lv1 效果 | Lv2 效果 | 拆解返还 |
|---|---|---|---|---|---|---|
| 生态/太阳能电站 | `solar_gen` | `40` | `55` | `+5.5 Energy/s` | `+10.0 Energy/s` | `50%` |
| 防御激光塔 | `laser_turret` | `45` | `60` | 射程 `315px`，`0.92s` 冷却，`28 DMG` | 射程 `335px`，`0.64s` 冷却，`44 DMG` | `50%` |
| 星港方舟模块 | `starport` | `60` | `75` | `+2.6% Ark/s` + 辅助防空脉冲（`18 DMG / 1.8s`） | `+4.6% Ark/s` + 辅助防空脉冲（`28 DMG / 1.3s`） | `50%` |

- **陨石来袭波次表**：

| 陨石类型 | 出现时机 | HP | 移速 | 撞击星球伤害 | 击毁奖励 |
|---|---|---|---|---|---|
| `meteor_small` | `0s` 起 | `36` | `56 px/s` | `12` | `+10 Energy`，`+35 分` |
| `meteor_heavy` | `22s` 起 | `92` | `40 px/s` | `24` | `+22 Energy`，`+75 分` |
| `star_shard`（太空漂浮能量） | `4s` 起（最多 4 个） | — | `20 px/s`（环绕） | `0` | 指挥舱接触拾取 `+14 Energy`，`+20 分` |

- 陨石生成间隔：开局 `3.4s`，随 Ark 进度线性缩短至 `1.85s`（`100%` 时）。
- **防卡死验证**：
  1. 即使玩家建造了 6 座电站，也可点击任意建筑使用 `SELL` 返还 50% 能量腾出槽位建造 `starport`。
  2. 当场上 `starport == 0` 且能量 `>= 60` 时，HUD 顶部显示闪烁提示 `TAP A SLOT -> BUILD STARPORT!`。
  3. 轨道指挥舱自身 `PULSE` 即可击毁陨石并获得能量，永不陷入无资源死局。

---

### 4.4 Stage 4: COSMIC VOYAGE & ASCENSION（宇宙航行与终极飞升，预计 `75–90s`）
- **场景**：璀璨星云星域（边界半径 `560px`，`1200x1200`），四象限分布 **4 颗可探索异星**，正中央 `(0, 0)` 为 **Supernova Nexus**，由最终首领 **Void Dreadnought Boss（虚空无畏舰）**镇守。
- **探索机制（4 颗异星与星光核心 Starlight Cores）**：
  - 玩家飞抵任一未采集异星 `88px` 范围内停留 `1.4s`（地面光环填满），即可采集 **Starlight Core** 并立即获得永久宇宙增益！
  - Boss 初始拥有 **`40%` 虚空减伤护盾**，每采集 `1` 颗星光核心，Boss 护盾降低 `10%`（4 颗全采直接破盾至 `0%`！）。玩家也可随时直冲中央挑战 Boss。

| 异星 ID | 名称 | 坐标 | 主题色 | 采集增益 |
|---|---|---|---|---|
| `ignis_prime` | `IGNIS PRIME` | `(-330, -330)` | 熔岩金 `#FF9F1A` | 宇宙武器与 Nova 伤害 `+25%`，回血 `+40` |
| `verdant_eden` | `VERDANT EDEN` | `(+330, -330)` | 翡翠绿 `#2ED573` | 最大生命 `+60`，即时回复 `+60 HP` |
| `chrono_prism` | `CHRONO PRISM` | `(-330, +330)` | 时空紫 `#9B59B6` | Nova 冷却 `-25%`，飞行移速 `+16%` |
| `aether_forge` | `AETHER FORGE` | `(+330, +330)` | 灵能青 `#00D2D3` | 获得 `2` 座环绕浮游炮（每 `0.70s` 自动射击 `16 DMG`） |

- **玩家终极形态基础属性**：
  - `max_hp = 260`（叠加亲和与异星增益），`speed = 240 px/s`，自动锁定 `300px` 内最近敌方目标发射形态专属宇宙弹幕，`NOVA PULSE` 冷却 `3.4s`。
- **最终 Boss：Void Dreadnought（虚空无畏舰）**：
  - `max_hp = 1200`，碰撞半径 `48px`，移动速度 `68 px/s`（在中心 `220px` 内巡弋追击）。
  - **Phase 1（HP `100%–50%`）**：
    1. **Void Orb Barrage**（每 `3.2s`）：预警 `0.55s` 后发射 `6` 向紫红虚空球（速度 `138 px/s`，`16 DMG`）。
    2. **Gravity Dash**（每 `7.5s`）：显示 `0.75s` 红色锁定线后高速冲锋（`310 px/s`，持续 `0.7s`，撞击 `24 DMG`），随后硬直 `1.1s`。
  - **Phase 2（HP `< 50%`，狂暴变红）**：
    1. **Void Orb Barrage** 升级为 `10` 向交错弹幕（每 `2.6s`）。
    2. **Summon Void Fighters**（每 `10.5s`，场上上限 `4`）：召唤 `2` 架虚空战机（`HP = 55`，移速 `130`，击毁必掉 `+14 HP` 生命星珠 + `+60 分`）。
- **星级评价标准（Victory Rating）**：
  - **1★**：击败 Void Dreadnought Boss。
  - **2★**：击败 Boss 且满足以下任意一项：`harvested_cores >= 2` 或 Stage 3 结束时 `planet_hp_ratio >= 0.5`。
  - **3★**：击败 Boss 且 `harvested_cores >= 3` 且（剩余血量 `>= 45%` 或 总用时 `<= 360s`）。

---

## 5. 视觉美术与音频规范（Supercell 风格）

1. **Supercell 色彩与描边语言（`ArtPalette.gd` / `SupercellDraw.gd`）**：
   - 高饱和明快色板 + 统一深海军/深紫黑厚外描边（`#141A2E`，描边宽度 `2.5px～4.0px`）。
   - 生物与按钮自带顶部高光月牙（Specular Highlight）与底部柔和阴影（Drop Shadow），呈现 Q 弹果冻/涂鸦雕塑质感。
   - **4 大时代截然不同的氛围色板**：
     - Stage 1 潮汐深海：清透青蓝 `#0D4F6B` → 阳光浅海 `#188FA7`，飘动阳光光束与气泡。
     - Stage 2 阳光大陆：明快草绿 `#3DAE5C` → 暖阳金土 `#D4B46A`，石阵与闪烁水晶。
     - Stage 3 行星轨道：深邃星夜 `#111833` → 大气蓝晕 `#38BDF8`，高饱和旋转 2.5D 卡通星球（含陆地板块、白云层与大气边缘光）。
     - Stage 4 宇宙星域：星云紫蓝 `#140E2E` → 玫瑰星尘 `#4A1D6B`，闪烁群星与 4 颗特色鲜明的迷你行星。
2. **自定义着色器（`assets/shaders/gloss_sweep.gdshader`）**：
   - 轻量 2D `canvas_item` 斜向扫光着色器，用于 `PLAY` 按钮、终极形态卡片与 `SIGNATURE` 徽章，兼容 `gl_compatibility`。
3. **程序化音频合成器（`SoundSynth.gd`）**：
   - 纯 GDScript 生成 PCM `AudioStreamWAV`（零外部音频资产依赖），覆盖 10 种反馈音效。
   - **Headless 安全与零泄漏**：当 `DisplayServer.get_name() == "headless"` 时跳过播放；`_exit_tree()` 彻底停止并释放内部播放器与流引用，保证 `godot --headless` 退出时 **0 ObjectDB 泄漏**。

---

## 6. 工程架构、文件所有权与精确接口契约（Zero-Conflict Contracts）

> **重要工程铁律**：
> 1. **零 Autoload 架构**：`project.godot` 中**不配置任何 `[autoload]`**，全部使用 `class_name` 与场景树节点引用，彻底杜绝 `class_name` 与 Autoload 重名冲突及 headless 脚本模式陷阱。
> 2. **严格文件所有权**：各 Agent 仅编辑分配给自己的文件，跨模块调用严格遵守以下签名。

### 6.1 场景树结构（`scenes/Main.tscn`）
```text
Main (Node2D, script: res://scripts/core/GameManager.gd)
├── Camera2D
├── StageBackdropRenderer (Node2D, script: res://scripts/art/StageBackdropRenderer.gd)
├── WorldEntityRenderer (Node2D, script: res://scripts/art/WorldEntityRenderer.gd)
├── OrganismRenderer (Node2D, script: res://scripts/art/OrganismRenderer.gd)
├── VFXManager (Node2D, script: res://scripts/art/VFXManager.gd)
├── SoundSynth (Node, script: res://scripts/core/SoundSynth.gd)
└── HUDController (CanvasLayer, script: res://scripts/ui/HUDController.gd)
```

### 6.2 `[DEV-CORE]` 模块契约

#### 1. `scripts/core/GameConfig.gd`（`class_name GameConfig`）
提供全部只读常量与静态查表函数：
```gdscript
class_name GameConfig
extends RefCounted

const VIEWPORT_SIZE := Vector2(390.0, 844.0)
const STAGE_TIDEPOOL := 1
const STAGE_TRIBE := 2
const STAGE_PLANET := 3
const STAGE_COSMOS := 4

const STAGE_TRANSITION_DURATION := 1.2

# 阶段目标阈值
const STAGE1_MID_DNA := 50
const STAGE1_TARGET_DNA := 100
const STAGE2_MID_ENERGY := 60
const STAGE2_TARGET_ENERGY := 120
const STAGE3_TARGET_ARK := 100.0
const STAGE4_BOSS_HP := 1200.0

# 竞技场半径
const ARENA_RADIUS := {
    1: 420.0,
    2: 460.0,
    3: 340.0,
    4: 560.0,
}

# 终极形态 ID 列表
const ULTIMATE_FORMS: Array[String] = [
    "star_dragon",
    "gaia_titan",
    "cyber_leviathan",
    "quantum_seraph",
]

# 所有进化选项数据（按 pick_id: "s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end" 查询）
static func get_evolution_choices(pick_id: String) -> Array[Dictionary]
# 单项字典必须包含键:
# { "id": String, "slot": String, "name": String, "affinity": String,
#   "affinity_pts": int, "tag": String, "desc": String, "accent_key": String }

static func get_trait_def(trait_id: String) -> Dictionary
static func get_form_def(form_id: String) -> Dictionary
static func get_building_def(building_type: String) -> Dictionary
# building_type: "solar_gen", "laser_turret", "starport"
# 返回: { "type": String, "name": String, "cost_lv1": int, "cost_lv2": int,
#        "energy_per_sec": Array, "ark_per_sec": Array, "dmg": Array, "cd": Array, "range": Array }

static func get_alien_worlds_config() -> Array[Dictionary]
# 返回 4 颗异星配置: { "id", "name", "pos": Vector2, "color_key", "buff_label", "desc" }

static func get_stage_meta(stage: int) -> Dictionary
# 返回: { "stage": int, "short_name": String, "title": String, "objective": String }
```

#### 2. `scripts/core/SaveManager.gd`（`class_name SaveManager`）
本地持久化（默认 `user://spore_to_stars_save.json`，支持测试注入路径）：
```gdscript
class_name SaveManager
extends RefCounted

const DEFAULT_SAVE_PATH := "user://spore_to_stars_save.json"

static func get_default_data() -> Dictionary
# 结构:
# {
#   "unlocked_forms": Array[String],   # 例如 ["star_dragon"]
#   "unlocked_traits": Array[String],  # 已体验过的特质 ID
#   "best_stars": int,                 # 0..3
#   "high_score": int,
#   "runs_completed": int,
#   "highest_stage": int,              # 1..4
#   "muted": bool
# }

static func load_save(path: String = DEFAULT_SAVE_PATH) -> Dictionary
static func write_save(data: Dictionary, path: String = DEFAULT_SAVE_PATH) -> bool
static func record_run_result(data: Dictionary, victory: bool, stage_reached: int,
    stars: int, score: int, form_id: String, picked_traits: Array) -> Dictionary
```

#### 3. `scripts/core/SoundSynth.gd`（`class_name SoundSynth extends Node`）
```gdscript
class_name SoundSynth
extends Node

func set_muted(muted: bool) -> void
func is_muted() -> bool
func play_button() -> void
func play_pickup() -> void
func play_pulse() -> void
func play_hit() -> void
func play_build() -> void
func play_evolve() -> void
func play_stage_zoom() -> void
func play_boss_laser() -> void
func play_victory() -> void
func play_defeat() -> void
```

---

### 6.3 `[ART]` 模块契约

#### 1. `scripts/art/ArtPalette.gd`（`class_name ArtPalette`）
```gdscript
class_name ArtPalette
extends RefCounted

const OUTLINE := Color("#141A2E")
const APEX_PRIMARY := Color("#FF4757")
const APEX_GOLD := Color("#FFC312")
const TITAN_PRIMARY := Color("#2ED573")
const TITAN_STEEL := Color("#57606F")
const QUANTUM_PRIMARY := Color("#00D2D3")
const QUANTUM_VIOLET := Color("#9B59B6")
const UI_PANEL_BG := Color("#16213E")
const UI_PANEL_BORDER := Color("#3B82F6")
const UI_TEXT := Color("#F8FAFC")
const UI_SUBTEXT := Color("#CBD5E1")
const DANGER := Color("#FF3838")
const GOLD := Color("#FFD32A")

static func get_affinity_color(affinity: String) -> Color
static func get_stage_bg_colors(stage: int) -> Dictionary
# 返回 { "outer": Color, "inner": Color, "accent": Color }
```

#### 2. `scripts/art/SupercellDraw.gd`（`class_name SupercellDraw`）
提供统一粗描边卡通矢量绘制原语：
```gdscript
class_name SupercellDraw
extends RefCounted

static func draw_outlined_circle(ci: CanvasItem, center: Vector2, radius: float,
    fill: Color, outline: Color = ArtPalette.OUTLINE, outline_w: float = 3.0, gloss: bool = true) -> void
static func draw_outlined_polygon(ci: CanvasItem, pts: PackedVector2Array,
    fill: Color, outline: Color = ArtPalette.OUTLINE, outline_w: float = 3.0) -> void
static func draw_outlined_capsule(ci: CanvasItem, a: Vector2, b: Vector2, radius: float,
    fill: Color, outline: Color = ArtPalette.OUTLINE, outline_w: float = 3.0) -> void
static func draw_ring_arc(ci: CanvasItem, center: Vector2, radius: float,
    progress: float, color: Color, width: float = 4.0, bg_color: Color = Color(0, 0, 0, 0.35)) -> void
static func draw_hp_bar(ci: CanvasItem, center: Vector2, width: float, height: float,
    ratio: float, fill: Color) -> void
```

#### 3. `scripts/art/UITheme.gd`（`class_name UITheme`）
严格使用 `res://assets/fonts/DejaVuSans-Bold.ttf`（**禁止 `SystemFont`**）：
```gdscript
class_name UITheme
extends RefCounted

const FONT_PATH := "res://assets/fonts/DejaVuSans-Bold.ttf"
const GLOSS_SHADER_PATH := "res://assets/shaders/gloss_sweep.gdshader"

static func get_bold_font() -> Font
static func make_panel_style(bg: Color = ArtPalette.UI_PANEL_BG,
    border: Color = ArtPalette.UI_PANEL_BORDER, radius: int = 16, border_w: int = 3) -> StyleBoxFlat
static func style_button(btn: Button, fill: Color, font_size: int = 18, with_gloss: bool = false) -> void
static func style_label(lbl: Label, font_size: int = 16, color: Color = ArtPalette.UI_TEXT,
    outline_size: int = 4) -> void
```

#### 4. `scripts/art/StageBackdropRenderer.gd`（`class_name StageBackdropRenderer extends Node2D`）
```gdscript
class_name StageBackdropRenderer
extends Node2D

func set_stage_state(stage: int, camera_pos: Vector2, anim_t: float,
    transition_t: float, from_stage: int, to_stage: int, arena_radius: float) -> void
```
- 负责渲染 4 个阶段的独特世界背景、柔和竞技场边界光环、Stage 2 中心文明方尖碑底座、Stage 4 星云与群星，以及 `transition_t in (0.0, 1.0)` 期间的 **1.2s 缩放穿越 DNA 光环特效**。

#### 5. `scripts/art/OrganismRenderer.gd`（`class_name OrganismRenderer extends Node2D`）
```gdscript
class_name OrganismRenderer
extends Node2D

# 实时场景绘制状态输入
func set_render_state(state: Dictionary) -> void
# state 键:
# {
#   "stage": int,
#   "player_pos": Vector2,
#   "player_rot": float,
#   "player_radius": float,
#   "player_hp_ratio": float,
#   "player_shield_ratio": float,
#   "traits": Dictionary,        # {"locomotion": String, "body": String, "offense": String, "civ": String, "ascension": String}
#   "affinity": Dictionary,      # {"apex": int, "titan": int, "quantum": int}
#   "followers": Array,          # Stage 2 随从字典数组 [{ "pos", "rot", "hp_ratio", "alive" }]
#   "drones": Array,             # Stage 4 浮游炮位置数组 Array[Vector2]
#   "planet_state": Dictionary,  # Stage 3: { "hp_ratio", "ark_progress", "slots": Array, "selected_slot": int, "civ_trait": String }
#   "anim_t": float,
#   "pulse_flash": float,
#   "invuln_flash": float,
#   "carried_energy": int,
# }

# 静态通用绘制接口（供 Codex 弹窗与进化选择卡片实时微缩渲染！）
static func draw_organism(ci: CanvasItem, pos: Vector2, rot: float, stage: int,
    traits: Dictionary, form_id: String, anim_t: float,
    scale_factor: float = 1.0, hp_ratio: float = 1.0, shield_ratio: float = 0.0,
    locked_silhouette: bool = false) -> void

static func draw_planet_system(ci: CanvasItem, center: Vector2, planet_hp_ratio: float,
    ark_progress: float, slots: Array, selected_slot: int, civ_trait: String, anim_t: float) -> void
```

#### 6. `scripts/art/WorldEntityRenderer.gd`（`class_name WorldEntityRenderer extends Node2D`）
```gdscript
class_name WorldEntityRenderer
extends Node2D

func set_world_state(state: Dictionary) -> void
# state 键:
# {
#   "stage": int,
#   "entities": Array,       # StageEntity.to_render_dict() 数组
#   "projectiles": Array,    # 弹幕字典数组 [{ "pos", "vel", "radius", "color", "friendly", "kind" }]
#   "alien_worlds": Array,   # Stage 4 异星数组 [{ "id", "name", "pos", "color_key", "harvested", "progress" }]
#   "obelisk": Dictionary,   # Stage 2: { "pos", "energy", "target", "beam_active", "player_pos" }
#   "guide_target": Vector2, # 可选指引目标（如方尖碑或最近未采异星）
#   "guide_active": bool,
#   "guide_color": Color,
#   "player_pos": Vector2,
#   "anim_t": float,
# }
```

#### 7. `scripts/art/VFXManager.gd`（`class_name VFXManager extends Node2D`）
```gdscript
class_name VFXManager
extends Node2D

func step(dt: float) -> void
func clear_all() -> void
func spawn_burst(pos: Vector2, color: Color, count: int = 12, radius: float = 32.0) -> void
func spawn_ring(pos: Vector2, color: Color, max_radius: float = 120.0, duration: float = 0.36) -> void
func spawn_float_text(pos: Vector2, text: String, color: Color) -> void
func spawn_beam(from_pos: Vector2, to_pos: Vector2, color: Color, width: float = 4.0, duration: float = 0.20) -> void
func spawn_evolution_fanfare(pos: Vector2, accent: Color) -> void
```

---

### 6.4 `[DEV-GAMEPLAY]` 模块契约

#### 1. `scripts/entities/PlayerOrganism.gd`（`class_name PlayerOrganism extends RefCounted`）
维护玩家全部跨阶段状态、进化特质、亲和积分、冷却与派生数值：
```gdscript
class_name PlayerOrganism
extends RefCounted

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var rot: float = -PI * 0.5
var radius: float = 18.0
var hp: float = 100.0
var max_hp: float = 100.0
var shield: float = 0.0
var shield_timer: float = 0.0
var invuln_timer: float = 0.0
var out_of_combat_timer: float = 0.0
var pulse_cd: float = 0.0
var pulse_max_cd: float = 3.2
var pulse_flash: float = 0.0

var traits: Dictionary = {
    "locomotion": "",
    "body": "",
    "offense": "",
    "civ": "",
    "ascension": "",
}
var affinity: Dictionary = { "apex": 0, "titan": 0, "quantum": 0 }
var picked_trait_ids: Array[String] = []
var core_buffs: Dictionary = { "dmg_mult": 1.0, "cd_mult": 1.0, "speed_mult": 1.0, "drone_count": 0 }
var signature_bonus: bool = false

func reset_for_new_run() -> void
func configure_for_stage(stage: int) -> void
func apply_evolution_choice(choice: Dictionary) -> void
func get_signature_form() -> String
func get_move_speed(stage: int) -> float
func get_pickup_radius(stage: int) -> float
func get_damage_multiplier() -> float
func take_damage(amount: float) -> bool  # 返回是否造成实际扣血
func heal(amount: float) -> void
func grant_shield(amount: float, duration: float) -> void
func tick_timers(dt: float, stage: int) -> void
```

#### 2. `scripts/entities/StageEntity.gd`（`class_name StageEntity extends RefCounted`）
统一表示各阶段动态实体（营养细胞、微生物、水晶、野兽、陨石、星碎、Boss、虚空战机）：
```gdscript
class_name StageEntity
extends RefCounted

var id: int = 0
var kind: String = ""
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var rot: float = 0.0
var radius: float = 14.0
var hp: float = 20.0
var max_hp: float = 20.0
var value: float = 0.0
var state: String = "idle"
var state_timer: float = 0.0
var slow_timer: float = 0.0
var stun_timer: float = 0.0
var burn_timer: float = 0.0
var telegraph_dir: Vector2 = Vector2.RIGHT
var hit_flash: float = 0.0
var alive: bool = true

func to_render_dict() -> Dictionary
```

#### 3. `scripts/core/StageController.gd`（`class_name StageController extends RefCounted`）
纯逻辑驱动四阶段核心玩法，**支持 Headless 单元测试直接步进（`step(dt, move_vec, pulse_pressed)`）**：
```gdscript
class_name StageController
extends RefCounted

signal evolution_requested(pick_id: String, choices: Array, signature_form: String)
signal stage_transition_started(from_stage: int, to_stage: int)
signal stage_entered(stage: int)
signal run_ended(victory: bool, summary: Dictionary)
signal vfx_event(event_type: String, payload: Dictionary)
signal sfx_event(sfx_name: String)

var player: PlayerOrganism
var current_stage: int = GameConfig.STAGE_TIDEPOOL
var phase: String = "title" # "title", "playing", "evolution_pick", "transitioning", "paused", "victory", "defeat"
var score: int = 0
var run_time: float = 0.0
var stage_time: float = 0.0
var anim_t: float = 0.0

# Stage 1 状态
var dna: float = 0.0
# Stage 2 状态
var obelisk_energy: float = 0.0
var carried_energy: int = 0
var followers: Array = []
# Stage 3 状态
var planet_hp: float = 200.0
var planet_max_hp: float = 200.0
var planet_energy: float = 75.0
var ark_progress: float = 0.0
var planet_slots: Array = [] # 6 个槽位: { "index", "angle", "pos", "type", "level", "cd" }
var selected_slot: int = -1
# Stage 4 状态
var alien_worlds: Array = []
var harvested_cores: int = 0
var boss_entity: StageEntity = null
# 通用动态对象
var entities: Array = []
var projectiles: Array = []

func start_new_run() -> void
func retry_current_stage() -> void
func step(dt: float, move_input: Vector2, pulse_triggered: bool) -> void
func select_evolution(choice_id: String) -> bool
func select_planet_slot(slot_index: int) -> void
func try_build_on_slot(slot_index: int, building_type: String) -> bool
func try_upgrade_slot(slot_index: int) -> bool
func try_sell_slot(slot_index: int) -> bool
func get_slot_at_world_pos(world_pos: Vector2) -> int
func get_hud_snapshot() -> Dictionary
func get_organism_render_state() -> Dictionary
func get_world_render_state() -> Dictionary
```

#### 4. `scripts/ui/HUDController.gd`（`class_name HUDController extends CanvasLayer`）
```gdscript
class_name HUDController
extends CanvasLayer

signal play_pressed
signal codex_opened
signal pulse_pressed
signal pause_toggled
signal mute_toggled
signal retry_stage_pressed
signal restart_run_pressed
signal back_to_title_pressed
signal evolution_selected(choice_id: String)
signal build_action_requested(action: String, building_type: String) # "build", "upgrade", "sell"

func get_move_input() -> Vector2
func show_title(save_data: Dictionary) -> void
func show_hud() -> void
func update_hud(snapshot: Dictionary) -> void
func show_stage_banner(stage: int, title: String, objective: String) -> void
func show_evolution_picker(pick_id: String, choices: Array, signature_form: String,
    player_traits: Dictionary, next_stage: int) -> void
func hide_evolution_picker() -> void
func show_codex(save_data: Dictionary) -> void
func show_pause(muted: bool) -> void
func hide_pause() -> void
func show_end_screen(victory: bool, summary: Dictionary, save_data: Dictionary) -> void
func update_mute_state(muted: bool) -> void
```

#### 5. `scripts/core/GameManager.gd`（`class_name GameManager extends Node2D`）
负责绑定 `StageController`、`SaveManager`、`SoundSynth`、`HUDController` 与全部 `[ART]` 渲染节点，处理镜头平滑跟随/缩放、Stage 3 点击槽位射线坐标映射以及 `VFXManager` 事件转发。

---

## 7. 验收标准（Definition of Done）
1. **无头零错零泄漏**：`godot --headless --path . --quit` 与 `godot --headless --path . --script tests/run_tests.gd` 均以退出码 `0` 通过，**0 解析错误、0 运行时错误、0 ObjectDB 泄漏**。
2. **全流程可通关**：自动化测试完整模拟 Stage 1 → Pick 1 → Pick 2 → 1.2s Zoom → Stage 2 → Pick 3 → Pick 4 → 1.2s Zoom → Stage 3（建造电站/激光塔/星港 + 升级/拆除 + 防御陨石 + Ark 100%）→ Pick 5（4 种形态均可选择）→ 1.2s Zoom → Stage 4（探索异星 + 击败 Void Dreadnought Boss）→ Victory + SaveManager 持久化写入与重读验证。
3. **视觉与交互验真**：4 个阶段在 `390x844` 竖屏下清晰区分、无 UI 遮挡或安全区越界、所有字体仅使用 `DejaVuSans-Bold.ttf`、Codex 弹窗实时微缩渲染已解锁终极形态。
4. **iOS 工程完备**：`project.godot` 配置 `390x844` portrait + `gl_compatibility` + `import_etc2_astc=true` + `emulate_touch_from_mouse=true`；`export_presets.cfg` 正确配置 `com.lumonezonalu.sporetostars` 与 `export/ios/SporeToStars.ipa`。
