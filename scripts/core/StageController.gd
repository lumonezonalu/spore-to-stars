class_name StageController
extends RefCounted

## 四阶段无缝进化核心玩法仿真控制器（纯逻辑，零场景树依赖，支持 Headless 直接步进测试）
## 严格对齐 docs/PRD.md 第 3、4、6.4 节与 [ART] 渲染契约。

signal evolution_requested(pick_id: String, choices: Array, signature_form: String)
signal mutation_requested(mutation_def: Dictionary)
signal stage_transition_started(from_stage: int, to_stage: int)
signal stage_entered(stage: int)
signal run_ended(victory: bool, summary: Dictionary)
signal vfx_event(event_type: String, payload: Dictionary)
signal sfx_event(sfx_name: String)

var player: PlayerOrganism = PlayerOrganism.new()
var current_stage: int = GameConfig.STAGE_TIDEPOOL
var phase: String = "title" # "title", "playing", "evolution_pick", "mutation_pick", "transitioning", "paused", "victory", "defeat"
var score: int = 0
var run_time: float = 0.0
var stage_time: float = 0.0
var anim_t: float = 0.0

# 转场与进化弹窗状态
var transition_timer: float = 0.0
var transition_from_stage: int = GameConfig.STAGE_TIDEPOOL
var transition_to_stage: int = GameConfig.STAGE_TIDEPOOL
var pending_pick_id: String = ""
var pending_choices: Array = []

# Stage 1 海洋生态进化 V3.0 状态
const STAGE1_PASSIVE_FOOD_KINDS: Array[String] = [
	"nutrient_green",
	"nutrient_gold",
	"nutrient_spiral",
	"nutrient_star",
	"nutrient_coral",
	"nutrient_crystal",
	"meat_chunk",
]
const STAGE1_PLANT_MINERAL_KINDS: Array[String] = [
	"nutrient_green",
	"nutrient_gold",
	"nutrient_spiral",
	"nutrient_star",
	"nutrient_coral",
	"nutrient_crystal",
]
const STAGE1_MEAT_BURST_COUNTS: Dictionary = {
	"plankton_diatom": 2,
	"microbe_small": 3,
	"sting_jelly": 4,
	"microbe_predator": 5,
	"reef_stalker": 6,
	"ocean_kin": 4,
	"rival_dart": 4,
	"rival_venom": 5,
	"abyssal_leviathan": 9,
}
const ACTIVE_SKILL_MAX_CDS: Dictionary = {
	"poison": 4.2,
	"electric": 5.0,
	"jet": 3.6,
	"dart": 3.4,
}

var dna: float = 0.0
var ocean_tier: int = 0
var buddies: Array = []
var brood_allies: Array = []
var active_quests: Array = []
var ocean_boss_entity: StageEntity = null
var ocean_boss_defeated: bool = false
var landfall_ready: bool = false
var pending_mutation: Dictionary = {}
var ocean_event_label: String = ""
var ocean_event_timer: float = 0.0
var feeding_beams: Array[Dictionary] = []
var active_skill_cds: Dictionary = {"poison": 0.0, "electric": 0.0, "jet": 0.0, "dart": 0.0}
var _kin_respawn_timers: Array[float] = []

# Stage 2 状态
var obelisk_energy: float = 0.0
var carried_energy: int = 0
var followers: Array = []

# Stage 3 状态
var planet_hp: float = GameConfig.STAGE3_BASE_PLANET_HP
var planet_max_hp: float = GameConfig.STAGE3_BASE_PLANET_HP
var planet_energy: float = GameConfig.STAGE3_INITIAL_ENERGY
var ark_progress: float = 0.0
var planet_slots: Array = [] # 6 个槽位: { "index", "angle", "pos", "type", "level", "cd" }
var selected_slot: int = -1
var stage3_end_planet_hp_ratio: float = 1.0

# Stage 4 状态
var alien_worlds: Array = []
var harvested_cores: int = 0
var boss_entity: StageEntity = null

# 通用动态对象
var entities: Array[StageEntity] = []
var projectiles: Array = []

# 结算信息
var defeat_reason: String = ""
var last_summary: Dictionary = {}

# 内部计时与辅助状态
var _next_entity_id: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stage_entry_snapshot: Dictionary = {}
var _stage_entry_score: int = 0

var _s1_mid_done: bool = false
var _s1_metabolism_done: bool = false
var _s1_organ1_done: bool = false
var _s1_organ2_done: bool = false
var _s1_organ3_done: bool = false
var _s1_end_done: bool = false
var _s2_mid_done: bool = false
var _s2_end_done: bool = false
var _s3_end_done: bool = false

var _next_ocean_event_cd: float = 22.0
var _next_ocean_event_is_vent: bool = false
var _kin_stay_timer: float = 0.0
var _nearby_kin_id: int = -1
var _nearby_kin_name: String = ""
var _next_quest_seq: int = 1
var _next_ally_seq: int = 1
var _pack_hunt_target: Dictionary = {}
var _leviathan_dash_cd: float = 5.5
var _leviathan_orb_cd: float = 4.0
var _poison_immune_text_cd: float = 0.0

var _spawn_timers: Dictionary = {}
var _deposit_accum: float = 0.0
var _deposit_vfx_timer: float = 0.0
var _obelisk_beam_active: bool = false
var _thorn_aura_timer: float = 0.0
var _prism_beam_timer: float = 0.0
var _drone_positions: Array = []
var _drone_fire_cd: float = 0.0
var _boss_orb_cd: float = 2.6
var _boss_dash_cd: float = 6.2
var _boss_summon_cd: float = 9.0
var _boss_orb_parity: int = 0


func _init() -> void:
	_rng.seed = 20260401
	_init_planet_slots()


# ==============================================================================
# 公共生命周期控制接口（PRD 6.4）
# ==============================================================================

func start_new_run() -> void:
	_rng.randomize()
	player.reset_for_new_run()
	score = 0
	run_time = 0.0
	stage_time = 0.0
	anim_t = 0.0
	transition_timer = 0.0
	transition_from_stage = GameConfig.STAGE_TIDEPOOL
	transition_to_stage = GameConfig.STAGE_TIDEPOOL
	dna = 0.0
	ocean_tier = 0
	buddies.clear()
	brood_allies.clear()
	active_quests.clear()
	ocean_boss_entity = null
	ocean_boss_defeated = false
	landfall_ready = false
	pending_mutation = {}
	ocean_event_label = ""
	ocean_event_timer = 0.0
	feeding_beams.clear()
	active_skill_cds = {"poison": 0.0, "electric": 0.0, "jet": 0.0, "dart": 0.0}
	_kin_respawn_timers.clear()
	_next_ocean_event_cd = 22.0
	_next_ocean_event_is_vent = false
	_kin_stay_timer = 0.0
	_nearby_kin_id = -1
	_nearby_kin_name = ""
	_next_quest_seq = 1
	_next_ally_seq = 1
	_pack_hunt_target = {}
	obelisk_energy = 0.0
	carried_energy = 0
	followers.clear()
	planet_hp = GameConfig.STAGE3_BASE_PLANET_HP
	planet_max_hp = GameConfig.STAGE3_BASE_PLANET_HP
	planet_energy = GameConfig.STAGE3_INITIAL_ENERGY
	ark_progress = 0.0
	_init_planet_slots()
	selected_slot = -1
	stage3_end_planet_hp_ratio = 1.0
	alien_worlds.clear()
	harvested_cores = 0
	boss_entity = null
	_s1_mid_done = false
	_s1_metabolism_done = false
	_s1_organ1_done = false
	_s1_organ2_done = false
	_s1_organ3_done = false
	_s1_end_done = false
	_s2_mid_done = false
	_s2_end_done = false
	_s3_end_done = false
	defeat_reason = ""
	last_summary = {}
	pending_pick_id = ""
	pending_choices = []
	_enter_stage(GameConfig.STAGE_TIDEPOOL)


func retry_current_stage() -> void:
	if not _stage_entry_snapshot.is_empty():
		player.restore_stage_snapshot(_stage_entry_snapshot)
	score = _stage_entry_score
	defeat_reason = ""
	last_summary = {}
	pending_pick_id = ""
	pending_choices = []
	pending_mutation = {}
	_enter_stage(current_stage)


func step(dt: float, move_input: Vector2, pulse_triggered: bool) -> void:
	if dt <= 0.0:
		return
	var clamped_dt := minf(dt, 0.05)

	if phase == "paused" or phase == "title" or phase == "victory" or phase == "defeat":
		return

	anim_t += clamped_dt

	if phase == "evolution_pick" or phase == "mutation_pick":
		return

	if phase == "transitioning":
		transition_timer += clamped_dt
		if transition_timer >= GameConfig.STAGE_TRANSITION_DURATION:
			transition_timer = GameConfig.STAGE_TRANSITION_DURATION
			_enter_stage(transition_to_stage)
		return

	if phase != "playing":
		return

	run_time += clamped_dt
	stage_time += clamped_dt
	player.tick_timers(clamped_dt, current_stage)
	player.step_movement(clamped_dt, move_input, GameConfig.get_arena_radius(current_stage), current_stage)

	if pulse_triggered:
		_try_trigger_pulse()

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			_step_stage1(clamped_dt)
		GameConfig.STAGE_TRIBE:
			_step_stage2(clamped_dt)
		GameConfig.STAGE_PLANET:
			_step_stage3(clamped_dt)
		GameConfig.STAGE_COSMOS:
			_step_stage4(clamped_dt)


func select_evolution(choice_id: String) -> bool:
	if phase != "evolution_pick" or pending_pick_id.is_empty():
		return false

	var chosen: Dictionary = {}
	for item in pending_choices:
		if item is Dictionary and String((item as Dictionary).get("id", "")) == choice_id:
			chosen = item as Dictionary
			break
	if chosen.is_empty():
		return false

	player.apply_evolution_choice(chosen)
	sfx_event.emit("evolve")
	var accent_col := ArtPalette.get_affinity_color(String(chosen.get("affinity", "apex")))
	vfx_event.emit("evolution_fanfare", {"pos": player.pos, "color": accent_col})
	vfx_event.emit("float_text", {
		"pos": player.pos + Vector2(0.0, -34.0),
		"text": "进化：%s" % String(chosen.get("name", "新基因")),
		"color": ArtPalette.GOLD,
	})

	var finished_pick := pending_pick_id
	pending_pick_id = ""
	pending_choices = []

	if finished_pick == "s1_end":
		_start_stage_transition(GameConfig.STAGE_TIDEPOOL, GameConfig.STAGE_TRIBE)
	elif finished_pick == "s2_end":
		_start_stage_transition(GameConfig.STAGE_TRIBE, GameConfig.STAGE_PLANET)
	elif finished_pick == "s3_end":
		_start_stage_transition(GameConfig.STAGE_PLANET, GameConfig.STAGE_COSMOS)
	else:
		phase = "playing"
	return true


# ==============================================================================
# Stage 1 海洋生态进化 V2.0 交互接口（繁衍突变 / 同类声呐通信 / 任务确认 / 登岸）
# ==============================================================================

func trigger_reproduction() -> bool:
	if current_stage != GameConfig.STAGE_TIDEPOOL or phase != "playing":
		return false
	if player.repro_energy < 100.0:
		return false

	player.repro_energy = 0.0
	pending_mutation = GameConfig.get_random_subspecies(_rng, player.subspecies)
	if pending_mutation.is_empty():
		return false
	phase = "mutation_pick"
	sfx_event.emit("mutate")
	mutation_requested.emit(pending_mutation.duplicate(true))
	return true


func resolve_mutation(mode: String) -> bool:
	if phase != "mutation_pick" or pending_mutation.is_empty():
		return false

	var sub_id := String(pending_mutation.get("id", ""))
	var sub_name := String(pending_mutation.get("name", "神秘亚种"))
	var sub_col := ArtPalette.get_subspecies_color(sub_id)

	if mode == "inherit":
		player.apply_subspecies(sub_id, true)
		sfx_event.emit("evolve")
		vfx_event.emit("evolution_fanfare", {"pos": player.pos, "color": sub_col})
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -34.0),
			"text": "进化亚种：%s" % sub_name,
			"color": ArtPalette.GOLD,
		})
	elif mode == "offspring":
		player.apply_subspecies(sub_id, false)
		var back_dir := -Vector2(cos(player.rot), sin(player.rot))
		var ally := {
			"id": _next_ally_seq,
			"subspecies": sub_id,
			"pos": player.pos + back_dir * (player.radius + 16.0),
			"rot": player.rot,
			"radius": 10.5,
			"alive": true,
			"atk_cd": 0.0,
		}
		_next_ally_seq += 1
		if brood_allies.size() >= 2:
			brood_allies.remove_at(0)
		brood_allies.append(ally)
		sfx_event.emit("dna_chime")
		vfx_event.emit("burst", {"pos": ally["pos"], "color": sub_col, "count": 14, "radius": 34.0})
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -34.0),
			"text": "孵化护卫幼体：%s" % sub_name,
			"color": sub_col,
		})
	else:
		return false

	pending_mutation = {}
	phase = "playing"
	return true


func communicate_with_nearest_kin() -> bool:
	if current_stage != GameConfig.STAGE_TIDEPOOL or phase != "playing":
		return false
	if active_quests.size() >= 3:
		return false

	var nearest_kin: StageEntity = null
	var best_dist := 999999.0
	for ent in entities:
		if ent is StageEntity:
			var e := ent as StageEntity
			if e.alive and e.kind == "ocean_kin" and e.kin_state == "available":
				var d := player.pos.distance_to(e.pos)
				if d < best_dist:
					best_dist = d
					nearest_kin = e

	if nearest_kin == null:
		return false

	var used_types: Array[String] = []
	for q in active_quests:
		if q is Dictionary:
			used_types.append(String((q as Dictionary).get("type", "")))

	var candidates: Array[Dictionary] = []
	for tmpl in GameConfig.STAGE1_QUEST_POOL:
		if tmpl is Dictionary:
			var t_str := String((tmpl as Dictionary).get("type", ""))
			if not used_types.has(t_str):
				candidates.append(tmpl as Dictionary)
	if candidates.is_empty():
		for tmpl in GameConfig.STAGE1_QUEST_POOL:
			if tmpl is Dictionary:
				candidates.append(tmpl as Dictionary)

	var picked: Dictionary = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var qid := "quest_%d" % _next_quest_seq
	_next_quest_seq += 1
	var quest := {
		"id": qid,
		"kin_id": nearest_kin.id,
		"kin_name": nearest_kin.entity_name,
		"type": String(picked.get("type", "collect_algae")),
		"title": String(picked.get("title", "采集浮游营养")),
		"progress": 0.0,
		"target": float(picked.get("target", 5.0)),
		"status": "active",
	}
	active_quests.append(quest)
	nearest_kin.kin_state = "quest_given"
	nearest_kin.quest_id = qid
	_kin_stay_timer = 0.0

	sfx_event.emit("sonar")
	vfx_event.emit("sonar_notify", {
		"pos": player.pos,
		"target_pos": nearest_kin.pos,
		"color": ArtPalette.S1_SONAR_CYAN,
	})
	vfx_event.emit("float_text", {
		"pos": player.pos + Vector2(0.0, -32.0),
		"text": "收到同类委托！",
		"color": ArtPalette.S1_SONAR_CYAN,
	})
	return true


func confirm_quest(quest_id: String) -> bool:
	if current_stage != GameConfig.STAGE_TIDEPOOL or phase != "playing":
		return false

	var found_idx := -1
	var quest: Dictionary = {}
	for i in range(active_quests.size()):
		var q: Dictionary = active_quests[i]
		if String(q.get("id", "")) == quest_id and String(q.get("status", "")) == "completed":
			found_idx = i
			quest = q
			break
	if found_idx == -1:
		return false

	quest["status"] = "claimed"
	active_quests.remove_at(found_idx)

	var kin_id := int(quest.get("kin_id", -1))
	var kin_name := String(quest.get("kin_name", "海洋伙伴"))
	var kin_pos := player.pos + Vector2(180.0, 0.0)
	var kin_idx := -1
	for j in range(entities.size()):
		var e := entities[j]
		if e.alive and e.kind == "ocean_kin" and e.id == kin_id:
			kin_pos = e.pos
			kin_idx = j
			break
	if kin_idx >= 0:
		entities[kin_idx].alive = false
		entities.remove_at(kin_idx)

	dna += 12.0
	score += 65
	sfx_event.emit("sonar")
	vfx_event.emit("sonar_notify", {
		"pos": player.pos,
		"target_pos": kin_pos,
		"color": ArtPalette.S1_SONAR_GOLD,
	})
	vfx_event.emit("float_text", {
		"pos": player.pos + Vector2(0.0, -34.0),
		"text": "已通知伙伴，正赶来入列！",
		"color": ArtPalette.S1_SONAR_GOLD,
	})

	if buddies.size() < 3:
		var palette := [ArtPalette.S1_KIN, Color("#4EEB9C"), Color("#70A1FF")]
		var bcol: Color = palette[buddies.size() % palette.size()]
		buddies.append({
			"id": kin_id if kin_id > 0 else _next_ally_seq,
			"name": kin_name,
			"pos": kin_pos,
			"rot": (player.pos - kin_pos).angle(),
			"radius": 14.5,
			"hp": 95.0,
			"max_hp": 95.0,
			"hp_ratio": 1.0,
			"alive": true,
			"color": bcol,
			"atk_cd": 0.0,
			"flanking": false,
			"target_pos": Vector2.ZERO,
			"en_route": true,
		})
		_next_ally_seq += 1

	if ocean_boss_entity != null and ocean_boss_entity.alive:
		ocean_boss_entity.shield_ratio = GameConfig.get_leviathan_shield_ratio(buddies.size())
		if buddies.size() >= 3:
			vfx_event.emit("float_text", {
				"pos": ocean_boss_entity.pos + Vector2(0.0, -56.0),
				"text": "合围破盾！深海护盾已归零！",
				"color": ArtPalette.GOLD,
			})
	return true


func trigger_landfall() -> bool:
	if current_stage != GameConfig.STAGE_TIDEPOOL or phase != "playing":
		return false
	if not landfall_ready or _s1_end_done:
		return false
	_s1_end_done = true
	_request_evolution("s1_end")
	return true


func trigger_active_skill(skill_id: String) -> bool:
	if current_stage != GameConfig.STAGE_TIDEPOOL or phase != "playing":
		return false
	if not ACTIVE_SKILL_MAX_CDS.has(skill_id):
		return false
	if float(active_skill_cds.get(skill_id, 0.0)) > 0.0:
		return false

	match skill_id:
		"poison":
			if not player.has_organ("organ_poison"):
				return false
			active_skill_cds["poison"] = float(ACTIVE_SKILL_MAX_CDS["poison"])
			_spawn_poison_cloud(player.pos, 62.0, 4.2, 16.0)
			var p_col := Color("#2ED573")
			sfx_event.emit("pulse")
			vfx_event.emit("ring", {"pos": player.pos, "color": p_col, "max_radius": 84.0, "duration": 0.34})
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -34.0),
				"text": "毒云爆裂！",
				"color": p_col,
			})
			for target in entities:
				if not target.alive:
					continue
				if not (target.kind in ["microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
					continue
				if target.pos.distance_to(player.pos) <= 72.0 + target.radius:
					var epic_mult := 1.4 if (target.kind == "reef_stalker" or target.kind == "abyssal_leviathan") else 1.0
					target.apply_damage(14.0 * epic_mult)
					target.slow_timer = maxf(target.slow_timer, 1.8)
					_check_kin_rescue_bonus(target)
					if not target.alive:
						_handle_stage1_enemy_killed(target)
						if phase != "playing":
							return true
			return true

		"electric":
			if not player.has_organ("organ_electric"):
				return false
			active_skill_cds["electric"] = float(ACTIVE_SKILL_MAX_CDS["electric"])
			var e_col := Color("#26E8FF")
			sfx_event.emit("pulse")
			vfx_event.emit("ring", {"pos": player.pos, "color": e_col, "max_radius": 165.0, "duration": 0.34})
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -34.0),
				"text": "高压电击！",
				"color": e_col,
			})
			var targets: Array[StageEntity] = []
			for ent in entities:
				if not ent.alive:
					continue
				if not (ent.kind in ["microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
					continue
				if player.pos.distance_to(ent.pos) <= 165.0 + ent.radius:
					targets.append(ent)
			for target in targets:
				if not target.alive:
					continue
				var epic_mult := 1.4 if (target.kind == "reef_stalker" or target.kind == "abyssal_leviathan") else 1.0
				if target.kind == "abyssal_leviathan":
					target.shield_ratio = maxf(0.0, target.shield_ratio - 0.15)
				target.apply_damage(34.0 * epic_mult)
				target.stun_timer = maxf(target.stun_timer, 1.3)
				vfx_event.emit("beam", {"from": player.pos, "to": target.pos, "color": e_col, "width": 5.0, "duration": 0.26})
				_check_kin_rescue_bonus(target)
				if not target.alive:
					_handle_stage1_enemy_killed(target)
					if phase != "playing":
						return true
			return true

		"jet":
			if not player.has_organ("organ_jets"):
				return false
			active_skill_cds["jet"] = float(ACTIVE_SKILL_MAX_CDS["jet"])
			player.jet_dash_timer = 0.34
			var dash_dir := Vector2(cos(player.rot), sin(player.rot))
			player.vel = dash_dir * 420.0
			var sh := 28.0 + (12.0 if player.subspecies == "iron_nautilus" else 0.0)
			player.grant_shield(sh, 3.2)
			sfx_event.emit("dash")
			vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.S1_CURRENT_FLOW, "max_radius": 72.0, "duration": 0.26})
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -34.0),
				"text": "涡流突刺 +%d护盾" % int(round(sh)),
				"color": ArtPalette.S1_CURRENT_FLOW,
			})
			return true

		"dart":
			if not player.has_organ("organ_dart"):
				return false
			active_skill_cds["dart"] = float(ACTIVE_SKILL_MAX_CDS["dart"])
			var nearest_enemy := _find_nearest_enemy(
				player.pos,
				360.0,
				["microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan", "sting_jelly", "microbe_small", "plankton_diatom"]
			)
			var base_ang := player.rot
			if nearest_enemy != null:
				base_ang = (nearest_enemy.pos - player.pos).angle()
			var d_col := Color("#FFB347")
			var spread: Array[float] = [-0.18, 0.0, 0.18]
			for offset_rad in spread:
				var ang := base_ang + offset_rad
				var dir := Vector2(cos(ang), sin(ang))
				projectiles.append({
					"pos": player.pos + dir * (player.radius + 8.0),
					"vel": dir * 360.0,
					"speed": 360.0,
					"radius": 5.5,
					"color": d_col,
					"friendly": true,
					"owner": "player",
					"kind": "player_dart",
					"dmg": 22.0,
					"life": 1.2,
					"pierce": false,
					"homing": false,
					"hit_ids": [],
					"slow_timer": 0.0,
				})
			sfx_event.emit("pulse")
			vfx_event.emit("ring", {"pos": player.pos, "color": d_col, "max_radius": 68.0, "duration": 0.22})
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -34.0),
				"text": "刺镖齐射！",
				"color": d_col,
			})
			return true

	return false


# ==============================================================================
# Stage 3 星球轨道槽位交互接口（PRD 6.4）
# ==============================================================================

func select_planet_slot(slot_index: int) -> void:
	if current_stage != GameConfig.STAGE_PLANET:
		selected_slot = -1
		return
	if slot_index < 0 or slot_index >= planet_slots.size():
		selected_slot = -1
		return
	selected_slot = slot_index


func get_slot_at_world_pos(world_pos: Vector2) -> int:
	if current_stage != GameConfig.STAGE_PLANET:
		return -1
	var best_idx := -1
	var best_dist := GameConfig.STAGE3_SLOT_HIT_RADIUS + 4.0
	for i in range(planet_slots.size()):
		var slot: Dictionary = planet_slots[i]
		var d := world_pos.distance_to(slot["pos"] as Vector2)
		if d <= best_dist:
			best_dist = d
			best_idx = i
	return best_idx


func try_build_on_slot(slot_index: int, building_type: String) -> bool:
	if current_stage != GameConfig.STAGE_PLANET or phase != "playing":
		return false
	if slot_index < 0 or slot_index >= planet_slots.size():
		return false
	var bdef := GameConfig.get_building_def(building_type)
	if bdef.is_empty():
		return false

	var slot: Dictionary = planet_slots[slot_index]
	if not String(slot.get("type", "")).is_empty():
		return false

	var cost := GameConfig.get_building_cost(building_type, 1, _has_arcane_spire())
	if planet_energy < float(cost):
		sfx_event.emit("error")
		return false

	planet_energy -= float(cost)
	slot["type"] = building_type
	slot["level"] = 1
	slot["cd"] = 0.0
	planet_slots[slot_index] = slot
	selected_slot = slot_index

	sfx_event.emit("build")
	vfx_event.emit("burst", {"pos": slot["pos"], "color": ArtPalette.GOLD, "count": 12, "radius": 34.0})
	vfx_event.emit("float_text", {
		"pos": (slot["pos"] as Vector2) + Vector2(0.0, -24.0),
		"text": "建造：%s" % String(bdef.get("short_label", "设施")),
		"color": ArtPalette.GOLD,
	})
	return true


func try_upgrade_slot(slot_index: int) -> bool:
	if current_stage != GameConfig.STAGE_PLANET or phase != "playing":
		return false
	if slot_index < 0 or slot_index >= planet_slots.size():
		return false

	var slot: Dictionary = planet_slots[slot_index]
	var btype := String(slot.get("type", ""))
	var lvl := int(slot.get("level", 0))
	if btype.is_empty() or lvl != 1:
		return false

	var cost := GameConfig.get_building_cost(btype, 2, _has_arcane_spire())
	if planet_energy < float(cost):
		sfx_event.emit("error")
		return false

	planet_energy -= float(cost)
	slot["level"] = 2
	planet_slots[slot_index] = slot

	sfx_event.emit("build")
	vfx_event.emit("burst", {"pos": slot["pos"], "color": ArtPalette.GOLD, "count": 16, "radius": 42.0})
	vfx_event.emit("ring", {"pos": slot["pos"], "color": ArtPalette.GOLD, "max_radius": 52.0, "duration": 0.30})
	vfx_event.emit("float_text", {
		"pos": (slot["pos"] as Vector2) + Vector2(0.0, -24.0),
		"text": "Lv.2 升级完成！",
		"color": ArtPalette.GOLD,
	})
	return true


func try_sell_slot(slot_index: int) -> bool:
	if current_stage != GameConfig.STAGE_PLANET or phase != "playing":
		return false
	if slot_index < 0 or slot_index >= planet_slots.size():
		return false

	var slot: Dictionary = planet_slots[slot_index]
	var btype := String(slot.get("type", ""))
	var lvl := int(slot.get("level", 0))
	if btype.is_empty() or lvl <= 0:
		return false

	var refund := GameConfig.get_dismantle_refund(btype, lvl, _has_arcane_spire())
	planet_energy += float(refund)
	slot["type"] = ""
	slot["level"] = 0
	slot["cd"] = 0.0
	planet_slots[slot_index] = slot

	sfx_event.emit("pickup")
	vfx_event.emit("burst", {"pos": slot["pos"], "color": ArtPalette.QUANTUM_PRIMARY, "count": 10, "radius": 28.0})
	vfx_event.emit("float_text", {
		"pos": (slot["pos"] as Vector2) + Vector2(0.0, -22.0),
		"text": "+%d 能源" % refund,
		"color": ArtPalette.QUANTUM_PRIMARY,
	})
	return true


# ==============================================================================
# 阶段初始化与转场
# ==============================================================================

func _start_stage_transition(from_s: int, to_s: int) -> void:
	phase = "transitioning"
	transition_from_stage = from_s
	transition_to_stage = to_s
	transition_timer = 0.0
	sfx_event.emit("stage_zoom")
	vfx_event.emit("warp_streaks", {"pos": player.pos, "color": ArtPalette.QUANTUM_PRIMARY})
	stage_transition_started.emit(from_s, to_s)


func _enter_stage(stage: int) -> void:
	current_stage = clampi(stage, GameConfig.STAGE_TIDEPOOL, GameConfig.STAGE_COSMOS)
	phase = "playing"
	stage_time = 0.0
	entities.clear()
	projectiles.clear()
	feeding_beams.clear()
	_spawn_timers.clear()
	selected_slot = -1
	_obelisk_beam_active = false
	_deposit_accum = 0.0
	_deposit_vfx_timer = 0.0
	_thorn_aura_timer = 0.0
	_prism_beam_timer = 0.0
	_drone_positions.clear()
	_drone_fire_cd = 0.0
	boss_entity = null

	_stage_entry_snapshot = player.capture_stage_snapshot()
	_stage_entry_score = score
	player.configure_for_stage(current_stage)

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			_setup_stage1()
		GameConfig.STAGE_TRIBE:
			_setup_stage2()
		GameConfig.STAGE_PLANET:
			_setup_stage3()
		GameConfig.STAGE_COSMOS:
			_setup_stage4()

	stage_entered.emit(current_stage)


func _setup_stage1() -> void:
	dna = 0.0
	ocean_tier = 0
	player.ocean_tier = 0
	buddies.clear()
	brood_allies.clear()
	active_quests.clear()
	ocean_boss_entity = null
	ocean_boss_defeated = false
	landfall_ready = false
	pending_mutation = {}
	ocean_event_label = ""
	ocean_event_timer = 0.0
	feeding_beams.clear()
	active_skill_cds = {"poison": 0.0, "electric": 0.0, "jet": 0.0, "dart": 0.0}
	_kin_respawn_timers.clear()
	_next_ocean_event_cd = 22.0
	_next_ocean_event_is_vent = false
	_kin_stay_timer = 0.0
	_nearby_kin_id = -1
	_nearby_kin_name = ""
	_next_quest_seq = 1
	_next_ally_seq = 1
	_pack_hunt_target = {}
	_leviathan_dash_cd = 5.5
	_leviathan_orb_cd = 4.0
	_poison_immune_text_cd = 0.0

	_s1_mid_done = false
	_s1_metabolism_done = false
	_s1_organ1_done = false
	_s1_organ2_done = false
	_s1_organ3_done = false
	_s1_end_done = false

	_spawn_timers = {
		"nutrient_green": 0.4,
		"nutrient_gold": 3.5,
		"nutrient_spiral": 1.6,
		"nutrient_star": 2.2,
		"nutrient_coral": 2.8,
		"nutrient_crystal": 3.4,
		"plankton_diatom": 2.0,
		"microbe_small": 2.4,
		"sting_jelly": 4.8,
		"microbe_predator": 6.0,
		"reef_stalker": 9.0,
		"rival_dart": 9.0,
		"rival_venom": 11.0,
	}

	# 开局在玩家透明细胞 (0,0) 周围 65..175px 生成丰富的奇异营养环簇
	var ring_kinds: Array[String] = [
		"nutrient_green",
		"nutrient_spiral",
		"nutrient_star",
		"nutrient_coral",
		"nutrient_crystal",
		"nutrient_gold",
		"nutrient_spiral",
		"nutrient_green",
	]
	for r_idx in range(ring_kinds.size()):
		var ang := TAU * float(r_idx) / float(ring_kinds.size()) + _rng.randf_range(-0.18, 0.18)
		var dist := _rng.randf_range(68.0, 168.0)
		var npos := _resolve_stage1_rock_collision(Vector2(cos(ang), sin(ang)) * dist, 18.0)
		_spawn_stage1_entity_at(ring_kinds[r_idx], npos)

	for _i in range(20):
		_spawn_stage1_entity("nutrient_green", 85.0)
	for _i in range(3):
		_spawn_stage1_entity("nutrient_gold", 150.0)
	for _i in range(5):
		_spawn_stage1_entity("nutrient_spiral", 120.0)
	for _i in range(4):
		_spawn_stage1_entity("nutrient_star", 130.0)
	for _i in range(3):
		_spawn_stage1_entity("nutrient_coral", 140.0)
	for _i in range(3):
		_spawn_stage1_entity("nutrient_crystal", 145.0)
	for _i in range(6):
		_spawn_stage1_entity("plankton_diatom", 95.0)
	for _i in range(5):
		_spawn_stage1_entity("microbe_small", 145.0)
	for _i in range(3):
		_spawn_stage1_entity("sting_jelly", 220.0)
	for _i in range(3):
		_spawn_stage1_entity("microbe_predator", 270.0)
	for _i in range(2):
		_spawn_stage1_entity("reef_stalker", 400.0)
	_spawn_stage1_entity("rival_dart", 220.0)
	_spawn_stage1_entity("rival_venom", 280.0)

	# 4 只友好海域同类分布在不同象限，便于探索与结交
	var kin_anchors := [
		{"pos": Vector2(-200.0, -130.0), "name": "蓝汐"},
		{"pos": Vector2(245.0, -175.0), "name": "星澜"},
		{"pos": Vector2(-235.0, 240.0), "name": "珊瑚仔"},
		{"pos": Vector2(280.0, 205.0), "name": "潮汐灵"},
	]
	var kcfg: Dictionary = GameConfig.STAGE1_ENTITIES["ocean_kin"]
	for ka in kin_anchors:
		var jitter := Vector2(_rng.randf_range(-35.0, 35.0), _rng.randf_range(-35.0, 35.0))
		var kpos: Vector2 = _resolve_stage1_rock_collision((ka["pos"] as Vector2) + jitter, float(kcfg["radius"]) + 4.0)
		var kin := _make_entity("ocean_kin", kpos, float(kcfg["radius"]), float(kcfg["hp"]))
		kin.speed = float(kcfg["speed"])
		kin.tier = 1
		kin.entity_name = String(ka["name"])
		kin.kin_state = "available"
		kin.rot = _rng.randf_range(0.0, TAU)
		entities.append(kin)


func _setup_stage2() -> void:
	obelisk_energy = 0.0
	carried_energy = 0
	_s2_mid_done = false
	_s2_end_done = false
	_spawn_timers = {
		"energy_crystal": 1.2,
		"tribal_beast": 3.2,
	}
	followers.clear()
	for i in range(GameConfig.STAGE2_FOLLOWER_COUNT):
		var ang := deg_to_rad(135.0 + float(i) * 45.0)
		var fpos := player.pos + Vector2(cos(ang), sin(ang)) * 42.0
		var fname := "部落伙伴 %d" % (i + 1)
		var fcol: Color = ArtPalette.TITAN_PRIMARY
		if i < buddies.size() and buddies[i] is Dictionary:
			var bd: Dictionary = buddies[i]
			fname = String(bd.get("name", fname))
			if bd.has("color") and bd["color"] is Color:
				fcol = bd["color"] as Color
		followers.append({
			"pos": fpos,
			"rot": player.rot,
			"hp": GameConfig.STAGE2_FOLLOWER_HP,
			"max_hp": GameConfig.STAGE2_FOLLOWER_HP,
			"hp_ratio": 1.0,
			"alive": true,
			"respawn_timer": 0.0,
			"atk_cd": 0.0,
			"slot_idx": i,
			"name": fname,
			"color": fcol,
		})
	for _i in range(10):
		_spawn_stage2_entity("energy_crystal", 150.0)
	for _i in range(3):
		_spawn_stage2_entity("tribal_beast", 230.0)


func _setup_stage3() -> void:
	var has_bio := (String(player.traits.get("civ", "")) == "bio_dome")
	planet_max_hp = GameConfig.STAGE3_BASE_PLANET_HP + (40.0 if has_bio else 0.0)
	planet_hp = planet_max_hp
	planet_energy = GameConfig.STAGE3_INITIAL_ENERGY
	ark_progress = 0.0
	_s3_end_done = false
	_init_planet_slots()
	selected_slot = -1
	_spawn_timers = {
		"meteor": 2.2,
		"star_shard": GameConfig.STAGE3_SHARD_START_TIME,
	}


func _setup_stage4() -> void:
	harvested_cores = 0
	alien_worlds.clear()
	for cfg in GameConfig.get_alien_worlds_config():
		alien_worlds.append({
			"id": String(cfg.get("id", "")),
			"name": String(cfg.get("name", "WORLD")),
			"pos": cfg.get("pos", Vector2.ZERO),
			"color_key": String(cfg.get("color_key", "gold")),
			"buff_label": String(cfg.get("buff_label", "")),
			"desc": String(cfg.get("desc", "")),
			"harvested": false,
			"progress": 0.0,
			"cfg": cfg,
		})

	var bcfg := GameConfig.STAGE4_BOSS
	boss_entity = _make_entity("void_dreadnought", Vector2(0.0, -35.0), float(bcfg["radius"]), float(bcfg["max_hp"]))
	boss_entity.speed = float(bcfg["speed"])
	boss_entity.contact_dmg = float(bcfg["dash_dmg"])
	boss_entity.score_value = int(bcfg["boss_score"])
	boss_entity.shield_ratio = GameConfig.get_boss_shield_ratio(0)
	boss_entity.state = "idle"
	boss_entity.state_timer = 0.0
	entities.append(boss_entity)

	_boss_orb_cd = 2.4
	_boss_dash_cd = 5.8
	_boss_summon_cd = 8.0
	_boss_orb_parity = 0


func _init_planet_slots() -> void:
	planet_slots.clear()
	var angles := GameConfig.get_planet_slot_angles()
	for i in range(GameConfig.STAGE3_SLOT_COUNT):
		planet_slots.append({
			"index": i,
			"angle": angles[i],
			"pos": GameConfig.get_planet_slot_pos(i),
			"type": "",
			"level": 0,
			"cd": 0.0,
		})


# ==============================================================================
# Stage 1: OCEANIC EVOLUTION 2.0（深海生态进化史诗）
# ==============================================================================

func _step_stage1(dt: float) -> void:
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TIDEPOOL)

	# 0. 推进主动技能冷却、进食能量光束生命周期与同类补位倒计时
	for sk in ["poison", "electric", "jet", "dart"]:
		if float(active_skill_cds.get(sk, 0.0)) > 0.0:
			active_skill_cds[sk] = maxf(0.0, float(active_skill_cds[sk]) - dt)
	for b_idx in range(feeding_beams.size() - 1, -1, -1):
		var beam: Dictionary = feeding_beams[b_idx]
		var life := float(beam.get("life", 0.0)) - dt
		if life <= 0.0:
			feeding_beams.remove_at(b_idx)
		else:
			beam["life"] = life
	for kr_idx in range(_kin_respawn_timers.size() - 1, -1, -1):
		_kin_respawn_timers[kr_idx] -= dt
		if _kin_respawn_timers[kr_idx] <= 0.0:
			_kin_respawn_timers.remove_at(kr_idx)
			_respawn_ocean_kin(arena_r)

	# 1. 更新体型阶梯（Tier 0..4）与平滑半径缩放（13..33）
	_update_stage1_tier_and_radius(dt)

	# 2. 环境互动：阳光光柱、海藻林隐蔽、海底暖流通道 + 礁石掩体碰撞
	_step_stage1_environment(dt, arena_r)
	player.pos = _resolve_stage1_rock_collision(player.pos, player.radius)

	# 3. 动态海洋生态微事件（浮游大爆发 / 深海热泉喷发）
	_step_stage1_events(dt, arena_r)

	# 4. 持续生态刷新（保证永不卡死）
	for kind in ["nutrient_green", "nutrient_gold", "nutrient_spiral", "nutrient_star", "nutrient_coral", "nutrient_crystal", "plankton_diatom", "microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom"]:
		var cfg: Dictionary = GameConfig.STAGE1_ENTITIES[kind]
		_spawn_timers[kind] = float(_spawn_timers.get(kind, 1.5)) - dt
		if float(_spawn_timers[kind]) <= 0.0:
			_spawn_timers[kind] = float(cfg["spawn_interval"])
			if _count_entities(kind) < int(cfg["cap"]):
				var min_d := 110.0
				if kind == "microbe_predator":
					min_d = 260.0
				elif kind == "reef_stalker":
					min_d = 380.0
				elif kind == "sting_jelly":
					min_d = 210.0
				elif kind == "rival_dart":
					min_d = 220.0
				elif kind == "rival_venom":
					min_d = 280.0
				_spawn_stage1_entity(kind, min_d)

	# 达到深海领主（Tier 3 / 175 DNA）时确保深渊利维坦刷出
	if (ocean_tier >= 3 or dna >= float(GameConfig.STAGE1_ORGAN2_DNA)) and ocean_boss_entity == null and not ocean_boss_defeated:
		_ensure_ocean_boss_spawned()

	# 5. 更新好朋友队列与亚种护卫幼体 AI
	_step_stage1_buddies(dt, arena_r)
	_step_stage1_brood_allies(dt, arena_r)

	# 6. 遍历更新海洋实体（食物链吞噬、越级啃咬、同类声呐检测、利维坦 Boss）
	var pickup_r := player.get_pickup_radius(GameConfig.STAGE_TIDEPOOL)
	var mixo_lure := (player.metabolism == "mixotroph" and player.bio_energy > 0.0)
	var comm_range := 250.0 if player.subspecies == "sonic_dolphin" else 135.0
	var closest_kin: StageEntity = null
	var closest_kin_dist := comm_range

	var i := entities.size() - 1
	while i >= 0:
		var ent: StageEntity = entities[i]
		if not ent.alive:
			entities.remove_at(i)
			i -= 1
			continue

		var burn_dmg := ent.tick_status(dt)
		if burn_dmg > 0.0 and not ent.alive:
			_handle_stage1_enemy_killed(ent)
			entities.remove_at(i)
			if phase != "playing":
				return
			i -= 1
			continue

		var to_player := player.pos - ent.pos
		var dist := to_player.length()

		match ent.kind:
			"nutrient_green", "nutrient_gold", "nutrient_spiral", "nutrient_star", "nutrient_coral", "nutrient_crystal", "meat_chunk":
				var drift := Vector2(cos(anim_t * 1.1 + float(ent.id)), sin(anim_t * 0.9 + float(ent.id))) * ent.speed
				if dist < pickup_r + ent.radius and dist > 0.1:
					var pull_dir := to_player / dist
					ent.vel = ent.vel.lerp(pull_dir * 285.0, clampf(dt * 9.0, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(drift, clampf(dt * 3.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				_clamp_to_arena(ent, arena_r)
				if dist <= player.radius + ent.radius + 7.0:
					_emit_feeding_beam(ent.pos, player.pos, _get_stage1_food_color(ent.kind), 0.28)
					_absorb_stage1_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue

			"plankton_diatom":
				ent.dangerous = false
				var spd := ent.get_effective_speed()
				if mixo_lure and dist < pickup_r * 1.55 and dist > 0.1:
					ent.vel = ent.vel.lerp((to_player / dist) * 210.0, clampf(dt * 7.5, 0.0, 1.0))
				elif spd > 0.0:
					if dist < 110.0 and dist > 0.1:
						ent.vel = ent.vel.lerp((-to_player / dist) * (spd * 0.85), clampf(dt * 4.0, 0.0, 1.0))
					else:
						var drift := Vector2(cos(anim_t * 1.4 + float(ent.id)), sin(anim_t * 1.1 + float(ent.id) * 1.4)) * (spd * 0.6)
						ent.vel = ent.vel.lerp(drift, clampf(dt * 2.5, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				if ent.vel.length_squared() > 4.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 6.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)
				if dist <= player.radius + ent.radius + 6.0:
					_absorb_stage1_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue

			"microbe_small":
				ent.dangerous = false
				var spd := ent.get_effective_speed()
				if spd > 0.0:
					if mixo_lure and dist < pickup_r * 1.35 and dist > 0.1:
						ent.vel = ent.vel.lerp((to_player / dist) * 180.0, clampf(dt * 6.0, 0.0, 1.0))
					elif dist < 155.0 and dist > 0.1:
						var flee := (-to_player / dist) * spd
						ent.vel = ent.vel.lerp(flee, clampf(dt * 5.0, 0.0, 1.0))
					else:
						var wander := Vector2(cos(anim_t * 1.6 + float(ent.id) * 1.7), sin(anim_t * 1.3 + float(ent.id))) * (spd * 0.55)
						ent.vel = ent.vel.lerp(wander, clampf(dt * 2.5, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 8.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				if ent.vel.length_squared() > 9.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 8.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)

				var can_eat_small := (ocean_tier >= 1) or player.has_organ("organ_jaws")
				if dist <= player.radius + ent.radius + 5.0 and can_eat_small:
					_absorb_stage1_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue

			"sting_jelly":
				ent.dangerous = (ocean_tier < 2)
				var spd := ent.get_effective_speed()
				if spd > 0.0:
					var sway := Vector2(cos(anim_t * 1.2 + float(ent.id)), sin(anim_t * 0.8 + float(ent.id) * 1.5)) * (spd * 0.72)
					if not player.in_kelp_stealth and ocean_tier < 2 and dist < 165.0 and dist > 0.1:
						var rock_cover := (ocean_tier <= 2 and _has_rock_cover_between(ent.pos, player.pos))
						var chase_mult := 0.42 if rock_cover else 0.82
						ent.vel = ent.vel.lerp((to_player / dist) * (spd * chase_mult), clampf(dt * 3.0, 0.0, 1.0))
					else:
						ent.vel = ent.vel.lerp(sway, clampf(dt * 2.2, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 6.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				_clamp_to_arena(ent, arena_r)

				if dist <= player.radius + ent.radius + 2.0:
					if ocean_tier >= 2:
						_absorb_stage1_entity(ent)
						entities.remove_at(i)
						i -= 1
						continue
					else:
						if player.has_organ("organ_jaws") and player.attack_cd <= 0.0:
							_apply_player_bite(ent, 24.0)
							if not ent.alive:
								entities.remove_at(i)
								i -= 1
								continue
						_apply_stage1_player_hit(ent, ent.contact_dmg)
						if phase != "playing":
							return

			"microbe_predator":
				ent.dangerous = (ocean_tier < 2)
				var spd := ent.get_effective_speed()
				var chase_r := float(GameConfig.STAGE1_ENTITIES["microbe_predator"].get("chase_range", 250.0))
				var has_cover := (ocean_tier <= 2 and _has_rock_cover_between(ent.pos, player.pos))
				var prey_kin := _find_nearest_available_kin(ent.pos, 195.0)
				if spd > 0.0:
					if ent.blind_timer > 0.0:
						var confused := Vector2(cos(anim_t * 3.1 + float(ent.id)), sin(anim_t * 2.5 + float(ent.id) * 1.4)) * spd
						ent.vel = ent.vel.lerp(confused, clampf(dt * 3.2, 0.0, 1.0))
					elif ocean_tier >= 3 and dist < 185.0 and dist > 0.1:
						ent.vel = ent.vel.lerp((-to_player / dist) * spd, clampf(dt * 5.0, 0.0, 1.0))
					elif not player.in_kelp_stealth and dist < chase_r and dist > 0.1 and (not has_cover or dist < 95.0):
						var p_aggro := 0.50 if has_cover else 1.0
						ent.vel = ent.vel.lerp((to_player / dist) * (spd * p_aggro), clampf(dt * (2.6 if has_cover else 5.5), 0.0, 1.0))
					elif prey_kin != null:
						var to_k := prey_kin.pos - ent.pos
						var kd := to_k.length()
						if kd > 0.1:
							ent.vel = ent.vel.lerp((to_k / kd) * (spd * 0.92), clampf(dt * 4.5, 0.0, 1.0))
					else:
						var patrol := Vector2(cos(anim_t * 0.9 + float(ent.id)), sin(anim_t * 0.7 + float(ent.id) * 1.3)) * (spd * 0.52)
						ent.vel = ent.vel.lerp(patrol, clampf(dt * 2.5, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 7.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				if ent.vel.length_squared() > 9.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 7.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)
				if prey_kin != null and prey_kin.alive and ent.pos.distance_to(prey_kin.pos) <= ent.radius + prey_kin.radius + 4.0:
					_damage_ocean_kin(prey_kin, ent.contact_dmg * 0.85)

				if dist <= player.radius + ent.radius + 2.0:
					if ocean_tier >= 3:
						_absorb_stage1_entity(ent)
						entities.remove_at(i)
						i -= 1
						continue
					elif _try_spine_counter_hit(ent):
						if not ent.alive:
							entities.remove_at(i)
							i -= 1
							continue
					elif ocean_tier >= 2 or player.has_organ("organ_jaws"):
						if player.attack_cd <= 0.0:
							_apply_player_bite(ent, 28.0)
							if not ent.alive:
								entities.remove_at(i)
								i -= 1
								continue
						_apply_stage1_player_hit(ent, ent.contact_dmg * 0.75)
						if phase != "playing":
							return
					else:
						_apply_stage1_player_hit(ent, ent.contact_dmg)
						if phase != "playing":
							return

			"reef_stalker":
				ent.dangerous = (ocean_tier < 3 and buddies.size() < 2)
				var spd := ent.get_effective_speed()
				var chase_r := float(GameConfig.STAGE1_ENTITIES["reef_stalker"].get("chase_range", 290.0))
				var has_cover := (ocean_tier <= 2 and _has_rock_cover_between(ent.pos, player.pos))
				var prey_kin := _find_nearest_available_kin(ent.pos, 215.0)
				if spd > 0.0:
					if ent.blind_timer > 0.0:
						var confused := Vector2(cos(anim_t * 2.9 + float(ent.id)), sin(anim_t * 2.3 + float(ent.id) * 1.2)) * spd
						ent.vel = ent.vel.lerp(confused, clampf(dt * 3.0, 0.0, 1.0))
					elif ocean_tier >= 4 and dist < 210.0 and dist > 0.1:
						ent.vel = ent.vel.lerp((-to_player / dist) * spd, clampf(dt * 4.5, 0.0, 1.0))
					elif not player.in_kelp_stealth and dist < chase_r and dist > 0.1 and (not has_cover or dist < 105.0):
						var p_aggro := 0.50 if has_cover else 1.0
						ent.vel = ent.vel.lerp((to_player / dist) * (spd * p_aggro), clampf(dt * (2.4 if has_cover else 4.8), 0.0, 1.0))
					elif prey_kin != null:
						var to_k := prey_kin.pos - ent.pos
						var kd := to_k.length()
						if kd > 0.1:
							ent.vel = ent.vel.lerp((to_k / kd) * (spd * 0.90), clampf(dt * 4.2, 0.0, 1.0))
					else:
						var patrol := Vector2(cos(anim_t * 0.65 + float(ent.id)), sin(anim_t * 0.55 + float(ent.id) * 1.2)) * (spd * 0.52)
						ent.vel = ent.vel.lerp(patrol, clampf(dt * 2.2, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 6.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				if ent.vel.length_squared() > 9.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 6.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)
				if prey_kin != null and prey_kin.alive and ent.pos.distance_to(prey_kin.pos) <= ent.radius + prey_kin.radius + 4.0:
					_damage_ocean_kin(prey_kin, ent.contact_dmg * 0.95)

				if dist <= player.radius + ent.radius + 2.0:
					if ocean_tier >= 4:
						_absorb_stage1_entity(ent)
						entities.remove_at(i)
						i -= 1
						continue
					elif _try_spine_counter_hit(ent):
						if not ent.alive:
							entities.remove_at(i)
							i -= 1
							continue
					elif ocean_tier >= 3 or buddies.size() >= 2 or player.has_organ("organ_jaws"):
						if player.attack_cd <= 0.0:
							_apply_player_bite(ent, 34.0)
							if not ent.alive:
								entities.remove_at(i)
								i -= 1
								continue
						_apply_stage1_player_hit(ent, ent.contact_dmg * (0.75 if ocean_tier >= 3 else 1.0))
						if phase != "playing":
							return
					else:
						_apply_stage1_player_hit(ent, ent.contact_dmg)
						if phase != "playing":
							return

			"ocean_kin":
				ent.dangerous = false
				ent.aux_timer = maxf(0.0, ent.aux_timer - dt)
				var food_target := _find_nearest_kin_food(ent.pos, 210.0)
				if dist < 135.0 and ent.kin_state == "available":
					# 靠近时轻轻转向玩家，表现好奇与友好
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 5.0, 0.0, 1.0))
					if dist > 4.0:
						ent.rot = lerp_angle(ent.rot, to_player.angle(), clampf(dt * 5.0, 0.0, 1.0))
				elif food_target != null and food_target.alive:
					var to_food := food_target.pos - ent.pos
					var fd := to_food.length()
					if fd > 0.1:
						ent.vel = ent.vel.lerp((to_food / fd) * (ent.speed * 0.95), clampf(dt * 4.0, 0.0, 1.0))
						ent.rot = lerp_angle(ent.rot, to_food.angle(), clampf(dt * 6.0, 0.0, 1.0))
					if fd <= ent.radius + food_target.radius + 8.0:
						_emit_feeding_beam(food_target.pos, ent.pos, _get_stage1_food_color(food_target.kind), 0.26)
						ent.hp = minf(ent.max_hp, ent.hp + maxf(4.0, food_target.heal_value))
						food_target.alive = false
				else:
					var patrol := Vector2(cos(anim_t * 0.75 + float(ent.id) * 1.4), sin(anim_t * 0.62 + float(ent.id))) * (ent.speed * 0.45)
					ent.vel = ent.vel.lerp(patrol, clampf(dt * 2.5, 0.0, 1.0))
					if ent.vel.length_squared() > 4.0:
						ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 6.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				_clamp_to_arena(ent, arena_r - 80.0)
				if ent.kin_state == "available" and dist <= closest_kin_dist:
					closest_kin_dist = dist
					closest_kin = ent

			"rival_dart", "rival_venom":
				var is_venom := (ent.kind == "rival_venom")
				var r_cfg: Dictionary = GameConfig.STAGE1_ENTITIES[ent.kind]
				var chase_r := float(r_cfg.get("chase_range", 210.0))
				var spd := ent.get_effective_speed()
				var provoked := (ent.hp < ent.max_hp)
				var hostile := provoked or (ent.tier > player.ocean_tier)
				ent.dangerous = hostile
				ent.aux_timer = maxf(0.0, ent.aux_timer - dt)
				var has_cover := (ocean_tier <= 2 and _has_rock_cover_between(ent.pos, player.pos))
				var can_target_player := hostile and (not player.in_kelp_stealth or provoked) and dist < chase_r and dist > 0.1 and (not has_cover or dist < 95.0)
				var food_target := _find_nearest_kin_food(ent.pos, 230.0)
				if spd > 0.0:
					if ent.blind_timer > 0.0:
						var confused := Vector2(cos(anim_t * 3.0 + float(ent.id)), sin(anim_t * 2.4 + float(ent.id) * 1.3)) * spd
						ent.vel = ent.vel.lerp(confused, clampf(dt * 3.0, 0.0, 1.0))
					elif can_target_player:
						var p_aggro := 0.52 if has_cover else (1.12 if is_venom else 1.0)
						var desired_dir := to_player / dist
						if not is_venom and dist < 115.0:
							# 刺镖同类保持中距离游走齐射
							desired_dir = Vector2(-desired_dir.y, desired_dir.x) * 0.75 + (-desired_dir * 0.35)
						ent.vel = ent.vel.lerp(desired_dir.normalized() * (spd * p_aggro), clampf(dt * (2.6 if has_cover else 4.8), 0.0, 1.0))
						ent.rot = lerp_angle(ent.rot, to_player.angle(), clampf(dt * 6.5, 0.0, 1.0))
						if not is_venom and dist <= 210.0 and not has_cover and ent.aux_timer <= 0.0:
							ent.aux_timer = 2.1
							var d_dir := to_player / dist
							projectiles.append({
								"pos": ent.pos + d_dir * (ent.radius + 6.0),
								"vel": d_dir * 265.0,
								"speed": 265.0,
								"radius": 5.0,
								"color": Color("#FF9F43"),
								"friendly": false,
								"owner": "enemy",
								"kind": "rival_dart",
								"dmg": 10.0,
								"life": 1.4,
								"pierce": false,
								"homing": false,
								"hit_ids": [],
								"slow_timer": 0.0,
							})
							vfx_event.emit("ring", {"pos": ent.pos, "color": Color("#FF9F43"), "max_radius": 38.0, "duration": 0.18})
						elif is_venom and provoked and ent.aux_timer <= 0.0 and dist <= 185.0:
							ent.aux_timer = 3.8
							var puff := _make_entity("enemy_venom_puff", ent.pos, 34.0, 2.2)
							puff.max_hp = 2.2
							puff.contact_dmg = 7.0
							puff.dangerous = true
							entities.append(puff)
							vfx_event.emit("ring", {"pos": ent.pos, "color": Color("#D980FA"), "max_radius": 44.0, "duration": 0.22})
					elif food_target != null and food_target.alive:
						var to_food := food_target.pos - ent.pos
						var fd := to_food.length()
						if fd > 0.1:
							ent.vel = ent.vel.lerp((to_food / fd) * (spd * 0.94), clampf(dt * 4.0, 0.0, 1.0))
							ent.rot = lerp_angle(ent.rot, to_food.angle(), clampf(dt * 6.0, 0.0, 1.0))
						if fd <= ent.radius + food_target.radius + 9.0:
							_emit_feeding_beam(food_target.pos, ent.pos, _get_stage1_food_color(food_target.kind), 0.28)
							ent.hp = minf(ent.max_hp, ent.hp + maxf(5.0, food_target.heal_value))
							food_target.alive = false
					else:
						var patrol := Vector2(cos(anim_t * 0.8 + float(ent.id) * 1.5), sin(anim_t * 0.65 + float(ent.id))) * (spd * 0.50)
						ent.vel = ent.vel.lerp(patrol, clampf(dt * 2.4, 0.0, 1.0))
						if ent.vel.length_squared() > 4.0:
							ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 5.8, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 6.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				ent.pos = _resolve_stage1_rock_collision(ent.pos, ent.radius)
				_clamp_to_arena(ent, arena_r)

				if dist <= player.radius + ent.radius + 2.0:
					if ocean_tier >= ent.tier + 2:
						_absorb_stage1_entity(ent)
						entities.remove_at(i)
						i -= 1
						continue
					elif _try_spine_counter_hit(ent):
						if not ent.alive:
							entities.remove_at(i)
							i -= 1
							continue
					else:
						if (ocean_tier >= ent.tier or player.has_organ("organ_jaws")) and player.attack_cd <= 0.0:
							_apply_player_bite(ent, 28.0 if is_venom else 26.0)
							if not ent.alive:
								entities.remove_at(i)
								i -= 1
								continue
						if hostile:
							_apply_stage1_player_hit(ent, ent.contact_dmg)
							if phase != "playing":
								return

			"enemy_venom_puff":
				ent.hp = maxf(0.0, ent.hp - dt)
				if ent.hp <= 0.0:
					ent.alive = false
					entities.remove_at(i)
					i -= 1
					continue
				if dist <= ent.radius + player.radius and not player.has_poison_immunity():
					_apply_stage1_player_hit(ent, ent.contact_dmg * 0.85)
					if phase != "playing":
						return

			"abyssal_leviathan":
				_step_abyssal_leviathan(ent, dt, arena_r)
				if phase != "playing":
					return
				if not ent.alive:
					entities.remove_at(i)
					i -= 1
					continue

			"thermal_vent":
				ent.state_timer -= dt
				ent.aux_timer -= dt
				if dist <= ent.radius + 75.0:
					player.heal(4.0 * dt)
					player.repro_energy = minf(100.0, player.repro_energy + 8.5 * dt)
				if ent.aux_timer <= 0.0:
					ent.aux_timer = 3.2
					if _count_entities("nutrient_gold") < 10:
						var gpos := ent.pos + Vector2(cos(_rng.randf_range(0.0, TAU)), sin(_rng.randf_range(0.0, TAU))) * _rng.randf_range(28.0, 68.0)
						_spawn_stage1_entity_at("nutrient_gold", gpos)
				if ent.state_timer <= 0.0:
					ent.alive = false
					entities.remove_at(i)
					i -= 1
					continue

			"poison_cloud":
				ent.hp = maxf(0.0, ent.hp - dt)
				if ent.hp <= 0.0:
					ent.alive = false
					entities.remove_at(i)
					i -= 1
					continue
				for target in entities:
					if not target.alive:
						continue
					if not (target.kind in ["microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
						continue
					if target.pos.distance_to(ent.pos) <= ent.radius + target.radius:
						var epic_mult := 1.4 if (target.kind == "reef_stalker" or target.kind == "abyssal_leviathan") else 1.0
						target.apply_damage(ent.contact_dmg * epic_mult * dt)
						if not target.alive:
							_handle_stage1_enemy_killed(target)
							if phase != "playing":
								return

			"part_orb":
				var drift := Vector2(cos(anim_t * 1.5 + float(ent.id)), sin(anim_t * 1.2 + float(ent.id) * 1.3)) * ent.speed
				if dist < pickup_r + ent.radius and dist > 0.1:
					ent.vel = ent.vel.lerp((to_player / dist) * 260.0, clampf(dt * 8.0, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(drift, clampf(dt * 3.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				_clamp_to_arena(ent, arena_r)
				if dist <= player.radius + ent.radius + 8.0:
					ent.alive = false
					dna += 15.0
					player.heal(8.0)
					score += 45
					sfx_event.emit("dna_chime")
					vfx_event.emit("absorb", {"pos": ent.pos, "color": ArtPalette.GOLD})
					vfx_event.emit("float_text", {
						"pos": ent.pos + Vector2(0.0, -18.0),
						"text": "+15 基因 · 器官碎片",
						"color": ArtPalette.GOLD,
					})
					entities.remove_at(i)
					if player.organs.size() < 9 and phase == "playing":
						_request_organ_evolution("s1_organ_bonus")
						return
					i -= 1
					continue

		i -= 1

	# 6b. 经典 Spore 器官主动效果（毒雾拖尾 / 转圈毒云 / 生物电击）
	_step_stage1_classic_organs(dt)
	if phase != "playing":
		return

	# 7. 更新同类声呐通信接近检测与停留自动通信
	if closest_kin != null:
		_nearby_kin_id = closest_kin.id
		_nearby_kin_name = closest_kin.entity_name
		if closest_kin_dist <= 95.0 and active_quests.size() < 3:
			_kin_stay_timer += dt
			if _kin_stay_timer >= 0.65:
				_kin_stay_timer = 0.0
				communicate_with_nearest_kin()
		else:
			_kin_stay_timer = maxf(0.0, _kin_stay_timer - dt)
	else:
		_nearby_kin_id = -1
		_nearby_kin_name = ""
		_kin_stay_timer = 0.0

	# 8. 更新 Stage 1 弹幕（利维坦深海冲击波球）
	_step_stage1_projectiles(dt, arena_r)
	if phase != "playing":
		return

	# 9. 检查里程碑与北方阳光浅滩登岸
	_check_stage1_milestones()


func _step_stage1_classic_organs(dt: float) -> void:
	if _poison_immune_text_cd > 0.0:
		_poison_immune_text_cd = maxf(0.0, _poison_immune_text_cd - dt)

	# 毒腺囊泡：移动拖尾毒雾 + 转圈密集毒云
	if player.has_organ("organ_poison"):
		if player.vel.length_squared() > 25.0 and player.poison_trail_cd <= 0.0:
			player.poison_trail_cd = 0.75
			_spawn_poison_cloud(player.pos, 28.0, 3.2, 12.0)

		var d_rot := absf(angle_difference(player.last_rot, player.rot))
		player.last_rot = player.rot
		if d_rot > 0.001:
			player.spin_accum += d_rot
		else:
			player.spin_accum = maxf(0.0, player.spin_accum - dt * 0.35)

		if player.spin_accum >= PI * 1.65:
			player.spin_accum = 0.0
			_spawn_poison_cloud(player.pos, 48.0, 3.6, 12.0)
			vfx_event.emit("ring", {"pos": player.pos, "color": Color("#2ED573"), "max_radius": 72.0, "duration": 0.32})
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -32.0),
				"text": "毒云扩散！",
				"color": Color("#2ED573"),
			})
	else:
		player.last_rot = player.rot
		player.spin_accum = 0.0

	# 生物电囊：周期自动电击 135px 内所有敌方生物
	if player.has_organ("organ_electric") and player.electric_zap_cd <= 0.0:
		var zapped: Array[StageEntity] = []
		for ent in entities:
			if not ent.alive:
				continue
			if not (ent.kind in ["microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
				continue
			if player.pos.distance_to(ent.pos) <= 135.0 + ent.radius:
				zapped.append(ent)
		if not zapped.is_empty():
			player.electric_zap_cd = 5.0
			var e_col := Color("#26E8FF")
			vfx_event.emit("ring", {"pos": player.pos, "color": e_col, "max_radius": 135.0, "duration": 0.30})
			sfx_event.emit("pulse")
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -32.0),
				"text": "生物电击！",
				"color": e_col,
			})
			for target in zapped:
				if not target.alive:
					continue
				var epic_mult := 1.4 if (target.kind == "reef_stalker" or target.kind == "abyssal_leviathan") else 1.0
				target.apply_damage(28.0 * epic_mult)
				target.stun_timer = maxf(target.stun_timer, 1.0)
				vfx_event.emit("beam", {"from": player.pos, "to": target.pos, "color": e_col, "width": 4.5, "duration": 0.24})
				_check_kin_rescue_bonus(target)
				if not target.alive:
					_handle_stage1_enemy_killed(target)
					if phase != "playing":
						return


func _spawn_poison_cloud(cloud_pos: Vector2, rad: float, duration: float, dps: float) -> void:
	var cloud := _make_entity("poison_cloud", cloud_pos, rad, duration)
	cloud.contact_dmg = dps
	entities.append(cloud)


func _update_stage1_tier_and_radius(dt: float) -> void:
	var new_tier := 0
	if ocean_boss_defeated:
		new_tier = 4
	elif dna >= float(GameConfig.STAGE1_ORGAN2_DNA):
		new_tier = 3
	elif dna >= float(GameConfig.STAGE1_ORGAN1_DNA):
		new_tier = 2
	elif dna >= float(GameConfig.STAGE1_METABOLISM_DNA):
		new_tier = 1

	if new_tier > ocean_tier:
		ocean_tier = new_tier
		player.ocean_tier = ocean_tier
		var tname: String = GameConfig.STAGE1_TIER_NAMES[clampi(ocean_tier, 0, GameConfig.STAGE1_TIER_NAMES.size() - 1)]
		vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.S1_ACCENT, "max_radius": 92.0, "duration": 0.36})
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -34.0),
			"text": "体型跃迁：%s！" % tname,
			"color": ArtPalette.GOLD,
		})
	else:
		player.ocean_tier = ocean_tier

	var target_r := GameConfig.STAGE1_BASE_RADIUS
	match ocean_tier:
		0:
			target_r = lerpf(13.0, 16.0, clampf(dna / float(GameConfig.STAGE1_METABOLISM_DNA), 0.0, 1.0))
		1:
			target_r = lerpf(17.0, 20.0, clampf((dna - 35.0) / 60.0, 0.0, 1.0))
		2:
			target_r = lerpf(21.0, 25.0, clampf((dna - 95.0) / 80.0, 0.0, 1.0))
		3:
			target_r = lerpf(26.0, 30.0, clampf((dna - 175.0) / 145.0, 0.0, 1.0))
		_:
			target_r = GameConfig.STAGE1_MAX_RADIUS
	player.radius = lerpf(player.radius, target_r, clampf(dt * 6.5, 0.0, 1.0))


func _step_stage1_environment(dt: float, arena_r: float) -> void:
	# 1. 阳光透射光柱区
	var in_sun := false
	for sb in GameConfig.STAGE1_SUNBEAMS:
		var spos: Vector2 = sb["pos"]
		var srad: float = float(sb["radius"])
		if player.pos.distance_to(spos) <= srad + player.radius * 0.35:
			in_sun = true
			break
	player.in_sunbeam = in_sun

	if in_sun:
		_advance_quests("sun_charge", dt)
		if player.metabolism == "autotroph":
			var rate := 4.0 * (2.0 if player.subspecies == "solar_crystal" else 1.0)
			dna += rate * dt
			player.heal(4.5 * dt)
			player.repro_energy = minf(100.0, player.repro_energy + 4.5 * dt)
			player.shift_diet(-3.5 * dt)
		elif player.metabolism == "mixotroph":
			var rate := 2.0 * (1.5 if player.subspecies == "solar_crystal" else 1.0)
			dna += rate * dt
			player.heal(2.0 * dt)
			player.bio_energy = minf(100.0, player.bio_energy + 28.0 * dt)
			player.repro_energy = minf(100.0, player.repro_energy + 3.0 * dt)
			player.shift_diet(-3.5 * dt)
		elif player.subspecies == "solar_crystal":
			dna += 2.0 * dt
			player.heal(2.5 * dt)
	else:
		if player.metabolism == "mixotroph" and player.bio_energy > 0.0:
			player.bio_energy = maxf(0.0, player.bio_energy - 6.0 * dt)

	# 2. 海藻林隐蔽区（ocean_tier <= 2 进入隐匿，退出时幽灵鳐鱼获得滑翔提速）
	var prev_stealth := player.in_kelp_stealth
	var now_stealth := false
	if ocean_tier <= 2:
		for kp in GameConfig.STAGE1_KELP_PATCHES:
			var kpos: Vector2 = kp["pos"]
			var krad: float = float(kp["radius"])
			if player.pos.distance_to(kpos) <= krad:
				now_stealth = true
				break
	player.in_kelp_stealth = now_stealth
	if prev_stealth and not now_stealth and player.subspecies == "phantom_ray":
		player.stealth_exit_boost_timer = 3.0
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -26.0),
			"text": "暗影滑翔提速！",
			"color": ArtPalette.SUB_PHANTOM_RAY,
		})

	# 3. 海底洋流暖流带（+135 px/s 顺流推进；流线型躯干无视逆流阻力）
	var ignore_headwind := player.has_organ("organ_streamline")
	var current_push := Vector2.ZERO
	for cur in GameConfig.STAGE1_CURRENTS:
		var a: Vector2 = cur["start"]
		var b: Vector2 = cur["end"]
		var width: float = float(cur.get("width", 66.0))
		var boost: float = float(cur.get("boost", 135.0))
		var ab := b - a
		var ab_len_sq := ab.length_squared()
		if ab_len_sq <= 1.0:
			continue
		var t := clampf((player.pos - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var closest := a + ab * t
		if player.pos.distance_to(closest) <= width * 0.5 + player.radius * 0.3:
			var flow_dir := ab.normalized()
			if not ignore_headwind or player.vel.dot(flow_dir) >= -15.0:
				current_push += flow_dir * boost
	if current_push.length_squared() > 1.0:
		player.pos += current_push * dt
		var limit := maxf(40.0, arena_r - player.radius - 4.0)
		if player.pos.length() > limit:
			player.pos = player.pos.normalized() * limit


func _step_stage1_events(dt: float, arena_r: float) -> void:
	if ocean_event_timer > 0.0:
		ocean_event_timer = maxf(0.0, ocean_event_timer - dt)
		if ocean_event_timer <= 0.0:
			ocean_event_label = ""

	_next_ocean_event_cd -= dt
	if _next_ocean_event_cd > 0.0:
		return
	_next_ocean_event_cd = 26.0

	if not _next_ocean_event_is_vent:
		# 浮游生物大爆发：随机在一处阳光光柱附近生成 8 份营养
		var sb: Dictionary = GameConfig.STAGE1_SUNBEAMS[_rng.randi_range(0, GameConfig.STAGE1_SUNBEAMS.size() - 1)]
		var center: Vector2 = sb["pos"]
		for k in range(6):
			var ang := TAU * float(k) / 6.0 + _rng.randf_range(-0.2, 0.2)
			_spawn_stage1_entity_at("nutrient_green", center + Vector2(cos(ang), sin(ang)) * _rng.randf_range(24.0, 88.0))
		for k in range(2):
			var ang := _rng.randf_range(0.0, TAU)
			_spawn_stage1_entity_at("nutrient_gold", center + Vector2(cos(ang), sin(ang)) * _rng.randf_range(18.0, 62.0))
		ocean_event_label = "生态事件：浮游生物大爆发！"
		ocean_event_timer = 7.0
		vfx_event.emit("ring", {"pos": center, "color": ArtPalette.S1_SUNBEAM_GOLD, "max_radius": 130.0, "duration": 0.45})
		vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -40.0), "text": ocean_event_label, "color": ArtPalette.S1_SUNBEAM_GOLD})
	else:
		# 深海热泉喷发：刷出临时 thermal_vent 实体与金色营养簇
		var vent_pos := _random_pos_in_arena(arena_r - 140.0, player.pos, 220.0)
		var vent := _make_entity("thermal_vent", vent_pos, 28.0, 0.0)
		vent.entity_name = "深海热泉"
		vent.state_timer = 14.0
		vent.aux_timer = 1.6
		entities.append(vent)
		for k in range(3):
			var ang := TAU * float(k) / 3.0
			_spawn_stage1_entity_at("nutrient_gold", vent_pos + Vector2(cos(ang), sin(ang)) * 52.0)
		ocean_event_label = "生态事件：深海热泉喷发！"
		ocean_event_timer = 7.0
		vfx_event.emit("burst", {"pos": vent_pos, "color": ArtPalette.S1_THERMAL_VENT, "count": 14, "radius": 44.0})
		vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -40.0), "text": ocean_event_label, "color": ArtPalette.S1_THERMAL_VENT})

	_next_ocean_event_is_vent = not _next_ocean_event_is_vent


func _step_stage1_buddies(dt: float, arena_r: float) -> void:
	_pack_hunt_target = {}
	if buddies.is_empty():
		return

	# 优先锁定利维坦 -> 巨型猎鱼 -> 掠食鱼/毒刺水母
	var target: StageEntity = null
	if ocean_boss_entity != null and ocean_boss_entity.alive and player.pos.distance_to(ocean_boss_entity.pos) <= 500.0:
		target = ocean_boss_entity
	if target == null:
		target = _find_nearest_enemy(player.pos, 340.0, ["reef_stalker"])
	if target == null:
		target = _find_nearest_enemy(player.pos, 260.0, ["microbe_predator", "sting_jelly"])

	var ally_dmg_mult := 1.25 if player.subspecies == "sonic_dolphin" else 1.0
	var atk_interval := 0.68 if player.subspecies == "sonic_dolphin" else 0.85
	var engaged_big := false

	for idx in range(buddies.size()):
		var bd: Dictionary = buddies[idx]
		if not bool(bd.get("alive", true)):
			continue

		var bpos: Vector2 = bd["pos"]
		var atk_cd := maxf(0.0, float(bd.get("atk_cd", 0.0)) - dt)
		bd["atk_cd"] = atk_cd
		var en_route := bool(bd.get("en_route", false))

		var goal := player.pos
		var spd := 355.0 if en_route else 245.0
		bd["flanking"] = false
		bd["target_pos"] = Vector2.ZERO

		if en_route:
			goal = player.pos
			if bpos.distance_to(player.pos) <= 78.0:
				bd["en_route"] = false
				vfx_event.emit("float_text", {
					"pos": bpos + Vector2(0.0, -22.0),
					"text": "%s 已加入队伍！" % String(bd.get("name", "伙伴")),
					"color": ArtPalette.S1_SONAR_GOLD,
				})
		elif target != null and target.alive:
			var flank_ang := (player.pos - target.pos).angle() + PI + (float(idx) - 1.0) * 1.15
			goal = target.pos + Vector2(cos(flank_ang), sin(flank_ang)) * (target.radius + 26.0)
			bd["flanking"] = true
			bd["target_pos"] = target.pos
			if target.kind == "abyssal_leviathan" or target.kind == "reef_stalker":
				engaged_big = true

			if bpos.distance_to(target.pos) <= target.radius + 46.0 and atk_cd <= 0.0:
				bd["atk_cd"] = atk_interval
				var pack_bonus := 1.45 if (buddies.size() >= 3 and target.kind == "abyssal_leviathan") else 1.0
				var base_dmg := 16.0 if target.kind == "abyssal_leviathan" else 13.0
				target.apply_damage(base_dmg * ally_dmg_mult * pack_bonus)
				vfx_event.emit("burst", {"pos": target.pos, "color": ArtPalette.S1_SONAR_GOLD, "count": 5, "radius": 18.0})
				if not target.alive:
					_handle_stage1_enemy_killed(target)
					if phase != "playing":
						return
		else:
			var form_ang := player.rot + PI + (float(idx) - 1.0) * 0.72
			goal = player.pos + Vector2(cos(form_ang), sin(form_ang)) * (player.radius + 42.0)

		var diff := goal - bpos
		var d := diff.length()
		if d > 6.0:
			bpos += (diff / d) * minf(spd * dt, d)
			bd["rot"] = lerp_angle(float(bd.get("rot", 0.0)), diff.angle(), clampf(dt * 10.0, 0.0, 1.0))
		bpos = _resolve_stage1_rock_collision(bpos, float(bd.get("radius", 14.5)))
		if bpos.length() > arena_r - 18.0:
			bpos = bpos.normalized() * (arena_r - 18.0)
		bd["pos"] = bpos

		# 好朋友顺路帮玩家采集附近营养微粒与肉块
		var brad := float(bd.get("radius", 14.5))
		for e_idx in range(entities.size() - 1, -1, -1):
			var ent: StageEntity = entities[e_idx]
			if ent.alive and STAGE1_PASSIVE_FOOD_KINDS.has(ent.kind):
				if bpos.distance_to(ent.pos) <= brad + ent.radius + 14.0:
					_emit_feeding_beam(ent.pos, bpos, _get_stage1_food_color(ent.kind), 0.26)
					_absorb_stage1_entity(ent)
					entities.remove_at(e_idx)

	if engaged_big and target != null and target.alive:
		_pack_hunt_target = {
			"active": true,
			"pos": target.pos,
			"radius": target.radius,
		}


func _step_stage1_brood_allies(dt: float, arena_r: float) -> void:
	if brood_allies.is_empty():
		return
	var ally_dmg_mult := 1.25 if player.subspecies == "sonic_dolphin" else 1.0
	for idx in range(brood_allies.size()):
		var ally: Dictionary = brood_allies[idx]
		if not bool(ally.get("alive", true)):
			continue
		var apos: Vector2 = ally["pos"]
		var atk_cd := maxf(0.0, float(ally.get("atk_cd", 0.0)) - dt)
		ally["atk_cd"] = atk_cd

		var target := _find_nearest_enemy(player.pos, 210.0, ["sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"])
		var nutrient := _find_nearest_enemy(player.pos, 150.0, STAGE1_PASSIVE_FOOD_KINDS)
		var goal := player.pos + Vector2(cos(anim_t * 2.4 + float(idx) * PI), sin(anim_t * 2.4 + float(idx) * PI)) * (player.radius + 32.0)
		if target != null and target.alive:
			goal = target.pos
		elif nutrient != null and nutrient.alive:
			goal = nutrient.pos

		var diff := goal - apos
		var d := diff.length()
		if d > 5.0:
			apos += (diff / d) * minf(250.0 * dt, d)
			ally["rot"] = lerp_angle(float(ally.get("rot", 0.0)), diff.angle(), clampf(dt * 11.0, 0.0, 1.0))
		apos = _resolve_stage1_rock_collision(apos, float(ally.get("radius", 10.5)))
		if apos.length() > arena_r - 14.0:
			apos = apos.normalized() * (arena_r - 14.0)
		ally["pos"] = apos

		if target != null and target.alive and apos.distance_to(target.pos) <= target.radius + 22.0 and atk_cd <= 0.0:
			ally["atk_cd"] = 0.92
			target.apply_damage(10.0 * ally_dmg_mult)
			vfx_event.emit("burst", {"pos": target.pos, "color": ArtPalette.get_subspecies_color(String(ally.get("subspecies", ""))), "count": 4, "radius": 15.0})
			if not target.alive:
				_handle_stage1_enemy_killed(target)
				if phase != "playing":
					return

		if nutrient != null and nutrient.alive and apos.distance_to(nutrient.pos) <= nutrient.radius + 18.0:
			_emit_feeding_beam(nutrient.pos, apos, _get_stage1_food_color(nutrient.kind), 0.24)
			_absorb_stage1_entity(nutrient)


func _ensure_ocean_boss_spawned() -> void:
	if ocean_boss_entity != null or ocean_boss_defeated:
		return
	var bcfg: Dictionary = GameConfig.STAGE1_ENTITIES["abyssal_leviathan"]
	var spawn_pos := Vector2(0.0, -460.0)
	if player.pos.distance_to(spawn_pos) < 320.0:
		spawn_pos = Vector2(0.0, 440.0)
	ocean_boss_entity = _make_entity("abyssal_leviathan", spawn_pos, float(bcfg["radius"]), float(bcfg["max_hp"]))
	ocean_boss_entity.entity_name = String(bcfg.get("name", "深渊利维坦"))
	ocean_boss_entity.tier = 4
	ocean_boss_entity.dangerous = true
	ocean_boss_entity.speed = float(bcfg["speed"])
	ocean_boss_entity.contact_dmg = float(bcfg["contact_dmg"])
	ocean_boss_entity.value = float(bcfg["dna"])
	ocean_boss_entity.score_value = int(bcfg["score"])
	ocean_boss_entity.shield_ratio = GameConfig.get_leviathan_shield_ratio(buddies.size())
	ocean_boss_entity.state = "idle"
	ocean_boss_entity.state_timer = 0.0
	entities.append(ocean_boss_entity)

	_leviathan_dash_cd = 5.2
	_leviathan_orb_cd = 3.8
	sfx_event.emit("evolve")
	vfx_event.emit("ring", {"pos": spawn_pos, "color": ArtPalette.S1_LEVIATHAN_CORE, "max_radius": 180.0, "duration": 0.45})
	vfx_event.emit("float_text", {
		"pos": player.pos + Vector2(0.0, -44.0),
		"text": "海洋霸主「深渊利维坦」现身！集结 3 名好朋友可破盾！",
		"color": ArtPalette.S1_LEVIATHAN_CORE,
	})


func _step_abyssal_leviathan(boss: StageEntity, dt: float, arena_r: float) -> void:
	var bcfg: Dictionary = GameConfig.STAGE1_ENTITIES["abyssal_leviathan"]
	boss.shield_ratio = GameConfig.get_leviathan_shield_ratio(buddies.size())
	boss.dangerous = true

	if not boss.enraged and boss.get_hp_ratio() <= 0.50:
		boss.enraged = true
		boss.phase2 = true
		sfx_event.emit("evolve")
		vfx_event.emit("shake", {"amp": 9.0, "dur": 0.28})
		vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.S1_LEVIATHAN_CRIMSON, "max_radius": 175.0, "duration": 0.42})
		vfx_event.emit("float_text", {
			"pos": boss.pos + Vector2(0.0, -54.0),
			"text": "深渊利维坦狂暴！",
			"color": ArtPalette.S1_LEVIATHAN_CRIMSON,
		})

	var to_p := player.pos - boss.pos
	var dist := to_p.length()
	var dir_to_p := to_p / maxf(dist, 0.1)

	# 狂暴态定时释放深海冲击波球（致盲时停止瞄准释放）
	if boss.enraged and boss.blind_timer <= 0.0 and not player.in_kelp_stealth:
		_leviathan_orb_cd -= dt
		if _leviathan_orb_cd <= 0.0 and dist < 560.0:
			_leviathan_orb_cd = 4.2
			var base_a := dir_to_p.angle()
			for k in range(6):
				var a := base_a + TAU * float(k) / 6.0
				var d := Vector2(cos(a), sin(a))
				_spawn_projectile(boss.pos + d * (boss.radius * 0.85), d * 155.0, 8.0, ArtPalette.S1_LEVIATHAN_CORE, false, "boss_orb", 16.0, 3.8, false, false)
			vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.S1_LEVIATHAN_CORE, "max_radius": 96.0, "duration": 0.28})

	if boss.blind_timer > 0.0:
		boss.state = "idle"
		var b_spd := boss.get_effective_speed()
		var confused := Vector2(cos(anim_t * 2.8 + float(boss.id)), sin(anim_t * 2.3 + float(boss.id) * 1.3)) * b_spd
		boss.vel = boss.vel.lerp(confused, clampf(dt * 3.0, 0.0, 1.0))
		boss.pos += boss.vel * dt
		boss.pos = _resolve_stage1_rock_collision(boss.pos, boss.radius)
		if boss.vel.length_squared() > 4.0:
			boss.rot = lerp_angle(boss.rot, boss.vel.angle(), clampf(dt * 4.0, 0.0, 1.0))
		_clamp_to_arena(boss, arena_r - 24.0)
	else:
		match boss.state:
			"idle":
				_leviathan_dash_cd -= dt
				var spd := boss.get_effective_speed() * (1.16 if boss.enraged else 1.0)
				if spd > 0.0:
					if not player.in_kelp_stealth and dist < float(bcfg["chase_range"]) and dist > 0.1:
						boss.vel = boss.vel.lerp(dir_to_p * spd, clampf(dt * 3.8, 0.0, 1.0))
						boss.rot = lerp_angle(boss.rot, dir_to_p.angle(), clampf(dt * 5.0, 0.0, 1.0))
					else:
						var patrol := Vector2(cos(anim_t * 0.45), sin(anim_t * 0.35)) * (spd * 0.65)
						boss.vel = boss.vel.lerp(patrol, clampf(dt * 2.2, 0.0, 1.0))
						if boss.vel.length_squared() > 4.0:
							boss.rot = lerp_angle(boss.rot, boss.vel.angle(), clampf(dt * 4.5, 0.0, 1.0))
					boss.pos += boss.vel * dt
					boss.pos = _resolve_stage1_rock_collision(boss.pos, boss.radius)
					_clamp_to_arena(boss, arena_r - 24.0)

				if not player.in_kelp_stealth and _leviathan_dash_cd <= 0.0 and dist < 440.0:
					boss.state = "charge_telegraph"
					boss.state_timer = float(bcfg["dash_telegraph"])
					boss.telegraph_dir = dir_to_p
					boss.rot = dir_to_p.angle()
					sfx_event.emit("boss_laser")

			"charge_telegraph":
				boss.state_timer -= dt
				if boss.state_timer <= 0.0:
					boss.state = "charging"
					boss.state_timer = float(bcfg["dash_duration"])
					boss.vel = boss.telegraph_dir * float(bcfg["dash_speed"])
					sfx_event.emit("dash")
					vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.S1_LEVIATHAN_CRIMSON, "max_radius": 110.0, "duration": 0.28})

			"charging":
				boss.state_timer -= dt
				var slow_m := 0.55 if boss.slow_timer > 0.0 else 1.0
				boss.pos += boss.vel * slow_m * dt
				boss.pos = _resolve_stage1_rock_collision(boss.pos, boss.radius)
				_clamp_to_arena(boss, arena_r - 24.0)
				if boss.state_timer <= 0.0:
					boss.state = "recover"
					boss.state_timer = 0.85
					boss.vel = Vector2.ZERO
					_leviathan_dash_cd = float(bcfg["dash_cd"]) * (0.82 if boss.enraged else 1.0)

			"recover":
				boss.state_timer -= dt
				if boss.state_timer <= 0.0:
					boss.state = "idle"

	# 与玩家碰撞：骨刺正撞格挡致盲；高阶/锯齿颚可反咬，同时承受利维坦撞击
	if player.pos.distance_to(boss.pos) <= player.radius + boss.radius:
		if _try_spine_counter_hit(boss):
			return
		if (ocean_tier >= 3 or player.has_organ("organ_jaws")) and player.attack_cd <= 0.0:
			_apply_player_bite(boss, 30.0)
			if not boss.alive:
				return
		var cdmg := float(bcfg["dash_dmg"]) if boss.state == "charging" else boss.contact_dmg
		_apply_stage1_player_hit(boss, cdmg)


func _step_stage1_projectiles(dt: float, arena_r: float) -> void:
	var i := projectiles.size() - 1
	while i >= 0:
		var proj: Dictionary = projectiles[i]
		var life := float(proj["life"]) - dt
		proj["life"] = life
		if life <= 0.0:
			projectiles.remove_at(i)
			i -= 1
			continue
		var ppos: Vector2 = proj["pos"]
		var pvel: Vector2 = proj["vel"]
		ppos += pvel * dt
		proj["pos"] = ppos
		if ppos.length() > arena_r + 80.0:
			projectiles.remove_at(i)
			i -= 1
			continue
		var is_friendly := bool(proj.get("friendly", false)) or String(proj.get("owner", "")) == "player"
		if is_friendly:
			var hit_target: StageEntity = null
			var prad := float(proj.get("radius", 5.5))
			for ent in entities:
				if not ent.alive:
					continue
				if not (ent.kind in ["plankton_diatom", "microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
					continue
				if ppos.distance_to(ent.pos) <= prad + ent.radius:
					hit_target = ent
					break
			if hit_target != null:
				var dmg := float(proj.get("dmg", 22.0))
				var dealt := hit_target.apply_damage(dmg)
				vfx_event.emit("burst", {"pos": ppos, "color": Color("#FFB347"), "count": 6, "radius": 18.0})
				if dealt > 0.0:
					vfx_event.emit("float_text", {
						"pos": hit_target.pos + Vector2(0.0, -20.0),
						"text": "刺镖 %d" % int(round(dealt)),
						"color": Color("#FFB347"),
					})
				_check_kin_rescue_bonus(hit_target)
				if not hit_target.alive:
					_handle_stage1_enemy_killed(hit_target)
					if phase != "playing":
						return
				projectiles.remove_at(i)
		elif ppos.distance_to(player.pos) <= float(proj.get("radius", 5.0)) + player.radius:
			var p_kind := String(proj.get("kind", ""))
			var attacker: StageEntity = ocean_boss_entity if p_kind != "rival_dart" else null
			projectiles.remove_at(i)
			_apply_stage1_player_hit(attacker, float(proj["dmg"]))
			if phase != "playing":
				return
		i -= 1


func _apply_player_bite(target: StageEntity, base_dmg: float) -> void:
	player.attack_cd = 0.42
	var dmg := base_dmg * player.get_bite_damage_multiplier()
	var dealt := target.apply_damage(dmg)
	if player.has_organ("organ_jaws"):
		target.burn_timer = maxf(target.burn_timer, 3.0)
		target.burn_dps = maxf(target.burn_dps, 6.0 * player.get_bite_damage_multiplier())
	vfx_event.emit("burst", {"pos": target.pos, "color": ArtPalette.APEX_PRIMARY, "count": 7, "radius": 22.0})
	if dealt > 0.0:
		vfx_event.emit("float_text", {
			"pos": target.pos + Vector2(0.0, -22.0),
			"text": "撕咬 %d" % int(round(dealt)),
			"color": ArtPalette.APEX_GOLD,
		})
	_check_kin_rescue_bonus(target)
	if not target.alive:
		_handle_stage1_enemy_killed(target)


func _try_spine_counter_hit(ent: StageEntity) -> bool:
	if not player.has_organ("organ_spines") or ent == null or not ent.alive:
		return false
	if not (ent.kind in ["microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]):
		return false
	var diff := player.pos - ent.pos
	if diff.length_squared() < 0.0001:
		return false
	var enemy_fwd := Vector2(cos(ent.rot), sin(ent.rot))
	var to_p := diff.normalized()
	var front_hit := enemy_fwd.dot(to_p) > 0.45
	if not front_hit:
		return false

	# 骨刺正撞巨颚：格挡撕咬伤害并刺盲敌人
	var dmg := 26.0 * player.get_damage_multiplier()
	if ent.blind_timer <= 2.6 or player.attack_cd <= 0.0:
		ent.apply_damage(dmg)
		player.attack_cd = maxf(player.attack_cd, 0.35)
		vfx_event.emit("burst", {"pos": ent.pos + enemy_fwd * (ent.radius * 0.6), "color": ArtPalette.APEX_GOLD, "count": 10, "radius": 28.0})
		vfx_event.emit("float_text", {
			"pos": ent.pos + Vector2(0.0, -28.0),
			"text": "戳眼致盲！",
			"color": ArtPalette.APEX_GOLD,
		})
		sfx_event.emit("hit")
		_check_kin_rescue_bonus(ent)
	ent.blind_timer = 3.2
	player.invuln_timer = maxf(player.invuln_timer, 0.35)
	player.vel = to_p * 115.0
	ent.vel = -to_p * 95.0
	if not ent.alive:
		_handle_stage1_enemy_killed(ent)
	return true


func _apply_stage1_player_hit(attacker: StageEntity, raw_dmg: float) -> void:
	if attacker != null and attacker.kind == "sting_jelly" and player.has_poison_immunity():
		if _poison_immune_text_cd <= 0.0:
			_poison_immune_text_cd = 1.2
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -26.0),
				"text": "毒刺免疫",
				"color": Color("#2ED573"),
			})
		return

	if raw_dmg <= 0.0 or player.invuln_timer > 0.0:
		return

	# 超导神经反应：受敌攻击自动触发免伤神经闪避 + 弹开 + 敌方减速
	if player.has_organ("organ_nerves") and player.nerve_dodge_cd <= 0.0:
		player.nerve_dodge_cd = 4.5
		player.invuln_timer = 0.65
		var away := Vector2.UP
		if attacker != null:
			away = (player.pos - attacker.pos).normalized()
			if away.length_squared() < 0.01:
				away = Vector2.UP
			attacker.slow_timer = maxf(attacker.slow_timer, 2.0)
		player.vel = away * 240.0
		player.pos += away * 22.0
		sfx_event.emit("dash")
		vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.S1_SONAR_GOLD, "max_radius": 74.0, "duration": 0.26})
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -28.0),
			"text": "神经闪避！",
			"color": ArtPalette.S1_SONAR_GOLD,
		})
		return

	var took_hp := player.take_damage(raw_dmg)
	var kb_dir := Vector2.UP
	if attacker != null:
		kb_dir = (player.pos - attacker.pos).normalized()
		if kb_dir.length_squared() < 0.01:
			kb_dir = Vector2.UP
	var kb_force := 125.0 * (1.0 - player.get_knockback_resist())
	player.vel += kb_dir * kb_force

	if took_hp:
		sfx_event.emit("hit")
		vfx_event.emit("shake", {"amp": 5.5, "dur": 0.16})
		vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.DANGER, "count": 10, "radius": 28.0})
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -24.0),
			"text": "-%d" % int(round(raw_dmg * (1.0 - player.get_damage_reduction()))),
			"color": ArtPalette.DANGER,
		})

	# 骨刺尖棘：受撞反弹 24 伤害
	if player.has_organ("organ_spines") and attacker != null and attacker.alive:
		var r_dmg := attacker.apply_damage(24.0)
		vfx_event.emit("burst", {"pos": attacker.pos, "color": ArtPalette.APEX_GOLD, "count": 8, "radius": 24.0})
		vfx_event.emit("float_text", {"pos": attacker.pos + Vector2(0.0, -20.0), "text": "反伤 %d" % int(round(r_dmg)), "color": ArtPalette.APEX_GOLD})
		if not attacker.alive:
			_handle_stage1_enemy_killed(attacker)

	# 毒棘珊瑚亚种：受击释毒反伤 14 并减速攻击者
	if player.subspecies == "venom_coral" and attacker != null and attacker.alive:
		attacker.apply_damage(14.0)
		attacker.slow_timer = maxf(attacker.slow_timer, 2.0)
		if not attacker.alive:
			_handle_stage1_enemy_killed(attacker)

	# 光合植物系：受击释放麻痹毒孢环减速周边敌人
	if player.metabolism == "autotroph":
		vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.TITAN_PRIMARY, "max_radius": 120.0, "duration": 0.30})
		for e in entities:
			if e.alive and e.kind in ["sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]:
				if e.pos.distance_to(player.pos) <= 120.0 + e.radius:
					e.slow_timer = maxf(e.slow_timer, 2.2)

	if player.hp <= 0.0:
		_trigger_defeat("生物体阵亡")


func _spawn_stage1_entity(kind: String, min_dist_from_player: float) -> void:
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TIDEPOOL)
	var p := _random_pos_in_arena(arena_r - 36.0, player.pos, min_dist_from_player)
	var rad := float(GameConfig.STAGE1_ENTITIES.get(kind, {}).get("radius", 12.0))
	p = _resolve_stage1_rock_collision(p, rad + 4.0)
	_spawn_stage1_entity_at(kind, p)


func _spawn_stage1_entity_at(kind: String, p: Vector2) -> void:
	if not GameConfig.STAGE1_ENTITIES.has(kind):
		return
	var cfg: Dictionary = GameConfig.STAGE1_ENTITIES[kind]
	var ent := _make_entity(kind, p, float(cfg["radius"]), float(cfg.get("hp", 0.0)))
	ent.entity_name = String(cfg.get("name", ""))
	ent.tier = int(cfg.get("tier", 0))
	ent.speed = float(cfg.get("speed", 0.0))
	ent.value = float(cfg.get("dna", 0.0))
	ent.heal_value = float(cfg.get("heal", 0.0))
	ent.score_value = int(cfg.get("score", 0))
	ent.contact_dmg = float(cfg.get("contact_dmg", 0.0))
	ent.rot = _rng.randf_range(0.0, TAU)
	entities.append(ent)


func _absorb_stage1_entity(ent: StageEntity) -> void:
	ent.alive = false
	var is_living_prey := ent.kind in ["plankton_diatom", "microbe_small", "sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom", "abyssal_leviathan"]
	var dna_gain := ent.value
	if is_living_prey:
		if player.metabolism == "heterotroph":
			dna_gain *= 1.35
		if player.subspecies == "abyss_maw":
			dna_gain *= 1.15
	dna += dna_gain
	score += ent.score_value

	# 经典 Spore 食性平衡追踪
	match ent.kind:
		"nutrient_green":
			player.shift_diet(-8.0)
		"nutrient_gold":
			player.shift_diet(-12.0)
		"nutrient_spiral":
			player.shift_diet(-5.0)
		"nutrient_star":
			player.shift_diet(-4.0)
		"nutrient_coral":
			player.shift_diet(-6.0)
		"nutrient_crystal":
			player.shift_diet(-3.0)
		"meat_chunk":
			player.shift_diet(8.0)
		"plankton_diatom":
			player.shift_diet(-6.0)
		"microbe_small":
			player.shift_diet(10.0)
		"sting_jelly":
			player.shift_diet(12.0)
		"microbe_predator":
			player.shift_diet(18.0)
		"reef_stalker":
			player.shift_diet(24.0)
		"rival_dart":
			player.shift_diet(14.0)
		"rival_venom":
			player.shift_diet(18.0)
		"abyssal_leviathan":
			player.shift_diet(32.0)

	# 繁衍能量充能
	var cfg: Dictionary = GameConfig.STAGE1_ENTITIES.get(ent.kind, {})
	var repro_gain := float(cfg.get("repro", 6.0))
	player.repro_energy = minf(100.0, player.repro_energy + repro_gain)

	# 击杀/吞噬回复生命
	var heal_amt := ent.heal_value
	if is_living_prey and ent.kind != "plankton_diatom":
		if player.metabolism == "heterotroph":
			heal_amt += 12.0
		if player.subspecies == "crimson_shark":
			heal_amt += 10.0
	if heal_amt > 0.0:
		player.heal(heal_amt)

	# 推进同类委托进度
	if STAGE1_PLANT_MINERAL_KINDS.has(ent.kind) or ent.kind == "plankton_diatom":
		_advance_quests("collect_algae", 1.0)
	if ent.kind in ["sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom"]:
		_advance_quests("hunt_threat", 1.0)

	var col := _get_stage1_food_color(ent.kind)
	if ent.kind in ["nutrient_gold", "nutrient_crystal", "meat_chunk", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom"]:
		sfx_event.emit("dna_chime")
	else:
		sfx_event.emit("pickup")

	vfx_event.emit("absorb", {"pos": ent.pos, "color": col})
	if int(round(dna_gain)) > 0:
		vfx_event.emit("float_text", {
			"pos": ent.pos + Vector2(0.0, -14.0),
			"text": "+%d 基因" % int(round(dna_gain)),
			"color": col,
		})

	# 任何活体生物死亡时爆出鲜红肉块供吞噬/同类争夺
	if is_living_prey and ent.kind != "abyssal_leviathan":
		_spawn_meat_burst(ent.pos, ent.kind)


func _handle_stage1_enemy_killed(ent: StageEntity) -> void:
	if ent.kind == "abyssal_leviathan":
		_handle_ocean_boss_defeated(ent)
	else:
		var drop_pos := ent.pos
		var drop_kind := ent.kind
		_check_kin_rescue_bonus(ent)
		_absorb_stage1_entity(ent)
		if drop_kind in ["sting_jelly", "microbe_predator", "reef_stalker", "rival_dart", "rival_venom"] and _count_entities("part_orb") < 3:
			var should_drop := (drop_kind == "reef_stalker") or (_rng.randf() < 0.55)
			if should_drop:
				_spawn_stage1_entity_at("part_orb", drop_pos)


func _handle_ocean_boss_defeated(boss: StageEntity) -> void:
	if ocean_boss_defeated:
		return
	boss.alive = false
	ocean_boss_defeated = true
	ocean_tier = 4
	player.ocean_tier = 4
	landfall_ready = true
	player.shift_diet(32.0)
	dna += boss.value
	score += boss.score_value
	player.heal(45.0)
	player.repro_energy = minf(100.0, player.repro_energy + 50.0)
	_spawn_meat_burst(boss.pos, "abyssal_leviathan")
	sfx_event.emit("victory")
	vfx_event.emit("shake", {"amp": 11.0, "dur": 0.32})
	vfx_event.emit("evolution_fanfare", {"pos": boss.pos, "color": ArtPalette.GOLD})
	vfx_event.emit("float_text", {
		"pos": boss.pos + Vector2(0.0, -44.0),
		"text": "深渊利维坦击败！可前往登岸浅滩！",
		"color": ArtPalette.GOLD,
	})


func _advance_quests(q_type: String, delta: float) -> void:
	if active_quests.is_empty() or delta <= 0.0:
		return
	for q in active_quests:
		if not (q is Dictionary):
			continue
		if String(q.get("status", "")) != "active":
			continue
		if String(q.get("type", "")) != q_type:
			continue
		var tgt := maxf(1.0, float(q.get("target", 1.0)))
		var prog := minf(tgt, float(q.get("progress", 0.0)) + delta)
		q["progress"] = prog
		if prog >= tgt:
			q["status"] = "completed"
			sfx_event.emit("dna_chime")
			vfx_event.emit("float_text", {
				"pos": player.pos + Vector2(0.0, -36.0),
				"text": "委托完成！点列表确认",
				"color": ArtPalette.S1_SONAR_GOLD,
			})


func _check_stage1_milestones() -> void:
	if phase != "playing":
		return
	if not _s1_metabolism_done and dna >= float(GameConfig.STAGE1_METABOLISM_DNA):
		_s1_metabolism_done = true
		_s1_mid_done = true
		_request_evolution("s1_metabolism")
	elif not _s1_organ1_done and dna >= float(GameConfig.STAGE1_ORGAN1_DNA):
		_s1_organ1_done = true
		_request_organ_evolution("s1_organ_1")
	elif not _s1_organ2_done and dna >= float(GameConfig.STAGE1_ORGAN2_DNA):
		_s1_organ2_done = true
		_ensure_ocean_boss_spawned()
		_request_organ_evolution("s1_organ_2")
	elif not _s1_organ3_done and dna >= float(GameConfig.STAGE1_ORGAN3_DNA):
		_s1_organ3_done = true
		_ensure_ocean_boss_spawned()
		_request_organ_evolution("s1_organ_3")
	elif landfall_ready and not _s1_end_done and player.pos.distance_to(GameConfig.STAGE1_SHORE_POS) <= GameConfig.STAGE1_SHORE_RADIUS:
		trigger_landfall()


# ==============================================================================
# Stage 2: LAND CREATURE & TRIBE（大陆生物与部落期）
# ==============================================================================

func _step_stage2(dt: float) -> void:
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TRIBE)

	# 持续刷新水晶与野兽
	for kind in ["energy_crystal", "tribal_beast"]:
		var cfg: Dictionary = GameConfig.STAGE2_ENTITIES[kind]
		_spawn_timers[kind] = float(_spawn_timers.get(kind, 1.5)) - dt
		if float(_spawn_timers[kind]) <= 0.0:
			_spawn_timers[kind] = float(cfg["spawn_interval"])
			if _count_entities(kind) < int(cfg["cap"]):
				var min_center := 155.0 if kind == "energy_crystal" else 220.0
				_spawn_stage2_entity(kind, min_center)

	# Pick 3 被动强化：Thorn Aura & Prism Beam
	_step_stage2_passive_traits(dt)

	# 3 名迷你部落随从编队、攻击与 6s 自动复活
	_step_stage2_followers(dt, arena_r)

	# 中央文明方尖碑能量光束注入与回血
	_obelisk_beam_active = false
	var dist_obelisk := player.pos.length()
	if dist_obelisk <= GameConfig.STAGE2_OBELISK_DEPOSIT_RADIUS:
		player.heal(GameConfig.STAGE2_OBELISK_HEAL_RATE * dt)
		for f_item in followers:
			if bool(f_item["alive"]):
				var fhp := minf(float(f_item["max_hp"]), float(f_item["hp"]) + GameConfig.STAGE2_OBELISK_HEAL_RATE * dt)
				f_item["hp"] = fhp
				f_item["hp_ratio"] = fhp / float(f_item["max_hp"])

		if carried_energy > 0:
			_obelisk_beam_active = true
			_deposit_accum += GameConfig.STAGE2_OBELISK_DEPOSIT_RATE * dt
			var whole := mini(carried_energy, int(floor(_deposit_accum)))
			if whole > 0:
				_deposit_accum -= float(whole)
				carried_energy -= whole
				obelisk_energy += float(whole)
				score += whole * 2
			_deposit_vfx_timer -= dt
			if _deposit_vfx_timer <= 0.0:
				_deposit_vfx_timer = 0.28
				sfx_event.emit("pickup")
				vfx_event.emit("burst", {"pos": Vector2(0.0, -34.0), "color": ArtPalette.GOLD, "count": 6, "radius": 24.0})

	# 实体更新（能量水晶 & 野兽）
	var i := entities.size() - 1
	while i >= 0:
		var ent: StageEntity = entities[i]
		if not ent.alive:
			entities.remove_at(i)
			i -= 1
			continue

		ent.tick_status(dt)
		var to_player := player.pos - ent.pos
		var dist := to_player.length()

		if ent.kind == "energy_crystal":
			var near_harvester := dist <= player.radius + ent.radius + 26.0
			if not near_harvester:
				for f_item in followers:
					if bool(f_item["alive"]) and (f_item["pos"] as Vector2).distance_to(ent.pos) <= ent.radius + 26.0:
						near_harvester = true
						break
			if near_harvester:
				var harvest_dps := ent.max_hp / 0.30
				ent.apply_damage(harvest_dps * dt)
				if not ent.alive:
					_reward_stage2_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue
		else:
			# tribal_beast / alpha_beast
			var aggro := 260.0 if ent.kind == "alpha_beast" else 210.0
			var spd := ent.get_effective_speed()
			if spd > 0.0:
				if dist < aggro and dist > 0.1:
					ent.vel = ent.vel.lerp((to_player / dist) * spd, clampf(dt * 5.5, 0.0, 1.0))
				else:
					var orbit := Vector2(cos(anim_t * 0.8 + float(ent.id)), sin(anim_t * 0.65 + float(ent.id) * 1.4)) * (spd * 0.42)
					ent.vel = ent.vel.lerp(orbit, clampf(dt * 2.4, 0.0, 1.0))
			else:
				ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 7.0, 0.0, 1.0))
			ent.pos += ent.vel * dt
			if ent.vel.length_squared() > 9.0:
				ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 7.0, 0.0, 1.0))
			_clamp_to_arena(ent, arena_r)

			# 与玩家接触伤害
			if dist <= player.radius + ent.radius:
				var kb_dir := to_player / maxf(dist, 0.1)
				if player.take_damage(ent.contact_dmg):
					player.vel += kb_dir * (115.0 * (1.0 - player.get_knockback_resist()))
					sfx_event.emit("hit")
					vfx_event.emit("shake", {"amp": 6.0, "dur": 0.16})
					vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.DANGER, "count": 10, "radius": 30.0})
					vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -26.0), "text": "-%d" % int(round(ent.contact_dmg)), "color": ArtPalette.DANGER})
				if player.hp <= 0.0:
					_trigger_defeat("生物体阵亡")
					return

			# 野兽对近身随从造成少量反击
			for f_item in followers:
				if not bool(f_item["alive"]):
					continue
				if (f_item["pos"] as Vector2).distance_to(ent.pos) <= ent.radius + 11.0:
					var fhp := float(f_item["hp"]) - ent.contact_dmg * 0.55 * dt
					f_item["hp"] = maxf(0.0, fhp)
					f_item["hp_ratio"] = float(f_item["hp"]) / float(f_item["max_hp"])
					if float(f_item["hp"]) <= 0.0:
						f_item["alive"] = false
						f_item["respawn_timer"] = GameConfig.STAGE2_FOLLOWER_RESPAWN_TIME
						vfx_event.emit("burst", {"pos": f_item["pos"], "color": ArtPalette.UI_SUBTEXT, "count": 8, "radius": 22.0})

		i -= 1

	_check_stage2_milestones()


func _step_stage2_passive_traits(dt: float) -> void:
	var off_trait := String(player.traits.get("offense", ""))
	if off_trait == "thorn_aura":
		_thorn_aura_timer -= dt
		if _thorn_aura_timer <= 0.0:
			_thorn_aura_timer = 0.70
			var hit_any := false
			for ent in entities:
				if not ent.alive or ent.kind == "energy_crystal":
					continue
				if ent.pos.distance_to(player.pos) <= 82.0 + ent.radius:
					ent.apply_damage(10.0)
					ent.slow_timer = maxf(ent.slow_timer, 1.1)
					hit_any = true
					if not ent.alive:
						_reward_stage2_entity(ent)
			if hit_any:
				vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.TITAN_PRIMARY, "max_radius": 86.0, "duration": 0.24})

	elif off_trait == "prism_beam":
		_prism_beam_timer -= dt
		if _prism_beam_timer <= 0.0:
			var target := _find_nearest_enemy(player.pos, 220.0, ["tribal_beast", "alpha_beast"])
			if target != null:
				_prism_beam_timer = 1.35
				target.apply_damage(26.0)
				sfx_event.emit("boss_laser")
				vfx_event.emit("beam", {"from": player.pos, "to": target.pos, "color": ArtPalette.QUANTUM_PRIMARY, "width": 4.5, "duration": 0.18})
				vfx_event.emit("burst", {"pos": target.pos, "color": ArtPalette.QUANTUM_VIOLET, "count": 7, "radius": 22.0})
				if not target.alive:
					_reward_stage2_entity(target)


func _step_stage2_followers(dt: float, arena_r: float) -> void:
	var has_claw := (String(player.traits.get("offense", "")) == "claw_pack")
	var dmg := 12.0 if has_claw else GameConfig.STAGE2_FOLLOWER_DMG
	var spd := 215.0 * (1.20 if has_claw else 1.0)

	for idx in range(followers.size()):
		var f_item: Dictionary = followers[idx]
		if not bool(f_item["alive"]):
			var rt := float(f_item["respawn_timer"]) - dt
			f_item["respawn_timer"] = rt
			if rt <= 0.0:
				f_item["alive"] = true
				f_item["hp"] = float(f_item["max_hp"])
				f_item["hp_ratio"] = 1.0
				f_item["pos"] = Vector2(cos(float(idx) * 2.1), sin(float(idx) * 2.1)) * 46.0
				vfx_event.emit("burst", {"pos": f_item["pos"], "color": ArtPalette.TITAN_PRIMARY, "count": 10, "radius": 24.0})
			continue

		var fpos: Vector2 = f_item["pos"]
		var atk_cd := maxf(0.0, float(f_item["atk_cd"]) - dt)
		f_item["atk_cd"] = atk_cd

		var target := _find_nearest_enemy(player.pos, GameConfig.STAGE2_FOLLOWER_RANGE + 35.0, ["tribal_beast", "alpha_beast"])
		if target == null:
			target = _find_nearest_enemy(player.pos, 115.0, ["energy_crystal"])

		var goal: Vector2
		if target != null:
			goal = target.pos
		else:
			var offset_ang := player.rot + PI + (float(idx) - 1.0) * 0.72
			goal = player.pos + Vector2(cos(offset_ang), sin(offset_ang)) * 46.0

		var diff := goal - fpos
		var d := diff.length()
		if d > 8.0:
			var step_v := (diff / d) * minf(spd * dt, d)
			fpos += step_v
			f_item["rot"] = lerp_angle(float(f_item["rot"]), diff.angle(), clampf(dt * 10.0, 0.0, 1.0))

		if fpos.length() > arena_r - 16.0:
			fpos = fpos.normalized() * (arena_r - 16.0)
		f_item["pos"] = fpos

		if target != null and target.alive and fpos.distance_to(target.pos) <= target.radius + 20.0 and atk_cd <= 0.0:
			f_item["atk_cd"] = GameConfig.STAGE2_FOLLOWER_ATK_CD
			target.apply_damage(dmg)
			vfx_event.emit("burst", {"pos": target.pos, "color": ArtPalette.APEX_GOLD if has_claw else ArtPalette.TITAN_PRIMARY, "count": 5, "radius": 18.0})
			if not target.alive:
				_reward_stage2_entity(target)


func _spawn_stage2_entity(kind: String, min_dist_center: float) -> void:
	var cfg: Dictionary = GameConfig.STAGE2_ENTITIES[kind]
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TRIBE)
	var p := _random_pos_in_arena(arena_r - 36.0, Vector2.ZERO, min_dist_center)
	if kind != "energy_crystal" and p.distance_to(player.pos) < 160.0:
		p = -p
	var ent := _make_entity(kind, p, float(cfg["radius"]), float(cfg["hp"]))
	ent.speed = float(cfg["speed"])
	ent.value = float(cfg["energy"])
	ent.heal_value = float(cfg.get("team_heal", 0.0))
	ent.score_value = int(cfg["score"])
	ent.contact_dmg = float(cfg.get("contact_dmg", 0.0))
	ent.rot = _rng.randf_range(0.0, TAU)
	entities.append(ent)


func _reward_stage2_entity(ent: StageEntity) -> void:
	ent.alive = false
	var gain := int(round(ent.value))
	var room := GameConfig.STAGE2_CARRY_CAP - carried_energy
	var added := mini(room, gain)
	carried_energy = mini(GameConfig.STAGE2_CARRY_CAP, carried_energy + gain)
	score += ent.score_value

	if ent.heal_value > 0.0:
		player.heal(ent.heal_value)
		for f_item in followers:
			if bool(f_item["alive"]):
				var fhp := minf(float(f_item["max_hp"]), float(f_item["hp"]) + ent.heal_value)
				f_item["hp"] = fhp
				f_item["hp_ratio"] = fhp / float(f_item["max_hp"])

	var col := ArtPalette.S2_CRYSTAL if ent.kind == "energy_crystal" else ArtPalette.GOLD
	sfx_event.emit("dna_chime" if ent.kind == "alpha_beast" else "pickup")
	vfx_event.emit("burst", {"pos": ent.pos, "color": col, "count": 12 if ent.kind != "energy_crystal" else 8, "radius": 30.0})
	var txt := "+%d 能量" % gain if added > 0 else "背囊已满！"
	vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -16.0), "text": txt, "color": col})


func _check_stage2_milestones() -> void:
	if phase != "playing":
		return
	if not _s2_mid_done and obelisk_energy >= float(GameConfig.STAGE2_MID_ENERGY):
		_s2_mid_done = true
		if _count_entities("alpha_beast") == 0:
			_spawn_stage2_entity("alpha_beast", 270.0)
			vfx_event.emit("float_text", {"pos": Vector2(0.0, -76.0), "text": "兽王现身！", "color": ArtPalette.APEX_PRIMARY})
		_request_evolution("s2_mid")
	elif not _s2_end_done and obelisk_energy >= float(GameConfig.STAGE2_TARGET_ENERGY):
		_s2_end_done = true
		obelisk_energy = float(GameConfig.STAGE2_TARGET_ENERGY)
		_request_evolution("s2_end")


# ==============================================================================
# Stage 3: PLANETARY CIVILIZATION（星球文明与星港期）
# ==============================================================================

func _step_stage3(dt: float) -> void:
	var civ_trait := String(player.traits.get("civ", ""))
	var energy_mult := 1.30 if civ_trait == "arcane_spire" else 1.0
	var turret_mult := 1.35 if civ_trait == "war_forge" else 1.0

	# 行星自然产电 + Bio Dome 自动回血
	var energy_rate := GameConfig.STAGE3_PASSIVE_ENERGY_RATE
	if civ_trait == "bio_dome" and planet_hp < planet_max_hp:
		planet_hp = minf(planet_max_hp, planet_hp + 2.2 * dt)

	# 6 轨道槽位建筑运作
	for i in range(planet_slots.size()):
		var slot: Dictionary = planet_slots[i]
		var btype := String(slot.get("type", ""))
		var lvl := int(slot.get("level", 0))
		if btype.is_empty() or lvl <= 0:
			continue
		var bdef := GameConfig.get_building_def(btype)
		var lvl_idx := clampi(lvl - 1, 0, 1)

		var eps: Array = bdef["energy_per_sec"]
		energy_rate += float(eps[lvl_idx])

		var aps: Array = bdef["ark_per_sec"]
		if float(aps[lvl_idx]) > 0.0:
			ark_progress = minf(GameConfig.STAGE3_TARGET_ARK, ark_progress + float(aps[lvl_idx]) * dt)

		var dmg_arr: Array = bdef["dmg"]
		var dmg_val := float(dmg_arr[lvl_idx])
		if dmg_val > 0.0:
			var cd_rem := maxf(0.0, float(slot.get("cd", 0.0)) - dt)
			if cd_rem <= 0.0:
				var rng_arr: Array = bdef["range"]
				var target := _find_nearest_meteor(slot["pos"] as Vector2, float(rng_arr[lvl_idx]))
				if target != null:
					var cd_arr: Array = bdef["cd"]
					slot["cd"] = float(cd_arr[lvl_idx])
					var final_dmg := dmg_val * (turret_mult if btype == "laser_turret" else 1.0)
					target.apply_damage(final_dmg)
					var beam_col := ArtPalette.S3_TURRET if btype == "laser_turret" else ArtPalette.GOLD
					sfx_event.emit("boss_laser")
					vfx_event.emit("beam", {"from": slot["pos"], "to": target.pos, "color": beam_col, "width": 4.0 if lvl == 1 else 5.5, "duration": 0.16})
					vfx_event.emit("burst", {"pos": target.pos, "color": beam_col, "count": 6, "radius": 20.0})
					if not target.alive:
						_destroy_meteor(target)
				else:
					slot["cd"] = 0.0
			else:
				slot["cd"] = cd_rem
		planet_slots[i] = slot

	planet_energy += energy_rate * energy_mult * dt

	# 陨石与星碎生成
	_spawn_timers["meteor"] = float(_spawn_timers.get("meteor", 2.0)) - dt
	if float(_spawn_timers["meteor"]) <= 0.0:
		_spawn_timers["meteor"] = GameConfig.get_meteor_spawn_interval(ark_progress)
		var heavy := (stage_time >= GameConfig.STAGE3_HEAVY_METEOR_TIME and _rng.randf() < 0.35)
		_spawn_stage3_meteor("meteor_heavy" if heavy else "meteor_small")

	_spawn_timers["star_shard"] = float(_spawn_timers.get("star_shard", 4.0)) - dt
	if float(_spawn_timers["star_shard"]) <= 0.0:
		_spawn_timers["star_shard"] = 4.6
		if _count_entities("star_shard") < GameConfig.STAGE3_SHARD_CAP:
			_spawn_stage3_star_shard()

	# 实体更新（陨石迫近行星 + 星碎轨道巡航）
	var pickup_r := player.get_pickup_radius(GameConfig.STAGE_PLANET)
	var idx := entities.size() - 1
	while idx >= 0:
		var ent: StageEntity = entities[idx]
		if not ent.alive:
			entities.remove_at(idx)
			idx -= 1
			continue

		ent.tick_status(dt)
		if ent.kind == "star_shard":
			var ang := ent.pos.angle() + 0.36 * dt
			var rad := clampf(ent.pos.length(), 165.0, 228.0)
			ent.pos = Vector2(cos(ang), sin(ang)) * rad
			if ent.pos.distance_to(player.pos) <= pickup_r + ent.radius:
				planet_energy += ent.value
				score += ent.score_value
				sfx_event.emit("pickup")
				vfx_event.emit("absorb", {"pos": ent.pos, "color": ArtPalette.GOLD})
				vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -14.0), "text": "+%d 能源" % int(round(ent.value)), "color": ArtPalette.GOLD})
				ent.alive = false
				entities.remove_at(idx)
				idx -= 1
				continue
		else:
			# meteor_small / meteor_heavy
			var to_center := -ent.pos
			var dist_c := to_center.length()
			if dist_c > 0.1:
				var desired := (to_center / dist_c) * ent.speed
				ent.vel = ent.vel.lerp(desired, clampf(dt * 3.5, 0.0, 1.0))
			ent.pos += ent.vel * dt
			ent.rot += dt * 1.4

			if ent.pos.length() <= GameConfig.STAGE3_PLANET_RADIUS + ent.radius:
				planet_hp = maxf(0.0, planet_hp - ent.contact_dmg)
				ent.alive = false
				sfx_event.emit("meteor_smash")
				vfx_event.emit("shake", {"amp": 8.0, "dur": 0.22})
				vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.S3_METEOR, "count": 16, "radius": 44.0})
				vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -18.0), "text": "-%d 生命" % int(round(ent.contact_dmg)), "color": ArtPalette.DANGER})
				entities.remove_at(idx)
				if planet_hp <= 0.0:
					_trigger_defeat("行星被摧毁")
					return
				idx -= 1
				continue
		idx -= 1

	# 检查 Star Ark 100% 飞升条件
	if not _s3_end_done and ark_progress >= GameConfig.STAGE3_TARGET_ARK and planet_hp > 0.0:
		_s3_end_done = true
		stage3_end_planet_hp_ratio = clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0)
		vfx_event.emit("float_text", {"pos": Vector2(0.0, -72.0), "text": "方舟完工！", "color": ArtPalette.GOLD})
		_request_evolution("s3_end")


func _spawn_stage3_meteor(kind: String) -> void:
	var cfg: Dictionary = GameConfig.STAGE3_ENTITIES[kind]
	var ang := _rng.randf_range(0.0, TAU)
	var spawn_r := GameConfig.get_arena_radius(GameConfig.STAGE_PLANET) + 12.0
	var p := Vector2(cos(ang), sin(ang)) * spawn_r
	var ent := _make_entity(kind, p, float(cfg["radius"]), float(cfg["hp"]))
	ent.speed = float(cfg["speed"])
	ent.vel = (-p.normalized()) * ent.speed
	ent.contact_dmg = float(cfg["planet_dmg"])
	ent.value = float(cfg["energy"])
	ent.score_value = int(cfg["score"])
	ent.rot = _rng.randf_range(0.0, TAU)
	entities.append(ent)


func _spawn_stage3_star_shard() -> void:
	var cfg: Dictionary = GameConfig.STAGE3_ENTITIES["star_shard"]
	var ang := _rng.randf_range(0.0, TAU)
	var rad := _rng.randf_range(172.0, 224.0)
	var ent := _make_entity("star_shard", Vector2(cos(ang), sin(ang)) * rad, float(cfg["radius"]), 0.0)
	ent.speed = float(cfg["speed"])
	ent.value = float(cfg["energy"])
	ent.score_value = int(cfg["score"])
	entities.append(ent)


func _destroy_meteor(ent: StageEntity) -> void:
	ent.alive = false
	planet_energy += ent.value
	score += ent.score_value
	sfx_event.emit("meteor_smash")
	vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.S3_METEOR, "count": 12, "radius": 34.0})
	vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -14.0), "text": "+%d 能源" % int(round(ent.value)), "color": ArtPalette.GOLD})


# ==============================================================================
# Stage 4: COSMIC VOYAGE & ASCENSION（宇宙航行与终极飞升）
# ==============================================================================

func _step_stage4(dt: float) -> void:
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_COSMOS)

	# 1. 4 颗可探索异星采集星光核心（Starlight Cores）
	for w in alien_worlds:
		if bool(w["harvested"]):
			continue
		var wpos: Vector2 = w["pos"]
		if player.pos.distance_to(wpos) <= GameConfig.STAGE4_WORLD_HARVEST_RADIUS:
			var prog := clampf(float(w["progress"]) + dt / GameConfig.STAGE4_WORLD_HARVEST_DURATION, 0.0, 1.0)
			w["progress"] = prog
			if prog >= 1.0:
				w["harvested"] = true
				harvested_cores += 1
				score += 150
				player.apply_core_buff(w["cfg"] as Dictionary)
				if boss_entity != null and boss_entity.alive:
					boss_entity.shield_ratio = GameConfig.get_boss_shield_ratio(harvested_cores)
				var wcol := ArtPalette.get_alien_color(String(w["color_key"]))
				sfx_event.emit("dna_chime")
				vfx_event.emit("evolution_fanfare", {"pos": wpos, "color": wcol})
				vfx_event.emit("float_text", {"pos": wpos + Vector2(0.0, -34.0), "text": String(w["buff_label"]), "color": ArtPalette.GOLD})
				vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -42.0), "text": "Boss 护盾 -10%！", "color": ArtPalette.QUANTUM_PRIMARY})

	# 2. 玩家终极形态自动索敌武器 + Aether Forge 环绕浮游炮
	_step_stage4_player_weapons(dt)
	_step_stage4_drones(dt)

	# 3. 更新 Boss 与虚空战机
	var idx := entities.size() - 1
	while idx >= 0:
		var ent: StageEntity = entities[idx]
		if not ent.alive:
			entities.remove_at(idx)
			idx -= 1
			continue

		var burn_dmg := ent.tick_status(dt)
		if burn_dmg > 0.0 and not ent.alive:
			_handle_stage4_enemy_killed(ent)
			entities.remove_at(idx)
			if phase != "playing":
				return
			idx -= 1
			continue

		if ent.kind == "void_dreadnought":
			_step_void_boss(ent, dt)
			if phase != "playing":
				return
		elif ent.kind == "void_fighter":
			var to_p := player.pos - ent.pos
			var dist := to_p.length()
			var spd := ent.get_effective_speed()
			if spd > 0.0 and dist > 0.1:
				ent.vel = ent.vel.lerp((to_p / dist) * spd, clampf(dt * 4.5, 0.0, 1.0))
			ent.pos += ent.vel * dt
			if ent.vel.length_squared() > 4.0:
				ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 8.0, 0.0, 1.0))
			_clamp_to_arena(ent, arena_r)

			if dist <= player.radius + ent.radius:
				if player.take_damage(14.0):
					sfx_event.emit("hit")
					vfx_event.emit("shake", {"amp": 5.5, "dur": 0.15})
					vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.DANGER, "count": 10, "radius": 26.0})
				if player.hp <= 0.0:
					_trigger_defeat("飞升体陨落")
					return
		idx -= 1

	# 4. 更新全部友好与敌对弹幕
	_step_stage4_projectiles(dt, arena_r)


func _step_stage4_player_weapons(_dt: float) -> void:
	if player.attack_cd > 0.0:
		return
	var target := _find_nearest_enemy(player.pos, GameConfig.STAGE4_AUTO_FIRE_RANGE, ["void_fighter", "void_dreadnought"])
	if target == null:
		return

	var form_id := player.get_ultimate_form()
	if form_id.is_empty():
		form_id = "star_dragon"
	var fdef := GameConfig.get_form_def(form_id)
	var base_dmg := float(fdef.get("atk_dmg", 24.0)) * player.get_damage_multiplier()
	var count := int(fdef.get("atk_projectiles", 1))
	var cd := float(fdef.get("atk_cd", 0.40))
	var pierce := bool(fdef.get("atk_pierce", false))
	var homing := bool(fdef.get("atk_homing", false))
	player.attack_cd = cd

	var aim := (target.pos - player.pos).normalized()
	var perp := Vector2(-aim.y, aim.x)
	var pcol := ArtPalette.APEX_GOLD
	var pkind := "bolt"
	var pspd := 430.0
	var prad := 6.5

	match form_id:
		"star_dragon":
			pcol = ArtPalette.APEX_GOLD
			pkind = "fireball"
			pspd = 450.0
		"gaia_titan":
			pcol = ArtPalette.TITAN_PRIMARY
			pkind = "orb"
			pspd = 390.0
			prad = 8.5
		"cyber_leviathan":
			pcol = ArtPalette.QUANTUM_PRIMARY
			pkind = "railgun"
			pspd = 480.0
		"quantum_seraph":
			pcol = ArtPalette.QUANTUM_VIOLET
			pkind = "seraph"
			pspd = 460.0

	if count == 2:
		for sd in [-1.0, 1.0]:
			_spawn_projectile(player.pos + perp * (sd * 11.0), aim * pspd, prad, pcol, true, pkind, base_dmg, 1.3, pierce, homing)
	elif count == 3:
		for spread in [-0.17, 0.0, 0.17]:
			_spawn_projectile(player.pos + aim * 12.0, aim.rotated(spread) * pspd, prad, pcol, true, pkind, base_dmg, 1.25, pierce, homing)
	else:
		_spawn_projectile(player.pos + aim * 14.0, aim * pspd, prad, pcol, true, pkind, base_dmg, 1.45, pierce, homing)


func _step_stage4_drones(dt: float) -> void:
	var count := int(player.core_buffs.get("drone_count", 0))
	_drone_positions.clear()
	if count <= 0:
		return
	for i in range(count):
		var a := anim_t * 2.6 + TAU * float(i) / float(count)
		_drone_positions.append(player.pos + Vector2(cos(a), sin(a)) * 52.0)

	_drone_fire_cd -= dt
	if _drone_fire_cd <= 0.0:
		var target := _find_nearest_enemy(player.pos, 320.0, ["void_fighter", "void_dreadnought"])
		if target != null:
			_drone_fire_cd = GameConfig.STAGE4_DRONE_FIRE_CD
			var dmg := GameConfig.STAGE4_DRONE_DMG * player.get_damage_multiplier()
			for dpos in _drone_positions:
				var dir := (target.pos - (dpos as Vector2)).normalized()
				_spawn_projectile(dpos as Vector2, dir * 470.0, 5.0, ArtPalette.QUANTUM_PRIMARY, true, "railgun", dmg, 1.1, false, false)


func _step_void_boss(boss: StageEntity, dt: float) -> void:
	var bcfg := GameConfig.STAGE4_BOSS
	if not boss.phase2 and boss.get_hp_ratio() <= float(bcfg["phase2_hp_ratio"]):
		boss.phase2 = true
		sfx_event.emit("evolve")
		vfx_event.emit("shake", {"amp": 10.0, "dur": 0.30})
		vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.VOID_ENRAGED, "max_radius": 180.0, "duration": 0.45})
		vfx_event.emit("float_text", {"pos": boss.pos + Vector2(0.0, -56.0), "text": "二阶段：狂暴！", "color": ArtPalette.VOID_ENRAGED})

	# Phase 2 定时召唤虚空战机
	if boss.phase2:
		_boss_summon_cd -= dt
		if _boss_summon_cd <= 0.0:
			_boss_summon_cd = float(bcfg["summon_cd"])
			var cur_fighters := _count_entities("void_fighter")
			var to_spawn := mini(int(bcfg["summon_count"]), int(bcfg["fighter_cap"]) - cur_fighters)
			for k in range(to_spawn):
				var ang := _rng.randf_range(0.0, TAU)
				var sp := boss.pos + Vector2(cos(ang), sin(ang)) * 76.0
				var f := _make_entity("void_fighter", sp, float(bcfg["fighter_radius"]), float(bcfg["fighter_hp"]))
				f.speed = float(bcfg["fighter_speed"])
				f.heal_value = float(bcfg["fighter_drop_heal"])
				f.score_value = int(bcfg["fighter_score"])
				entities.append(f)
				vfx_event.emit("burst", {"pos": sp, "color": ArtPalette.VOID_SHIELD, "count": 8, "radius": 24.0})

	var to_p := player.pos - boss.pos
	var dist := to_p.length()
	var dir_to_p := to_p / maxf(dist, 0.1)

	match boss.state:
		"idle":
			_boss_orb_cd -= dt
			_boss_dash_cd -= dt
			var spd := boss.get_effective_speed()
			if spd > 0.0:
				var desired_pos := player.pos.limit_length(float(bcfg["roam_radius"]))
				var move_diff := desired_pos - boss.pos
				if move_diff.length() > 14.0:
					boss.vel = boss.vel.lerp(move_diff.normalized() * spd, clampf(dt * 3.5, 0.0, 1.0))
				else:
					boss.vel = boss.vel.lerp(Vector2.ZERO, clampf(dt * 4.0, 0.0, 1.0))
				boss.pos += boss.vel * dt
				boss.rot = lerp_angle(boss.rot, dir_to_p.angle(), clampf(dt * 5.0, 0.0, 1.0))

			if _boss_dash_cd <= 0.0 and dist < 440.0:
				boss.state = "dash_telegraph"
				boss.state_timer = float(bcfg["dash_telegraph"])
				boss.telegraph_dir = dir_to_p
				boss.rot = dir_to_p.angle()
				sfx_event.emit("boss_laser")
			elif _boss_orb_cd <= 0.0:
				boss.state = "barrage_telegraph"
				boss.state_timer = float(bcfg["orb_telegraph"])
				boss.telegraph_dir = dir_to_p
				sfx_event.emit("boss_laser")

		"barrage_telegraph":
			boss.state_timer -= dt
			boss.rot = lerp_angle(boss.rot, dir_to_p.angle(), clampf(dt * 6.0, 0.0, 1.0))
			if boss.state_timer <= 0.0:
				var orb_count := int(bcfg["orb_count_p2"]) if boss.phase2 else int(bcfg["orb_count_p1"])
				var orb_spd := float(bcfg["orb_speed"])
				var orb_dmg := float(bcfg["orb_dmg"])
				var offset := (PI / float(orb_count)) * float(_boss_orb_parity % 2)
				_boss_orb_parity += 1
				var base_a := dir_to_p.angle() + offset
				for k in range(orb_count):
					var a := base_a + TAU * float(k) / float(orb_count)
					var d := Vector2(cos(a), sin(a))
					_spawn_projectile(boss.pos + d * (boss.radius * 0.8), d * orb_spd, 8.0, ArtPalette.VOID_CORE, false, "boss_orb", orb_dmg, 4.2, false, false)
				vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.VOID_CORE, "max_radius": 92.0, "duration": 0.28})
				_boss_orb_cd = float(bcfg["orb_cd_p2"]) if boss.phase2 else float(bcfg["orb_cd_p1"])
				boss.state = "idle"

		"dash_telegraph":
			boss.state_timer -= dt
			if boss.state_timer <= 0.0:
				boss.state = "dashing"
				boss.state_timer = float(bcfg["dash_duration"])
				boss.vel = boss.telegraph_dir * float(bcfg["dash_speed"])
				sfx_event.emit("pulse")
				vfx_event.emit("ring", {"pos": boss.pos, "color": ArtPalette.VOID_ENRAGED, "max_radius": 110.0, "duration": 0.26})

		"dashing":
			boss.state_timer -= dt
			var dash_mult := 0.55 if boss.slow_timer > 0.0 else 1.0
			boss.pos += boss.vel * dash_mult * dt
			var max_r := GameConfig.get_arena_radius(GameConfig.STAGE_COSMOS) - boss.radius - 16.0
			if boss.pos.length() > max_r:
				boss.pos = boss.pos.normalized() * max_r
			if boss.state_timer <= 0.0:
				boss.state = "recover"
				boss.state_timer = float(bcfg["dash_recover"])
				boss.vel = Vector2.ZERO
				_boss_dash_cd = float(bcfg["dash_cd"])

		"recover":
			boss.state_timer -= dt
			if boss.state_timer <= 0.0:
				boss.state = "idle"

	# Boss 碰撞伤害
	if player.pos.distance_to(boss.pos) <= player.radius + boss.radius:
		var cdmg := float(bcfg["dash_dmg"]) if boss.state == "dashing" else 18.0
		if player.take_damage(cdmg):
			var kb := (player.pos - boss.pos).normalized()
			player.vel += kb * (160.0 * (1.0 - player.get_knockback_resist()))
			sfx_event.emit("hit")
			vfx_event.emit("shake", {"amp": 7.5, "dur": 0.20})
			vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.DANGER, "count": 12, "radius": 32.0})
			vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -28.0), "text": "-%d" % int(round(cdmg)), "color": ArtPalette.DANGER})
		if player.hp <= 0.0:
			_trigger_defeat("飞升体陨落")


func _step_stage4_projectiles(dt: float, arena_r: float) -> void:
	var i := projectiles.size() - 1
	while i >= 0:
		var proj: Dictionary = projectiles[i]
		var life := float(proj["life"]) - dt
		proj["life"] = life
		if life <= 0.0:
			projectiles.remove_at(i)
			i -= 1
			continue

		var friendly := bool(proj["friendly"])
		var ppos: Vector2 = proj["pos"]
		var pvel: Vector2 = proj["vel"]
		var slow_t := maxf(0.0, float(proj.get("slow_timer", 0.0)) - dt)
		proj["slow_timer"] = slow_t

		if friendly and bool(proj.get("homing", false)):
			var tgt := _find_nearest_enemy(ppos, 420.0, ["void_fighter", "void_dreadnought"])
			if tgt != null:
				var desired := (tgt.pos - ppos).normalized() * pvel.length()
				pvel = pvel.lerp(desired, clampf(dt * 7.5, 0.0, 1.0))
				proj["vel"] = pvel

		var move_mult := 0.50 if (not friendly and slow_t > 0.0) else 1.0
		ppos += pvel * move_mult * dt
		proj["pos"] = ppos

		if ppos.length() > arena_r + 120.0:
			projectiles.remove_at(i)
			i -= 1
			continue

		var remove_proj := false
		if friendly:
			var hit_ids: Array = proj["hit_ids"]
			for ent in entities:
				if not ent.alive:
					continue
				if hit_ids.has(ent.id):
					continue
				if ppos.distance_to(ent.pos) <= float(proj["radius"]) + ent.radius:
					var dealt := ent.apply_damage(float(proj["dmg"]))
					hit_ids.append(ent.id)
					if ent.kind == "void_dreadnought":
						sfx_event.emit("boss_hit")
					vfx_event.emit("burst", {"pos": ppos, "color": proj["color"], "count": 5, "radius": 18.0})
					if dealt > 0.0 and ent.kind == "void_dreadnought" and int(anim_t * 10.0) % 2 == 0:
						vfx_event.emit("float_text", {"pos": ppos + Vector2(0.0, -12.0), "text": "%d" % int(round(dealt)), "color": ArtPalette.GOLD})
					if not ent.alive:
						_handle_stage4_enemy_killed(ent)
						if phase != "playing":
							return
					if not bool(proj.get("pierce", false)):
						remove_proj = true
						break
		else:
			if ppos.distance_to(player.pos) <= float(proj["radius"]) + player.radius:
				remove_proj = true
				var dmg := float(proj["dmg"])
				if player.take_damage(dmg):
					sfx_event.emit("hit")
					vfx_event.emit("shake", {"amp": 5.5, "dur": 0.16})
					vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.VOID_CORE, "count": 10, "radius": 26.0})
					vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -24.0), "text": "-%d" % int(round(dmg)), "color": ArtPalette.DANGER})
				if player.hp <= 0.0:
					_trigger_defeat("飞升体陨落")
					return

		if remove_proj:
			projectiles.remove_at(i)
		i -= 1


func _handle_stage4_enemy_killed(ent: StageEntity) -> void:
	ent.alive = false
	score += ent.score_value
	if ent.kind == "void_fighter":
		player.heal(ent.heal_value)
		sfx_event.emit("pickup")
		vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.TITAN_PRIMARY, "count": 12, "radius": 30.0})
		vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -16.0), "text": "+%d 生命" % int(round(ent.heal_value)), "color": ArtPalette.TITAN_PRIMARY})
	elif ent.kind == "void_dreadnought":
		vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -40.0), "text": "虚空无畏舰被击败！", "color": ArtPalette.GOLD})
		_trigger_victory()


# ==============================================================================
# 四阶段统一 PULSE / NOVA 技能分发
# ==============================================================================

func _try_trigger_pulse() -> bool:
	if phase != "playing" or player.pulse_cd > 0.0:
		return false

	player.pulse_max_cd = player.get_pulse_max_cd(current_stage)
	player.pulse_cd = player.pulse_max_cd
	player.pulse_flash = 1.0
	sfx_event.emit("pulse")
	vfx_event.emit("shake", {"amp": 5.0, "dur": 0.15})

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			_pulse_stage1()
		GameConfig.STAGE_TRIBE:
			_pulse_stage2()
		GameConfig.STAGE_PLANET:
			_pulse_stage3()
		GameConfig.STAGE_COSMOS:
			_pulse_stage4()
	return true


func _pulse_stage1() -> void:
	_advance_quests("pulse_demo", 1.0)

	# 涡流推进鳍：脉冲附带强力涡流冲刺 + 24 护盾
	if player.has_organ("organ_jets"):
		player.jet_dash_timer = 0.26
		var dash_dir := Vector2(cos(player.rot), sin(player.rot))
		player.vel = dash_dir * 380.0
		var sh := 24.0 + (12.0 if player.subspecies == "iron_nautilus" else 0.0)
		player.grant_shield(sh, 3.0)
		sfx_event.emit("dash")
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -30.0),
			"text": "涡流冲刺 +%d护盾" % int(round(sh)),
			"color": ArtPalette.S1_CURRENT_FLOW,
		})
	elif player.subspecies == "iron_nautilus":
		player.grant_shield(12.0, 2.8)
		vfx_event.emit("float_text", {
			"pos": player.pos + Vector2(0.0, -28.0),
			"text": "+12 护盾",
			"color": ArtPalette.SUB_IRON_NAUTILUS,
		})

	var base_dmg := GameConfig.STAGE1_PULSE_DMG + (14.0 if player.has_organ("organ_spines") else 0.0)
	var dmg := base_dmg * player.get_pulse_damage_multiplier()
	var ring_col := ArtPalette.SUB_LUMINOUS_EEL if player.subspecies == "luminous_eel" else ArtPalette.S1_ACCENT
	vfx_event.emit("ring", {"pos": player.pos, "color": ring_col, "max_radius": GameConfig.STAGE1_PULSE_RADIUS, "duration": 0.34})

	var hit_enemies: Array[StageEntity] = []
	for ent in entities:
		if not ent.alive:
			continue
		if ent.kind == "ocean_kin" or ent.kind == "thermal_vent":
			continue
		var diff := ent.pos - player.pos
		var d := diff.length()
		if STAGE1_PASSIVE_FOOD_KINDS.has(ent.kind) or ent.kind == "plankton_diatom":
			if d <= GameConfig.STAGE1_PULSE_PULL_RADIUS and d > 0.1:
				ent.vel += (-diff / d) * 265.0
		elif d <= GameConfig.STAGE1_PULSE_RADIUS + ent.radius:
			var push_dir := diff / maxf(d, 0.1)
			var is_boss := (ent.kind == "abyssal_leviathan")
			var kb_scale := 0.25 if is_boss else 1.0
			ent.pos += push_dir * minf(GameConfig.STAGE1_PULSE_KNOCKBACK * 0.45 * kb_scale, 70.0)
			ent.vel = push_dir * (GameConfig.STAGE1_PULSE_KNOCKBACK * kb_scale)
			ent.stun_timer = maxf(ent.stun_timer, 0.20 if is_boss else 0.45)
			ent.apply_damage(dmg)
			hit_enemies.append(ent)
			vfx_event.emit("burst", {"pos": ent.pos, "color": ring_col, "count": 7, "radius": 22.0})
			_check_kin_rescue_bonus(ent)
			if not ent.alive:
				_handle_stage1_enemy_killed(ent)
				if phase != "playing":
					return

	# 荧光电鳗亚种：脉冲附带连锁高压电弧
	if player.subspecies == "luminous_eel" and not hit_enemies.is_empty():
		var prev_pos := player.pos
		var chain_cap := mini(3, hit_enemies.size())
		for k in range(chain_cap):
			var tgt := hit_enemies[k]
			vfx_event.emit("beam", {"from": prev_pos, "to": tgt.pos, "color": ArtPalette.SUB_LUMINOUS_EEL, "width": 4.0, "duration": 0.20})
			prev_pos = tgt.pos
			if tgt.alive:
				tgt.apply_damage(10.0 * player.get_damage_multiplier())
				if not tgt.alive:
					_handle_stage1_enemy_killed(tgt)
					if phase != "playing":
						return

	_check_stage1_milestones()


func _pulse_stage2() -> void:
	var body_trait := String(player.traits.get("body", ""))
	var mult := player.get_pulse_damage_multiplier()

	if body_trait == "ion_flagella":
		# QUANTUM ARC ZAP: 200px 连锁最多 4 名敌人
		vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.QUANTUM_PRIMARY, "max_radius": 200.0, "duration": 0.34})
		var enemies := _get_enemies_in_radius(player.pos, 200.0, ["tribal_beast", "alpha_beast"])
		var prev := player.pos
		var hits := mini(4, enemies.size())
		for k in range(hits):
			var tgt: StageEntity = enemies[k]
			tgt.apply_damage(36.0 * mult)
			tgt.slow_timer = maxf(tgt.slow_timer, 2.0)
			vfx_event.emit("beam", {"from": prev, "to": tgt.pos, "color": ArtPalette.QUANTUM_PRIMARY, "width": 5.0, "duration": 0.22})
			vfx_event.emit("burst", {"pos": tgt.pos, "color": ArtPalette.QUANTUM_VIOLET, "count": 8, "radius": 24.0})
			prev = tgt.pos
			if not tgt.alive:
				_reward_stage2_entity(tgt)
		_shatter_crystals_in_radius(player.pos, 165.0)
		return

	var radius := 155.0
	var dmg := 44.0 * mult
	var stun_dur := 0.50
	var kb := 85.0
	var ring_col := ArtPalette.APEX_PRIMARY

	if body_trait == "shell_carapace":
		radius = 145.0
		dmg = 34.0 * mult
		stun_dur = 0.25
		kb = 150.0
		ring_col = ArtPalette.TITAN_PRIMARY
		player.grant_shield(28.0, 3.2)
		vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -30.0), "text": "+28 护盾", "color": ArtPalette.TITAN_PRIMARY})
	elif body_trait != "spike_fangs":
		radius = 150.0
		dmg = 36.0 * mult
		ring_col = ArtPalette.GOLD

	vfx_event.emit("ring", {"pos": player.pos, "color": ring_col, "max_radius": radius, "duration": 0.34})
	for ent in entities:
		if not ent.alive:
			continue
		var diff := ent.pos - player.pos
		var d := diff.length()
		if d > radius + ent.radius:
			continue
		if ent.kind == "energy_crystal":
			ent.apply_damage(999.0)
			_reward_stage2_entity(ent)
		else:
			var push_dir := diff / maxf(d, 0.1)
			ent.vel = push_dir * kb
			ent.stun_timer = maxf(ent.stun_timer, stun_dur)
			ent.apply_damage(dmg)
			vfx_event.emit("burst", {"pos": ent.pos, "color": ring_col, "count": 9, "radius": 26.0})
			if not ent.alive:
				_reward_stage2_entity(ent)


func _shatter_crystals_in_radius(center: Vector2, rad: float) -> void:
	for ent in entities:
		if ent.alive and ent.kind == "energy_crystal" and ent.pos.distance_to(center) <= rad + ent.radius:
			ent.apply_damage(999.0)
			_reward_stage2_entity(ent)


func _pulse_stage3() -> void:
	var dmg := GameConfig.STAGE3_PULSE_DMG * player.get_pulse_damage_multiplier()
	vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.S3_ACCENT, "max_radius": GameConfig.STAGE3_PULSE_RADIUS, "duration": 0.34})
	for ent in entities:
		if not ent.alive or ent.kind == "star_shard":
			continue
		var d := ent.pos.distance_to(player.pos)
		if d <= GameConfig.STAGE3_PULSE_RADIUS + ent.radius:
			var out_dir := ent.pos.normalized() if ent.pos.length_squared() > 1.0 else Vector2.UP
			ent.pos += out_dir * GameConfig.STAGE3_PULSE_KNOCKBACK
			ent.vel = out_dir * 65.0
			ent.apply_damage(dmg)
			vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.GOLD, "count": 10, "radius": 28.0})
			if not ent.alive:
				_destroy_meteor(ent)


func _pulse_stage4() -> void:
	var form_id := player.get_ultimate_form()
	if form_id.is_empty():
		form_id = "star_dragon"
	var mult := player.get_pulse_damage_multiplier()
	vfx_event.emit("shake", {"amp": 8.0, "dur": 0.24})

	match form_id:
		"star_dragon":
			var rad := 215.0
			var dmg := 130.0 * mult
			vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.APEX_PRIMARY, "max_radius": rad, "duration": 0.40})
			vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.APEX_GOLD, "count": 18, "radius": 65.0})
			for ent in entities:
				if not ent.alive:
					continue
				if ent.pos.distance_to(player.pos) <= rad + ent.radius:
					ent.apply_damage(dmg)
					ent.burn_timer = 3.0
					ent.burn_dps = (30.0 * mult) / 3.0
					vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.APEX_GOLD, "count": 10, "radius": 30.0})
					if not ent.alive:
						_handle_stage4_enemy_killed(ent)
						if phase != "playing":
							return

		"gaia_titan":
			var rad := 205.0
			var dmg := 98.0 * mult
			player.heal(48.0)
			player.grant_shield(40.0, 4.0)
			vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.TITAN_PRIMARY, "max_radius": rad, "duration": 0.42})
			vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -34.0), "text": "+48 生命 +40 护盾", "color": ArtPalette.TITAN_PRIMARY})
			for ent in entities:
				if not ent.alive:
					continue
				if ent.pos.distance_to(player.pos) <= rad + ent.radius:
					ent.apply_damage(dmg)
					vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.TITAN_PRIMARY, "count": 10, "radius": 28.0})
					if not ent.alive:
						_handle_stage4_enemy_killed(ent)
						if phase != "playing":
							return

		"cyber_leviathan":
			var dmg := 28.0 * mult
			vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.BTN_BLUE, "max_radius": 135.0, "duration": 0.32})
			for k in range(8):
				var a := player.rot + TAU * float(k) / 8.0
				var d := Vector2(cos(a), sin(a))
				_spawn_projectile(player.pos + d * 16.0, d * 360.0, 7.5, ArtPalette.QUANTUM_PRIMARY, true, "torpedo", dmg, 2.8, false, true)

		"quantum_seraph":
			var rad := 225.0
			var dmg := 118.0 * mult
			vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.QUANTUM_VIOLET, "max_radius": rad, "duration": 0.44})
			for ent in entities:
				if not ent.alive:
					continue
				if ent.pos.distance_to(player.pos) <= rad + ent.radius:
					ent.apply_damage(dmg)
					ent.slow_timer = maxf(ent.slow_timer, 2.5)
					vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.QUANTUM_PRIMARY, "count": 10, "radius": 30.0})
					if not ent.alive:
						_handle_stage4_enemy_killed(ent)
						if phase != "playing":
							return
			for proj in projectiles:
				if not bool(proj["friendly"]):
					proj["slow_timer"] = maxf(float(proj.get("slow_timer", 0.0)), 2.5)


# ==============================================================================
# 进化请求与胜负结算
# ==============================================================================

func _request_evolution(pick_id: String) -> void:
	pending_pick_id = pick_id
	pending_choices = GameConfig.get_evolution_choices(pick_id)
	phase = "evolution_pick"
	sfx_event.emit("evolve")
	evolution_requested.emit(pick_id, pending_choices, player.get_signature_form())


func _request_organ_evolution(pick_id: String) -> void:
	pending_pick_id = pick_id
	pending_choices = GameConfig.get_organ_choices(player.organs, _rng)
	phase = "evolution_pick"
	sfx_event.emit("evolve")
	evolution_requested.emit(pick_id, pending_choices, player.get_signature_form())


func _trigger_victory() -> void:
	phase = "victory"
	var stars := GameConfig.calculate_victory_stars(
		harvested_cores,
		stage3_end_planet_hp_ratio,
		player.get_hp_ratio(),
		run_time
	)
	var diet_type := player.get_diet_type()
	var diet_card := player.get_diet_card()
	last_summary = {
		"victory": true,
		"stage_reached": GameConfig.STAGE_COSMOS,
		"stars": stars,
		"score": score,
		"run_time": run_time,
		"form_id": player.get_ultimate_form(),
		"signature_bonus": player.signature_bonus,
		"picked_traits": player.picked_trait_ids.duplicate(),
		"discovered_subspecies": player.discovered_subspecies.duplicate(),
		"diet_type": diet_type,
		"diet_card_name": String(diet_card.get("name", "")),
		"harvested_cores": harvested_cores,
		"planet_hp_ratio": stage3_end_planet_hp_ratio,
		"player_hp_ratio": player.get_hp_ratio(),
		"defeat_reason": "",
	}
	sfx_event.emit("victory")
	vfx_event.emit("evolution_fanfare", {"pos": player.pos, "color": ArtPalette.GOLD})
	run_ended.emit(true, last_summary)


func _trigger_defeat(reason: String) -> void:
	phase = "defeat"
	defeat_reason = reason
	var diet_type := player.get_diet_type()
	var diet_card := player.get_diet_card()
	last_summary = {
		"victory": false,
		"stage_reached": current_stage,
		"stars": 0,
		"score": score,
		"run_time": run_time,
		"form_id": player.get_ultimate_form(),
		"signature_bonus": player.signature_bonus,
		"picked_traits": player.picked_trait_ids.duplicate(),
		"discovered_subspecies": player.discovered_subspecies.duplicate(),
		"diet_type": diet_type,
		"diet_card_name": String(diet_card.get("name", "")),
		"harvested_cores": harvested_cores,
		"planet_hp_ratio": clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0),
		"player_hp_ratio": player.get_hp_ratio(),
		"defeat_reason": reason,
	}
	sfx_event.emit("defeat")
	vfx_event.emit("shake", {"amp": 9.0, "dur": 0.28})
	run_ended.emit(false, last_summary)


# ==============================================================================
# HUD 与渲染状态快照输出（100% 对齐 PRD 6.3 & 6.4 & PRD_OCEAN_V2 2.7）
# ==============================================================================

func get_backdrop_extra_state() -> Dictionary:
	return {
		"sunbeams": GameConfig.STAGE1_SUNBEAMS,
		"kelp_patches": GameConfig.STAGE1_KELP_PATCHES,
		"currents": GameConfig.STAGE1_CURRENTS,
		"shore_pos": GameConfig.STAGE1_SHORE_POS,
		"shore_radius": GameConfig.STAGE1_SHORE_RADIUS,
		"landfall_ready": landfall_ready,
	}


func get_stage1_target_zoom() -> float:
	var idx := clampi(ocean_tier, 0, GameConfig.STAGE1_TIER_ZOOMS.size() - 1)
	var base_zoom: float = GameConfig.STAGE1_TIER_ZOOMS[idx]
	if player.has_organ("organ_vision"):
		base_zoom -= 0.08
	return maxf(0.62, base_zoom)


func get_hud_snapshot() -> Dictionary:
	var meta := GameConfig.get_stage_meta(current_stage)
	var goal_label := ""
	var goal_ratio := 0.0
	var goal_color := ArtPalette.S1_NUTRIENT_GREEN
	var hp_ratio := player.get_hp_ratio()
	var hp_label := "生命 %d/%d" % [int(ceil(player.hp)), int(round(player.max_hp))]
	var sub_hint := ""
	var starport_hint := false

	var ocean_tier_name: String = GameConfig.STAGE1_TIER_NAMES[clampi(ocean_tier, 0, GameConfig.STAGE1_TIER_NAMES.size() - 1)]
	var sub_def: Dictionary = GameConfig.get_subspecies_def(player.subspecies)
	var subspecies_name: String = String(sub_def.get("name", ""))
	var ocean_boss_active := (ocean_boss_entity != null and ocean_boss_entity.alive)
	var ocean_boss_hp_ratio := ocean_boss_entity.get_hp_ratio() if ocean_boss_active else 0.0
	var ocean_boss_shield := ocean_boss_entity.shield_ratio if ocean_boss_active else 0.0

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			if landfall_ready:
				goal_label = "可前往北方浅滩登岸！"
				goal_ratio = 1.0
				goal_color = ArtPalette.GOLD
				sub_hint = "%s • 好朋友 %d/3" % [ocean_tier_name, buddies.size()]
			elif ocean_boss_active:
				goal_label = "深渊利维坦 %d%%" % int(round(ocean_boss_hp_ratio * 100.0))
				goal_ratio = ocean_boss_hp_ratio
				goal_color = ArtPalette.S1_LEVIATHAN_CRIMSON if ocean_boss_entity.enraged else ArtPalette.S1_LEVIATHAN_CORE
				sub_hint = "护盾 %d%% • 好朋友 %d/3" % [int(round(ocean_boss_shield * 100.0)), buddies.size()]
			else:
				goal_label = "基因 %d/%d" % [int(round(dna)), GameConfig.STAGE1_TARGET_DNA]
				goal_ratio = clampf(dna / float(GameConfig.STAGE1_TARGET_DNA), 0.0, 1.0)
				goal_color = ArtPalette.S1_NUTRIENT_GREEN
				if player.in_kelp_stealth:
					sub_hint = "%s • 海藻隐匿中" % ocean_tier_name
				elif player.in_sunbeam:
					sub_hint = "%s • 阳光充能中" % ocean_tier_name
				else:
					sub_hint = "%s • 好朋友 %d/3" % [ocean_tier_name, buddies.size()]
		GameConfig.STAGE_TRIBE:
			goal_label = "方尖碑 %d/%d" % [int(round(obelisk_energy)), GameConfig.STAGE2_TARGET_ENERGY]
			goal_ratio = clampf(obelisk_energy / float(GameConfig.STAGE2_TARGET_ENERGY), 0.0, 1.0)
			goal_color = ArtPalette.GOLD
			sub_hint = "携能 %d/%d" % [carried_energy, GameConfig.STAGE2_CARRY_CAP]
		GameConfig.STAGE_PLANET:
			goal_label = "星际方舟 %d%%" % int(round(ark_progress))
			goal_ratio = clampf(ark_progress / GameConfig.STAGE3_TARGET_ARK, 0.0, 1.0)
			goal_color = ArtPalette.GOLD
			hp_ratio = clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0)
			hp_label = "星球 %d/%d" % [int(ceil(planet_hp)), int(round(planet_max_hp))]
			sub_hint = "能源 %d" % int(floor(planet_energy))
			starport_hint = (_count_buildings("starport") == 0 and planet_energy >= float(GameConfig.get_building_cost("starport", 1, _has_arcane_spire())))
		GameConfig.STAGE_COSMOS:
			var b_ratio := boss_entity.get_hp_ratio() if (boss_entity != null and boss_entity.alive) else 0.0
			var b_shield := int(round(boss_entity.shield_ratio * 100.0)) if boss_entity != null else 0
			goal_label = "虚空无畏舰 %d%%" % int(round(b_ratio * 100.0))
			goal_ratio = b_ratio
			goal_color = ArtPalette.VOID_ENRAGED if (boss_entity != null and boss_entity.phase2) else ArtPalette.VOID_CORE
			sub_hint = "核心 %d/4 • 护盾 %d%%" % [harvested_cores, b_shield]

	var selected_slot_data: Dictionary = {}
	if current_stage == GameConfig.STAGE_PLANET and selected_slot >= 0 and selected_slot < planet_slots.size():
		selected_slot_data = (planet_slots[selected_slot] as Dictionary).duplicate(true)

	var pulse_ready_ratio := 1.0 if player.pulse_max_cd <= 0.0 else clampf(1.0 - player.pulse_cd / player.pulse_max_cd, 0.0, 1.0)
	var diet_type := player.get_diet_type()
	var diet_card := player.get_diet_card()
	var has_completed_quest := false
	var completed_quest_id := ""
	for q in active_quests:
		if q is Dictionary and String((q as Dictionary).get("status", "")) == "completed":
			has_completed_quest = true
			completed_quest_id = String((q as Dictionary).get("id", ""))
			break

	var active_skills: Array = []
	if current_stage == GameConfig.STAGE_TIDEPOOL:
		if player.has_organ("organ_poison"):
			active_skills.append({
				"id": "poison",
				"name": "毒云",
				"cd": float(active_skill_cds.get("poison", 0.0)),
				"max_cd": float(ACTIVE_SKILL_MAX_CDS["poison"]),
			})
		if player.has_organ("organ_electric"):
			active_skills.append({
				"id": "electric",
				"name": "电击",
				"cd": float(active_skill_cds.get("electric", 0.0)),
				"max_cd": float(ACTIVE_SKILL_MAX_CDS["electric"]),
			})
		if player.has_organ("organ_jets"):
			active_skills.append({
				"id": "jet",
				"name": "涡流",
				"cd": float(active_skill_cds.get("jet", 0.0)),
				"max_cd": float(ACTIVE_SKILL_MAX_CDS["jet"]),
			})
		if player.has_organ("organ_dart"):
			active_skills.append({
				"id": "dart",
				"name": "飞镖",
				"cd": float(active_skill_cds.get("dart", 0.0)),
				"max_cd": float(ACTIVE_SKILL_MAX_CDS["dart"]),
			})

	return {
		"phase": phase,
		"stage": current_stage,
		"stage_short": String(meta["short_name"]),
		"stage_title": String(meta["title"]),
		"stage_objective": String(meta["objective"]),
		"score": score,
		"run_time": run_time,
		"goal_label": goal_label,
		"goal_ratio": goal_ratio,
		"goal_color": goal_color,
		"hp_ratio": hp_ratio,
		"hp_label": hp_label,
		"shield_ratio": player.get_shield_ratio(),
		"affinity": player.affinity.duplicate(true),
		"dominant_affinity": player.get_dominant_affinity(),
		"sub_hint": sub_hint,
		"starport_hint": starport_hint,
		"pulse_cd": player.pulse_cd,
		"pulse_max_cd": player.pulse_max_cd,
		"pulse_ready_ratio": pulse_ready_ratio,
		"planet_energy": planet_energy,
		"selected_slot": selected_slot,
		"selected_slot_data": selected_slot_data,
		"has_arcane_spire": _has_arcane_spire(),
		"harvested_cores": harvested_cores,
		"form_id": player.get_ultimate_form(),
		# Ocean V3.0 Stage 1 专属字段
		"ocean_tier": ocean_tier,
		"ocean_tier_name": ocean_tier_name,
		"metabolism": player.metabolism,
		"organs": player.organs.duplicate(),
		"subspecies": player.subspecies,
		"subspecies_name": subspecies_name,
		"bio_energy": player.bio_energy,
		"repro_energy": player.repro_energy,
		"repro_ready": player.repro_energy >= 100.0,
		"in_sunbeam": player.in_sunbeam,
		"in_kelp_stealth": player.in_kelp_stealth,
		"buddies_count": buddies.size(),
		"buddies_max": 3,
		"active_quests": active_quests.duplicate(true),
		"has_completed_quest": has_completed_quest,
		"completed_quest_id": completed_quest_id,
		"nearby_kin_available": _nearby_kin_id != -1,
		"nearby_kin_name": _nearby_kin_name,
		"ocean_boss_active": ocean_boss_active,
		"ocean_boss_hp_ratio": ocean_boss_hp_ratio,
		"ocean_boss_shield": ocean_boss_shield,
		"ocean_boss_defeated": ocean_boss_defeated,
		"landfall_ready": landfall_ready,
		"ocean_event_label": ocean_event_label,
		"active_skills": active_skills,
		# 经典 Spore 食性平衡与后果能力卡
		"diet_balance": player.diet_balance,
		"diet_type": diet_type,
		"diet_card_name": String(diet_card.get("name", "")),
		"diet_card_short": String(diet_card.get("short", "")),
	}


func get_planet_render_state() -> Dictionary:
	return {
		"hp_ratio": clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0),
		"ark_progress": ark_progress,
		"slots": planet_slots,
		"selected_slot": selected_slot,
		"civ_trait": String(player.traits.get("civ", "")),
	}


func get_organism_render_state() -> Dictionary:
	var state := player.get_render_state(
		current_stage,
		followers,
		_drone_positions,
		get_planet_render_state() if current_stage == GameConfig.STAGE_PLANET else {},
		carried_energy if current_stage == GameConfig.STAGE_TRIBE else 0
	)
	state["ocean_tier"] = ocean_tier
	state["metabolism"] = player.metabolism
	state["organs"] = player.organs.duplicate()
	state["subspecies"] = player.subspecies
	state["in_kelp_stealth"] = player.in_kelp_stealth
	state["in_sunbeam"] = player.in_sunbeam
	state["bio_energy"] = player.bio_energy
	state["buddies"] = buddies if current_stage == GameConfig.STAGE_TIDEPOOL else []
	state["brood_allies"] = brood_allies if current_stage == GameConfig.STAGE_TIDEPOOL else []
	state["pack_hunt_target"] = _pack_hunt_target if current_stage == GameConfig.STAGE_TIDEPOOL else {}
	return state


func get_world_render_state() -> Dictionary:
	var ent_dicts: Array = []
	for ent in entities:
		if ent is StageEntity and (ent as StageEntity).alive:
			ent_dicts.append((ent as StageEntity).to_render_dict())

	var guide_active := false
	var guide_target := Vector2.ZERO
	var guide_color := ArtPalette.GOLD
	var radar_pings: Array = []

	if current_stage == GameConfig.STAGE_TIDEPOOL:
		var has_vision := player.has_organ("organ_vision")
		if landfall_ready:
			guide_active = true
			guide_target = GameConfig.STAGE1_SHORE_POS
			guide_color = ArtPalette.GOLD
			radar_pings.append({"pos": GameConfig.STAGE1_SHORE_POS, "kind": "shore"})
		elif ocean_boss_entity != null and ocean_boss_entity.alive:
			if player.pos.distance_to(ocean_boss_entity.pos) > 200.0:
				guide_active = true
				guide_target = ocean_boss_entity.pos
				guide_color = ArtPalette.S1_LEVIATHAN_CORE
			radar_pings.append({"pos": ocean_boss_entity.pos, "kind": "boss"})

		var nearest_kin_pos := Vector2.ZERO
		var nearest_kin_d := 99999.0
		for ent in entities:
			if not (ent is StageEntity) or not (ent as StageEntity).alive:
				continue
			var e := ent as StageEntity
			if e.kind == "ocean_kin" and e.kin_state == "available":
				if has_vision:
					radar_pings.append({"pos": e.pos, "kind": "kin"})
				else:
					var kd := player.pos.distance_to(e.pos)
					if kd < nearest_kin_d:
						nearest_kin_d = kd
						nearest_kin_pos = e.pos
			elif has_vision and e.dangerous and (e.kind == "microbe_predator" or e.kind == "reef_stalker"):
				radar_pings.append({"pos": e.pos, "kind": "danger"})

		if not has_vision and buddies.size() < 3 and nearest_kin_d < 99999.0:
			radar_pings.append({"pos": nearest_kin_pos, "kind": "kin"})

		if has_vision and (player.metabolism == "autotroph" or player.metabolism == "mixotroph"):
			var best_sb_pos := Vector2.ZERO
			var best_sb_d := 99999.0
			for sb in GameConfig.STAGE1_SUNBEAMS:
				var sp: Vector2 = sb["pos"]
				var sd := player.pos.distance_to(sp)
				if sd < best_sb_d:
					best_sb_d = sd
					best_sb_pos = sp
			if best_sb_d < 99999.0:
				radar_pings.append({"pos": best_sb_pos, "kind": "sunbeam"})

	elif current_stage == GameConfig.STAGE_TRIBE:
		if carried_energy >= GameConfig.STAGE2_GUIDE_CARRY_THRESHOLD or (obelisk_energy + float(carried_energy) >= float(GameConfig.STAGE2_TARGET_ENERGY)):
			if player.pos.length() > GameConfig.STAGE2_OBELISK_DEPOSIT_RADIUS - 15.0:
				guide_active = true
				guide_target = Vector2.ZERO
				guide_color = ArtPalette.GOLD
	elif current_stage == GameConfig.STAGE_COSMOS:
		var best_world: Dictionary = {}
		var best_d := 99999.0
		for w in alien_worlds:
			if not bool(w["harvested"]):
				var d := player.pos.distance_to(w["pos"] as Vector2)
				if d < best_d:
					best_d = d
					best_world = w
		if not best_world.is_empty():
			guide_active = true
			guide_target = best_world["pos"] as Vector2
			guide_color = ArtPalette.get_alien_color(String(best_world["color_key"]))
		elif boss_entity != null and boss_entity.alive and player.pos.distance_to(boss_entity.pos) > 220.0:
			guide_active = true
			guide_target = boss_entity.pos
			guide_color = ArtPalette.VOID_CORE

	var obelisk_dict: Dictionary = {}
	if current_stage == GameConfig.STAGE_TRIBE:
		obelisk_dict = {
			"pos": Vector2.ZERO,
			"energy": obelisk_energy,
			"target": float(GameConfig.STAGE2_TARGET_ENERGY),
			"beam_active": _obelisk_beam_active,
			"player_pos": player.pos,
		}

	return {
		"stage": current_stage,
		"player_tier": ocean_tier,
		"ocean_tier": ocean_tier,
		"entities": ent_dicts,
		"projectiles": projectiles,
		"feeding_beams": feeding_beams if current_stage == GameConfig.STAGE_TIDEPOOL else [],
		"alien_worlds": alien_worlds if current_stage == GameConfig.STAGE_COSMOS else [],
		"obelisk": obelisk_dict,
		"guide_target": guide_target,
		"guide_active": guide_active,
		"guide_color": guide_color,
		"radar_pings": radar_pings,
		"player_pos": player.pos,
		"anim_t": anim_t,
	}


# ==============================================================================
# 内部辅助工具函数
# ==============================================================================

func _make_entity(kind: String, p: Vector2, rad: float, hp_val: float) -> StageEntity:
	var ent := StageEntity.new()
	ent.id = _next_entity_id
	_next_entity_id += 1
	ent.kind = kind
	ent.pos = p
	ent.radius = rad
	ent.hp = hp_val
	ent.max_hp = hp_val
	return ent


func _spawn_projectile(
	p: Vector2,
	v: Vector2,
	rad: float,
	col: Color,
	friendly: bool,
	kind: String,
	dmg: float,
	life: float,
	pierce: bool,
	homing: bool
) -> void:
	projectiles.append({
		"pos": p,
		"vel": v,
		"radius": rad,
		"color": col,
		"friendly": friendly,
		"kind": kind,
		"dmg": dmg,
		"life": life,
		"pierce": pierce,
		"homing": homing,
		"hit_ids": [],
		"slow_timer": 0.0,
	})


func _random_pos_in_arena(max_r: float, avoid_pos: Vector2, min_dist: float) -> Vector2:
	for _attempt in range(18):
		var ang := _rng.randf_range(0.0, TAU)
		var rad := sqrt(_rng.randf()) * max_r
		var cand := Vector2(cos(ang), sin(ang)) * rad
		if cand.distance_to(avoid_pos) >= min_dist:
			return cand
	var fallback_ang := _rng.randf_range(0.0, TAU)
	return Vector2(cos(fallback_ang), sin(fallback_ang)) * maxf(min_dist, max_r * 0.72)


func _clamp_to_arena(ent: StageEntity, arena_r: float) -> void:
	var lim := maxf(30.0, arena_r - ent.radius - 6.0)
	var d := ent.pos.length()
	if d > lim:
		ent.pos = ent.pos / d * lim


func _count_entities(kind: String) -> int:
	var n := 0
	for ent in entities:
		if ent is StageEntity and (ent as StageEntity).alive and (ent as StageEntity).kind == kind:
			n += 1
	return n


func _count_buildings(btype: String) -> int:
	var n := 0
	for slot in planet_slots:
		if String((slot as Dictionary).get("type", "")) == btype:
			n += 1
	return n


func _has_arcane_spire() -> bool:
	return String(player.traits.get("civ", "")) == "arcane_spire"


func _find_nearest_enemy(origin: Vector2, max_range: float, kinds: Array) -> StageEntity:
	var best: StageEntity = null
	var best_d := max_range
	for ent in entities:
		if not (ent is StageEntity):
			continue
		var e := ent as StageEntity
		if not e.alive or not kinds.has(e.kind):
			continue
		var d := origin.distance_to(e.pos)
		if d <= best_d:
			best_d = d
			best = e
	return best


func _get_enemies_in_radius(origin: Vector2, max_range: float, kinds: Array) -> Array:
	var list: Array = []
	for ent in entities:
		if ent is StageEntity and (ent as StageEntity).alive and kinds.has((ent as StageEntity).kind):
			if origin.distance_to((ent as StageEntity).pos) <= max_range + (ent as StageEntity).radius:
				list.append(ent)
	list.sort_custom(func(a: StageEntity, b: StageEntity) -> bool:
		return origin.distance_squared_to(a.pos) < origin.distance_squared_to(b.pos)
	)
	return list


func _find_nearest_meteor(origin: Vector2, max_range: float) -> StageEntity:
	var best: StageEntity = null
	var best_planet_d := 99999.0
	for ent in entities:
		if not (ent is StageEntity):
			continue
		var e := ent as StageEntity
		if not e.alive or (e.kind != "meteor_small" and e.kind != "meteor_heavy"):
			continue
		if origin.distance_to(e.pos) <= max_range + e.radius:
			# 优先拦截离星球最近的威胁陨石
			var pd := e.pos.length()
			if pd < best_planet_d:
				best_planet_d = pd
				best = e
	return best


# ==============================================================================
# Stage 1 V3.0 生态辅助（奇异营养着色、进食光束、肉块爆散、礁石掩体、同类竞合与救援）
# ==============================================================================

func _get_stage1_food_color(kind: String) -> Color:
	match kind:
		"nutrient_gold":
			return ArtPalette.GOLD
		"nutrient_spiral":
			return Color("#4EEB9C")
		"nutrient_star":
			return Color("#7FF5CB")
		"nutrient_coral":
			return ArtPalette.S1_CORAL_PINK
		"nutrient_crystal":
			return Color("#66F7FF")
		"meat_chunk":
			return Color("#FF5E6E")
		"microbe_predator", "reef_stalker":
			return ArtPalette.APEX_GOLD
		"rival_dart":
			return Color("#FF9F43")
		"rival_venom":
			return Color("#D980FA")
		_:
			return ArtPalette.S1_NUTRIENT_GREEN


func _emit_feeding_beam(from_pos: Vector2, to_pos: Vector2, col: Color, dur: float = 0.28) -> void:
	feeding_beams.append({
		"from": from_pos,
		"to": to_pos,
		"color": col,
		"life": dur,
		"max_life": dur,
	})


func _spawn_meat_burst(origin: Vector2, source_kind: String) -> void:
	var count := int(STAGE1_MEAT_BURST_COUNTS.get(source_kind, 0))
	if count <= 0:
		return
	var cap := int(GameConfig.STAGE1_ENTITIES["meat_chunk"].get("cap", 28))
	var avail := cap - _count_entities("meat_chunk")
	if avail <= 0:
		return
	var to_spawn := mini(count, avail)
	var mcfg: Dictionary = GameConfig.STAGE1_ENTITIES["meat_chunk"]
	var mrad := float(mcfg["radius"])
	for k in range(to_spawn):
		var ang := TAU * float(k) / float(to_spawn) + _rng.randf_range(-0.28, 0.28)
		var dir := Vector2(cos(ang), sin(ang))
		var mpos := _resolve_stage1_rock_collision(origin + dir * _rng.randf_range(10.0, 22.0), mrad + 2.0)
		var meat := _make_entity("meat_chunk", mpos, mrad, 0.0)
		meat.entity_name = String(mcfg.get("name", "鲜红肉块"))
		meat.tier = 0
		meat.speed = float(mcfg.get("speed", 14.0))
		meat.value = float(mcfg.get("dna", 10.0))
		meat.heal_value = float(mcfg.get("heal", 9.0))
		meat.score_value = int(mcfg.get("score", 35))
		meat.vel = dir * _rng.randf_range(58.0, 118.0)
		meat.rot = ang
		entities.append(meat)


func _resolve_stage1_rock_collision(p: Vector2, rad: float) -> Vector2:
	var out := p
	for rock in GameConfig.STAGE1_ROCKS:
		var rpos: Vector2 = rock["pos"]
		var rrad: float = float(rock["radius"])
		var min_d := rrad + rad
		var diff := out - rpos
		var d_sq := diff.length_squared()
		if d_sq < min_d * min_d:
			if d_sq < 0.0001:
				out = rpos + Vector2(min_d, 0.0)
			else:
				var d := sqrt(d_sq)
				out = rpos + (diff / d) * min_d
	return out


func _has_rock_cover_between(a: Vector2, b: Vector2) -> bool:
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 1.0:
		return false
	for rock in GameConfig.STAGE1_ROCKS:
		var rpos: Vector2 = rock["pos"]
		var rrad: float = float(rock["radius"])
		var t := clampf((rpos - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		if t <= 0.02 or t >= 0.98:
			continue
		var closest := a + ab * t
		if closest.distance_squared_to(rpos) <= rrad * rrad:
			return true
	return false


func _find_nearest_available_kin(origin: Vector2, max_range: float) -> StageEntity:
	var best: StageEntity = null
	var best_d := max_range
	for ent in entities:
		if not (ent is StageEntity):
			continue
		var e := ent as StageEntity
		if not e.alive or e.kind != "ocean_kin":
			continue
		var d := origin.distance_to(e.pos)
		if d <= best_d:
			best_d = d
			best = e
	return best


func _find_nearest_kin_food(origin: Vector2, max_range: float) -> StageEntity:
	var best: StageEntity = null
	var best_score := 999999.0
	for ent in entities:
		if not (ent is StageEntity):
			continue
		var e := ent as StageEntity
		if not e.alive or not STAGE1_PASSIVE_FOOD_KINDS.has(e.kind):
			continue
		var d := origin.distance_to(e.pos)
		if d > max_range:
			continue
		# 同类优先争夺鲜红肉块与稀有奇异营养
		var priority_bonus := 0.0
		if e.kind == "meat_chunk":
			priority_bonus = -95.0
		elif e.kind == "nutrient_gold" or e.kind == "nutrient_crystal":
			priority_bonus = -65.0
		elif e.kind == "nutrient_coral" or e.kind == "nutrient_star":
			priority_bonus = -40.0
		elif e.kind == "nutrient_spiral":
			priority_bonus = -25.0
		var score_d := d + priority_bonus
		if score_d < best_score:
			best_score = score_d
			best = e
	return best


func _damage_ocean_kin(kin: StageEntity, dmg: float) -> void:
	if kin == null or not kin.alive or kin.aux_timer > 0.0:
		return
	kin.aux_timer = 0.65
	kin.apply_damage(dmg)
	vfx_event.emit("burst", {"pos": kin.pos, "color": ArtPalette.S1_KIN, "count": 6, "radius": 18.0})
	if not kin.alive:
		_spawn_meat_burst(kin.pos, "ocean_kin")
		_kin_respawn_timers.append(8.0)
		vfx_event.emit("float_text", {
			"pos": kin.pos + Vector2(0.0, -24.0),
			"text": "同类被捕食!",
			"color": ArtPalette.DANGER,
		})


func _respawn_ocean_kin(arena_r: float) -> void:
	var kcfg: Dictionary = GameConfig.STAGE1_ENTITIES["ocean_kin"]
	var names: Array[String] = ["蓝汐", "星澜", "珊瑚仔", "潮汐灵", "碧波", "沫语"]
	var krad := float(kcfg["radius"])
	var kpos := _resolve_stage1_rock_collision(_random_pos_in_arena(arena_r - 110.0, player.pos, 260.0), krad + 4.0)
	var kin := _make_entity("ocean_kin", kpos, krad, float(kcfg["hp"]))
	kin.speed = float(kcfg["speed"])
	kin.tier = 1
	kin.entity_name = names[_rng.randi_range(0, names.size() - 1)]
	kin.kin_state = "available"
	kin.rot = _rng.randf_range(0.0, TAU)
	entities.append(kin)


func _check_kin_rescue_bonus(predator: StageEntity) -> void:
	if predator == null:
		return
	if not (predator.kind in ["microbe_predator", "reef_stalker", "sting_jelly"]):
		return
	for idx in range(entities.size() - 1, -1, -1):
		var kin := entities[idx]
		if not kin.alive or kin.kind != "ocean_kin":
			continue
		if kin.pos.distance_to(predator.pos) > 145.0:
			continue

		# 救援奖励：优先完成该同类的活跃委托，否则在好朋友未满时直接晋升入列
		var completed_existing := false
		for q in active_quests:
			if q is Dictionary and int((q as Dictionary).get("kin_id", -1)) == kin.id and String((q as Dictionary).get("status", "")) == "active":
				(q as Dictionary)["progress"] = float((q as Dictionary).get("target", 1.0))
				(q as Dictionary)["status"] = "completed"
				completed_existing = true
				break

		if completed_existing:
			sfx_event.emit("dna_chime")
			vfx_event.emit("float_text", {
				"pos": kin.pos + Vector2(0.0, -30.0),
				"text": "+救援好感!",
				"color": ArtPalette.S1_SONAR_GOLD,
			})
			break

		if buddies.size() < 3:
			var palette := [ArtPalette.S1_KIN, Color("#4EEB9C"), Color("#70A1FF")]
			var bcol: Color = palette[buddies.size() % palette.size()]
			buddies.append({
				"id": kin.id if kin.id > 0 else _next_ally_seq,
				"name": kin.entity_name,
				"pos": kin.pos,
				"rot": (player.pos - kin.pos).angle(),
				"radius": 14.5,
				"hp": 95.0,
				"max_hp": 95.0,
				"hp_ratio": 1.0,
				"alive": true,
				"color": bcol,
				"atk_cd": 0.0,
				"flanking": false,
				"target_pos": Vector2.ZERO,
				"en_route": true,
			})
			_next_ally_seq += 1
			kin.alive = false
			if ocean_boss_entity != null and ocean_boss_entity.alive:
				ocean_boss_entity.shield_ratio = GameConfig.get_leviathan_shield_ratio(buddies.size())
			sfx_event.emit("sonar")
			vfx_event.emit("sonar_notify", {
				"pos": player.pos,
				"target_pos": kin.pos,
				"color": ArtPalette.S1_SONAR_GOLD,
			})
			vfx_event.emit("float_text", {
				"pos": kin.pos + Vector2(0.0, -30.0),
				"text": "+救援好感!",
				"color": ArtPalette.S1_SONAR_GOLD,
			})
			break

