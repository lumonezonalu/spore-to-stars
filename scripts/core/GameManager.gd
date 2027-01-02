class_name GameManager
extends Node2D

## Spore to Stars（孢子星途：万物飞升）主场景驱动控制器（V2.0 海洋进化 + 全中文 + 双端生命周期适配）
## 负责绑定 StageController、SaveManager、SoundSynth、HUDController 与全部 [ART] 渲染节点，
## 驱动确定性步进（零 Engine.time_scale 篡改）、动态海洋镜头缩放、1.2s 无缝转场曲线、
## Stage 1 海洋繁衍突变/声呐通信/任务确认/登岸进化、Stage 3 轨道槽位点击映射、图鉴持久化与 Android 返回/后台暂停。

@onready var camera: Camera2D = $Camera2D
@onready var backdrop_renderer: StageBackdropRenderer = $StageBackdropRenderer
@onready var entity_renderer: WorldEntityRenderer = $WorldEntityRenderer
@onready var organism_renderer: OrganismRenderer = $OrganismRenderer
@onready var vfx_manager: VFXManager = $VFXManager
@onready var sound_synth: SoundSynth = $SoundSynth
@onready var hud: HUDController = $HUDController

var controller: StageController = StageController.new()
var game_state: int = GameConfig.GameState.TITLE
var save_path: String = SaveManager.DEFAULT_SAVE_PATH
var save_data: Dictionary = {}

var _title_anim_t: float = 0.0
var _external_move_input: Vector2 = Vector2.ZERO
var _has_external_move: bool = false
var _queued_pulse: bool = false
var _camera_base_pos: Vector2 = Vector2.ZERO
var _pause_prev_phase: String = "playing"


func _ready() -> void:
	if is_inside_tree():
		get_tree().quit_on_go_back = false

	save_data = SaveManager.load_save(save_path)
	if sound_synth != null:
		sound_synth.set_muted(bool(save_data.get("muted", false)))

	_connect_signals()
	return_to_title()


func _exit_tree() -> void:
	if vfx_manager != null and is_instance_valid(vfx_manager):
		vfx_manager.clear_all()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			handle_android_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if controller.phase == "playing":
				set_paused(true)


func _connect_signals() -> void:
	controller.evolution_requested.connect(_on_evolution_requested)
	controller.mutation_requested.connect(_on_mutation_requested)
	controller.stage_transition_started.connect(_on_stage_transition_started)
	controller.stage_entered.connect(_on_stage_entered)
	controller.run_ended.connect(_on_run_ended)
	controller.vfx_event.connect(_on_vfx_event)
	controller.sfx_event.connect(_on_sfx_event)

	if hud != null:
		hud.play_pressed.connect(_on_hud_play_pressed)
		hud.codex_opened.connect(_on_hud_codex_opened)
		hud.pulse_pressed.connect(_on_hud_pulse_pressed)
		hud.pause_toggled.connect(_on_hud_pause_toggled)
		hud.mute_toggled.connect(toggle_mute)
		hud.retry_stage_pressed.connect(_on_hud_retry_stage_pressed)
		hud.restart_run_pressed.connect(_on_hud_restart_run_pressed)
		hud.back_to_title_pressed.connect(_on_hud_back_to_title_pressed)
		hud.evolution_selected.connect(choose_evolution)
		hud.build_action_requested.connect(_on_hud_build_action_requested)
		hud.world_tapped.connect(handle_world_tap)
		hud.repro_pressed.connect(trigger_reproduction)
		hud.kin_comm_pressed.connect(communicate_with_kin)
		hud.landfall_pressed.connect(trigger_landfall)
		hud.quest_confirmed.connect(confirm_quest)
		hud.mutation_resolved.connect(resolve_mutation)
		if hud.has_signal("active_skill_pressed"):
			hud.connect("active_skill_pressed", Callable(self, "trigger_active_skill"))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		if kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER:
			if controller.phase == "playing":
				trigger_pulse()
		elif kev.keycode == KEY_R:
			if controller.phase == "playing":
				trigger_reproduction()
		elif kev.keycode == KEY_E:
			if controller.phase == "playing":
				communicate_with_kin()
		elif kev.keycode == KEY_L:
			if controller.phase == "playing":
				trigger_landfall()
		elif kev.keycode == KEY_ESCAPE:
			if controller.phase == "playing" or controller.phase == "paused":
				set_paused(controller.phase != "paused")
		elif controller.current_stage == GameConfig.STAGE_PLANET and controller.phase == "playing":
			if kev.keycode >= KEY_1 and kev.keycode <= KEY_6:
				select_planet_slot(kev.keycode - KEY_1)


func _process(delta: float) -> void:
	step_simulation(minf(delta, 0.05))


# ==============================================================================
# 确定性仿真步进（零 Engine.time_scale 篡改）
# ==============================================================================

func step_simulation(sim_dt: float) -> void:
	if sim_dt <= 0.0:
		return

	if controller.phase == "title":
		_title_anim_t += sim_dt
		if vfx_manager != null:
			vfx_manager.step(sim_dt)
		_render_title_showcase()
		return

	if controller.phase == "paused":
		_sync_renderers(0.0)
		return

	var move_vec := _external_move_input if _has_external_move else (hud.get_move_input() if hud != null else Vector2.ZERO)
	var pulse_now := _queued_pulse
	_queued_pulse = false

	controller.step(sim_dt, move_vec, pulse_now)
	_sync_game_state_enum()

	if vfx_manager != null:
		vfx_manager.step(sim_dt)

	_update_camera(sim_dt)
	_sync_renderers(sim_dt)

	if hud != null and controller.phase != "title":
		hud.update_hud(controller.get_hud_snapshot())


# ==============================================================================
# 公共 API（供 HUD、移动端返回键与自动化测试调用）
# ==============================================================================

func start_new_run() -> void:
	if vfx_manager != null:
		vfx_manager.clear_all()
	_has_external_move = false
	_external_move_input = Vector2.ZERO
	_queued_pulse = false
	controller.start_new_run()
	_sync_game_state_enum()
	_camera_base_pos = controller.player.pos
	if camera != null:
		camera.position = _camera_base_pos
		var init_z := controller.get_stage1_target_zoom()
		camera.zoom = Vector2(init_z, init_z)
	if hud != null:
		hud.show_hud()
		var meta := GameConfig.get_stage_meta(GameConfig.STAGE_TIDEPOOL)
		hud.show_stage_banner(GameConfig.STAGE_TIDEPOOL, String(meta["title"]), String(meta["objective"]))
		hud.update_hud(controller.get_hud_snapshot())
	_sync_renderers(0.0)


func return_to_title() -> void:
	controller.phase = "title"
	game_state = GameConfig.GameState.TITLE
	_has_external_move = false
	_external_move_input = Vector2.ZERO
	_queued_pulse = false
	if vfx_manager != null:
		vfx_manager.clear_all()
	if camera != null:
		camera.position = Vector2.ZERO
		camera.zoom = Vector2.ONE
	if hud != null:
		hud.show_title(save_data)
	_render_title_showcase()


func set_paused(paused: bool) -> void:
	if paused:
		if controller.phase != "playing":
			return
		_pause_prev_phase = controller.phase
		controller.phase = "paused"
		game_state = GameConfig.GameState.PAUSED
		if hud != null:
			hud.show_pause(sound_synth.is_muted() if sound_synth != null else false)
	else:
		if controller.phase != "paused":
			return
		controller.phase = _pause_prev_phase
		_sync_game_state_enum()
		if hud != null:
			hud.hide_pause()


func handle_android_back() -> String:
	if hud != null and hud.is_codex_open():
		hud.hide_codex()
		if sound_synth != null:
			sound_synth.play_button()
		return "close_codex"

	match controller.phase:
		"playing":
			set_paused(true)
			return "pause"
		"paused":
			set_paused(false)
			return "resume"
		"evolution_pick", "mutation_pick", "transitioning":
			return "ignored"
		"victory", "defeat":
			return_to_title()
			return "return_to_title"
		"title":
			if is_inside_tree() and DisplayServer.get_name() != "headless":
				get_tree().quit()
			return "quit"
	return "ignored"


func toggle_mute() -> void:
	var next_muted := not (sound_synth.is_muted() if sound_synth != null else bool(save_data.get("muted", false)))
	if sound_synth != null:
		sound_synth.set_muted(next_muted)
		if not next_muted:
			sound_synth.play_button()
	save_data["muted"] = next_muted
	SaveManager.write_save(save_data, save_path)
	if hud != null:
		hud.update_mute_state(next_muted)


func set_move_input(vec: Vector2) -> void:
	_external_move_input = vec.limit_length(1.0)
	_has_external_move = true


func clear_external_move_input() -> void:
	_has_external_move = false
	_external_move_input = Vector2.ZERO


func trigger_pulse() -> bool:
	if controller.phase != "playing" or controller.player.pulse_cd > 0.0:
		return false
	_queued_pulse = true
	return true


func choose_evolution(choice_id: String) -> bool:
	var ok := controller.select_evolution(choice_id)
	if ok:
		_sync_game_state_enum()
		if hud != null:
			hud.hide_evolution_picker()
			hud.update_hud(controller.get_hud_snapshot())
	return ok


func trigger_reproduction() -> bool:
	var ok := controller.trigger_reproduction()
	if ok:
		_sync_game_state_enum()
		if hud != null:
			hud.update_hud(controller.get_hud_snapshot())
	return ok


func resolve_mutation(mode: String) -> bool:
	var ok := controller.resolve_mutation(mode)
	if ok:
		_sync_game_state_enum()
		if hud != null:
			hud.hide_mutation_picker()
			hud.update_hud(controller.get_hud_snapshot())
	return ok


func communicate_with_kin() -> bool:
	var ok := controller.communicate_with_nearest_kin()
	if ok and hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func confirm_quest(quest_id: String) -> bool:
	var ok := controller.confirm_quest(quest_id)
	if ok and hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func trigger_landfall() -> bool:
	var ok := controller.trigger_landfall()
	if ok:
		_sync_game_state_enum()
		if hud != null:
			hud.update_hud(controller.get_hud_snapshot())
	return ok


func trigger_active_skill(skill_id: String) -> bool:
	var ok := controller.trigger_active_skill(skill_id)
	if ok and hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func select_planet_slot(slot_idx: int) -> void:
	controller.select_planet_slot(slot_idx)
	if sound_synth != null and slot_idx >= 0:
		sound_synth.play_button()
	if hud != null:
		hud.update_hud(controller.get_hud_snapshot())


func build_on_slot(slot_idx: int, building_id: String) -> bool:
	var ok := controller.try_build_on_slot(slot_idx, building_id)
	if hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func upgrade_slot(slot_idx: int) -> bool:
	var ok := controller.try_upgrade_slot(slot_idx)
	if hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func dismantle_slot(slot_idx: int) -> bool:
	var ok := controller.try_sell_slot(slot_idx)
	if hud != null:
		hud.update_hud(controller.get_hud_snapshot())
	return ok


func handle_world_tap(screen_pos: Vector2) -> void:
	if controller.current_stage != GameConfig.STAGE_PLANET or controller.phase != "playing":
		return
	var world_pos := _screen_to_world(screen_pos)
	var hit_slot := controller.get_slot_at_world_pos(world_pos)
	select_planet_slot(hit_slot)


func get_hud_snapshot() -> Dictionary:
	return controller.get_hud_snapshot()


func get_codex_data() -> Dictionary:
	return save_data.duplicate(true)


# ==============================================================================
# 镜头跟随、动态海洋缩放、1.2s 转场曲线与世界渲染同步
# ==============================================================================

func _update_camera(dt: float) -> void:
	if camera == null:
		return

	var target_pos := controller.player.pos
	var base_zoom := Vector2.ONE
	if controller.current_stage == GameConfig.STAGE_TIDEPOOL:
		var z := controller.get_stage1_target_zoom()
		base_zoom = Vector2(z, z)
	elif controller.current_stage == GameConfig.STAGE_PLANET:
		# 稍微下移焦点，让旋转行星与 6 槽位完整居中于顶部 HUD 与底部快速建造条之间
		target_pos = Vector2(0.0, 26.0)
		base_zoom = Vector2(0.92, 0.92)
	elif controller.current_stage == GameConfig.STAGE_COSMOS:
		base_zoom = Vector2(0.88, 0.88)

	_camera_base_pos = _camera_base_pos.lerp(target_pos, clampf(dt * 7.5, 0.0, 1.0))

	if controller.phase == "transitioning":
		var t := clampf(controller.transition_timer / GameConfig.STAGE_TRANSITION_DURATION, 0.0, 1.0)
		var zoom_scale := 1.0 - 0.44 * sin(t * PI)
		camera.zoom = Vector2(zoom_scale, zoom_scale)
	else:
		camera.zoom = camera.zoom.lerp(base_zoom, clampf(dt * 5.0, 0.0, 1.0))

	var shake := vfx_manager.get_shake_offset() if vfx_manager != null else Vector2.ZERO
	camera.position = _camera_base_pos + shake


func _sync_renderers(_dt: float) -> void:
	var trans_t := 0.0
	if controller.phase == "transitioning":
		trans_t = clampf(controller.transition_timer / GameConfig.STAGE_TRANSITION_DURATION, 0.0, 1.0)

	var cam_pos := camera.position if camera != null else Vector2.ZERO
	var arena_r := GameConfig.get_arena_radius(controller.current_stage)
	if backdrop_renderer != null:
		backdrop_renderer.set_stage_state(
			controller.current_stage,
			cam_pos,
			controller.anim_t,
			trans_t,
			controller.transition_from_stage,
			controller.transition_to_stage,
			arena_r,
			controller.get_backdrop_extra_state()
		)
	if entity_renderer != null:
		entity_renderer.set_world_state(controller.get_world_render_state())
	if organism_renderer != null:
		organism_renderer.set_render_state(controller.get_organism_render_state())


func _render_title_showcase() -> void:
	var unlocked: Array = save_data.get("unlocked_forms", [])
	var unlocked_subs: Array = save_data.get("unlocked_subspecies", [])
	var has_form := unlocked.size() > 0
	var show_stage := GameConfig.STAGE_COSMOS if has_form else GameConfig.STAGE_TIDEPOOL
	var show_form := String(unlocked[unlocked.size() - 1]) if has_form else ""
	var show_sub := String(unlocked_subs[unlocked_subs.size() - 1]) if unlocked_subs.size() > 0 else ""

	if backdrop_renderer != null:
		backdrop_renderer.set_stage_state(
			show_stage,
			Vector2.ZERO,
			_title_anim_t,
			0.0,
			show_stage,
			show_stage,
			GameConfig.get_arena_radius(show_stage),
			{}
		)
	if entity_renderer != null:
		entity_renderer.set_world_state({
			"stage": show_stage,
			"entities": [],
			"projectiles": [],
			"alien_worlds": [],
			"obelisk": {},
			"guide_active": false,
			"player_pos": Vector2.ZERO,
			"anim_t": _title_anim_t,
		})
	if organism_renderer != null:
		var orbit := Vector2(cos(_title_anim_t * 0.9) * 26.0, -32.0 + sin(_title_anim_t * 1.4) * 14.0)
		var show_traits := {"locomotion": "ion_cilia", "body": "", "offense": "", "civ": "", "ascension": show_form}
		organism_renderer.set_render_state({
			"stage": show_stage,
			"player_pos": orbit,
			"player_rot": -PI * 0.5 + sin(_title_anim_t * 1.1) * 0.25,
			"player_radius": 34.0 if has_form else 26.0,
			"player_hp_ratio": 1.0,
			"player_shield_ratio": 0.0,
			"traits": show_traits,
			"ocean_tier": 2,
			"metabolism": "mixotroph",
			"organs": ["organ_streamline", "organ_vision"],
			"subspecies": show_sub,
			"in_kelp_stealth": false,
			"in_sunbeam": true,
			"bio_energy": 65.0,
			"buddies": [],
			"brood_allies": [],
			"affinity": {"apex": 0, "titan": 0, "quantum": 0},
			"followers": [],
			"drones": [],
			"planet_state": {},
			"anim_t": _title_anim_t,
			"pulse_flash": 0.0,
			"invuln_flash": 0.0,
			"carried_energy": 0,
		})


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp := get_viewport()
	if vp != null:
		return vp.get_canvas_transform().affine_inverse() * screen_pos
	return screen_pos - GameConfig.VIEWPORT_SIZE * 0.5 + (camera.position if camera != null else Vector2.ZERO)


func _sync_game_state_enum() -> void:
	match controller.phase:
		"title":
			game_state = GameConfig.GameState.TITLE
		"playing":
			game_state = GameConfig.GameState.PLAYING
		"evolution_pick", "mutation_pick":
			game_state = GameConfig.GameState.EVOLUTION_PICK
		"transitioning":
			game_state = GameConfig.GameState.TRANSITIONING
		"paused":
			game_state = GameConfig.GameState.PAUSED
		"victory":
			game_state = GameConfig.GameState.VICTORY
		"defeat":
			game_state = GameConfig.GameState.DEFEAT


# ==============================================================================
# 信号回调桥接
# ==============================================================================

func _on_evolution_requested(pick_id: String, choices: Array, signature_form: String) -> void:
	_sync_game_state_enum()
	if hud != null:
		var next_s := mini(controller.current_stage + 1, GameConfig.STAGE_COSMOS)
		hud.show_evolution_picker(pick_id, choices, signature_form, controller.player.traits, next_s)


func _on_mutation_requested(mutation_def: Dictionary) -> void:
	_sync_game_state_enum()
	if hud != null:
		var cur_sub_id: String = controller.player.subspecies
		var cur_sub_name := "原生海洋体"
		if not cur_sub_id.is_empty():
			var sdef := GameConfig.get_subspecies_def(cur_sub_id)
			cur_sub_name = String(sdef.get("name", cur_sub_id))
		hud.show_mutation_picker(mutation_def, cur_sub_name, controller.player.traits)


func _on_stage_transition_started(_from_stage: int, to_stage: int) -> void:
	_sync_game_state_enum()
	if hud != null:
		var meta := GameConfig.get_stage_meta(to_stage)
		hud.show_stage_banner(to_stage, String(meta["title"]), String(meta["objective"]))


func _on_stage_entered(stage: int) -> void:
	_sync_game_state_enum()
	_camera_base_pos = Vector2(0.0, 26.0) if stage == GameConfig.STAGE_PLANET else controller.player.pos
	if camera != null:
		camera.position = _camera_base_pos
	if hud != null:
		hud.update_hud(controller.get_hud_snapshot())


func _on_run_ended(victory: bool, summary: Dictionary) -> void:
	_sync_game_state_enum()
	var prev_forms: Array = save_data.get("unlocked_forms", []).duplicate()
	var form_id := String(summary.get("form_id", ""))
	var newly_unlocked := victory and not form_id.is_empty() and not prev_forms.has(form_id)

	save_data = SaveManager.record_run_result(
		save_data,
		victory,
		int(summary.get("stage_reached", controller.current_stage)),
		int(summary.get("stars", 0)),
		int(summary.get("score", controller.score)),
		form_id,
		summary.get("picked_traits", []) as Array,
		controller.player.discovered_subspecies
	)
	SaveManager.write_save(save_data, save_path)

	var display_summary := summary.duplicate(true)
	display_summary["newly_unlocked_form"] = newly_unlocked
	if hud != null:
		hud.show_end_screen(victory, display_summary, save_data)


func _on_vfx_event(event_type: String, payload: Dictionary) -> void:
	if vfx_manager == null:
		return
	match event_type:
		"burst":
			vfx_manager.spawn_burst(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.GOLD) as Color,
				int(payload.get("count", 12)),
				float(payload.get("radius", 32.0))
			)
		"ring":
			vfx_manager.spawn_ring(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.QUANTUM_PRIMARY) as Color,
				float(payload.get("max_radius", 120.0)),
				float(payload.get("duration", 0.36))
			)
		"sonar_notify":
			vfx_manager.spawn_sonar_wave(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("target_pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.S1_SONAR_CYAN) as Color
			)
		"float_text":
			vfx_manager.spawn_float_text(
				payload.get("pos", Vector2.ZERO) as Vector2,
				String(payload.get("text", "")),
				payload.get("color", ArtPalette.GOLD) as Color
			)
		"beam":
			vfx_manager.spawn_beam(
				payload.get("from", Vector2.ZERO) as Vector2,
				payload.get("to", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.QUANTUM_PRIMARY) as Color,
				float(payload.get("width", 4.0)),
				float(payload.get("duration", 0.20))
			)
		"evolution_fanfare":
			vfx_manager.spawn_evolution_fanfare(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.GOLD) as Color
			)
		"absorb":
			vfx_manager.spawn_absorb_ripple(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.S1_NUTRIENT_GREEN) as Color
			)
		"warp_streaks":
			vfx_manager.spawn_warp_streaks(
				payload.get("pos", Vector2.ZERO) as Vector2,
				payload.get("color", ArtPalette.QUANTUM_PRIMARY) as Color
			)
		"shake":
			vfx_manager.add_shake(
				float(payload.get("amp", 6.0)),
				float(payload.get("dur", 0.18))
			)


func _on_sfx_event(sfx_name: String) -> void:
	if sound_synth != null:
		sound_synth.play_by_name(sfx_name)


func _on_hud_play_pressed() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	start_new_run()


func _on_hud_codex_opened() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	if hud != null:
		hud.show_codex(save_data)


func _on_hud_pulse_pressed() -> void:
	trigger_pulse()


func _on_hud_pause_toggled() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	set_paused(controller.phase != "paused")


func _on_hud_retry_stage_pressed() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	if vfx_manager != null:
		vfx_manager.clear_all()
	controller.retry_current_stage()
	_sync_game_state_enum()
	if hud != null:
		hud.show_hud()
		var meta := GameConfig.get_stage_meta(controller.current_stage)
		hud.show_stage_banner(controller.current_stage, String(meta["title"]), String(meta["objective"]))
		hud.update_hud(controller.get_hud_snapshot())


func _on_hud_restart_run_pressed() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	start_new_run()


func _on_hud_back_to_title_pressed() -> void:
	if sound_synth != null:
		sound_synth.play_button()
	return_to_title()


func _on_hud_build_action_requested(action: String, building_type: String) -> void:
	var slot_idx := controller.selected_slot
	if slot_idx < 0:
		return
	match action:
		"build":
			build_on_slot(slot_idx, building_type)
		"upgrade":
			upgrade_slot(slot_idx)
		"sell":
			dismantle_slot(slot_idx)
