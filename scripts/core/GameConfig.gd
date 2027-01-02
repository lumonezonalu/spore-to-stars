class_name GameConfig
extends RefCounted

## Spore to Stars（孢子星途：万物飞升）核心只读配置与数值查表模块
## 严格对齐 docs/PRD.md 与 docs/PRD_OCEAN_V2.md 规范，无任何运行时可变状态。

enum GameState {
	TITLE,
	PLAYING,
	EVOLUTION_PICK,
	TRANSITIONING,
	PAUSED,
	VICTORY,
	DEFEAT,
}

enum StageId {
	TIDEPOOL = 1,
	TRIBE = 2,
	PLANET = 3,
	COSMOS = 4,
}

enum Affinity {
	APEX,
	TITAN,
	QUANTUM,
}

# ==============================================================================
# 屏幕布局与竖屏安全区常量（Logical 390x844）
# ==============================================================================
const VIEWPORT_SIZE := Vector2(390.0, 844.0)
const SAFE_TOP := 52.0
const HUD_TOP_END := 124.0
const MINI_BAR_END := 154.0
const PLAYFIELD_TOP := 154.0
const PLAYFIELD_BOTTOM := 670.0
const THUMB_ZONE_TOP := 670.0
const THUMB_ZONE_BOTTOM := 810.0
const SAFE_BOTTOM := 34.0

const JOYSTICK_BASE_RADIUS := 56.0
const JOYSTICK_KNOB_RADIUS := 24.0
const JOYSTICK_DEADZONE := 8.0
const PULSE_BTN_CENTER := Vector2(330.0, 742.0)
const PULSE_BTN_DIAMETER := 76.0

# ==============================================================================
# 阶段编号、转场时长与核心阈值
# ==============================================================================
const STAGE_TIDEPOOL := 1
const STAGE_TRIBE := 2
const STAGE_PLANET := 3
const STAGE_COSMOS := 4

const STAGE_TRANSITION_DURATION := 1.2

# Stage 1 海洋生态进化里程碑 DNA 阈值（V2.0）
const STAGE1_METABOLISM_DNA := 35
const STAGE1_ORGAN1_DNA := 95
const STAGE1_ORGAN2_DNA := 175
const STAGE1_ORGAN3_DNA := 260
const STAGE1_MID_DNA := 35
const STAGE1_TARGET_DNA := 320

# Stage 2~4 目标阈值
const STAGE2_MID_ENERGY := 60
const STAGE2_TARGET_ENERGY := 120
const STAGE3_TARGET_ARK := 100.0
const STAGE4_BOSS_HP := 1200.0

const STAGE4_BOSS_BASE_SHIELD := 0.40
const STAGE4_CORE_SHIELD_REDUCTION := 0.10
const SIGNATURE_BONUS_MULT := 0.15

# 竞技场半径与世界视野尺寸
const ARENA_RADIUS := {
	1: 880.0,
	2: 460.0,
	3: 340.0,
	4: 560.0,
}

const WORLD_VIEW_SIZE := {
	1: Vector2(1900.0, 1900.0),
	2: Vector2(1000.0, 1000.0),
	3: Vector2(760.0, 760.0),
	4: Vector2(1200.0, 1200.0),
}

# ==============================================================================
# 终极形态、特质与亚种列表
# ==============================================================================
const ULTIMATE_FORMS: Array[String] = [
	"star_dragon",
	"gaia_titan",
	"cyber_leviathan",
	"quantum_seraph",
]

const ALL_TRAIT_IDS: Array[String] = [
	"heterotroph",
	"autotroph",
	"mixotroph",
	"organ_jaws",
	"organ_spines",
	"organ_scales",
	"organ_jets",
	"organ_streamline",
	"organ_vision",
	"organ_nerves",
	"organ_poison",
	"organ_electric",
	"organ_dart",
	"whip_tail",
	"gel_fin",
	"ion_cilia",
	"spike_fangs",
	"shell_carapace",
	"ion_flagella",
	"claw_pack",
	"thorn_aura",
	"prism_beam",
	"war_forge",
	"bio_dome",
	"arcane_spire",
]

const ALL_SUBSPECIES_IDS: Array[String] = [
	"luminous_eel",
	"venom_coral",
	"abyss_maw",
	"solar_crystal",
	"phantom_ray",
	"iron_nautilus",
	"sonic_dolphin",
	"crimson_shark",
]

# ==============================================================================
# Stage 1: OCEANIC EVOLUTION 2.0（深海生态进化史诗）数值与环境表
# ==============================================================================
const STAGE1_BASE_HP := 100.0
const STAGE1_BASE_SPEED := 205.0
const STAGE1_BASE_PICKUP_RADIUS := 46.0
const STAGE1_BASE_RADIUS := 13.0
const STAGE1_MAX_RADIUS := 33.0
const STAGE1_OOC_DELAY := 3.0
const STAGE1_OOC_REGEN := 1.8
const STAGE1_INVULN_DURATION := 0.65

const STAGE1_PULSE_CD := 3.2
const STAGE1_PULSE_RADIUS := 155.0
const STAGE1_PULSE_KNOCKBACK := 135.0
const STAGE1_PULSE_DMG := 20.0
const STAGE1_PULSE_PULL_RADIUS := 175.0

# 海洋 5 级体型阶梯名称与相机缩放
const STAGE1_TIER_NAMES: Array[String] = [
	"原始细菌",
	"多细胞浮游体",
	"浅海猎手",
	"深海领主",
	"海洋终极霸主",
]

const STAGE1_TIER_ZOOMS: Array[float] = [
	1.42,
	1.18,
	0.98,
	0.84,
	0.74,
]

# 8 处漂浮礁石/珊瑚岩掩体（EoS2 战术掩体：小细胞可绕岩躲避大掠食者）
const STAGE1_ROCKS := [
	{"id": "rock_nw", "pos": Vector2(-210.0, -145.0), "radius": 34.0, "tint": "teal"},
	{"id": "rock_ne", "pos": Vector2(225.0, -120.0), "radius": 38.0, "tint": "slate"},
	{"id": "rock_w", "pos": Vector2(-345.0, 95.0), "radius": 44.0, "tint": "olive"},
	{"id": "rock_e", "pos": Vector2(360.0, 115.0), "radius": 42.0, "tint": "teal"},
	{"id": "rock_sw", "pos": Vector2(-180.0, 265.0), "radius": 32.0, "tint": "slate"},
	{"id": "rock_se", "pos": Vector2(215.0, 310.0), "radius": 36.0, "tint": "olive"},
	{"id": "rock_fn", "pos": Vector2(-150.0, -470.0), "radius": 40.0, "tint": "slate"},
	{"id": "rock_fe", "pos": Vector2(185.0, -430.0), "radius": 35.0, "tint": "teal"},
]

# 4 处确定性阳光透射光柱区域
const STAGE1_SUNBEAMS := [
	{"id": "sun_nw", "pos": Vector2(-290.0, -300.0), "radius": 115.0},
	{"id": "sun_ne", "pos": Vector2(300.0, -240.0), "radius": 115.0},
	{"id": "sun_sw", "pos": Vector2(-240.0, 220.0), "radius": 110.0},
	{"id": "sun_se", "pos": Vector2(310.0, 250.0), "radius": 115.0},
]

# 6 处摇曳海藻林隐蔽区（ocean_tier <= 2 进入隐匿状态）
const STAGE1_KELP_PATCHES := [
	{"id": "kelp_w", "pos": Vector2(-460.0, -120.0), "radius": 82.0},
	{"id": "kelp_e", "pos": Vector2(440.0, -60.0), "radius": 82.0},
	{"id": "kelp_n", "pos": Vector2(-70.0, -390.0), "radius": 82.0},
	{"id": "kelp_s", "pos": Vector2(80.0, 380.0), "radius": 82.0},
	{"id": "kelp_sw", "pos": Vector2(-430.0, 340.0), "radius": 82.0},
	{"id": "kelp_se", "pos": Vector2(470.0, 350.0), "radius": 82.0},
]

# 3 条海底暖流带
const STAGE1_CURRENTS := [
	{
		"id": "current_north",
		"start": Vector2(-640.0, -180.0),
		"end": Vector2(640.0, -180.0),
		"width": 66.0,
		"boost": 135.0,
	},
	{
		"id": "current_south",
		"start": Vector2(580.0, 140.0),
		"end": Vector2(-580.0, 140.0),
		"width": 66.0,
		"boost": 135.0,
	},
	{
		"id": "current_west",
		"start": Vector2(-180.0, 560.0),
		"end": Vector2(-180.0, -560.0),
		"width": 66.0,
		"boost": 135.0,
	},
]

# 北方阳光登岸浅滩
const STAGE1_SHORE_POS := Vector2(0.0, -790.0)
const STAGE1_SHORE_RADIUS := 120.0
const STAGE1_BG_SILHOUETTE_COUNT := 4

# 海洋生物实体生态梯度表
const STAGE1_ENTITIES := {
	"nutrient_green": {
		"name": "绿藻微粒",
		"cap": 34,
		"spawn_interval": 0.72,
		"hp": 0.0,
		"speed": 14.0,
		"radius": 10.0,
		"tier": 0,
		"dna": 5.0,
		"heal": 3.0,
		"repro": 6.0,
		"score": 15,
	},
	"nutrient_gold": {
		"name": "金藻簇",
		"cap": 7,
		"spawn_interval": 4.8,
		"hp": 0.0,
		"speed": 18.0,
		"radius": 14.0,
		"tier": 0,
		"dna": 14.0,
		"heal": 10.0,
		"repro": 14.0,
		"score": 50,
	},
	"nutrient_spiral": {
		"name": "螺旋绿带藻",
		"cap": 10,
		"spawn_interval": 2.4,
		"hp": 0.0,
		"speed": 16.0,
		"radius": 12.0,
		"tier": 0,
		"dna": 7.0,
		"heal": 4.0,
		"repro": 8.0,
		"score": 20,
	},
	"nutrient_star": {
		"name": "星芒硅藻",
		"cap": 8,
		"spawn_interval": 3.0,
		"hp": 0.0,
		"speed": 15.0,
		"radius": 12.5,
		"tier": 0,
		"dna": 9.0,
		"heal": 5.0,
		"repro": 10.0,
		"score": 28,
	},
	"nutrient_coral": {
		"name": "分枝珊瑚芽",
		"cap": 6,
		"spawn_interval": 3.8,
		"hp": 0.0,
		"speed": 10.0,
		"radius": 13.5,
		"tier": 0,
		"dna": 11.0,
		"heal": 7.0,
		"repro": 11.0,
		"score": 32,
	},
	"nutrient_crystal": {
		"name": "棱晶微矿",
		"cap": 6,
		"spawn_interval": 4.4,
		"hp": 0.0,
		"speed": 12.0,
		"radius": 11.5,
		"tier": 0,
		"dna": 13.0,
		"heal": 4.0,
		"repro": 12.0,
		"score": 42,
	},
	"meat_chunk": {
		"name": "鲜红肉块",
		"cap": 28,
		"spawn_interval": 999.0,
		"hp": 0.0,
		"speed": 14.0,
		"radius": 10.5,
		"tier": 0,
		"dna": 10.0,
		"heal": 9.0,
		"repro": 12.0,
		"score": 35,
	},
	"plankton_diatom": {
		"name": "发光硅藻",
		"cap": 10,
		"spawn_interval": 2.6,
		"hp": 14.0,
		"speed": 52.0,
		"radius": 12.0,
		"tier": 0,
		"eat_tier": 0,
		"dna": 10.0,
		"heal": 5.0,
		"repro": 12.0,
		"score": 25,
	},
	"microbe_small": {
		"name": "磷虾小鱼",
		"cap": 8,
		"spawn_interval": 3.2,
		"hp": 22.0,
		"speed": 86.0,
		"radius": 15.0,
		"tier": 1,
		"eat_tier": 1,
		"eat_dna_req": 35.0,
		"dna": 15.0,
		"heal": 8.0,
		"repro": 16.0,
		"score": 40,
	},
	"sting_jelly": {
		"name": "毒刺水母",
		"cap": 5,
		"spawn_interval": 5.4,
		"hp": 46.0,
		"speed": 58.0,
		"radius": 19.0,
		"tier": 2,
		"eat_tier": 2,
		"contact_dmg": 12.0,
		"dna": 24.0,
		"heal": 10.0,
		"repro": 22.0,
		"score": 70,
	},
	"microbe_predator": {
		"name": "浅海掠食鱼",
		"cap": 5,
		"spawn_interval": 6.4,
		"hp": 68.0,
		"speed": 114.0,
		"chase_range": 250.0,
		"radius": 23.0,
		"tier": 2,
		"eat_tier": 3,
		"contact_dmg": 16.0,
		"dna": 30.0,
		"heal": 12.0,
		"repro": 26.0,
		"score": 95,
	},
	"reef_stalker": {
		"name": "巨型猎鱼",
		"cap": 3,
		"spawn_interval": 9.5,
		"hp": 145.0,
		"speed": 118.0,
		"chase_range": 290.0,
		"radius": 32.0,
		"tier": 3,
		"eat_tier": 3,
		"contact_dmg": 22.0,
		"dna": 48.0,
		"heal": 18.0,
		"repro": 35.0,
		"score": 150,
	},
	"ocean_kin": {
		"name": "海域同类",
		"cap": 4,
		"hp": 80.0,
		"radius": 18.0,
		"speed": 72.0,
		"comm_range": 135.0,
		"auto_comm_range": 95.0,
		"auto_comm_time": 0.65,
	},
	"rival_dart": {
		"name": "橙金刺镖同类",
		"cap": 2,
		"spawn_interval": 9.0,
		"hp": 72.0,
		"speed": 96.0,
		"chase_range": 210.0,
		"radius": 20.0,
		"tier": 1,
		"eat_tier": 2,
		"contact_dmg": 11.0,
		"dna": 28.0,
		"heal": 10.0,
		"repro": 20.0,
		"score": 85,
	},
	"rival_venom": {
		"name": "紫红毒钳同类",
		"cap": 2,
		"spawn_interval": 11.0,
		"hp": 96.0,
		"speed": 92.0,
		"chase_range": 225.0,
		"radius": 23.0,
		"tier": 2,
		"eat_tier": 3,
		"contact_dmg": 15.0,
		"dna": 36.0,
		"heal": 12.0,
		"repro": 24.0,
		"score": 115,
	},
	"abyssal_leviathan": {
		"name": "深渊利维坦",
		"max_hp": 520.0,
		"hp": 520.0,
		"radius": 46.0,
		"speed": 86.0,
		"chase_range": 460.0,
		"contact_dmg": 24.0,
		"dna": 90.0,
		"score": 360,
		"base_shield": 0.65,
		"dash_cd": 6.5,
		"dash_telegraph": 0.75,
		"dash_speed": 290.0,
		"dash_duration": 0.65,
		"dash_dmg": 32.0,
		"enrage_hp_ratio": 0.45,
	},
	"part_orb": {
		"cap": 3,
		"spawn_interval": 999.0,
		"hp": 0.0,
		"speed": 14.0,
		"radius": 13.0,
		"dna": 15.0,
		"heal": 8.0,
		"score": 45,
	},
}

# 九大可筛选器官进化池
const STAGE1_ORGANS := [
	{
		"id": "organ_jaws",
		"slot": "organ",
		"name": "锋利锯齿颚",
		"affinity": "apex",
		"affinity_pts": 1,
		"tag": "掠食 +1 • 越级撕咬",
		"desc": "撕咬伤害 +40%，可越级啃咬高1级生物并附带流血",
		"accent_key": "apex",
		"bite_dmg_mult": 0.40,
		"overbite_tier": 1,
		"bleed_dps": 6.0,
		"bleed_dur": 3.0,
	},
	{
		"id": "organ_spines",
		"slot": "organ",
		"name": "骨刺尖棘",
		"affinity": "apex",
		"affinity_pts": 1,
		"tag": "掠食 +1 • 荆棘穿刺",
		"desc": "受撞反弹 24 伤害并破甲，脉冲附带尖刺穿刺伤害",
		"accent_key": "apex",
		"reflect_dmg": 24.0,
		"armor_shred": 0.20,
		"pulse_bonus_dmg": 14.0,
	},
	{
		"id": "organ_scales",
		"slot": "organ",
		"name": "叠片防卫鳞甲",
		"affinity": "titan",
		"affinity_pts": 1,
		"tag": "泰坦 +1 • 重甲减伤",
		"desc": "最大生命 +45，全伤害减免 25%，击退减免 70%",
		"accent_key": "titan",
		"max_hp_bonus": 45.0,
		"dmg_reduction": 0.25,
		"knockback_resist": 0.70,
	},
	{
		"id": "organ_jets",
		"slot": "organ",
		"name": "涡流推进鳍",
		"affinity": "titan",
		"affinity_pts": 1,
		"tag": "泰坦 +1 • 涡流护盾冲刺",
		"desc": "释放脉冲时触发强力涡流冲刺并获得 24 护盾，移速 +14%",
		"accent_key": "titan",
		"speed_mult": 0.14,
		"dash_speed": 380.0,
		"dash_dur": 0.26,
		"pulse_shield": 24.0,
		"pulse_shield_dur": 3.0,
	},
	{
		"id": "organ_streamline",
		"slot": "organ",
		"name": "流线型躯干",
		"affinity": "quantum",
		"affinity_pts": 1,
		"tag": "灵能 +1 • 破浪疾游",
		"desc": "移速 +24%，无视逆流阻力，脱战回血翻倍",
		"accent_key": "quantum",
		"speed_mult": 0.24,
		"ignore_headwind": true,
		"ooc_regen_mult": 2.0,
	},
	{
		"id": "organ_vision",
		"slot": "organ",
		"name": "深海复眼",
		"affinity": "quantum",
		"affinity_pts": 1,
		"tag": "灵能 +1 • 广域声呐雷达",
		"desc": "视野扩大、雷达预警大鱼/同类/光柱，暴击伤害 +25%",
		"accent_key": "quantum",
		"zoom_bonus": -0.08,
		"crit_dmg_mult": 0.25,
		"radar_enabled": true,
	},
	{
		"id": "organ_nerves",
		"slot": "organ",
		"name": "超导神经反应",
		"affinity": "quantum",
		"affinity_pts": 1,
		"tag": "灵能 +1 • 神经闪避",
		"desc": "脉冲冷却 -20%，受大鱼攻击触发免伤闪避与弹开减速 (CD 4.5s)",
		"accent_key": "quantum",
		"pulse_cd_reduce": 0.20,
		"dodge_cd": 4.5,
		"dodge_impulse": 210.0,
		"dodge_slow": 0.45,
		"dodge_slow_dur": 2.0,
	},
	{
		"id": "organ_poison",
		"slot": "organ",
		"name": "毒腺囊泡",
		"affinity": "titan",
		"affinity_pts": 1,
		"tag": "泰坦 +1 • 毒雾免疫",
		"desc": "游动留毒雾，转圈放毒云，免疫毒刺，对巨兽 +40% 伤",
		"accent_key": "titan",
		"poison_dmg": 12.0,
		"poison_immunity": true,
		"epic_bonus": 0.40,
	},
	{
		"id": "organ_electric",
		"slot": "organ",
		"name": "生物电囊",
		"affinity": "quantum",
		"affinity_pts": 1,
		"tag": "灵能 +1 • 放电破盾",
		"desc": "周期放电麻痹周围并免疫电击，对巨兽 +40% 伤",
		"accent_key": "quantum",
		"electric_dmg": 28.0,
		"electric_cd": 5.0,
		"electric_range": 135.0,
		"electric_immunity": true,
		"epic_bonus": 0.40,
	},
	{
		"id": "organ_dart",
		"slot": "organ",
		"name": "生物飞镖管",
		"affinity": "apex",
		"affinity_pts": 1,
		"tag": "掠食 +1 • 远程刺镖",
		"desc": "主动/自动齐射 3 枚穿透骨镖，远程击退与猎杀掠食者",
		"accent_key": "apex",
		"dart_dmg": 20.0,
		"dart_cd": 3.4,
		"dart_count": 3,
	},
]

# 经典 Spore 细胞期食性后果能力卡
const STAGE1_DIET_CARDS := {
	"herbivore": {
		"id": "herbivore",
		"name": "草食·自然恩泽",
		"short": "草食",
		"desc": "后续阶段生命 +12%，脱战与持续回血 +1.8/s",
		"max_hp_mult": 0.12,
		"regen_add": 1.8,
	},
	"carnivore": {
		"id": "carnivore",
		"name": "肉食·掠食本能",
		"short": "肉食",
		"desc": "后续阶段攻击与脉冲伤害 +12%，移速 +6%",
		"dmg_mult": 0.12,
		"speed_mult": 0.06,
	},
	"omnivore": {
		"id": "omnivore",
		"name": "杂食·适应大师",
		"short": "杂食",
		"desc": "后续阶段冷却 -10%，拾取 +20%，血量与伤害 +6%",
		"cd_reduce": 0.10,
		"pickup_mult": 0.20,
		"max_hp_mult": 0.06,
		"dmg_mult": 0.06,
	},
}

# 八大繁衍基因突变亚种
const STAGE1_SUBSPECIES := [
	{
		"id": "luminous_eel",
		"name": "荧光电鳗亚种",
		"tag": "灵能突变 • 高压电弧",
		"desc": "移速 +12%，生物脉冲附带连锁电流增伤 +18%",
		"accent_key": "quantum",
		"color_hex": "#26E8FF",
		"pattern": "electric_stripes",
		"speed_mult": 0.12,
		"pulse_dmg_mult": 0.18,
		"chain_bonus": 1,
	},
	{
		"id": "venom_coral",
		"name": "毒棘珊瑚亚种",
		"tag": "泰坦突变 • 剧毒珊瑚刺",
		"desc": "生命 +20，受击释毒反伤 14 并减速攻击者 35%",
		"accent_key": "titan",
		"color_hex": "#E056FD",
		"pattern": "coral_buds",
		"max_hp_bonus": 20.0,
		"reflect_dmg": 14.0,
		"poison_slow": 0.35,
	},
	{
		"id": "abyss_maw",
		"name": "深渊巨口亚种",
		"tag": "掠食突变 • 噬渊裂颚",
		"desc": "撕咬伤害 +22%，吞噬活体额外获得 +15% DNA",
		"accent_key": "apex",
		"color_hex": "#FF4757",
		"pattern": "abyss_fangs",
		"bite_dmg_mult": 0.22,
		"dna_mult": 0.15,
	},
	{
		"id": "solar_crystal",
		"name": "晶壳光合亚种",
		"tag": "光合突变 • 棱晶集光",
		"desc": "生命 +15，光柱光合产 DNA +50%，常驻再生 +2.0/s",
		"accent_key": "gold",
		"color_hex": "#FFD32A",
		"pattern": "crystal_facets",
		"max_hp_bonus": 15.0,
		"sun_dna_mult": 0.50,
		"passive_regen": 2.0,
	},
	{
		"id": "phantom_ray",
		"name": "幽灵鳐鱼亚种",
		"tag": "灵能突变 • 暗影滑翔",
		"desc": "移速 +18%，生物脉冲冷却 -12%，滑翔机动增强",
		"accent_key": "violet",
		"color_hex": "#70A1FF",
		"pattern": "ray_wings",
		"speed_mult": 0.18,
		"pulse_cd_reduce": 0.12,
	},
	{
		"id": "iron_nautilus",
		"name": "重甲鹦鹉螺亚种",
		"tag": "泰坦突变 • 螺旋坚壳",
		"desc": "生命 +35，伤害减免 +12%，脉冲护盾 +12",
		"accent_key": "titan",
		"color_hex": "#2ED573",
		"pattern": "spiral_shell",
		"max_hp_bonus": 35.0,
		"dmg_reduction": 0.12,
		"shield_bonus": 12.0,
	},
	{
		"id": "sonic_dolphin",
		"name": "声呐海豚亚种",
		"tag": "群游突变 • 声呐共鸣",
		"desc": "拾取范围 +25%，好朋友与幼体协同伤害 +25%",
		"accent_key": "quantum",
		"color_hex": "#00D2D3",
		"pattern": "sonar_rings",
		"pickup_radius_mult": 0.25,
		"ally_dmg_mult": 0.25,
		"speed_mult": 0.08,
	},
	{
		"id": "crimson_shark",
		"name": "赤鳍猎鲨亚种",
		"tag": "掠食突变 • 狂鲨猎杀",
		"desc": "移速 +10%，撕咬伤害 +18%，击杀回复 +10 生命",
		"accent_key": "apex",
		"color_hex": "#FF6B81",
		"pattern": "shark_fins",
		"speed_mult": 0.10,
		"bite_dmg_mult": 0.18,
		"kill_heal": 10.0,
	},
]

# 同类声呐通信任务模板池
const STAGE1_QUEST_POOL := [
	{
		"type": "collect_algae",
		"title": "采集浮游营养",
		"desc": "吞噬 5 份浮游营养或发光硅藻",
		"target": 5.0,
	},
	{
		"type": "hunt_threat",
		"title": "驱逐深海威胁",
		"desc": "击败 2 只毒刺水母或浅海掠食鱼",
		"target": 2.0,
	},
	{
		"type": "sun_charge",
		"title": "沐浴阳光光柱",
		"desc": "在阳光透射区沐浴累计 3 秒",
		"target": 3.0,
	},
	{
		"type": "pulse_demo",
		"title": "展示生物脉冲",
		"desc": "向海域释放 2 次生物脉冲波",
		"target": 2.0,
	},
]

# ==============================================================================
# Stage 2: LAND CREATURE & TRIBE（大陆生物与部落期）数值表
# ==============================================================================
const STAGE2_BASE_HP := 140.0
const STAGE2_BASE_SPEED := 215.0
const STAGE2_CARRY_CAP := 45
const STAGE2_PULSE_CD := 2.8
const STAGE2_OBELISK_RING_RADIUS := 165.0
const STAGE2_OBELISK_DEPOSIT_RADIUS := 175.0
const STAGE2_OBELISK_DEPOSIT_RATE := 45.0
const STAGE2_OBELISK_HEAL_RATE := 10.0
const STAGE2_GUIDE_CARRY_THRESHOLD := 20

const STAGE2_FOLLOWER_COUNT := 3
const STAGE2_FOLLOWER_HP := 55.0
const STAGE2_FOLLOWER_DMG := 8.0
const STAGE2_FOLLOWER_ATK_CD := 0.85
const STAGE2_FOLLOWER_RANGE := 135.0
const STAGE2_FOLLOWER_RESPAWN_TIME := 6.0

const STAGE2_ENTITIES := {
	"energy_crystal": {
		"cap": 14,
		"spawn_interval": 2.1,
		"hp": 16.0,
		"harvest_time": 0.3,
		"speed": 0.0,
		"radius": 14.0,
		"contact_dmg": 0.0,
		"energy": 10,
		"score": 25,
	},
	"tribal_beast": {
		"cap": 5,
		"spawn_interval": 5.0,
		"hp": 72.0,
		"speed": 108.0,
		"aggro_range": 210.0,
		"radius": 18.0,
		"contact_dmg": 14.0,
		"energy": 18,
		"team_heal": 10.0,
		"score": 80,
	},
	"alpha_beast": {
		"cap": 1,
		"trigger_energy": 60.0,
		"hp": 175.0,
		"speed": 118.0,
		"aggro_range": 260.0,
		"radius": 26.0,
		"contact_dmg": 20.0,
		"energy": 32,
		"score": 180,
	},
}

# ==============================================================================
# Stage 3: PLANETARY CIVILIZATION（星球文明与星港期）数值表
# ==============================================================================
const STAGE3_PLANET_RADIUS := 94.0
const STAGE3_SLOT_COUNT := 6
const STAGE3_SLOT_ORBIT_RADIUS := 124.0
const STAGE3_SLOT_HIT_RADIUS := 36.0
const STAGE3_CRUISE_MIN_RADIUS := 155.0
const STAGE3_CRUISE_MAX_RADIUS := 235.0

const STAGE3_BASE_PLANET_HP := 200.0
const STAGE3_INITIAL_ENERGY := 75.0
const STAGE3_PASSIVE_ENERGY_RATE := 4.5
const STAGE3_DISMANTLE_REFUND_RATIO := 0.5

const STAGE3_PULSE_CD := 2.4
const STAGE3_PULSE_RADIUS := 160.0
const STAGE3_PULSE_DMG := 58.0
const STAGE3_PULSE_KNOCKBACK := 90.0

const STAGE3_METEOR_SPAWN_START := 3.4
const STAGE3_METEOR_SPAWN_END := 1.85
const STAGE3_HEAVY_METEOR_TIME := 22.0
const STAGE3_SHARD_START_TIME := 4.0
const STAGE3_SHARD_CAP := 4

const STAGE3_ENTITIES := {
	"meteor_small": {
		"unlock_time": 0.0,
		"hp": 36.0,
		"speed": 56.0,
		"radius": 16.0,
		"planet_dmg": 12.0,
		"energy": 10.0,
		"score": 35,
	},
	"meteor_heavy": {
		"unlock_time": 22.0,
		"hp": 92.0,
		"speed": 40.0,
		"radius": 24.0,
		"planet_dmg": 24.0,
		"energy": 22.0,
		"score": 75,
	},
	"star_shard": {
		"unlock_time": 4.0,
		"cap": 4,
		"hp": 0.0,
		"speed": 20.0,
		"radius": 13.0,
		"planet_dmg": 0.0,
		"energy": 14.0,
		"score": 20,
	},
}

const _BUILDINGS := {
	"solar_gen": {
		"type": "solar_gen",
		"name": "太阳能站",
		"short_label": "电站",
		"cost_lv1": 40,
		"cost_lv2": 55,
		"energy_per_sec": [5.5, 10.0],
		"ark_per_sec": [0.0, 0.0],
		"dmg": [0.0, 0.0],
		"cd": [0.0, 0.0],
		"range": [0.0, 0.0],
		"refund_ratio": 0.5,
	},
	"laser_turret": {
		"type": "laser_turret",
		"name": "激光防御塔",
		"short_label": "激光塔",
		"cost_lv1": 45,
		"cost_lv2": 60,
		"energy_per_sec": [0.0, 0.0],
		"ark_per_sec": [0.0, 0.0],
		"dmg": [28.0, 44.0],
		"cd": [0.92, 0.64],
		"range": [315.0, 335.0],
		"refund_ratio": 0.5,
	},
	"starport": {
		"type": "starport",
		"name": "星际船坞",
		"short_label": "星港",
		"cost_lv1": 60,
		"cost_lv2": 75,
		"energy_per_sec": [0.0, 0.0],
		"ark_per_sec": [2.6, 4.6],
		"dmg": [18.0, 28.0],
		"cd": [1.8, 1.3],
		"range": [260.0, 285.0],
		"refund_ratio": 0.5,
	},
}

# ==============================================================================
# Stage 4: COSMIC VOYAGE & ASCENSION（宇宙航行与终极飞升）数值表
# ==============================================================================
const STAGE4_BASE_HP := 260.0
const STAGE4_BASE_SPEED := 240.0
const STAGE4_AUTO_FIRE_RANGE := 300.0
const STAGE4_NOVA_CD := 3.4
const STAGE4_WORLD_HARVEST_RADIUS := 88.0
const STAGE4_WORLD_HARVEST_DURATION := 1.4
const STAGE4_DRONE_FIRE_CD := 0.70
const STAGE4_DRONE_DMG := 16.0

const STAGE4_BOSS := {
	"name": "虚空无畏舰",
	"max_hp": 1200.0,
	"radius": 48.0,
	"speed": 68.0,
	"roam_radius": 220.0,
	"base_shield": 0.40,
	"shield_per_core": 0.10,
	"phase2_hp_ratio": 0.50,
	"orb_cd_p1": 3.2,
	"orb_telegraph": 0.55,
	"orb_count_p1": 6,
	"orb_speed": 138.0,
	"orb_dmg": 16.0,
	"dash_cd": 7.5,
	"dash_telegraph": 0.75,
	"dash_speed": 310.0,
	"dash_duration": 0.7,
	"dash_dmg": 24.0,
	"dash_recover": 1.1,
	"orb_cd_p2": 2.6,
	"orb_count_p2": 10,
	"summon_cd": 10.5,
	"summon_count": 2,
	"fighter_cap": 4,
	"fighter_hp": 55.0,
	"fighter_speed": 130.0,
	"fighter_radius": 16.0,
	"fighter_drop_heal": 14.0,
	"fighter_score": 60,
	"boss_score": 600,
}

const _ALIEN_WORLDS := [
	{
		"id": "ignis_prime",
		"name": "炎煌主星",
		"pos": Vector2(-330.0, -330.0),
		"color_key": "gold",
		"color": Color("#FF9F1A"),
		"buff_label": "+25% 伤害 & +40 生命",
		"desc": "宇宙武器与新星伤害 +25%，立即回复 40 生命",
		"dmg_mult_add": 0.25,
		"max_hp_bonus": 0.0,
		"heal": 40.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 0,
	},
	{
		"id": "verdant_eden",
		"name": "翠绿伊甸",
		"pos": Vector2(330.0, -330.0),
		"color_key": "titan",
		"color": Color("#2ED573"),
		"buff_label": "+60 生命上限 & 回血",
		"desc": "最大生命 +60 并立即回复 60 生命",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 60.0,
		"heal": 60.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 0,
	},
	{
		"id": "chrono_prism",
		"name": "时序棱镜",
		"pos": Vector2(-330.0, 330.0),
		"color_key": "violet",
		"color": Color("#9B59B6"),
		"buff_label": "-25% 新星冷却 & +16% 航速",
		"desc": "新星脉冲冷却 -25%，宇宙航行速度 +16%",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 0.0,
		"heal": 0.0,
		"cd_mult_reduce": 0.25,
		"speed_mult_add": 0.16,
		"drone_count_add": 0,
	},
	{
		"id": "aether_forge",
		"name": "以太工坊",
		"pos": Vector2(330.0, 330.0),
		"color_key": "quantum",
		"color": Color("#00D2D3"),
		"buff_label": "+2 轨道浮游炮",
		"desc": "获得 2 台轨道浮游炮，每 0.70s 发射 16 伤害激光",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 0.0,
		"heal": 0.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 2,
	},
]

# ==============================================================================
# 进化节点与全部基因/形态定义（全中文文案，内部 ID 100% 保持不变）
# ==============================================================================
const _EVOLUTION_PICKS := {
	"s1_metabolism": [
		{
			"id": "heterotroph",
			"slot": "metabolism",
			"name": "掠食动物系",
			"affinity": "apex",
			"affinity_pts": 1,
			"tag": "掠食 +1 • 嗜血捕食",
			"desc": "吞噬活体 DNA +35%，击杀回血 +12，撕咬与脉冲伤害 +25%",
			"accent_key": "apex",
			"prey_dna_mult": 0.35,
			"kill_heal": 12.0,
			"bite_dmg_mult": 0.25,
			"pulse_dmg_mult": 0.25,
		},
		{
			"id": "autotroph",
			"slot": "metabolism",
			"name": "光合植物系",
			"affinity": "titan",
			"affinity_pts": 1,
			"tag": "泰坦 +1 • 阳光自养",
			"desc": "光柱内产 DNA +4.0/s 且回血 +4.5/s，生命 +35，受击释麻痹毒孢",
			"accent_key": "titan",
			"sun_dna_rate": 4.0,
			"sun_heal_rate": 4.5,
			"max_hp_bonus": 35.0,
			"spore_slow": 0.45,
			"spore_slow_dur": 2.2,
		},
		{
			"id": "mixotroph",
			"slot": "metabolism",
			"name": "混养共生系",
			"affinity": "quantum",
			"affinity_pts": 1,
			"tag": "灵能 +1 • 光能蓄电",
			"desc": "光柱蓄光能与 +2.0 DNA/s，出光柱提速 +18% 并磁吸增伤，冷却 -15%",
			"accent_key": "quantum",
			"sun_dna_rate": 2.0,
			"bio_charge_rate": 28.0,
			"bio_drain_rate": 12.0,
			"bio_speed_mult": 0.18,
			"bio_dmg_mult": 0.22,
			"pickup_radius_mult": 0.30,
			"pulse_cd_reduce": 0.15,
		},
	],
	"s1_mid": [
		{
			"id": "whip_tail",
			"slot": "locomotion",
			"name": "狂鞭尾鳍",
			"affinity": "apex",
			"affinity_pts": 1,
			"tag": "掠食 +1 • 绯红推进鞭毛",
			"desc": "移速 +22%，生物脉冲伤害 +25%",
			"accent_key": "apex",
			"speed_mult": 0.22,
			"pulse_dmg_mult": 0.25,
		},
		{
			"id": "gel_fin",
			"slot": "locomotion",
			"name": "凝胶侧鳍",
			"affinity": "titan",
			"affinity_pts": 1,
			"tag": "泰坦 +1 • 翠玉稳流侧鳍",
			"desc": "最大生命 +30，击退抗性 50%",
			"accent_key": "titan",
			"max_hp_bonus": 30.0,
			"knockback_resist": 0.50,
		},
		{
			"id": "ion_cilia",
			"slot": "locomotion",
			"name": "离子纤毛",
			"affinity": "quantum",
			"affinity_pts": 1,
			"tag": "灵能 +1 • 离子磁吸环",
			"desc": "拾取范围 +35%，生物脉冲冷却 -15%",
			"accent_key": "quantum",
			"pickup_radius_mult": 0.35,
			"pulse_cd_reduce": 0.15,
		},
	],
	"s1_end": [
		{
			"id": "spike_fangs",
			"slot": "body",
			"name": "棘牙利颚",
			"affinity": "apex",
			"affinity_pts": 2,
			"tag": "掠食 +2 • 霸主裂咬波",
			"desc": "155px 44 伤害裂咬 + 0.5s 眩晕，移速 +8%",
			"accent_key": "apex",
			"pulse_name": "霸主裂咬波",
			"pulse_range": 155.0,
			"pulse_dmg": 44.0,
			"pulse_stun": 0.5,
			"speed_mult": 0.08,
		},
		{
			"id": "shell_carapace",
			"slot": "body",
			"name": "重甲坚壳",
			"affinity": "titan",
			"affinity_pts": 2,
			"tag": "泰坦 +2 • 泰坦甲壳冲击",
			"desc": "145px 34 伤害震击 + 28 护盾 (3.2s)，生命 +35",
			"accent_key": "titan",
			"pulse_name": "泰坦甲壳冲击",
			"pulse_range": 145.0,
			"pulse_dmg": 34.0,
			"pulse_knockback": 150.0,
			"pulse_shield": 28.0,
			"pulse_shield_dur": 3.2,
			"max_hp_bonus": 35.0,
		},
		{
			"id": "ion_flagella",
			"slot": "body",
			"name": "离子鞭毛",
			"affinity": "quantum",
			"affinity_pts": 2,
			"tag": "灵能 +2 • 量子电弧链",
			"desc": "200px 连锁 4 目标 36 伤害 + 40% 减速，脉冲冷却 -10%",
			"accent_key": "quantum",
			"pulse_name": "量子电弧链",
			"pulse_range": 200.0,
			"pulse_chain": 4,
			"pulse_dmg": 36.0,
			"pulse_slow": 0.40,
			"pulse_slow_dur": 2.0,
			"pulse_cd_reduce": 0.10,
		},
	],
	"s2_mid": [
		{
			"id": "claw_pack",
			"slot": "offense",
			"name": "利爪战群",
			"affinity": "apex",
			"affinity_pts": 1,
			"tag": "掠食 +1 • 部落尖角狼群",
			"desc": "部落随从攻击 +45% (12 伤害)，移速 +20%",
			"accent_key": "apex",
			"follower_dmg_mult": 0.45,
			"follower_dmg": 12.0,
			"follower_speed_mult": 0.20,
		},
		{
			"id": "thorn_aura",
			"slot": "offense",
			"name": "荆棘光环",
			"affinity": "titan",
			"affinity_pts": 1,
			"tag": "泰坦 +1 • 翡翠棘刺环",
			"desc": "82px 每 0.7s 造成 10 伤害并减速 25%，受伤 -15%",
			"accent_key": "titan",
			"aura_interval": 0.7,
			"aura_radius": 82.0,
			"aura_dmg": 10.0,
			"aura_slow": 0.25,
			"dmg_reduction": 0.15,
		},
		{
			"id": "prism_beam",
			"slot": "offense",
			"name": "棱镜射线",
			"affinity": "quantum",
			"affinity_pts": 1,
			"tag": "灵能 +1 • 浮游棱镜塔",
			"desc": "每 1.35s 自动向 220px 敌方发射 26 伤害激光",
			"accent_key": "quantum",
			"beam_interval": 1.35,
			"beam_range": 220.0,
			"beam_dmg": 26.0,
		},
	],
	"s2_end": [
		{
			"id": "war_forge",
			"slot": "civ",
			"name": "战争熔炉",
			"affinity": "apex",
			"affinity_pts": 2,
			"tag": "掠食 +2 • 熔岩防卫阵列",
			"desc": "激光防御塔伤害 +35%，轨道舱脉冲伤害 +25%",
			"accent_key": "apex",
			"turret_dmg_mult": 0.35,
			"pod_pulse_dmg_mult": 0.25,
		},
		{
			"id": "bio_dome",
			"slot": "civ",
			"name": "生态穹顶",
			"affinity": "titan",
			"affinity_pts": 2,
			"tag": "泰坦 +2 • 活体星球护盾",
			"desc": "星球生命上限 +40 (240)，自动再生 +2.2/s",
			"accent_key": "titan",
			"planet_hp_bonus": 40.0,
			"planet_regen": 2.2,
		},
		{
			"id": "arcane_spire",
			"slot": "civ",
			"name": "奥术尖塔",
			"affinity": "quantum",
			"affinity_pts": 2,
			"tag": "灵能 +2 • 轨道聚能环",
			"desc": "星球能量产出 +30%，建造与升级消耗 -10%",
			"accent_key": "quantum",
			"energy_rate_mult": 0.30,
			"build_cost_discount": 0.10,
		},
	],
	"s3_end": [
		{
			"id": "star_dragon",
			"slot": "ascension",
			"name": "星辰巨龙",
			"affinity": "apex",
			"affinity_pts": 0,
			"tag": "掠食终极 • 耀斑龙息",
			"desc": "双联火球 (24×2) • 新星：130 伤害 + 30 灼烧",
			"accent_key": "apex",
			"atk_dmg": 24.0,
			"atk_projectiles": 2,
			"atk_cd": 0.42,
			"atk_pierce": false,
			"atk_homing": false,
			"nova_name": "耀斑龙息",
			"nova_radius": 215.0,
			"nova_dmg": 130.0,
			"nova_burn_dmg": 30.0,
			"nova_cd": 3.4,
		},
		{
			"id": "gaia_titan",
			"slot": "ascension",
			"name": "盖亚泰坦",
			"affinity": "titan",
			"affinity_pts": 0,
			"tag": "泰坦终极 • 圣域绽放",
			"desc": "贯穿光球 (38) • 新星：98 伤害 + 48 回血 + 40 护盾",
			"accent_key": "titan",
			"atk_dmg": 38.0,
			"atk_projectiles": 1,
			"atk_cd": 0.40,
			"atk_pierce": true,
			"atk_homing": false,
			"nova_name": "圣域绽放",
			"nova_radius": 205.0,
			"nova_dmg": 98.0,
			"nova_heal": 48.0,
			"nova_shield": 40.0,
			"nova_cd": 3.4,
		},
		{
			"id": "cyber_leviathan",
			"slot": "ascension",
			"name": "赛博利维坦",
			"affinity": "hybrid",
			"affinity_pts": 0,
			"tag": "均衡终极 • 磁轨齐射",
			"desc": "三联磁轨炮 (19×3) • 新星：8 枚追踪鱼雷 (28)",
			"accent_key": "quantum",
			"atk_dmg": 19.0,
			"atk_projectiles": 3,
			"atk_cd": 0.42,
			"atk_pierce": false,
			"atk_homing": false,
			"nova_name": "磁轨齐射",
			"nova_missiles": 8,
			"nova_missile_dmg": 28.0,
			"nova_cd": 3.4,
		},
		{
			"id": "quantum_seraph",
			"slot": "ascension",
			"name": "量子炽天使",
			"affinity": "quantum",
			"affinity_pts": 0,
			"tag": "灵能终极 • 棱镜奇点",
			"desc": "高速追踪弹 (26) • 新星：118 伤害 + 50% 减速",
			"accent_key": "quantum",
			"atk_dmg": 26.0,
			"atk_projectiles": 1,
			"atk_cd": 0.30,
			"atk_pierce": false,
			"atk_homing": true,
			"nova_name": "棱镜奇点",
			"nova_radius": 225.0,
			"nova_dmg": 118.0,
			"nova_slow": 0.50,
			"nova_slow_dur": 2.5,
			"nova_cd": 3.4,
		},
	],
}

const _STAGE_META := {
	1: {
		"stage": 1,
		"short_name": "S1 深海",
		"title": "阶段 1：深海生态进化",
		"objective": "进化器官、结交同伴并击败利维坦后登岸",
	},
	2: {
		"stage": 2,
		"short_name": "S2 部落",
		"title": "阶段 2：陆地与部落",
		"objective": "向方尖碑输送 120 能量迈入文明",
	},
	3: {
		"stage": 3,
		"short_name": "S3 星球",
		"title": "阶段 3：星球文明与方舟",
		"objective": "建造星港将方舟推进至 100%",
	},
	4: {
		"stage": 4,
		"short_name": "S4 宇宙",
		"title": "阶段 4：星海远征与飞升",
		"objective": "采集异星核心破盾并击败虚空无畏舰",
	},
}


# ==============================================================================
# PRD Section 6.2 & V2.0 标准静态查表接口
# ==============================================================================

## 按 pick_id（"s1_metabolism", "s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"）查询进化选项数组
static func get_evolution_choices(pick_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _EVOLUTION_PICKS.has(pick_id):
		return out
	var raw_list: Array = _EVOLUTION_PICKS[pick_id]
	for item in raw_list:
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out


## 按 trait_id 反查任意进化特质、代谢路线、海洋器官或终极形态定义
static func get_trait_def(trait_id: String) -> Dictionary:
	for pick_id in _EVOLUTION_PICKS.keys():
		var raw_list: Array = _EVOLUTION_PICKS[pick_id]
		for item in raw_list:
			if item is Dictionary and String((item as Dictionary).get("id", "")) == trait_id:
				return (item as Dictionary).duplicate(true)
	for organ in STAGE1_ORGANS:
		if organ is Dictionary and String((organ as Dictionary).get("id", "")) == trait_id:
			return (organ as Dictionary).duplicate(true)
	return {}


## 从 9 大海洋器官池中随机抽取 3 个不重复未拥有器官；不足 3 个时从已拥有器官中补足进阶强化版
static func get_organ_choices(owned_organs: Array, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var unowned: Array[Dictionary] = []
	var owned: Array[Dictionary] = []
	for item in STAGE1_ORGANS:
		if item is Dictionary:
			var d: Dictionary = item
			var oid := String(d.get("id", ""))
			if owned_organs.has(oid):
				owned.append(d)
			else:
				unowned.append(d)

	# Fisher-Yates 洗牌，确保传入确定性 rng 时结果可复现
	for i in range(unowned.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp := unowned[i]
		unowned[i] = unowned[j]
		unowned[j] = tmp

	var out: Array[Dictionary] = []
	var take_unowned := mini(3, unowned.size())
	for i in range(take_unowned):
		out.append(unowned[i].duplicate(true))

	if out.size() < 3 and not owned.is_empty():
		for i in range(owned.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var tmp := owned[i]
			owned[i] = owned[j]
			owned[j] = tmp
		for item in owned:
			if out.size() >= 3:
				break
			var upg: Dictionary = item.duplicate(true)
			upg["upgraded"] = true
			upg["name"] = "%s II" % String(upg.get("name", ""))
			upg["desc"] = "进阶强化：%s" % String(upg.get("desc", ""))
			out.append(upg)

	return out


## 按 organ_id 查询 Stage 1 海洋器官定义
static func get_organ_def(organ_id: String) -> Dictionary:
	for item in STAGE1_ORGANS:
		if item is Dictionary and String((item as Dictionary).get("id", "")) == organ_id:
			return (item as Dictionary).duplicate(true)
	return {}


## 按 sub_id 查询 Stage 1 繁衍突变亚种定义
static func get_subspecies_def(sub_id: String) -> Dictionary:
	for item in STAGE1_SUBSPECIES:
		if item is Dictionary and String((item as Dictionary).get("id", "")) == sub_id:
			return (item as Dictionary).duplicate(true)
	return {}


## 随机抽取 1 个 Stage 1 突变亚种（可排除当前已装备亚种 exclude_id）
static func get_random_subspecies(rng: RandomNumberGenerator = null, exclude_id: String = "") -> Dictionary:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()

	var candidates: Array[Dictionary] = []
	for item in STAGE1_SUBSPECIES:
		if item is Dictionary:
			var d: Dictionary = item
			if exclude_id.is_empty() or String(d.get("id", "")) != exclude_id:
				candidates.append(d)

	if candidates.is_empty():
		for item in STAGE1_SUBSPECIES:
			if item is Dictionary:
				candidates.append(item as Dictionary)

	if candidates.is_empty():
		return {}
	return candidates[r.randi_range(0, candidates.size() - 1)].duplicate(true)


## 按 form_id 查询 4 大终极飞升形态定义
static func get_form_def(form_id: String) -> Dictionary:
	var forms: Array = _EVOLUTION_PICKS.get("s3_end", [])
	for item in forms:
		if item is Dictionary and String((item as Dictionary).get("id", "")) == form_id:
			return (item as Dictionary).duplicate(true)
	return {}


## 按 building_type（"solar_gen", "laser_turret", "starport"）查询建筑配置
static func get_building_def(building_type: String) -> Dictionary:
	if not _BUILDINGS.has(building_type):
		return {}
	return (_BUILDINGS[building_type] as Dictionary).duplicate(true)


## 返回 Stage 4 四颗可探索异星配置
static func get_alien_worlds_config() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _ALIEN_WORLDS:
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out


## 返回 1~4 阶段元信息（短名、标题、目标提示）
static func get_stage_meta(stage: int) -> Dictionary:
	var clamped := clampi(stage, STAGE_TIDEPOOL, STAGE_COSMOS)
	return (_STAGE_META[clamped] as Dictionary).duplicate(true)


# ==============================================================================
# 通用规则辅助计算函数
# ==============================================================================

## 判定玩家当前亲和分布对应的标志终极形态（PRD Section 3.1）
static func get_signature_form(affinity: Dictionary) -> String:
	var apex := int(affinity.get("apex", 0))
	var titan := int(affinity.get("titan", 0))
	var quantum := int(affinity.get("quantum", 0))
	if apex > titan and apex > quantum:
		return "star_dragon"
	if titan > apex and titan > quantum:
		return "gaia_titan"
	if quantum > apex and quantum > titan:
		return "quantum_seraph"
	return "cyber_leviathan"


## 计算通关星级（1~3 星，PRD Section 4.4）
static func calculate_victory_stars(
	harvested_cores: int,
	planet_hp_ratio: float,
	player_hp_ratio: float,
	run_time: float
) -> int:
	if harvested_cores >= 3 and (player_hp_ratio >= 0.45 or run_time <= 360.0):
		return 3
	if harvested_cores >= 2 or planet_hp_ratio >= 0.5:
		return 2
	return 1


## 返回 Stage 3 六个等距轨道槽位角度（弧度：0°, 60°, 120°, 180°, 240°, 300°）
static func get_planet_slot_angles() -> Array[float]:
	var angles: Array[float] = []
	for i in range(STAGE3_SLOT_COUNT):
		angles.append(deg_to_rad(float(i) * 60.0))
	return angles


## 返回 Stage 3 指定轨道槽位的世界坐标（以行星中心 (0, 0) 为原点）
static func get_planet_slot_pos(slot_index: int) -> Vector2:
	var idx := posmod(slot_index, STAGE3_SLOT_COUNT)
	var angle := deg_to_rad(float(idx) * 60.0)
	return Vector2(cos(angle), sin(angle)) * STAGE3_SLOT_ORBIT_RADIUS


## 计算建筑建造/升级费用（装备 arcane_spire 时享 10% 折扣向下取整）
static func get_building_cost(
	building_type: String,
	target_level: int = 1,
	has_arcane_spire: bool = false
) -> int:
	if not _BUILDINGS.has(building_type):
		return 0
	var bdef: Dictionary = _BUILDINGS[building_type]
	var base_cost := int(bdef.get("cost_lv1", 0)) if target_level <= 1 else int(bdef.get("cost_lv2", 0))
	if has_arcane_spire:
		return int(floor(float(base_cost) * 0.9))
	return base_cost


## 计算拆解建筑的 50% 能量返还（含已投入的 Lv1 与 Lv2 费用）
static func get_dismantle_refund(
	building_type: String,
	current_level: int,
	has_arcane_spire: bool = false
) -> int:
	if current_level <= 0 or not _BUILDINGS.has(building_type):
		return 0
	var total_spent := get_building_cost(building_type, 1, has_arcane_spire)
	if current_level >= 2:
		total_spent += get_building_cost(building_type, 2, has_arcane_spire)
	return int(floor(float(total_spent) * STAGE3_DISMANTLE_REFUND_RATIO))


## 计算 Stage 3 陨石刷新间隔（随 Ark 进度 0%->100% 由 3.4s 线性缩短至 1.85s）
static func get_meteor_spawn_interval(ark_progress: float) -> float:
	var t := clampf(ark_progress / STAGE3_TARGET_ARK, 0.0, 1.0)
	return lerpf(STAGE3_METEOR_SPAWN_START, STAGE3_METEOR_SPAWN_END, t)


## 计算 Stage 1 海洋终极 Boss 深渊利维坦当前护盾减伤（0->0.65, 1->0.40, 2->0.15, >=3->0.0）
static func get_leviathan_shield_ratio(buddy_count: int) -> float:
	var count := maxi(0, buddy_count)
	if count >= 3:
		return 0.0
	return clampf(0.65 - float(count) * 0.25, 0.0, 0.65)


## 计算 Stage 4 Boss 当前虚空减伤比例（基础 40%，每采集 1 颗核心减 10%，最低 0%）
static func get_boss_shield_ratio(harvested_cores: int) -> float:
	return clampf(
		STAGE4_BOSS_BASE_SHIELD - float(maxi(0, harvested_cores)) * STAGE4_CORE_SHIELD_REDUCTION,
		0.0,
		STAGE4_BOSS_BASE_SHIELD
	)


## 返回指定阶段的竞技场边界半径
static func get_arena_radius(stage: int) -> float:
	return float(ARENA_RADIUS.get(clampi(stage, STAGE_TIDEPOOL, STAGE_COSMOS), 880.0))


## 返回全部 6 个进化节点 pick_id（保留 s1_mid 以完全兼容旧接口）
static func get_all_pick_ids() -> Array[String]:
	return ["s1_metabolism", "s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"]


## 按食性平衡值判定经典 Spore 细胞期食性路线（<= -25 草食，>= 25 肉食，否则杂食）
static func get_diet_type(diet_balance: float) -> String:
	if diet_balance <= -25.0:
		return "herbivore"
	if diet_balance >= 25.0:
		return "carnivore"
	return "omnivore"


## 按 diet_type 查询食性后果能力卡定义（未命中时回退至 omnivore）
static func get_diet_card(diet_type: String) -> Dictionary:
	if STAGE1_DIET_CARDS.has(diet_type):
		return (STAGE1_DIET_CARDS[diet_type] as Dictionary).duplicate(true)
	return (STAGE1_DIET_CARDS["omnivore"] as Dictionary).duplicate(true)
