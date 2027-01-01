# Spore to Stars（孢子星途：万物飞升）

> 一款基于 **Godot 4.8-stable（GL Compatibility）** 打造的 Supercell 卡通风格 iOS 竖屏单手进化动作策略史诗。  
> 在 **5～6 分钟** 的紧凑单局中，亲历生命从深海微观孢子一路演化、登陆部落、建设行星星港，最终飞升星际、击败虚空无畏舰的壮丽征程！

---

## 核心特色

### 1. 四大无缝尺度缩放时代（1.2s Seamless Zoom-Out）
每次完成时代目标即触发 `1.2s` 镜头拉远与 DNA 跃迁光环，无缝跨越四个宏观尺度：
1. **Stage 1 — TIDEPOOL SPORE（微观深海孢子）**：吸收绿/金营养细胞、躲避或用 Bio-Pulse 击退掠食微生物，收集 `100 DNA` 完成登陆蜕变。
2. **Stage 2 — LAND CREATURE & TRIBE（大陆生物与部落）**：率领 3 名自动战斗且可复活的迷你部落随从采集能量水晶、迎战野兽与精英头目，向中央文明方尖碑注入 `120 Energy`。
3. **Stage 3 — PLANETARY CIVILIZATION（星球文明与星港）**：驾驶轨道指挥舱巡航护星，点击 2.5D 旋转星球的 6 个轨道槽位建造/升级/50% 拆解 **太阳能电站（Solar Gen）**、**防御激光塔（Laser Turret）** 与 **星港方舟模块（Starport）**，抵御陨石群并将 Star Ark 建至 `100%`。
4. **Stage 4 — COSMIC VOYAGE & ASCENSION（宇宙航行与终极飞升）**：探索四象限 4 颗异星采集 **Starlight Cores**（叠加永久宇宙 Buff 并削弱 Boss 虚空护盾），施放形态专属 Nova Pulse 击败两阶段最终首领 **Void Dreadnought**！

### 2. 三大亲和演化轴、12+ 可见模块化变形 & 4 大终极宇宙形态
- **三大亲和轴**：
  - **APEX（绯红鎏金）**：爆发伤害、尖刺巨颚、突进压制。
  - **TITAN（翡翠精钢）**：厚重甲壳、护盾回血、生态防线。
  - **QUANTUM（青蓝灵紫）**：冷却缩减、磁吸连锁闪电、科技产能。
- **全流程 5 次进化、16 个节点**：`locomotion`、`body`、`offense`、`civ` 与 `ascension` 五大槽位实时驱动 `OrganismRenderer` 模块化程序化骨骼变形。
- **4 大标志性终极飞升形态**（匹配最高亲和享 **`SIGNATURE +15%`** 血量与伤害加成，亦可任选收集）：
  - **STAR DRAGON（星辰巨龙）** — APEX 标志形态
  - **GAIA TITAN（生态母神）** — TITAN 标志形态
  - **CYBER LEVIATHAN（赛博星舰）** — 均衡 / 混合标志形态
  - **QUANTUM SERAPH（量子星灵）** — QUANTUM 标志形态

### 3. 永久进化图鉴（Live Evolution Codex）
- 通关后永久记录已解锁终极形态、已体验基因特质（`X/12`）、最高星级（`1★～3★`）、最高分与通关次数至本地 `user://spore_to_stars_save.json`。
- 主界面 **`CODEX (X/4)`** 弹窗通过 `OrganismRenderer` 实时动态绘制已解锁的微缩终极形态，未解锁形态展示神秘剪影与提示。

### 4. iOS 竖屏单手打磨与 Supercell 手感
- 专为 iPhone 竖屏设计（逻辑分辨率 `390x844`，`canvas_items` + `expand`，竖屏锁定），适配顶部刘海/灵动岛（`y >= 52`）与底部 Home Indicator（`y <= 810`）。
- 下半屏浮动虚拟摇杆 + 右下角发光 `PULSE` 技能键 + Stage 3 轨道快捷建造条，桌面端同步兼容 `WASD`/方向键、`Space`/`Enter` 与鼠标模拟触控。
- 内置 `res://assets/fonts/DejaVuSans-Bold.ttf` 零 `SystemFont` 风险；纯 GDScript 16-bit PCM 合成器 `SoundSynth` + 触觉振动反馈，零外部音频资产依赖。

---

## 多 Agent 工程架构（零 Autoload）

项目采用严格的**零 `[autoload]` 架构**与清晰职责隔离，全部依赖通过 `class_name` 与场景树显式注入，确保 Headless 自动化测试 0 冲突、0 ObjectDB 泄漏：

```text
spore-to-stars/
├── project.godot                       # Godot 4.8 竖屏 GL Compatibility 配置（零 Autoload）
├── export_presets.cfg                  # iOS 导出预设（com.lumonezonalu.sporetostars）
├── export/.gdignore                    # 防止导出产物被 Godot 重复导入
├── assets/
│   ├── fonts/DejaVuSans-Bold.ttf       # 内置游戏字体
│   ├── icons/app_icon.png              # 1024x1024 应用图标
│   └── shaders/gloss_sweep.gdshader    # Supercell 果冻按钮与卡片扫光着色器
├── scenes/
│   └── Main.tscn                       # 平坦单场景主入口
├── scripts/
│   ├── core/
│   │   ├── GameConfig.gd               # [DEV-CORE] 全量常量、进化树、建筑与异星数值表
│   │   ├── SaveManager.gd              # [DEV-CORE] JSON 持久化与容错合并
│   │   ├── SoundSynth.gd               # [DEV-CORE] 22050Hz PCM 卡通音效合成器与触觉反馈
│   │   ├── StageController.gd          # [DEV-GAMEPLAY] 四阶段纯逻辑状态机（支持 Headless 步进）
│   │   └── GameManager.gd              # [DEV-GAMEPLAY] 主控驱动、镜头缩放与事件转发
│   ├── entities/
│   │   ├── PlayerOrganism.gd           # [DEV-GAMEPLAY] 玩家基因、亲和与派生属性模型
│   │   └── StageEntity.gd              # [DEV-GAMEPLAY] 四阶段统一动态实体模型
│   ├── art/
│   │   ├── ArtPalette.gd               # [ART] Supercell 色板与四时代主题配色
│   │   ├── SupercellDraw.gd            # [ART] 厚描边矢量原语（高光圆、多边形、胶囊、血条）
│   │   ├── UITheme.gd                  # [ART] 统一果冻按钮与标签主题
│   │   ├── StageBackdropRenderer.gd    # [ART] 四时代世界背景与 1.2s 缩放 DNA 光环
│   │   ├── OrganismRenderer.gd         # [ART] 模块化生物、2.5D 星球与四大终极形态绘制
│   │   ├── WorldEntityRenderer.gd      # [ART] 微生物、水晶、方尖碑、陨石、异星与 Boss 绘制
│   │   └── VFXManager.gd               # [ART] 轻量化对象池粒子、冲击环、光束与浮字
│   └── ui/
│       └── HUDController.gd            # [DEV-GAMEPLAY] 竖屏安全区 HUD、摇杆、进化选择与 Codex
└── tests/
    └── run_tests.gd                    # [QA] 9 组端到端全流程 Headless 自动化测试
```

---

## 本地运行与 Headless 验证命令

确保已安装 **Godot 4.8-stable**（Linux 云端环境默认路径 `~/.local/bin/godot`）：

```bash
# 1. 导入资源并验证项目零报错启动与退出
~/.local/bin/godot --headless --path . --import --quit

# 2. 运行主场景无头冒烟检查（验证 0 错误、0 ObjectDB 泄漏）
~/.local/bin/godot --headless --path . --quit-after 30

# 3. 运行端到端全流程自动化测试套件（Stage 1~4 + 进化 + 建造 + Boss + 存档）
~/.local/bin/godot --headless --path . --script tests/run_tests.gd
```

---

## Mac + Xcode 个人 iPhone 真机部署指南

本项目面向个人 iPhone 侧载测试（无需 Apple 付费开发者账号，使用免费个人 Apple ID 即可，7 天续签）：

### 首次真机打包（约 3 分钟）
1. 在 Mac 上拉取仓库：
   ```bash
   git clone https://github.com/lumonezonalu/spore-to-stars.git
   ```
2. 使用 **Godot 4.8-stable (macOS)** 打开项目根目录 `project.godot`。
   - 如尚未安装 iOS 导出模板，点击 `Editor → Manage Export Templates…` 安装 `4.8.stable` 模板（若镜像缓慢，可浏览器下载 `Godot_v4.8-stable_export_templates.tpz` 后选择 `Install from File`）。
3. 点击 `Project → Export…` → 选择 **`iOS`** 预设 → 点击 **`Export Project…`** 导出至 `export/ios/SporeToStars.ipa`。
   - **提示**：导出末尾若提示 `ARCHIVE FAILED` 属于签名配置前的正常现象，此时 `export/ios/SporeToStars.xcodeproj` 已完整生成。
4. 双击打开 `export/ios/SporeToStars.xcodeproj` 进入 **Xcode**：
   - 在左侧选中 `SporeToStars` Target → **`Signing & Capabilities`**。
   - 勾选 **`Automatically manage signing`**，在 **Team** 中选择你的个人 Apple ID（Personal Team），并确保 **Bundle Identifier**（默认 `com.lumonezonalu.sporetostars`，如有冲突可微调后缀）唯一。
5. 用数据线连接 iPhone（需在 iPhone 开启 `设置 → 隐私与安全性 → 开发者模式`），在 Xcode 顶部设备栏选中你的 iPhone，点击 **Run (▶)** 构建并安装。
   - 首次打开如提示“未受信任的开发者”，在 iPhone `设置 → 通用 → VPN 与设备管理` 中点击信任你的 Apple ID 证书即可畅玩！

### 后续 30 秒极速更新（`.pck` 热更新，无需重新签名）
1. 在 Mac 仓库目录执行 `git pull`。
2. 在 Godot 4.8 中点击 `Project → Export…` → 选择 **`iOS`** → 点击 **`Export PCK/ZIP…`**，直接覆盖 `export/ios/SporeToStars.pck`。
3. 切回 Xcode 直接点击 **Run (▶)**，30 秒内完成真机更新！
