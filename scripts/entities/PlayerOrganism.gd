class_name PlayerOrganism
extends RefCounted

## 玩家跨阶段进化生物数据与派生属性模型
## 完整维护 4 大阶段状态、5 个模块化进化槽位、3 大亲和积分、Stage 4 异星增益与计时器。

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var rot: float = -PI * 0.5
var radius: float = GameConfig.STAGE1_BASE_RADIUS
var hp: float = GameConfig.STAGE1_BASE_HP
var max_hp: float = GameConfig.STAGE1_BASE_HP
var shield: float = 0.0
var max_shield: float = 40.0
var shield_timer: float = 0.0
var invuln_timer: float = 0.0
var out_of_combat_timer: float = 0.0
var pulse_cd: float = 0.0
var pulse_max_cd: float = GameConfig.STAGE1_PULSE_CD
var pulse_flash: float = 0.0
var hit_flash: float = 0.0
var attack_cd: float = 0.0
var anim_t: float = 0.0
var current_stage: int = GameConfig.STAGE_TIDEPOOL

var traits: Dictionary = {
	"metabolism": "",
	"locomotion": "",
	"body": "",
	"offense": "",
	"civ": "",
	"ascension": "",
}
var affinity: Dictionary = {
	"apex": 0,
	"titan": 0,
	"quantum": 0,
}
var picked_trait_ids: Array[String] = []
var collected_cores: Array[String] = []
var core_buffs: Dictionary = {
	"dmg_mult": 1.0,
	"cd_mult": 1.0,
	"speed_mult": 1.0,
	"drone_count": 0,
	"max_hp_bonus": 0.0,
}
var signature_bonus: bool = false

# Stage 1 Ocean V2.0 状态
var ocean_tier: int = 0
var metabolism: String = ""
var organs: Array[String] = []
var subspecies: String = ""
var discovered_subspecies: Array[String] = []
var bio_energy: float = 0.0
var repro_energy: float = 0.0
var in_sunbeam: bool = false
var in_kelp_stealth: bool = false
var stealth_exit_boost_timer: float = 0.0
var nerve_dodge_cd: float = 0.0
var jet_dash_timer: float = 0.0
var diet_balance: float = 0.0
var poison_trail_cd: float = 0.0
var electric_zap_cd: float = 0.0
var last_rot: float = -PI * 0.5
var spin_accum: float = 0.0


func _init() -> void:
	reset_for_new_run()


## 兼容别名：重置新局
func reset() -> void:
	reset_for_new_run()


## 新局完全重置
func reset_for_new_run() -> void:
	pos = Vector2.ZERO
	vel = Vector2.ZERO
	rot = -PI * 0.5
	current_stage = GameConfig.STAGE_TIDEPOOL
	traits = {
		"metabolism": "",
		"locomotion": "",
		"body": "",
		"offense": "",
		"civ": "",
		"ascension": "",
	}
	affinity = {
		"apex": 0,
		"titan": 0,
		"quantum": 0,
	}
	picked_trait_ids.clear()
	collected_cores.clear()
	core_buffs = {
		"dmg_mult": 1.0,
		"cd_mult": 1.0,
		"speed_mult": 1.0,
		"drone_count": 0,
		"max_hp_bonus": 0.0,
	}
	signature_bonus = false
	ocean_tier = 0
	metabolism = ""
	organs.clear()
	subspecies = ""
	discovered_subspecies.clear()
	bio_energy = 0.0
	repro_energy = 0.0
	in_sunbeam = false
	in_kelp_stealth = false
	stealth_exit_boost_timer = 0.0
	nerve_dodge_cd = 0.0
	jet_dash_timer = 0.0
	diet_balance = 0.0
	poison_trail_cd = 0.0
	electric_zap_cd = 0.0
	last_rot = -PI * 0.5
	spin_accum = 0.0
	shield = 0.0
	max_shield = 40.0
	shield_timer = 0.0
	invuln_timer = 0.0
	out_of_combat_timer = 0.0
	pulse_cd = 0.0
	pulse_flash = 0.0
	hit_flash = 0.0
	attack_cd = 0.0
	anim_t = 0.0
	configure_for_stage(GameConfig.STAGE_TIDEPOOL)


## 兼容别名：阶段切换配置
func apply_stage_transition(new_stage: int) -> void:
	configure_for_stage(new_stage)


## 进入指定阶段时重置位置、尺寸、满血与脉冲冷却
func configure_for_stage(stage: int) -> void:
	current_stage = clampi(stage, GameConfig.STAGE_TIDEPOOL, GameConfig.STAGE_COSMOS)
	vel = Vector2.ZERO
	shield = 0.0
	shield_timer = 0.0
	invuln_timer = 0.0
	out_of_combat_timer = 0.0
	pulse_cd = 0.0
	pulse_flash = 0.0
	hit_flash = 0.0
	attack_cd = 0.0
	in_sunbeam = false
	in_kelp_stealth = false
	stealth_exit_boost_timer = 0.0
	nerve_dodge_cd = 0.0
	jet_dash_timer = 0.0
	poison_trail_cd = 0.0
	electric_zap_cd = 0.0
	last_rot = rot
	spin_accum = 0.0

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			pos = Vector2.ZERO
			rot = -PI * 0.5
			radius = GameConfig.STAGE1_BASE_RADIUS
		GameConfig.STAGE_TRIBE:
			pos = Vector2(0.0, 115.0)
			rot = -PI * 0.5
			radius = 20.0
		GameConfig.STAGE_PLANET:
			pos = Vector2(0.0, -190.0)
			rot = 0.0
			radius = 19.0
		GameConfig.STAGE_COSMOS:
			pos = Vector2(0.0, 265.0)
			rot = -PI * 0.5
			radius = 24.0

	max_hp = _compute_max_hp(current_stage)
	hp = max_hp
	pulse_max_cd = get_pulse_max_cd(current_stage)


## 查询是否已进化指定海洋器官
func has_organ(organ_id: String) -> bool:
	return organs.has(organ_id)


## 调整经典 Spore 细胞期食性平衡（-100 草食 ← 0 杂食 → +100 肉食）
func shift_diet(delta: float) -> void:
	diet_balance = clampf(diet_balance + delta, -100.0, 100.0)


func get_diet_type() -> String:
	return GameConfig.get_diet_type(diet_balance)


func get_diet_card() -> Dictionary:
	return GameConfig.get_diet_card(get_diet_type())


func has_poison_immunity() -> bool:
	return has_organ("organ_poison")


func has_electric_immunity() -> bool:
	return has_organ("organ_electric")


## 添加海洋器官（同步更新 organs、picked_trait_ids、affinity、max_hp、pulse_max_cd）
func add_organ(organ_id: String) -> void:
	if organ_id.is_empty():
		return
	var odef := GameConfig.get_organ_def(organ_id)
	var newly_added := false
	if not organs.has(organ_id):
		organs.append(organ_id)
		newly_added = true

	if GameConfig.ALL_TRAIT_IDS.has(organ_id) and not picked_trait_ids.has(organ_id):
		picked_trait_ids.append(organ_id)

	if not odef.is_empty():
		var aff := String(odef.get("affinity", ""))
		var pts := int(odef.get("affinity_pts", 0))
		if pts > 0 and affinity.has(aff):
			affinity[aff] = int(affinity[aff]) + pts

	_refresh_derived_stats(newly_added)


## 应用繁衍突变亚种（始终记入图鉴；inherit_body=true 时主体继承该亚种形态与词条）
func apply_subspecies(sub_id: String, inherit_body: bool) -> void:
	if sub_id.is_empty():
		return
	if not discovered_subspecies.has(sub_id):
		discovered_subspecies.append(sub_id)
	if inherit_body:
		subspecies = sub_id
		_refresh_derived_stats(true)


## 应用进化节点（支持直接传 Dictionary 或 choice_id 字符串）
func apply_evolution_choice(choice: Variant) -> void:
	var data: Dictionary = {}
	if choice is Dictionary:
		data = choice as Dictionary
	elif choice is String:
		data = GameConfig.get_trait_def(choice as String)
	if data.is_empty():
		return

	var choice_id: String = String(data.get("id", ""))
	var slot: String = String(data.get("slot", ""))
	var aff: String = String(data.get("affinity", ""))
	var pts: int = int(data.get("affinity_pts", 0))

	if slot == "organ":
		add_organ(choice_id)
		return

	if slot == "metabolism":
		metabolism = choice_id
		traits["metabolism"] = choice_id
	elif not slot.is_empty() and traits.has(slot):
		traits[slot] = choice_id

	if pts > 0 and affinity.has(aff):
		affinity[aff] = int(affinity[aff]) + pts

	if not choice_id.is_empty() and GameConfig.ALL_TRAIT_IDS.has(choice_id):
		if not picked_trait_ids.has(choice_id):
			picked_trait_ids.append(choice_id)

	if slot == "ascension":
		signature_bonus = (choice_id == get_signature_form())

	_refresh_derived_stats(true)


func _refresh_derived_stats(heal_hp_gain: bool = true) -> void:
	var prev_max := max_hp
	max_hp = _compute_max_hp(current_stage)
	var hp_gain := maxf(0.0, max_hp - prev_max)
	if heal_hp_gain and hp_gain > 0.0:
		hp = minf(max_hp, hp + hp_gain)
	else:
		hp = minf(hp, max_hp)
	pulse_max_cd = get_pulse_max_cd(current_stage)
	pulse_cd = minf(pulse_cd, pulse_max_cd)


## 应用 Stage 4 异星星光核心永久增益
func apply_core_buff(world_cfg: Dictionary) -> void:
	var wid: String = String(world_cfg.get("id", ""))
	if wid.is_empty() or collected_cores.has(wid):
		return
	collected_cores.append(wid)

	core_buffs["dmg_mult"] = float(core_buffs["dmg_mult"]) + float(world_cfg.get("dmg_mult_add", 0.0))
	core_buffs["speed_mult"] = float(core_buffs["speed_mult"]) + float(world_cfg.get("speed_mult_add", 0.0))
	core_buffs["drone_count"] = int(core_buffs["drone_count"]) + int(world_cfg.get("drone_count_add", 0))

	var cd_reduce := float(world_cfg.get("cd_mult_reduce", 0.0))
	if cd_reduce > 0.0:
		core_buffs["cd_mult"] = maxf(0.45, float(core_buffs["cd_mult"]) * (1.0 - cd_reduce))

	var hp_add := float(world_cfg.get("max_hp_bonus", 0.0))
	if hp_add > 0.0:
		core_buffs["max_hp_bonus"] = float(core_buffs["max_hp_bonus"]) + hp_add
		_refresh_derived_stats(true)

	var heal_amt := float(world_cfg.get("heal", 0.0))
	if heal_amt > 0.0:
		heal(heal_amt)

	pulse_max_cd = get_pulse_max_cd(current_stage)
	pulse_cd = minf(pulse_cd, pulse_max_cd)


func get_signature_form() -> String:
	return GameConfig.get_signature_form(affinity)


func get_dominant_affinity() -> String:
	var a := int(affinity.get("apex", 0))
	var t := int(affinity.get("titan", 0))
	var q := int(affinity.get("quantum", 0))
	if a > t and a > q:
		return "apex"
	if t > a and t > q:
		return "titan"
	if q > a and q > t:
		return "quantum"
	return "hybrid"


func get_ultimate_form() -> String:
	return String(traits.get("ascension", ""))


func get_move_speed(stage: int) -> float:
	var base := GameConfig.STAGE1_BASE_SPEED
	match stage:
		GameConfig.STAGE_TRIBE:
			base = GameConfig.STAGE2_BASE_SPEED
		GameConfig.STAGE_PLANET:
			base = 230.0
		GameConfig.STAGE_COSMOS:
			base = GameConfig.STAGE4_BASE_SPEED

	var mult := 1.0
	if String(traits.get("locomotion", "")) == "whip_tail":
		mult += 0.22
	if String(traits.get("body", "")) == "spike_fangs":
		mult += 0.08
	if has_organ("organ_jets"):
		mult += 0.14
	if has_organ("organ_streamline"):
		mult += 0.24
	if metabolism == "mixotroph" and bio_energy > 0.0 and not in_sunbeam:
		mult += 0.18
	match subspecies:
		"luminous_eel":
			mult += 0.12
		"phantom_ray":
			mult += 0.18
		"sonic_dolphin":
			mult += 0.08
		"crimson_shark":
			mult += 0.10
	if stealth_exit_boost_timer > 0.0:
		mult += 0.28
	if stage >= GameConfig.STAGE_TRIBE and get_diet_type() == "carnivore":
		mult += 0.06
	if stage == GameConfig.STAGE_COSMOS:
		mult *= float(core_buffs.get("speed_mult", 1.0))
	return base * mult


func get_pickup_radius(stage: int) -> float:
	var base := GameConfig.STAGE1_BASE_PICKUP_RADIUS
	if stage == GameConfig.STAGE_TIDEPOOL:
		base += maxf(0.0, radius - GameConfig.STAGE1_BASE_RADIUS) * 0.65
	elif stage == GameConfig.STAGE_TRIBE:
		base = 52.0
	elif stage == GameConfig.STAGE_PLANET:
		base = 48.0
	elif stage == GameConfig.STAGE_COSMOS:
		base = 58.0

	if String(traits.get("locomotion", "")) == "ion_cilia":
		base *= 1.35
	if metabolism == "mixotroph" and bio_energy > 0.0:
		base *= 1.30
	if subspecies == "sonic_dolphin":
		base *= 1.25
	if stage >= GameConfig.STAGE_TRIBE and get_diet_type() == "omnivore":
		base *= 1.20
	return base


func get_damage_multiplier() -> float:
	var mult := 1.0
	if metabolism == "heterotroph":
		mult *= 1.25
	elif metabolism == "mixotroph" and bio_energy > 0.0 and not in_sunbeam:
		mult *= 1.22
	if has_organ("organ_jaws"):
		mult *= 1.20
	if has_organ("organ_vision"):
		mult *= 1.25
	match subspecies:
		"abyss_maw":
			mult *= 1.22
		"crimson_shark":
			mult *= 1.18
	if current_stage >= GameConfig.STAGE_TRIBE:
		match get_diet_type():
			"carnivore":
				mult *= 1.12
			"omnivore":
				mult *= 1.06
	if current_stage == GameConfig.STAGE_COSMOS:
		mult *= float(core_buffs.get("dmg_mult", 1.0))
		if signature_bonus:
			mult *= (1.0 + GameConfig.SIGNATURE_BONUS_MULT)
	return mult


func get_bite_damage_multiplier() -> float:
	var mult := get_damage_multiplier()
	if has_organ("organ_jaws"):
		# 补足至完整 +40% 撕咬增伤
		mult *= (1.40 / 1.20)
	return mult


func get_pulse_damage_multiplier() -> float:
	var mult := get_damage_multiplier()
	if String(traits.get("locomotion", "")) == "whip_tail":
		mult *= 1.25
	if subspecies == "luminous_eel":
		mult *= 1.18
	if current_stage == GameConfig.STAGE_PLANET and String(traits.get("civ", "")) == "war_forge":
		mult *= 1.25
	return mult


func get_pulse_max_cd(stage: int) -> float:
	var base := GameConfig.STAGE1_PULSE_CD
	match stage:
		GameConfig.STAGE_TRIBE:
			base = GameConfig.STAGE2_PULSE_CD
		GameConfig.STAGE_PLANET:
			base = GameConfig.STAGE3_PULSE_CD
		GameConfig.STAGE_COSMOS:
			base = GameConfig.STAGE4_NOVA_CD

	var mult := 1.0
	if metabolism == "mixotroph":
		mult *= 0.85
	if has_organ("organ_nerves"):
		mult *= 0.80
	if subspecies == "phantom_ray":
		mult *= 0.88
	if String(traits.get("locomotion", "")) == "ion_cilia":
		mult *= 0.85
	if String(traits.get("body", "")) == "ion_flagella":
		mult *= 0.90
	if stage >= GameConfig.STAGE_TRIBE and get_diet_type() == "omnivore":
		mult *= 0.90
	if stage == GameConfig.STAGE_COSMOS:
		mult *= float(core_buffs.get("cd_mult", 1.0))
	return maxf(0.85, base * mult)


func get_knockback_resist() -> float:
	var resist := 0.50 if String(traits.get("locomotion", "")) == "gel_fin" else 0.0
	if has_organ("organ_scales"):
		resist = maxf(resist, 0.70)
	return clampf(resist, 0.0, 0.90)


func get_damage_reduction() -> float:
	var red := 0.15 if String(traits.get("offense", "")) == "thorn_aura" else 0.0
	if has_organ("organ_scales"):
		red += 0.25
	if subspecies == "iron_nautilus":
		red += 0.12
	return clampf(red, 0.0, 0.75)


func get_hp_ratio() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(hp / max_hp, 0.0, 1.0)


func get_shield_ratio() -> float:
	if shield <= 0.0 or max_shield <= 0.0:
		return 0.0
	return clampf(shield / max_shield, 0.0, 1.0)


## 受到伤害；返回是否造成实际扣血（护盾完全抵消或无敌帧期间返回 false）
func take_damage(amount: float) -> bool:
	if amount <= 0.0 or invuln_timer > 0.0:
		return false

	var dmg := amount * (1.0 - get_damage_reduction())
	out_of_combat_timer = 0.0
	invuln_timer = GameConfig.STAGE1_INVULN_DURATION
	hit_flash = 0.22

	if shield > 0.0:
		var absorbed := minf(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
		if shield <= 0.01:
			shield = 0.0
			shield_timer = 0.0

	if dmg <= 0.0:
		return false

	var hp_before := hp
	hp = maxf(0.0, hp - dmg)
	return hp < hp_before


func heal(amount: float) -> void:
	if amount <= 0.0 or hp <= 0.0:
		return
	hp = minf(max_hp, hp + amount)


func grant_shield(amount: float, duration: float) -> void:
	if amount <= 0.0 or duration <= 0.0:
		return
	shield = maxf(shield, amount)
	max_shield = maxf(max_shield, shield)
	shield_timer = maxf(shield_timer, duration)


func tick_timers(dt: float, stage: int) -> void:
	anim_t += dt
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - dt)
	if pulse_cd > 0.0:
		pulse_cd = maxf(0.0, pulse_cd - dt)
	if pulse_flash > 0.0:
		pulse_flash = maxf(0.0, pulse_flash - dt * 2.8)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - dt * 4.5)
	if attack_cd > 0.0:
		attack_cd = maxf(0.0, attack_cd - dt)
	if stealth_exit_boost_timer > 0.0:
		stealth_exit_boost_timer = maxf(0.0, stealth_exit_boost_timer - dt)
	if nerve_dodge_cd > 0.0:
		nerve_dodge_cd = maxf(0.0, nerve_dodge_cd - dt)
	if jet_dash_timer > 0.0:
		jet_dash_timer = maxf(0.0, jet_dash_timer - dt)
	if poison_trail_cd > 0.0:
		poison_trail_cd = maxf(0.0, poison_trail_cd - dt)
	if electric_zap_cd > 0.0:
		electric_zap_cd = maxf(0.0, electric_zap_cd - dt)
	if shield_timer > 0.0:
		shield_timer = maxf(0.0, shield_timer - dt)
		if shield_timer <= 0.0:
			shield = 0.0

	out_of_combat_timer += dt
	if stage == GameConfig.STAGE_TIDEPOOL and out_of_combat_timer >= GameConfig.STAGE1_OOC_DELAY and hp > 0.0 and hp < max_hp:
		var regen_mult := 2.0 if has_organ("organ_streamline") else 1.0
		heal(GameConfig.STAGE1_OOC_REGEN * regen_mult * dt)

	if stage >= GameConfig.STAGE_TRIBE and get_diet_type() == "herbivore" and hp > 0.0 and hp < max_hp:
		heal(1.8 * dt)

	if subspecies == "solar_crystal" and hp > 0.0 and hp < max_hp:
		heal(2.0 * dt)


## 移动步进与边界约束（含 Stage 3 轨道巡航环带约束与涡流冲刺惯性）
func step_movement(dt: float, move_input: Vector2, arena_radius: float, stage_id: int) -> void:
	var spd := get_move_speed(stage_id)
	var desired_vel := Vector2.ZERO
	if move_input.length_squared() > 0.0025:
		var dir := move_input.limit_length(1.0)
		desired_vel = dir * spd
		var target_rot := dir.angle()
		rot = lerp_angle(rot, target_rot, clampf(dt * 12.0, 0.0, 1.0))

	if jet_dash_timer > 0.0 and stage_id == GameConfig.STAGE_TIDEPOOL:
		var dash_dir := move_input.normalized() if move_input.length_squared() > 0.04 else Vector2(cos(rot), sin(rot))
		vel = vel.lerp(dash_dir * 380.0, clampf(dt * 14.0, 0.0, 1.0))
	else:
		vel = vel.lerp(desired_vel, clampf(dt * 11.0, 0.0, 1.0))
	pos += vel * dt

	if stage_id == GameConfig.STAGE_PLANET:
		var dist := pos.length()
		var min_r := GameConfig.STAGE3_CRUISE_MIN_RADIUS - 6.0
		var max_r := GameConfig.STAGE3_CRUISE_MAX_RADIUS + 14.0
		if dist < 0.01:
			pos = Vector2(0.0, -190.0)
		elif dist < min_r:
			pos = pos / dist * min_r
		elif dist > max_r:
			pos = pos / dist * max_r
	else:
		var limit := maxf(40.0, arena_radius - radius - 4.0)
		var dist := pos.length()
		if dist > limit:
			pos = pos / dist * limit


## 创建进入本阶段前的安全快照（供 RETRY STAGE 完整保留先前特质、器官、亚种与亲和）
func capture_stage_snapshot() -> Dictionary:
	return {
		"traits": traits.duplicate(true),
		"affinity": affinity.duplicate(true),
		"picked_trait_ids": picked_trait_ids.duplicate(),
		"signature_bonus": signature_bonus,
		"ocean_tier": ocean_tier,
		"metabolism": metabolism,
		"organs": organs.duplicate(),
		"subspecies": subspecies,
		"discovered_subspecies": discovered_subspecies.duplicate(),
		"bio_energy": bio_energy,
		"repro_energy": repro_energy,
		"diet_balance": diet_balance,
	}


## 兼容旧方法名
func create_stage_snapshot() -> Dictionary:
	return capture_stage_snapshot()


func restore_stage_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	traits = (snap.get("traits", traits) as Dictionary).duplicate(true)
	if not traits.has("metabolism"):
		traits["metabolism"] = ""
	affinity = (snap.get("affinity", affinity) as Dictionary).duplicate(true)
	picked_trait_ids.clear()
	for tid in snap.get("picked_trait_ids", []):
		if tid is String:
			picked_trait_ids.append(tid as String)
	signature_bonus = bool(snap.get("signature_bonus", false))
	ocean_tier = int(snap.get("ocean_tier", 0))
	metabolism = String(snap.get("metabolism", String(traits.get("metabolism", ""))))
	organs.clear()
	for oid in snap.get("organs", []):
		if oid is String:
			organs.append(oid as String)
	subspecies = String(snap.get("subspecies", ""))
	discovered_subspecies.clear()
	for sid in snap.get("discovered_subspecies", []):
		if sid is String:
			discovered_subspecies.append(sid as String)
	bio_energy = float(snap.get("bio_energy", 0.0))
	repro_energy = float(snap.get("repro_energy", 0.0))
	diet_balance = clampf(float(snap.get("diet_balance", 0.0)), -100.0, 100.0)
	in_sunbeam = false
	in_kelp_stealth = false
	stealth_exit_boost_timer = 0.0
	nerve_dodge_cd = 0.0
	jet_dash_timer = 0.0
	poison_trail_cd = 0.0
	electric_zap_cd = 0.0
	last_rot = rot
	spin_accum = 0.0
	collected_cores.clear()
	core_buffs = {
		"dmg_mult": 1.0,
		"cd_mult": 1.0,
		"speed_mult": 1.0,
		"drone_count": 0,
		"max_hp_bonus": 0.0,
	}


func get_render_state(
	stage: int,
	followers: Array = [],
	drones: Array = [],
	planet_state: Dictionary = {},
	carried_energy: int = 0
) -> Dictionary:
	return {
		"stage": stage,
		"player_pos": pos,
		"player_rot": rot,
		"player_radius": radius,
		"player_hp_ratio": get_hp_ratio(),
		"player_shield_ratio": get_shield_ratio(),
		"traits": traits.duplicate(true),
		"affinity": affinity.duplicate(true),
		"ocean_tier": ocean_tier,
		"metabolism": metabolism,
		"organs": organs.duplicate(),
		"subspecies": subspecies,
		"in_kelp_stealth": in_kelp_stealth,
		"in_sunbeam": in_sunbeam,
		"bio_energy": bio_energy,
		"followers": followers,
		"drones": drones,
		"planet_state": planet_state,
		"anim_t": anim_t,
		"pulse_flash": pulse_flash,
		"invuln_flash": invuln_timer,
		"carried_energy": carried_energy,
	}


func _compute_max_hp(stage: int) -> float:
	var base := GameConfig.STAGE1_BASE_HP
	match stage:
		GameConfig.STAGE_TRIBE:
			base = GameConfig.STAGE2_BASE_HP
		GameConfig.STAGE_PLANET:
			base = 200.0
		GameConfig.STAGE_COSMOS:
			base = GameConfig.STAGE4_BASE_HP

	if metabolism == "autotroph":
		base += 35.0
	if has_organ("organ_scales"):
		base += 45.0
	match subspecies:
		"venom_coral":
			base += 20.0
		"solar_crystal":
			base += 15.0
		"iron_nautilus":
			base += 35.0
	if String(traits.get("locomotion", "")) == "gel_fin":
		base += 30.0
	if String(traits.get("body", "")) == "shell_carapace":
		base += 35.0
	if stage >= GameConfig.STAGE_TRIBE:
		match get_diet_type():
			"herbivore":
				base *= 1.12
			"omnivore":
				base *= 1.06
	if stage == GameConfig.STAGE_COSMOS:
		base += float(core_buffs.get("max_hp_bonus", 0.0))
		if signature_bonus:
			base *= (1.0 + GameConfig.SIGNATURE_BONUS_MULT)
	return round(base)
