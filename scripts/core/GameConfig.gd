class_name GameConfig
extends RefCounted

## Spore to Stars（孢子星途：万物飞升）核心只读配置与数值查表模块
## 严格对齐 docs/PRD.md 第 2、3、4、6.2 节规范，无任何运行时可变状态。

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

# 阶段目标阈值
const STAGE1_MID_DNA := 50
const STAGE1_TARGET_DNA := 100
const STAGE2_MID_ENERGY := 60
const STAGE2_TARGET_ENERGY := 120
const STAGE3_TARGET_ARK := 100.0
const STAGE4_BOSS_HP := 1200.0

const STAGE4_BOSS_BASE_SHIELD := 0.40
const STAGE4_CORE_SHIELD_REDUCTION := 0.10
const SIGNATURE_BONUS_MULT := 0.15

# 竞技场半径与世界视野尺寸
const ARENA_RADIUS := {
	1: 420.0,
	2: 460.0,
	3: 340.0,
	4: 560.0,
}

const WORLD_VIEW_SIZE := {
	1: Vector2(900.0, 900.0),
	2: Vector2(1000.0, 1000.0),
	3: Vector2(760.0, 760.0),
	4: Vector2(1200.0, 1200.0),
}

# ==============================================================================
# 终极形态与特质列表
# ==============================================================================
const ULTIMATE_FORMS: Array[String] = [
	"star_dragon",
	"gaia_titan",
	"cyber_leviathan",
	"quantum_seraph",
]

const ALL_TRAIT_IDS: Array[String] = [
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

# ==============================================================================
# Stage 1: TIDEPOOL SPORE（微观深海孢子期）数值表
# ==============================================================================
const STAGE1_BASE_HP := 100.0
const STAGE1_BASE_SPEED := 205.0
const STAGE1_BASE_PICKUP_RADIUS := 46.0
const STAGE1_BASE_RADIUS := 16.0
const STAGE1_MAX_RADIUS := 24.0
const STAGE1_OOC_DELAY := 3.0
const STAGE1_OOC_REGEN := 1.8
const STAGE1_INVULN_DURATION := 0.65

const STAGE1_PULSE_CD := 3.2
const STAGE1_PULSE_RADIUS := 155.0
const STAGE1_PULSE_KNOCKBACK := 135.0
const STAGE1_PULSE_DMG := 20.0
const STAGE1_PULSE_PULL_RADIUS := 175.0

const STAGE1_ENTITIES := {
	"nutrient_green": {
		"cap": 26,
		"spawn_interval": 0.85,
		"hp": 0.0,
		"speed": 12.0,
		"radius": 10.0,
		"dna": 5.0,
		"heal": 3.0,
		"score": 15,
	},
	"nutrient_gold": {
		"cap": 4,
		"spawn_interval": 5.8,
		"hp": 0.0,
		"speed": 18.0,
		"radius": 14.0,
		"dna": 14.0,
		"heal": 10.0,
		"score": 50,
	},
	"microbe_small": {
		"cap": 6,
		"spawn_interval": 3.5,
		"hp": 20.0,
		"speed": 86.0,
		"radius": 14.0,
		"eat_dna_req": 25.0,
		"dna": 12.0,
		"heal": 8.0,
		"score": 40,
	},
	"microbe_predator": {
		"cap": 3,
		"spawn_interval": 7.5,
		"hp": 56.0,
		"speed": 116.0,
		"chase_range": 220.0,
		"radius": 21.0,
		"contact_dmg": 15.0,
		"dna": 22.0,
		"score": 90,
	},
}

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
		"name": "SOLAR GEN",
		"short_label": "GEN",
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
		"name": "LASER TURRET",
		"short_label": "TURRET",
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
		"name": "STARPORT",
		"short_label": "STARPORT",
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
	"name": "VOID DREADNOUGHT",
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
		"name": "IGNIS PRIME",
		"pos": Vector2(-330.0, -330.0),
		"color_key": "gold",
		"color": Color("#FF9F1A"),
		"buff_label": "+25% DMG & +40 HP",
		"desc": "Cosmic weapons & Nova +25% DMG, heal +40 HP",
		"dmg_mult_add": 0.25,
		"max_hp_bonus": 0.0,
		"heal": 40.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 0,
	},
	{
		"id": "verdant_eden",
		"name": "VERDANT EDEN",
		"pos": Vector2(330.0, -330.0),
		"color_key": "titan",
		"color": Color("#2ED573"),
		"buff_label": "+60 MAX HP & HEAL",
		"desc": "Max HP +60 and instant +60 HP heal",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 60.0,
		"heal": 60.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 0,
	},
	{
		"id": "chrono_prism",
		"name": "CHRONO PRISM",
		"pos": Vector2(-330.0, 330.0),
		"color_key": "violet",
		"color": Color("#9B59B6"),
		"buff_label": "-25% NOVA CD & +16% SPD",
		"desc": "Nova Pulse CD -25% and flight speed +16%",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 0.0,
		"heal": 0.0,
		"cd_mult_reduce": 0.25,
		"speed_mult_add": 0.16,
		"drone_count_add": 0,
	},
	{
		"id": "aether_forge",
		"name": "AETHER FORGE",
		"pos": Vector2(330.0, 330.0),
		"color_key": "quantum",
		"color": Color("#00D2D3"),
		"buff_label": "+2 ORBIT DRONES",
		"desc": "Gain 2 orbit drones firing 16 DMG every 0.70s",
		"dmg_mult_add": 0.0,
		"max_hp_bonus": 0.0,
		"heal": 0.0,
		"cd_mult_reduce": 0.0,
		"speed_mult_add": 0.0,
		"drone_count_add": 2,
	},
]

# ==============================================================================
# 5 次进化节点与全部 16 个基因/形态定义（PRD Section 3.2 & 6.2）
# ==============================================================================
const _EVOLUTION_PICKS := {
	"s1_mid": [
		{
			"id": "whip_tail",
			"slot": "locomotion",
			"name": "WHIP TAIL",
			"affinity": "apex",
			"affinity_pts": 1,
			"tag": "APEX +1 • CRIMSON FLAGELLUM",
			"desc": "Speed +22%, Pulse DMG +25%",
			"accent_key": "apex",
			"speed_mult": 0.22,
			"pulse_dmg_mult": 0.25,
		},
		{
			"id": "gel_fin",
			"slot": "locomotion",
			"name": "GEL FIN",
			"affinity": "titan",
			"affinity_pts": 1,
			"tag": "TITAN +1 • EMERALD SIDE FINS",
			"desc": "Max HP +30, Knockback Resist 50%",
			"accent_key": "titan",
			"max_hp_bonus": 30.0,
			"knockback_resist": 0.50,
		},
		{
			"id": "ion_cilia",
			"slot": "locomotion",
			"name": "ION CILIA",
			"affinity": "quantum",
			"affinity_pts": 1,
			"tag": "QUANTUM +1 • ION MAGNET RING",
			"desc": "Pickup Radius +35%, Pulse CD -15%",
			"accent_key": "quantum",
			"pickup_radius_mult": 0.35,
			"pulse_cd_reduce": 0.15,
		},
	],
	"s1_end": [
		{
			"id": "spike_fangs",
			"slot": "body",
			"name": "SPIKE FANGS",
			"affinity": "apex",
			"affinity_pts": 2,
			"tag": "APEX +2 • APEX BITE WAVE",
			"desc": "155px 44 DMG Bite + 0.5s Stun; Speed +8%",
			"accent_key": "apex",
			"pulse_name": "APEX BITE WAVE",
			"pulse_range": 155.0,
			"pulse_dmg": 44.0,
			"pulse_stun": 0.5,
			"speed_mult": 0.08,
		},
		{
			"id": "shell_carapace",
			"slot": "body",
			"name": "SHELL CARAPACE",
			"affinity": "titan",
			"affinity_pts": 2,
			"tag": "TITAN +2 • TITAN SHELL SLAM",
			"desc": "145px 34 DMG Slam + 28 Shield (3.2s); Max HP +35",
			"accent_key": "titan",
			"pulse_name": "TITAN SHELL SLAM",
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
			"name": "ION FLAGELLA",
			"affinity": "quantum",
			"affinity_pts": 2,
			"tag": "QUANTUM +2 • QUANTUM ARC ZAP",
			"desc": "200px Chain x4 36 DMG + 40% Slow; Pulse CD -10%",
			"accent_key": "quantum",
			"pulse_name": "QUANTUM ARC ZAP",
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
			"name": "CLAW PACK",
			"affinity": "apex",
			"affinity_pts": 1,
			"tag": "APEX +1 • HORNED TRIBE PACK",
			"desc": "Tribe Followers ATK +45% (12 DMG), Speed +20%",
			"accent_key": "apex",
			"follower_dmg_mult": 0.45,
			"follower_dmg": 12.0,
			"follower_speed_mult": 0.20,
		},
		{
			"id": "thorn_aura",
			"slot": "offense",
			"name": "THORN AURA",
			"affinity": "titan",
			"affinity_pts": 1,
			"tag": "TITAN +1 • EMERALD THORN RING",
			"desc": "82px 10 DMG / 0.7s + 25% Slow; DMG Taken -15%",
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
			"name": "PRISM BEAM",
			"affinity": "quantum",
			"affinity_pts": 1,
			"tag": "QUANTUM +1 • FLOATING PRISM",
			"desc": "Auto-laser 220px for 26 DMG every 1.35s",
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
			"name": "WAR FORGE",
			"affinity": "apex",
			"affinity_pts": 2,
			"tag": "APEX +2 • MOLTEN DEFENSE GRID",
			"desc": "Laser Turret DMG +35%, Pod Pulse DMG +25%",
			"accent_key": "apex",
			"turret_dmg_mult": 0.35,
			"pod_pulse_dmg_mult": 0.25,
		},
		{
			"id": "bio_dome",
			"slot": "civ",
			"name": "BIO DOME",
			"affinity": "titan",
			"affinity_pts": 2,
			"tag": "TITAN +2 • LIVING PLANET SHIELD",
			"desc": "Planet Max HP +40 (240), Auto Regen +2.2 HP/s",
			"accent_key": "titan",
			"planet_hp_bonus": 40.0,
			"planet_regen": 2.2,
		},
		{
			"id": "arcane_spire",
			"slot": "civ",
			"name": "ARCANE SPIRE",
			"affinity": "quantum",
			"affinity_pts": 2,
			"tag": "QUANTUM +2 • ORBITAL NEXUS RING",
			"desc": "Planet Energy +30%, Build & Upgrade Cost -10%",
			"accent_key": "quantum",
			"energy_rate_mult": 0.30,
			"build_cost_discount": 0.10,
		},
	],
	"s3_end": [
		{
			"id": "star_dragon",
			"slot": "ascension",
			"name": "STAR DRAGON",
			"affinity": "apex",
			"affinity_pts": 0,
			"tag": "APEX ULTIMATE • SOLAR FLARE",
			"desc": "Twin Fireballs (24x2) • Nova: 130 DMG + 30 Burn",
			"accent_key": "apex",
			"atk_dmg": 24.0,
			"atk_projectiles": 2,
			"atk_cd": 0.42,
			"atk_pierce": false,
			"atk_homing": false,
			"nova_name": "SOLAR FLARE BREATH",
			"nova_radius": 215.0,
			"nova_dmg": 130.0,
			"nova_burn_dmg": 30.0,
			"nova_cd": 3.4,
		},
		{
			"id": "gaia_titan",
			"slot": "ascension",
			"name": "GAIA TITAN",
			"affinity": "titan",
			"affinity_pts": 0,
			"tag": "TITAN ULTIMATE • SANCTUARY BLOOM",
			"desc": "Piercing Orb (38) • Nova: 98 DMG + 48 Heal + 40 Shield",
			"accent_key": "titan",
			"atk_dmg": 38.0,
			"atk_projectiles": 1,
			"atk_cd": 0.40,
			"atk_pierce": true,
			"atk_homing": false,
			"nova_name": "SANCTUARY BLOOM",
			"nova_radius": 205.0,
			"nova_dmg": 98.0,
			"nova_heal": 48.0,
			"nova_shield": 40.0,
			"nova_cd": 3.4,
		},
		{
			"id": "cyber_leviathan",
			"slot": "ascension",
			"name": "CYBER LEVIATHAN",
			"affinity": "hybrid",
			"affinity_pts": 0,
			"tag": "HYBRID ULTIMATE • RAILGUN SALVO",
			"desc": "Tri-Railgun (19x3) • Nova: 8 Homing Torpedoes (28)",
			"accent_key": "quantum",
			"atk_dmg": 19.0,
			"atk_projectiles": 3,
			"atk_cd": 0.42,
			"atk_pierce": false,
			"atk_homing": false,
			"nova_name": "RAILGUN SALVO",
			"nova_missiles": 8,
			"nova_missile_dmg": 28.0,
			"nova_cd": 3.4,
		},
		{
			"id": "quantum_seraph",
			"slot": "ascension",
			"name": "QUANTUM SERAPH",
			"affinity": "quantum",
			"affinity_pts": 0,
			"tag": "QUANTUM ULTIMATE • SINGULARITY",
			"desc": "Rapid Homing Bolt (26) • Nova: 118 DMG + 50% Slow",
			"accent_key": "quantum",
			"atk_dmg": 26.0,
			"atk_projectiles": 1,
			"atk_cd": 0.30,
			"atk_pierce": false,
			"atk_homing": true,
			"nova_name": "PRISMATIC SINGULARITY",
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
		"short_name": "S1 TIDEPOOL",
		"title": "STAGE 1: TIDEPOOL SPORE",
		"objective": "ABSORB 100 DNA TO EVOLVE",
	},
	2: {
		"stage": 2,
		"short_name": "S2 TRIBE",
		"title": "STAGE 2: LAND & TRIBE",
		"objective": "FEED 120 ENERGY TO OBELISK",
	},
	3: {
		"stage": 3,
		"short_name": "S3 PLANET",
		"title": "STAGE 3: PLANET & ARK",
		"objective": "BUILD STARPORTS TO 100% ARK",
	},
	4: {
		"stage": 4,
		"short_name": "S4 COSMOS",
		"title": "STAGE 4: COSMIC VOYAGE",
		"objective": "HARVEST CORES & DEFEAT BOSS",
	},
}


# ==============================================================================
# PRD Section 6.2 标准静态查表接口
# ==============================================================================

## 按 pick_id（"s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"）查询进化选项数组
static func get_evolution_choices(pick_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _EVOLUTION_PICKS.has(pick_id):
		return out
	var raw_list: Array = _EVOLUTION_PICKS[pick_id]
	for item in raw_list:
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out


## 按 trait_id 反查任意进化特质或终极形态定义
static func get_trait_def(trait_id: String) -> Dictionary:
	for pick_id in _EVOLUTION_PICKS.keys():
		var raw_list: Array = _EVOLUTION_PICKS[pick_id]
		for item in raw_list:
			if item is Dictionary and String((item as Dictionary).get("id", "")) == trait_id:
				return (item as Dictionary).duplicate(true)
	return {}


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


## 计算 Stage 4 Boss 当前虚空减伤比例（基础 40%，每采集 1 颗核心减 10%，最低 0%）
static func get_boss_shield_ratio(harvested_cores: int) -> float:
	return clampf(
		STAGE4_BOSS_BASE_SHIELD - float(maxi(0, harvested_cores)) * STAGE4_CORE_SHIELD_REDUCTION,
		0.0,
		STAGE4_BOSS_BASE_SHIELD
	)


## 返回指定阶段的竞技场边界半径
static func get_arena_radius(stage: int) -> float:
	return float(ARENA_RADIUS.get(clampi(stage, STAGE_TIDEPOOL, STAGE_COSMOS), 420.0))


## 返回全部 5 个进化节点 pick_id
static func get_all_pick_ids() -> Array[String]:
	return ["s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"]
