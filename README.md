# Spore to Stars（孢子星途：万物飞升）— Android 版

> **当前分支：`android`（安卓手机版）｜ iPhone（iOS）版请切换至 `main` 分支**

> 一款基于 **Godot 4.8-stable（GL Compatibility）** 打造的 Supercell 卡通风格 Android 竖屏单手进化动作策略史诗。  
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

### 4. Android 竖屏单手打磨与系统生命周期适配
- 专为安卓竖屏手机优化（逻辑分辨率 `390x844`，`canvas_items` + `expand`，竖屏锁定），启用全屏沉浸模式（`immersive_mode`）与 `edge_to_edge` 全面屏适配，自动通过 `DisplayServer.get_display_safe_area()` 避让挖孔屏/刘海屏与底部手势栏。
- **完整系统返回键（Back Gesture / Key）适配**（`quit_on_go_back = false`）：
  - 图鉴弹窗打开时：关闭 Codex 图鉴弹窗
  - 战斗中（`PLAYING`）：进入暂停菜单；暂停中（`PAUSED`）：恢复游戏
  - 进化选择 / 时代缩放转场时：安全忽略，防止误触丢失进化节点
  - 结算界面（`VICTORY` / `DEFEAT`）：返回主界面
  - 主界面（`TITLE`）：安全退出应用
- **切后台 / 失去焦点自动暂停**：监听 `NOTIFICATION_APPLICATION_PAUSED` 与 `NOTIFICATION_APPLICATION_FOCUS_OUT`，切回桌面或来电时自动暂停战斗。
- 内置 `res://assets/fonts/DejaVuSans-Bold.ttf` 零 `SystemFont` 风险；纯 GDScript 16-bit PCM 合成器 `SoundSynth` + `VIBRATE` 触觉反馈，支持 `arm64-v8a` 与 `armeabi-v7a` 双架构。

---

## 工程架构（零 Autoload）

项目采用严格的**零 `[autoload]` 架构**与清晰职责隔离，全部依赖通过 `class_name` 与场景树显式注入，确保 Headless 自动化测试 0 冲突、0 ObjectDB 泄漏：

```text
spore-to-stars/
├── project.godot                              # Godot 4.8 竖屏 GL Compatibility 配置（零 Autoload）
├── export_presets.cfg                         # Android APK 导出预设（com.lumonezonalu.sporetostars）
├── .github/workflows/build-android-apk.yml    # GitHub Actions 自动测试、打包并上传 APK 产物
├── export/.gdignore                           # 防止导出产物被 Godot 重复导入
├── assets/
│   ├── fonts/DejaVuSans-Bold.ttf              # 内置游戏字体
│   ├── icons/app_icon.png                     # 1024x1024 应用图标（含自适应前景/背景）
│   └── shaders/gloss_sweep.gdshader           # Supercell 果冻按钮与卡片扫光着色器
├── scenes/
│   └── Main.tscn                              # 平坦单场景主入口
├── scripts/
│   ├── core/
│   │   ├── GameConfig.gd                      # 全量常量、进化树、建筑与异星数值表
│   │   ├── SaveManager.gd                     # JSON 持久化与容错合并
│   │   ├── SoundSynth.gd                      # 22050Hz PCM 卡通音效合成器与触觉反馈
│   │   ├── StageController.gd                 # 四阶段纯逻辑状态机（支持 Headless 步进）
│   │   └── GameManager.gd                     # 主控驱动、镜头缩放、Android 返回键与后台暂停
│   ├── entities/
│   │   ├── PlayerOrganism.gd                  # 玩家基因、亲和与派生属性模型
│   │   └── StageEntity.gd                     # 四阶段统一动态实体模型
│   ├── art/
│   │   ├── ArtPalette.gd                      # Supercell 色板与四时代主题配色
│   │   ├── SupercellDraw.gd                   # 厚描边矢量原语（高光圆、多边形、胶囊、血条）
│   │   ├── UITheme.gd                         # 统一果冻按钮与标签主题
│   │   ├── StageBackdropRenderer.gd           # 四时代世界背景与 1.2s 缩放 DNA 光环
│   │   ├── OrganismRenderer.gd                # 模块化生物、2.5D 星球与四大终极形态绘制
│   │   ├── WorldEntityRenderer.gd             # 微生物、水晶、方尖碑、陨石、异星与 Boss 绘制
│   │   └── VFXManager.gd                      # 轻量化对象池粒子、冲击环、光束与浮字
│   └── ui/
│       └── HUDController.gd                   # 竖屏安全区 HUD、摇杆、进化选择与 Codex
└── tests/
    └── run_tests.gd                           # 端到端全流程 + Android 生命周期 Headless 自动化测试
```

---

## Android APK 获取与安装指南

### 方式一：GitHub Actions 自动构建下载（推荐，无需本地配置 SDK）
1. 每次推送到 `android` 分支（或手动触发 `workflow_dispatch`）时，GitHub Actions 工作流 **Build Android APK**（[`.github/workflows/build-android-apk.yml`](.github/workflows/build-android-apk.yml)）会自动执行：
   - 安装 Godot `4.8-stable`、Android 导出模板与 Android SDK（`build-tools;36.1.0`、`platforms;android-36`）
   - 运行全部 Headless QA 自动化测试套件
   - 一键打包并用 `apksigner` 校验 `export/android/SporeToStars.apk`
2. 打开 GitHub 仓库的 **Actions** → 点击最新一次绿色的 **Build Android APK** 运行记录 → 在页面底部 **Artifacts** 区域下载 **`SporeToStars-Android-APK`**，解压后即可获得 `SporeToStars.apk`，直接传输到安卓手机安装畅玩！

### 方式二：Godot 4.8 本地一键导出 APK & ADB 安装
确保已安装 **Godot 4.8-stable**、Android 导出模板（`4.8.stable`）、JDK 21 及 Android SDK（`build-tools;36.1.0`、`platforms;android-36`）：

```bash
# 1. 拉取 android 分支
git clone -b android https://github.com/lumonezonalu/spore-to-stars.git
cd spore-to-stars

# 2. 导入资源并运行全量 Headless QA 测试
~/.local/bin/godot --headless --path . --import --quit
~/.local/bin/godot --headless --path . -s res://tests/run_tests.gd

# 3. 一键导出调试签名 APK（或在 Godot 编辑器中 Project → Export… → Android → Export Project…）
mkdir -p export/android
~/.local/bin/godot --headless --path . --export-debug "Android" export/android/SporeToStars.apk

# 4. 使用 apksigner 校验 APK 签名完整性
/opt/android-sdk/build-tools/36.1.0/apksigner verify --print-certs export/android/SporeToStars.apk

# 5. 连接已开启 USB 调试的安卓手机并通过 ADB 直接安装
adb install export/android/SporeToStars.apk
```
