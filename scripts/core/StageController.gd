class_name StageController
extends RefCounted

## 四阶段无缝进化核心玩法仿真控制器（纯逻辑，零场景树依赖，支持 Headless 直接步进测试）
## 严格对齐 docs/PRD.md 第 3、4、6.4 节与 [ART] 渲染契约。

signal evolution_requested(pick_id: String, choices: Array, signature_form: String)
signal stage_transition_started(from_stage: int, to_stage: int)
signal stage_entered(stage: int)
signal run_ended(victory: bool, summary: Dictionary)
signal vfx_event(event_type: String, payload: Dictionary)
signal sfx_event(sfx_name: String)

var player: PlayerOrganism = PlayerOrganism.new()
var current_stage: int = GameConfig.STAGE_TIDEPOOL
var phase: String = "title" # "title", "playing", "evolution_pick", "transitioning", "paused", "victory", "defeat"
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

# Stage 1 状态
var dna: float = 0.0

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
var _s1_end_done: bool = false
var _s2_mid_done: bool = false
var _s2_end_done: bool = false
var _s3_end_done: bool = false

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
	_enter_stage(current_stage)


func step(dt: float, move_input: Vector2, pulse_triggered: bool) -> void:
	if dt <= 0.0:
		return
	var clamped_dt := minf(dt, 0.05)

	if phase == "paused" or phase == "title" or phase == "victory" or phase == "defeat":
		return

	anim_t += clamped_dt

	if phase == "evolution_pick":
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
		"text": String(chosen.get("name", "EVOLVED!")),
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
		"text": String(bdef.get("short_label", "BUILT")),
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
		"text": "LV.2 UPGRADE!",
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
		"text": "+%d E" % refund,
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

	_stage_entry_snapshot = player.create_stage_snapshot()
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
	_s1_mid_done = false
	_s1_end_done = false
	_spawn_timers = {
		"nutrient_green": 0.4,
		"nutrient_gold": 3.5,
		"microbe_small": 2.0,
		"microbe_predator": 5.5,
	}
	for _i in range(18):
		_spawn_stage1_entity("nutrient_green", 65.0)
	for _i in range(2):
		_spawn_stage1_entity("nutrient_gold", 130.0)
	for _i in range(3):
		_spawn_stage1_entity("microbe_small", 140.0)
	_spawn_stage1_entity("microbe_predator", 230.0)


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
# Stage 1: TIDEPOOL SPORE（微观深海孢子期）
# ==============================================================================

func _step_stage1(dt: float) -> void:
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TIDEPOOL)
	player.radius = lerpf(
		GameConfig.STAGE1_BASE_RADIUS,
		GameConfig.STAGE1_MAX_RADIUS,
		clampf(dna / float(GameConfig.STAGE1_TARGET_DNA), 0.0, 1.0)
	)

	# 持续刷新实体（保证永不卡死）
	for kind in ["nutrient_green", "nutrient_gold", "microbe_small", "microbe_predator"]:
		var cfg: Dictionary = GameConfig.STAGE1_ENTITIES[kind]
		_spawn_timers[kind] = float(_spawn_timers.get(kind, 1.0)) - dt
		if float(_spawn_timers[kind]) <= 0.0:
			_spawn_timers[kind] = float(cfg["spawn_interval"])
			if _count_entities(kind) < int(cfg["cap"]):
				var min_d := 190.0 if kind == "microbe_predator" else 90.0
				_spawn_stage1_entity(kind, min_d)

	var pickup_r := player.get_pickup_radius(GameConfig.STAGE_TIDEPOOL)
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

		match ent.kind:
			"nutrient_green", "nutrient_gold":
				# 缓漂 + 磁吸拉近
				var drift := Vector2(cos(anim_t * 1.1 + float(ent.id)), sin(anim_t * 0.9 + float(ent.id))) * ent.speed
				if dist < pickup_r + ent.radius and dist > 0.1:
					var pull_dir := to_player / dist
					ent.vel = ent.vel.lerp(pull_dir * 270.0, clampf(dt * 9.0, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(drift, clampf(dt * 3.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				_clamp_to_arena(ent, arena_r)
				if dist <= player.radius + ent.radius + 7.0:
					_absorb_stage1_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue

			"microbe_small":
				var spd := ent.get_effective_speed()
				if spd > 0.0:
					if dist < 145.0 and dist > 0.1:
						var flee := (-to_player / dist) * spd
						ent.vel = ent.vel.lerp(flee, clampf(dt * 5.0, 0.0, 1.0))
					else:
						var wander := Vector2(cos(anim_t * 1.6 + float(ent.id) * 1.7), sin(anim_t * 1.3 + float(ent.id))) * (spd * 0.55)
						ent.vel = ent.vel.lerp(wander, clampf(dt * 2.5, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 8.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				if ent.vel.length_squared() > 9.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 8.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)

				if dist <= player.radius + ent.radius + 4.0 and dna >= 25.0:
					_absorb_stage1_entity(ent)
					entities.remove_at(i)
					i -= 1
					continue

			"microbe_predator":
				var spd := ent.get_effective_speed()
				if spd > 0.0:
					if dist < 220.0 and dist > 0.1:
						var chase := (to_player / dist) * spd
						ent.vel = ent.vel.lerp(chase, clampf(dt * 5.5, 0.0, 1.0))
					else:
						var patrol := Vector2(cos(anim_t * 0.9 + float(ent.id)), sin(anim_t * 0.7 + float(ent.id) * 1.3)) * (spd * 0.5)
						ent.vel = ent.vel.lerp(patrol, clampf(dt * 2.5, 0.0, 1.0))
				else:
					ent.vel = ent.vel.lerp(Vector2.ZERO, clampf(dt * 7.0, 0.0, 1.0))
				ent.pos += ent.vel * dt
				if ent.vel.length_squared() > 9.0:
					ent.rot = lerp_angle(ent.rot, ent.vel.angle(), clampf(dt * 7.0, 0.0, 1.0))
				_clamp_to_arena(ent, arena_r)

				if dist <= player.radius + ent.radius:
					var kb_dir := (to_player / maxf(dist, 0.1))
					var kb_force := 125.0 * (1.0 - player.get_knockback_resist())
					if player.take_damage(ent.contact_dmg):
						player.vel += kb_dir * kb_force
						sfx_event.emit("hit")
						vfx_event.emit("shake", {"amp": 5.5, "dur": 0.16})
						vfx_event.emit("burst", {"pos": player.pos, "color": ArtPalette.DANGER, "count": 10, "radius": 28.0})
						vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -24.0), "text": "-%d" % int(round(ent.contact_dmg)), "color": ArtPalette.DANGER})
					if player.hp <= 0.0:
						_trigger_defeat("ORGANISM DEFEATED")
						return

		i -= 1

	_check_stage1_milestones()


func _spawn_stage1_entity(kind: String, min_dist_from_player: float) -> void:
	var cfg: Dictionary = GameConfig.STAGE1_ENTITIES[kind]
	var arena_r := GameConfig.get_arena_radius(GameConfig.STAGE_TIDEPOOL)
	var p := _random_pos_in_arena(arena_r - 28.0, player.pos, min_dist_from_player)
	var ent := _make_entity(kind, p, float(cfg["radius"]), float(cfg["hp"]))
	ent.speed = float(cfg["speed"])
	ent.value = float(cfg["dna"])
	ent.heal_value = float(cfg.get("heal", 0.0))
	ent.score_value = int(cfg["score"])
	ent.contact_dmg = float(cfg.get("contact_dmg", 0.0))
	ent.rot = _rng.randf_range(0.0, TAU)
	entities.append(ent)


func _absorb_stage1_entity(ent: StageEntity) -> void:
	ent.alive = false
	dna += ent.value
	score += ent.score_value
	if ent.heal_value > 0.0:
		player.heal(ent.heal_value)

	var col := ArtPalette.S1_NUTRIENT_GREEN
	if ent.kind == "nutrient_gold":
		col = ArtPalette.GOLD
		sfx_event.emit("dna_chime")
	elif ent.kind == "microbe_predator":
		col = ArtPalette.APEX_GOLD
		sfx_event.emit("dna_chime")
	else:
		sfx_event.emit("pickup")

	vfx_event.emit("absorb", {"pos": ent.pos, "color": col})
	vfx_event.emit("float_text", {
		"pos": ent.pos + Vector2(0.0, -14.0),
		"text": "+%d DNA" % int(round(ent.value)),
		"color": col,
	})


func _check_stage1_milestones() -> void:
	if phase != "playing":
		return
	if not _s1_mid_done and dna >= float(GameConfig.STAGE1_MID_DNA):
		_s1_mid_done = true
		_request_evolution("s1_mid")
	elif not _s1_end_done and dna >= float(GameConfig.STAGE1_TARGET_DNA):
		_s1_end_done = true
		dna = float(GameConfig.STAGE1_TARGET_DNA)
		_request_evolution("s1_end")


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
					_trigger_defeat("ORGANISM DEFEATED")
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
	var txt := "+%d E" % gain if added > 0 else "BAG FULL!"
	vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -16.0), "text": txt, "color": col})


func _check_stage2_milestones() -> void:
	if phase != "playing":
		return
	if not _s2_mid_done and obelisk_energy >= float(GameConfig.STAGE2_MID_ENERGY):
		_s2_mid_done = true
		if _count_entities("alpha_beast") == 0:
			_spawn_stage2_entity("alpha_beast", 270.0)
			vfx_event.emit("float_text", {"pos": Vector2(0.0, -76.0), "text": "ALPHA BEAST APPEARED!", "color": ArtPalette.APEX_PRIMARY})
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
				vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -14.0), "text": "+%d E" % int(round(ent.value)), "color": ArtPalette.GOLD})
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
				vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -18.0), "text": "-%d HP" % int(round(ent.contact_dmg)), "color": ArtPalette.DANGER})
				entities.remove_at(idx)
				if planet_hp <= 0.0:
					_trigger_defeat("PLANET DESTROYED")
					return
				idx -= 1
				continue
		idx -= 1

	# 检查 Star Ark 100% 飞升条件
	if not _s3_end_done and ark_progress >= GameConfig.STAGE3_TARGET_ARK and planet_hp > 0.0:
		_s3_end_done = true
		stage3_end_planet_hp_ratio = clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0)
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
	vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -14.0), "text": "+%d E" % int(round(ent.value)), "color": ArtPalette.GOLD})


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
				vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -42.0), "text": "BOSS SHIELD -10%!", "color": ArtPalette.QUANTUM_PRIMARY})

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
					_trigger_defeat("ASCENSION FALLEN")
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
		vfx_event.emit("float_text", {"pos": boss.pos + Vector2(0.0, -56.0), "text": "PHASE 2: ENRAGED!", "color": ArtPalette.VOID_ENRAGED})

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
			_trigger_defeat("ASCENSION FALLEN")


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
					_trigger_defeat("ASCENSION FALLEN")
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
		vfx_event.emit("float_text", {"pos": ent.pos + Vector2(0.0, -16.0), "text": "+%d HP" % int(round(ent.heal_value)), "color": ArtPalette.TITAN_PRIMARY})
	elif ent.kind == "void_dreadnought":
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
	var dmg := GameConfig.STAGE1_PULSE_DMG * player.get_pulse_damage_multiplier()
	vfx_event.emit("ring", {"pos": player.pos, "color": ArtPalette.S1_ACCENT, "max_radius": GameConfig.STAGE1_PULSE_RADIUS, "duration": 0.34})
	for ent in entities:
		if not ent.alive:
			continue
		var diff := ent.pos - player.pos
		var d := diff.length()
		if ent.kind == "nutrient_green" or ent.kind == "nutrient_gold":
			if d <= GameConfig.STAGE1_PULSE_PULL_RADIUS and d > 0.1:
				ent.vel += (-diff / d) * 260.0
		elif d <= GameConfig.STAGE1_PULSE_RADIUS + ent.radius:
			var push_dir := diff / maxf(d, 0.1)
			ent.pos += push_dir * minf(GameConfig.STAGE1_PULSE_KNOCKBACK * 0.45, 70.0)
			ent.vel = push_dir * GameConfig.STAGE1_PULSE_KNOCKBACK
			ent.stun_timer = maxf(ent.stun_timer, 0.45)
			ent.apply_damage(dmg)
			vfx_event.emit("burst", {"pos": ent.pos, "color": ArtPalette.S1_ACCENT, "count": 7, "radius": 22.0})
			if not ent.alive:
				_absorb_stage1_entity(ent)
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
		vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -30.0), "text": "+28 SHIELD", "color": ArtPalette.TITAN_PRIMARY})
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
			vfx_event.emit("float_text", {"pos": player.pos + Vector2(0.0, -34.0), "text": "+48 HP +40 SHD", "color": ArtPalette.TITAN_PRIMARY})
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


func _trigger_victory() -> void:
	phase = "victory"
	var stars := GameConfig.calculate_victory_stars(
		harvested_cores,
		stage3_end_planet_hp_ratio,
		player.get_hp_ratio(),
		run_time
	)
	last_summary = {
		"victory": true,
		"stage_reached": GameConfig.STAGE_COSMOS,
		"stars": stars,
		"score": score,
		"run_time": run_time,
		"form_id": player.get_ultimate_form(),
		"signature_bonus": player.signature_bonus,
		"picked_traits": player.picked_trait_ids.duplicate(),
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
	last_summary = {
		"victory": false,
		"stage_reached": current_stage,
		"stars": 0,
		"score": score,
		"run_time": run_time,
		"form_id": player.get_ultimate_form(),
		"signature_bonus": player.signature_bonus,
		"picked_traits": player.picked_trait_ids.duplicate(),
		"harvested_cores": harvested_cores,
		"planet_hp_ratio": clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0),
		"player_hp_ratio": player.get_hp_ratio(),
		"defeat_reason": reason,
	}
	sfx_event.emit("defeat")
	vfx_event.emit("shake", {"amp": 9.0, "dur": 0.28})
	run_ended.emit(false, last_summary)


# ==============================================================================
# HUD 与渲染状态快照输出（100% 对齐 PRD 6.3 & 6.4）
# ==============================================================================

func get_hud_snapshot() -> Dictionary:
	var meta := GameConfig.get_stage_meta(current_stage)
	var goal_label := ""
	var goal_ratio := 0.0
	var goal_color := ArtPalette.S1_NUTRIENT_GREEN
	var hp_ratio := player.get_hp_ratio()
	var hp_label := "HP %d/%d" % [int(ceil(player.hp)), int(round(player.max_hp))]
	var sub_hint := ""
	var starport_hint := false

	match current_stage:
		GameConfig.STAGE_TIDEPOOL:
			goal_label = "DNA %d/%d" % [int(round(dna)), GameConfig.STAGE1_TARGET_DNA]
			goal_ratio = clampf(dna / float(GameConfig.STAGE1_TARGET_DNA), 0.0, 1.0)
			goal_color = ArtPalette.S1_NUTRIENT_GREEN
			sub_hint = "EAT SMALLER CELLS" if dna >= 25.0 else "ABSORB NUTRIENTS"
		GameConfig.STAGE_TRIBE:
			goal_label = "OBELISK %d/%d" % [int(round(obelisk_energy)), GameConfig.STAGE2_TARGET_ENERGY]
			goal_ratio = clampf(obelisk_energy / float(GameConfig.STAGE2_TARGET_ENERGY), 0.0, 1.0)
			goal_color = ArtPalette.GOLD
			sub_hint = "CARRY %d/%d" % [carried_energy, GameConfig.STAGE2_CARRY_CAP]
		GameConfig.STAGE_PLANET:
			goal_label = "STAR ARK %d%%" % int(round(ark_progress))
			goal_ratio = clampf(ark_progress / GameConfig.STAGE3_TARGET_ARK, 0.0, 1.0)
			goal_color = ArtPalette.GOLD
			hp_ratio = clampf(planet_hp / maxf(1.0, planet_max_hp), 0.0, 1.0)
			hp_label = "PLANET %d/%d" % [int(ceil(planet_hp)), int(round(planet_max_hp))]
			sub_hint = "ENERGY %d" % int(floor(planet_energy))
			starport_hint = (_count_buildings("starport") == 0 and planet_energy >= float(GameConfig.get_building_cost("starport", 1, _has_arcane_spire())))
		GameConfig.STAGE_COSMOS:
			var b_ratio := boss_entity.get_hp_ratio() if (boss_entity != null and boss_entity.alive) else 0.0
			var b_shield := int(round(boss_entity.shield_ratio * 100.0)) if boss_entity != null else 0
			goal_label = "VOID BOSS %d%%" % int(round(b_ratio * 100.0))
			goal_ratio = b_ratio
			goal_color = ArtPalette.VOID_ENRAGED if (boss_entity != null and boss_entity.phase2) else ArtPalette.VOID_CORE
			sub_hint = "CORES %d/4  SHD %d%%" % [harvested_cores, b_shield]

	var selected_slot_data: Dictionary = {}
	if current_stage == GameConfig.STAGE_PLANET and selected_slot >= 0 and selected_slot < planet_slots.size():
		selected_slot_data = (planet_slots[selected_slot] as Dictionary).duplicate(true)

	var pulse_ready_ratio := 1.0 if player.pulse_max_cd <= 0.0 else clampf(1.0 - player.pulse_cd / player.pulse_max_cd, 0.0, 1.0)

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
	return player.get_render_state(
		current_stage,
		followers,
		_drone_positions,
		get_planet_render_state() if current_stage == GameConfig.STAGE_PLANET else {},
		carried_energy if current_stage == GameConfig.STAGE_TRIBE else 0
	)


func get_world_render_state() -> Dictionary:
	var ent_dicts: Array = []
	for ent in entities:
		if ent is StageEntity and (ent as StageEntity).alive:
			ent_dicts.append((ent as StageEntity).to_render_dict())

	var guide_active := false
	var guide_target := Vector2.ZERO
	var guide_color := ArtPalette.GOLD

	if current_stage == GameConfig.STAGE_TRIBE:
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
		"entities": ent_dicts,
		"projectiles": projectiles,
		"alien_worlds": alien_worlds if current_stage == GameConfig.STAGE_COSMOS else [],
		"obelisk": obelisk_dict,
		"guide_target": guide_target,
		"guide_active": guide_active,
		"guide_color": guide_color,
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
