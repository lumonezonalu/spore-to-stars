class_name HUDController
extends CanvasLayer

## Spore to Stars 竖屏单手 Supercell UI 与交互控制器（390x844 Portrait）
## 100% 使用内置字体 DejaVuSans-Bold.ttf（零系统默认字体），零每帧 StyleBoxFlat 分配，
## 支持 Dynamic Island / Home Indicator 安全区适配、浮动虚拟摇杆、Stage 3 快速建造条、
## 实时微缩渲染的进化选择弹窗与主界面 Evolution Codex 弹窗。

signal play_pressed
signal codex_opened
signal pulse_pressed
signal pause_toggled
signal mute_toggled
signal retry_stage_pressed
signal restart_run_pressed
signal back_to_title_pressed
signal evolution_selected(choice_id: String)
signal build_action_requested(action: String, building_type: String)
signal world_tapped(screen_pos: Vector2)


# ==============================================================================
# 轻量级内部自绘控件（零外部文件、零每帧分配、零泄漏）
# ==============================================================================

class _PreviewCanvas extends Control:
	var mode: String = "organism" # "organism", "mutation", "building", "stars"
	var stage: int = 4
	var traits: Dictionary = {}
	var form_id: String = "star_dragon"
	var trait_id: String = ""
	var building_id: String = "solar_gen"
	var building_level: int = 1
	var locked: bool = false
	var scale_factor: float = 0.85
	var stars_earned: int = 3
	var _anim_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_anim_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		match mode:
			"organism":
				OrganismRenderer.draw_organism(
					self, c, -PI * 0.5, stage, traits, form_id, _anim_t,
					scale_factor, 1.0, 0.0, locked
				)
			"mutation":
				OrganismRenderer.draw_mutation_icon(self, trait_id, c, minf(size.x, size.y) * 0.44)
			"building":
				OrganismRenderer.draw_building_icon(self, building_id, c, minf(size.x, size.y) * 0.36, building_level)
			"stars":
				var spacing := 44.0
				for s in range(3):
					var sc := Vector2(c.x + float(s - 1) * spacing, c.y + (0.0 if s == 1 else 6.0))
					var active := (s < stars_earned)
					var pulse := 1.0 + (sin(_anim_t * 4.5 + float(s)) * 0.07 if active else 0.0)
					var col := ArtPalette.GOLD if active else Color("#334155")
					var r := (21.0 if s == 1 else 17.0) * pulse
					SupercellDraw.draw_star(self, sc, r, r * 0.48, 5, col, ArtPalette.OUTLINE, 2.6)


class _ProgressBarCanvas extends Control:
	var ratio: float = 0.0
	var fill_color: Color = ArtPalette.S1_NUTRIENT_GREEN
	var label_text: String = ""
	var font_size: int = 12

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(new_ratio: float, new_color: Color, new_text: String) -> void:
		var changed := absf(ratio - new_ratio) > 0.002 or fill_color != new_color or label_text != new_text
		ratio = clampf(new_ratio, 0.0, 1.0)
		fill_color = new_color
		label_text = new_text
		if changed:
			queue_redraw()

	func _draw() -> void:
		if size.x <= 4.0 or size.y <= 4.0:
			return
		SupercellDraw.draw_hp_bar(self, size * 0.5, size.x - 4.0, size.y - 4.0, ratio, fill_color)
		if not label_text.is_empty():
			var font := UITheme.get_bold_font()
			SupercellDraw.draw_outlined_text(
				self, font, Vector2(size.x * 0.5, size.y * 0.5 + float(font_size) * 0.36),
				label_text, font_size, ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 3
			)


class _ThumbControl extends Control:
	signal pulse_tapped
	signal world_tap(pos: Vector2)

	var active_gameplay: bool = false
	var current_stage: int = 1
	var pulse_ready_ratio: float = 1.0
	var pulse_cd: float = 0.0
	var pulse_accent: Color = ArtPalette.QUANTUM_PRIMARY
	var pulse_label: String = "PULSE"
	var pulse_center: Vector2 = GameConfig.PULSE_BTN_CENTER
	var quick_build_rect: Rect2 = Rect2()
	var safe_top_y: float = GameConfig.PLAYFIELD_TOP
	var safe_bottom_y: float = GameConfig.THUMB_ZONE_BOTTOM

	var _joy_active: bool = false
	var _joy_pointer_id: int = -999
	var _joy_origin: Vector2 = Vector2.ZERO
	var _joy_current: Vector2 = Vector2.ZERO
	var _joy_vec: Vector2 = Vector2.ZERO
	var _press_start_pos: Vector2 = Vector2.ZERO
	var _pulse_pressed_anim: float = 0.0
	var _anim_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func reset_input() -> void:
		_joy_active = false
		_joy_pointer_id = -999
		_joy_vec = Vector2.ZERO
		queue_redraw()

	func get_joystick_vector() -> Vector2:
		return _joy_vec

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_anim_t += delta
		if _pulse_pressed_anim > 0.0:
			_pulse_pressed_anim = maxf(0.0, _pulse_pressed_anim - delta * 6.0)
		if active_gameplay:
			queue_redraw()

	func _input(event: InputEvent) -> void:
		if not active_gameplay or not is_visible_in_tree():
			return

		if event is InputEventScreenTouch:
			var ev := event as InputEventScreenTouch
			if ev.pressed:
				_handle_pointer_down(ev.index, ev.position)
			else:
				_handle_pointer_up(ev.index, ev.position)
		elif event is InputEventScreenDrag:
			var ev := event as InputEventScreenDrag
			_handle_pointer_drag(ev.index, ev.position)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_handle_pointer_down(-1, mb.position)
				else:
					_handle_pointer_up(-1, mb.position)
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if _joy_active and _joy_pointer_id == -1:
				_handle_pointer_drag(-1, mm.position)

	func _handle_pointer_down(pointer_id: int, pos: Vector2) -> void:
		# 忽略顶部 HUD 与底部 Home Indicator 区域
		if pos.y < safe_top_y or pos.y > safe_bottom_y:
			return
		# 忽略 Stage 3 底部快速建造条热区
		if quick_build_rect.size.x > 1.0 and quick_build_rect.has_point(pos):
			return

		# 右下角 PULSE 技能按钮命中
		var pulse_r := GameConfig.PULSE_BTN_DIAMETER * 0.5 + 8.0
		if pos.distance_to(pulse_center) <= pulse_r:
			_pulse_pressed_anim = 1.0
			pulse_tapped.emit()
			queue_redraw()
			return

		# 其余有效游戏区按下：准备浮动虚拟摇杆（Stage 3 短按则透传为轨道槽位点击）
		if not _joy_active:
			_joy_active = true
			_joy_pointer_id = pointer_id
			_press_start_pos = pos
			_joy_origin = pos
			_joy_current = pos
			_joy_vec = Vector2.ZERO
			queue_redraw()

	func _handle_pointer_drag(pointer_id: int, pos: Vector2) -> void:
		if not _joy_active or pointer_id != _joy_pointer_id:
			return
		var diff := pos - _joy_origin
		var dist := diff.length()
		if dist <= GameConfig.JOYSTICK_DEADZONE:
			_joy_current = pos
			_joy_vec = Vector2.ZERO
		else:
			var clamped_dist := minf(dist, GameConfig.JOYSTICK_BASE_RADIUS)
			var dir := diff / dist
			_joy_current = _joy_origin + dir * clamped_dist
			_joy_vec = dir * clampf((clamped_dist - GameConfig.JOYSTICK_DEADZONE) / (GameConfig.JOYSTICK_BASE_RADIUS - GameConfig.JOYSTICK_DEADZONE), 0.0, 1.0)
		queue_redraw()

	func _handle_pointer_up(pointer_id: int, pos: Vector2) -> void:
		if not _joy_active or pointer_id != _joy_pointer_id:
			return
		var moved := pos.distance_to(_press_start_pos)
		_joy_active = false
		_joy_pointer_id = -999
		_joy_vec = Vector2.ZERO
		queue_redraw()

		# Stage 3 短按点击轨道槽位
		if current_stage == GameConfig.STAGE_PLANET and moved <= 16.0:
			world_tap.emit(pos)

	func _draw() -> void:
		if not active_gameplay:
			return

		# 1. 浮动虚拟摇杆视觉（按下时清晰显示；未按下时在左下角显示极淡引导圆环）
		if _joy_active:
			draw_circle(_joy_origin, GameConfig.JOYSTICK_BASE_RADIUS, Color(0.08, 0.14, 0.28, 0.44))
			draw_arc(_joy_origin, GameConfig.JOYSTICK_BASE_RADIUS, 0.0, TAU, 36, Color(0.65, 0.90, 1.0, 0.58), 3.0, true)
			SupercellDraw.draw_outlined_circle(self, _joy_current, GameConfig.JOYSTICK_KNOB_RADIUS, pulse_accent, ArtPalette.OUTLINE, 3.0, true)
		elif current_stage != GameConfig.STAGE_PLANET:
			var hint_c := Vector2(78.0, pulse_center.y)
			SupercellDraw.draw_dashed_circle(self, hint_c, 36.0, Color(0.85, 0.95, 1.0, 0.20), 2.0, 14, _anim_t * 0.4)
			draw_circle(hint_c, 12.0, Color(0.85, 0.95, 1.0, 0.16))

		# 2. 右下角发光 PULSE / NOVA 技能按钮
		var ready := pulse_ready_ratio >= 0.999
		var r := GameConfig.PULSE_BTN_DIAMETER * 0.5
		var scale_btn := 1.0 - _pulse_pressed_anim * 0.12
		if ready:
			var halo_r := r + 6.0 + sin(_anim_t * 6.5) * 3.5
			draw_circle(pulse_center, halo_r, Color(pulse_accent.r, pulse_accent.g, pulse_accent.b, 0.26))

		var fill_col := pulse_accent if ready else Color("#334155")
		SupercellDraw.draw_shadow_ellipse(self, pulse_center + Vector2(0.0, r * 0.82), r * 0.88, r * 0.32, 0.34)
		SupercellDraw.draw_outlined_circle(self, pulse_center, r * scale_btn, fill_col, ArtPalette.OUTLINE, 3.8, ready)

		# 环形冷却进度弧
		var arc_col := ArtPalette.GOLD if ready else ArtPalette.QUANTUM_PRIMARY
		SupercellDraw.draw_ring_arc(self, pulse_center, r + 4.5, pulse_ready_ratio, arc_col, 4.5, Color(0.06, 0.10, 0.20, 0.55))

		var font := UITheme.get_bold_font()
		if ready:
			SupercellDraw.draw_outlined_text(self, font, pulse_center + Vector2(0.0, 5.0), pulse_label, 14, ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 4)
		else:
			var cd_txt := "%.1fs" % maxf(0.1, pulse_cd)
			SupercellDraw.draw_outlined_text(self, font, pulse_center + Vector2(0.0, 5.0), cd_txt, 14, ArtPalette.UI_SUBTEXT, ArtPalette.OUTLINE, 3)


# ==============================================================================
# HUDController 主体节点与缓存控件引用
# ==============================================================================

var _root: Control
var _safe_top: float = GameConfig.SAFE_TOP
var _safe_bottom: float = GameConfig.SAFE_BOTTOM

# 1. Title Overlay
var _title_panel: Control
var _title_play_btn: Button
var _title_codex_btn: Button
var _title_mute_btn: Button
var _title_stats_lbl: Label

# 2. Gameplay HUD
var _hud_layer: Control
var _stage_pill_lbl: Label
var _goal_bar: _ProgressBarCanvas
var _score_lbl: Label
var _hp_bar: _ProgressBarCanvas
var _affinity_lbl: Label
var _sub_hint_lbl: Label
var _starport_banner: PanelContainer
var _starport_banner_lbl: Label
var _hud_mute_btn: Button
var _hud_pause_btn: Button
var _thumb_ctrl: _ThumbControl

# 3. Stage 3 Quick-Build Bar
var _quick_build_box: PanelContainer
var _qb_hint_lbl: Label
var _qb_empty_row: HBoxContainer
var _qb_occ_row: HBoxContainer
var _qb_btn_gen: Button
var _qb_btn_turret: Button
var _qb_btn_starport: Button
var _qb_occ_info_lbl: Label
var _qb_btn_upgrade: Button
var _qb_btn_sell: Button

# 4. Stage Transition Banner
var _stage_banner: PanelContainer
var _stage_banner_title: Label
var _stage_banner_obj: Label
var _banner_timer: float = 0.0

# 5. Modals (Evolution Picker / Codex / Pause / Victory-Defeat)
var _evo_modal: ColorRect
var _evo_title_lbl: Label
var _evo_subtitle_lbl: Label
var _evo_cards_holder: Control

var _codex_modal: ColorRect
var _codex_grid: GridContainer
var _codex_footer_lbl: Label

var _pause_modal: ColorRect
var _pause_mute_btn: Button

var _end_modal: ColorRect
var _end_title_lbl: Label
var _end_subtitle_lbl: Label
var _end_stars_canvas: _PreviewCanvas
var _end_form_canvas: _PreviewCanvas
var _end_new_badge: Label
var _end_stats_lbl: Label
var _end_primary_btn: Button
var _end_secondary_btn: Button
var _end_title_btn: Button
var _end_is_victory: bool = true

var _is_muted: bool = false
var _last_snapshot: Dictionary = {}


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_compute_safe_areas()
	_build_ui()


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_stage_banner.visible = false
		elif _banner_timer < 0.45:
			_stage_banner.modulate.a = clampf(_banner_timer / 0.45, 0.0, 1.0)
		else:
			_stage_banner.modulate.a = 1.0

	if _starport_banner != null and _starport_banner.visible:
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.008)
		_starport_banner.modulate.a = pulse


func _compute_safe_areas() -> void:
	_safe_top = GameConfig.SAFE_TOP
	_safe_bottom = GameConfig.SAFE_BOTTOM
	if DisplayServer.get_name() == "headless":
		return
	var win_sz := Vector2(DisplayServer.window_get_size())
	if win_sz.y <= 0.0:
		return
	var safe_rect := DisplayServer.get_display_safe_area()
	var scale_y := GameConfig.VIEWPORT_SIZE.y / win_sz.y
	var top_inset := float(safe_rect.position.y) * scale_y
	var bot_inset := float(win_sz.y - (safe_rect.position.y + safe_rect.size.y)) * scale_y
	_safe_top = maxf(GameConfig.SAFE_TOP, top_inset + 6.0)
	_safe_bottom = maxf(GameConfig.SAFE_BOTTOM, bot_inset + 6.0)


# ==============================================================================
# 公共 HUD 接口（100% 对齐 PRD 6.4）
# ==============================================================================

func get_move_input() -> Vector2:
	var vec := _thumb_ctrl.get_joystick_vector() if _thumb_ctrl != null else Vector2.ZERO
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if kb.length_squared() > 0.01:
		return kb.normalized()
	return vec


func show_title(save_data: Dictionary) -> void:
	_hide_all_modals()
	_hud_layer.visible = false
	_stage_banner.visible = false
	_title_panel.visible = true
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()

	var forms: Array = save_data.get("unlocked_forms", [])
	var high_score := int(save_data.get("high_score", 0))
	var best_stars := int(save_data.get("best_stars", 0))
	_title_codex_btn.text = "CODEX (%d/4)" % forms.size()
	_title_stats_lbl.text = "BEST SCORE: %d   •   BEST: %d/3 STARS" % [high_score, best_stars]
	update_mute_state(bool(save_data.get("muted", _is_muted)))


func show_hud() -> void:
	_title_panel.visible = false
	_hide_all_modals()
	_hud_layer.visible = true
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = true


func update_hud(snapshot: Dictionary) -> void:
	_last_snapshot = snapshot
	if _hud_layer == null:
		return

	var stage := int(snapshot.get("stage", 1))
	var phase := String(snapshot.get("phase", "playing"))
	var active := (phase == "playing")
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = active and not _any_modal_visible()
		_thumb_ctrl.current_stage = stage
		_thumb_ctrl.pulse_ready_ratio = float(snapshot.get("pulse_ready_ratio", 1.0))
		_thumb_ctrl.pulse_cd = float(snapshot.get("pulse_cd", 0.0))
		_thumb_ctrl.pulse_accent = ArtPalette.get_affinity_color(String(snapshot.get("dominant_affinity", "quantum")))
		_thumb_ctrl.pulse_label = "NOVA" if stage == GameConfig.STAGE_COSMOS else "PULSE"

	_stage_pill_lbl.text = String(snapshot.get("stage_short", "S1 TIDEPOOL"))
	_goal_bar.set_values(
		float(snapshot.get("goal_ratio", 0.0)),
		snapshot.get("goal_color", ArtPalette.S1_NUTRIENT_GREEN) as Color,
		String(snapshot.get("goal_label", "DNA 0/100"))
	)
	_score_lbl.text = "SCORE %d" % int(snapshot.get("score", 0))

	var hp_r := float(snapshot.get("hp_ratio", 1.0))
	var hp_col := ArtPalette.TITAN_PRIMARY if hp_r > 0.45 else (ArtPalette.GOLD if hp_r > 0.22 else ArtPalette.DANGER)
	_hp_bar.set_values(hp_r, hp_col, String(snapshot.get("hp_label", "HP 100/100")))

	var aff: Dictionary = snapshot.get("affinity", {})
	_affinity_lbl.text = "A:%d  T:%d  Q:%d" % [int(aff.get("apex", 0)), int(aff.get("titan", 0)), int(aff.get("quantum", 0))]
	_sub_hint_lbl.text = String(snapshot.get("sub_hint", ""))

	var show_sp_hint := bool(snapshot.get("starport_hint", false)) and stage == GameConfig.STAGE_PLANET and active
	_starport_banner.visible = show_sp_hint

	_update_stage3_quick_build(snapshot, stage == GameConfig.STAGE_PLANET and active)


func show_stage_banner(stage: int, title: String, objective: String) -> void:
	_stage_banner_title.text = title
	_stage_banner_obj.text = objective
	_stage_banner_title.add_theme_color_override("font_color", ArtPalette.GOLD if stage >= 3 else ArtPalette.UI_TEXT)
	_stage_banner.visible = true
	_stage_banner.modulate.a = 1.0
	_banner_timer = 2.4


func show_evolution_picker(
	pick_id: String,
	choices: Array,
	signature_form: String,
	player_traits: Dictionary,
	_next_stage: int
) -> void:
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()

	for child in _evo_cards_holder.get_children():
		child.queue_free()

	var is_ultimate := (pick_id == "s3_end")
	if is_ultimate:
		_evo_title_lbl.text = "COSMIC ASCENSION!"
		_evo_subtitle_lbl.text = "CHOOSE YOUR ULTIMATE FORM (SIGNATURE +15%)"
		_build_ultimate_grid(choices, signature_form, player_traits)
	else:
		_evo_title_lbl.text = "EVOLUTION MUTATION!"
		_evo_subtitle_lbl.text = "PICK 1 TRAIT TO EVOLVE YOUR ORGANISM"
		_build_trait_stack(choices)

	_evo_modal.visible = true


func hide_evolution_picker() -> void:
	_evo_modal.visible = false
	if _thumb_ctrl != null and _hud_layer.visible and not _any_modal_visible():
		_thumb_ctrl.active_gameplay = true


func show_codex(save_data: Dictionary) -> void:
	for child in _codex_grid.get_children():
		child.queue_free()

	var unlocked_forms: Array = save_data.get("unlocked_forms", [])
	var unlocked_traits: Array = save_data.get("unlocked_traits", [])
	var runs := int(save_data.get("runs_completed", 0))
	var high_score := int(save_data.get("high_score", 0))
	var best_stars := int(save_data.get("best_stars", 0))

	for fid in GameConfig.ULTIMATE_FORMS:
		var fdef := GameConfig.get_form_def(fid)
		var unlocked := unlocked_forms.has(fid)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(162.0, 178.0)
		card.add_theme_stylebox_override("panel", UITheme.make_codex_card_style(unlocked, String(fdef.get("affinity", ""))))

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var preview := _PreviewCanvas.new()
		preview.custom_minimum_size = Vector2(132.0, 96.0)
		preview.mode = "organism"
		preview.stage = GameConfig.STAGE_COSMOS
		preview.form_id = fid
		preview.traits = {"ascension": fid}
		preview.locked = not unlocked
		preview.scale_factor = 0.84
		vbox.add_child(preview)

		var name_lbl := Label.new()
		name_lbl.text = String(fdef.get("name", fid.to_upper())) if unlocked else "LOCKED FORM"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(name_lbl, 12, ArtPalette.GOLD if unlocked else ArtPalette.UI_SUBTEXT, 3)
		vbox.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = String(fdef.get("affinity", "hybrid")).to_upper() if unlocked else "ASCEND TO UNLOCK"
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(sub_lbl, 10, ArtPalette.get_affinity_color(String(fdef.get("affinity", ""))) if unlocked else Color("#64748B"), 2)
		vbox.add_child(sub_lbl)

		_codex_grid.add_child(card)

	_codex_footer_lbl.text = "FORMS %d/4  •  TRAITS %d/12\nWINS: %d  •  BEST: %d (%d★)" % [
		unlocked_forms.size(), unlocked_traits.size(), runs, high_score, best_stars
	]
	_codex_modal.visible = true


func is_codex_open() -> bool:
	return _codex_modal != null and _codex_modal.visible


func hide_codex() -> void:
	if _codex_modal != null:
		_codex_modal.visible = false


func show_pause(muted: bool) -> void:
	update_mute_state(muted)
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()
	_pause_modal.visible = true


func hide_pause() -> void:
	_pause_modal.visible = false
	if _thumb_ctrl != null and _hud_layer.visible and not _any_modal_visible():
		_thumb_ctrl.active_gameplay = true


func show_end_screen(victory: bool, summary: Dictionary, _save_data: Dictionary) -> void:
	_hide_all_modals()
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()

	_end_is_victory = victory
	var score_val := int(summary.get("score", 0))
	var rtime := float(summary.get("run_time", 0.0))
	var mins := int(rtime) / 60
	var secs := int(rtime) % 60
	var form_id := String(summary.get("form_id", ""))
	var stage_reached := int(summary.get("stage_reached", 1))

	if victory:
		var stars := int(summary.get("stars", 1))
		var cores := int(summary.get("harvested_cores", 0))
		var newly_unlocked := bool(summary.get("newly_unlocked_form", false))
		var fdef := GameConfig.get_form_def(form_id)
		_end_title_lbl.text = "COSMIC ASCENSION!"
		UITheme.style_label(_end_title_lbl, 24, ArtPalette.GOLD, 5)
		_end_subtitle_lbl.text = "%s TRIUMPHS!" % String(fdef.get("name", "ULTIMATE FORM"))
		_end_stars_canvas.visible = true
		_end_stars_canvas.stars_earned = stars
		_end_stars_canvas.queue_redraw()
		_end_form_canvas.visible = true
		_end_form_canvas.stage = GameConfig.STAGE_COSMOS
		_end_form_canvas.form_id = form_id if not form_id.is_empty() else "star_dragon"
		_end_form_canvas.traits = {"ascension": _end_form_canvas.form_id}
		_end_form_canvas.locked = false
		_end_new_badge.visible = newly_unlocked
		_end_stats_lbl.text = "SCORE: %d   •   TIME: %02d:%02d\nSTARLIGHT CORES: %d/4" % [score_val, mins, secs, cores]
		_end_primary_btn.text = "PLAY AGAIN"
		UITheme.style_button(_end_primary_btn, ArtPalette.BTN_GREEN, 18, true)
		_end_secondary_btn.visible = false
	else:
		_end_title_lbl.text = "EVOLUTION HALTED"
		UITheme.style_label(_end_title_lbl, 24, ArtPalette.DANGER, 5)
		_end_subtitle_lbl.text = String(summary.get("defeat_reason", "DEFEATED"))
		_end_stars_canvas.visible = false
		_end_form_canvas.visible = false
		_end_new_badge.visible = false
		_end_stats_lbl.text = "STAGE REACHED: %d/4\nSCORE: %d   •   TIME: %02d:%02d" % [stage_reached, score_val, mins, secs]
		_end_primary_btn.text = "RETRY STAGE"
		UITheme.style_button(_end_primary_btn, ArtPalette.BTN_GREEN, 18, true)
		_end_secondary_btn.visible = true
		_end_secondary_btn.text = "NEW RUN"

	_end_modal.visible = true


func update_mute_state(muted: bool) -> void:
	_is_muted = muted
	var txt := "OFF" if muted else "SFX"
	if _title_mute_btn != null:
		_title_mute_btn.text = txt
	if _hud_mute_btn != null:
		_hud_mute_btn.text = txt
	if _pause_mute_btn != null:
		_pause_mute_btn.text = "SOUND: OFF" if muted else "SOUND: ON"


# ==============================================================================
# 内部 UI 构建（严格 390x844 安全区布局）
# ==============================================================================

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "UIRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_hud_layer()
	_build_stage_banner()
	_build_title_overlay()
	_build_evolution_modal()
	_build_codex_modal()
	_build_pause_modal()
	_build_end_modal()


func _build_title_overlay() -> void:
	_title_panel = Control.new()
	_title_panel.name = "TitleOverlay"
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_title_panel)

	# 顶部右上角静音键
	_title_mute_btn = Button.new()
	_title_mute_btn.text = "SFX"
	_title_mute_btn.position = Vector2(326.0, _safe_top + 6.0)
	_title_mute_btn.size = Vector2(52.0, 38.0)
	UITheme.style_button(_title_mute_btn, ArtPalette.BTN_BLUE, 12, false)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	_title_panel.add_child(_title_mute_btn)

	# 顶部主标题卡片区
	var title_box := VBoxContainer.new()
	title_box.position = Vector2(18.0, _safe_top + 56.0)
	title_box.size = Vector2(354.0, 120.0)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 6)
	_title_panel.add_child(title_box)

	var crest_lbl := Label.new()
	crest_lbl.text = "SPORE TO STARS"
	crest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(crest_lbl, 34, ArtPalette.GOLD, 6)
	title_box.add_child(crest_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "4-STAGE EVOLUTION EPIC"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(sub_lbl, 14, ArtPalette.QUANTUM_PRIMARY, 4)
	title_box.add_child(sub_lbl)

	# 中下部按钮区（中间留出视野给实时动态演化生物展示！）
	var bottom_y := GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 210.0
	var cta_box := VBoxContainer.new()
	cta_box.position = Vector2(45.0, bottom_y)
	cta_box.size = Vector2(300.0, 196.0)
	cta_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_box.add_theme_constant_override("separation", 12)
	_title_panel.add_child(cta_box)

	var stats_pill := PanelContainer.new()
	stats_pill.add_theme_stylebox_override("panel", UITheme.make_hud_pill_style(ArtPalette.GOLD))
	_title_stats_lbl = Label.new()
	_title_stats_lbl.text = "BEST SCORE: 0   •   BEST: 0/3 STARS"
	_title_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_title_stats_lbl, 11, ArtPalette.UI_TEXT, 3)
	stats_pill.add_child(_title_stats_lbl)
	cta_box.add_child(stats_pill)

	_title_play_btn = Button.new()
	_title_play_btn.text = "PLAY"
	_title_play_btn.custom_minimum_size = Vector2(224.0, 62.0)
	_title_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_title_play_btn, ArtPalette.BTN_GREEN, 24, true)
	_title_play_btn.pressed.connect(func() -> void: play_pressed.emit())
	cta_box.add_child(_title_play_btn)

	_title_codex_btn = Button.new()
	_title_codex_btn.text = "CODEX (0/4)"
	_title_codex_btn.custom_minimum_size = Vector2(188.0, 48.0)
	_title_codex_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_title_codex_btn, ArtPalette.BTN_PURPLE, 16, false)
	_title_codex_btn.pressed.connect(func() -> void: codex_opened.emit())
	cta_box.add_child(_title_codex_btn)


func _build_hud_layer() -> void:
	_hud_layer = Control.new()
	_hud_layer.name = "GameplayHUD"
	_hud_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.visible = false
	_root.add_child(_hud_layer)

	# 浮动摇杆与右下角 PULSE 按钮绘制层
	_thumb_ctrl = _ThumbControl.new()
	_thumb_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_thumb_ctrl.safe_top_y = _safe_top + 102.0
	_thumb_ctrl.safe_bottom_y = GameConfig.VIEWPORT_SIZE.y - _safe_bottom
	_thumb_ctrl.pulse_center = Vector2(330.0, GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 68.0)
	_thumb_ctrl.pulse_tapped.connect(func() -> void: pulse_pressed.emit())
	_thumb_ctrl.world_tap.connect(func(p: Vector2) -> void: world_tapped.emit(p))
	_hud_layer.add_child(_thumb_ctrl)

	# 顶部 HUD 信息栏（52..124）
	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(10.0, _safe_top + 4.0)
	top_bar.size = Vector2(370.0, 56.0)
	top_bar.add_theme_constant_override("separation", 6)
	_hud_layer.add_child(top_bar)

	var stage_pill := PanelContainer.new()
	stage_pill.custom_minimum_size = Vector2(96.0, 48.0)
	stage_pill.add_theme_stylebox_override("panel", UITheme.make_hud_pill_style(ArtPalette.QUANTUM_PRIMARY))
	_stage_pill_lbl = Label.new()
	_stage_pill_lbl.text = "S1 TIDEPOOL"
	_stage_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_pill_lbl, 11, ArtPalette.GOLD, 3)
	stage_pill.add_child(_stage_pill_lbl)
	top_bar.add_child(stage_pill)

	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.add_theme_constant_override("separation", 3)
	top_bar.add_child(center_col)

	_goal_bar = _ProgressBarCanvas.new()
	_goal_bar.custom_minimum_size = Vector2(150.0, 26.0)
	_goal_bar.font_size = 11
	center_col.add_child(_goal_bar)

	_score_lbl = Label.new()
	_score_lbl.text = "SCORE 0"
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_score_lbl, 11, ArtPalette.UI_SUBTEXT, 3)
	center_col.add_child(_score_lbl)

	_hud_mute_btn = Button.new()
	_hud_mute_btn.text = "SFX"
	_hud_mute_btn.custom_minimum_size = Vector2(44.0, 40.0)
	UITheme.style_button(_hud_mute_btn, ArtPalette.BTN_BLUE, 10, false)
	_hud_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	top_bar.add_child(_hud_mute_btn)

	_hud_pause_btn = Button.new()
	_hud_pause_btn.text = "II"
	_hud_pause_btn.custom_minimum_size = Vector2(40.0, 40.0)
	UITheme.style_button(_hud_pause_btn, ArtPalette.BTN_GOLD, 13, false)
	_hud_pause_btn.pressed.connect(func() -> void: pause_toggled.emit())
	top_bar.add_child(_hud_pause_btn)

	# 次级状态条：HP + 亲和与阶段子提示（116..148）
	var mini_bar := HBoxContainer.new()
	mini_bar.position = Vector2(10.0, _safe_top + 64.0)
	mini_bar.size = Vector2(370.0, 28.0)
	mini_bar.add_theme_constant_override("separation", 8)
	_hud_layer.add_child(mini_bar)

	_hp_bar = _ProgressBarCanvas.new()
	_hp_bar.custom_minimum_size = Vector2(148.0, 24.0)
	_hp_bar.font_size = 10
	mini_bar.add_child(_hp_bar)

	var aff_pill := PanelContainer.new()
	aff_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aff_pill.add_theme_stylebox_override("panel", UITheme.make_hud_pill_style(ArtPalette.UI_PANEL_BORDER))
	var aff_row := HBoxContainer.new()
	aff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	aff_row.add_theme_constant_override("separation", 8)
	aff_pill.add_child(aff_row)

	_affinity_lbl = Label.new()
	_affinity_lbl.text = "A:0 T:0 Q:0"
	UITheme.style_label(_affinity_lbl, 10, ArtPalette.GOLD, 2)
	aff_row.add_child(_affinity_lbl)

	_sub_hint_lbl = Label.new()
	_sub_hint_lbl.text = "ABSORB DNA"
	UITheme.style_label(_sub_hint_lbl, 10, ArtPalette.UI_TEXT, 2)
	aff_row.add_child(_sub_hint_lbl)
	mini_bar.add_child(aff_pill)

	# Stage 3 星港防卡死闪烁指引提示条
	_starport_banner = PanelContainer.new()
	_starport_banner.position = Vector2(50.0, _safe_top + 98.0)
	_starport_banner.size = Vector2(290.0, 30.0)
	_starport_banner.visible = false
	_starport_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_starport_banner.add_theme_stylebox_override("panel", UITheme.make_hud_pill_style(ArtPalette.GOLD))
	_starport_banner_lbl = Label.new()
	_starport_banner_lbl.text = "TAP A SLOT -> BUILD STARPORT!"
	_starport_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_starport_banner_lbl, 11, ArtPalette.GOLD, 3)
	_starport_banner.add_child(_starport_banner_lbl)
	_hud_layer.add_child(_starport_banner)

	# Stage 3 底部快速建造条（位于左下-中左，不遮挡右下角 PULSE）
	var qb_y := GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 104.0
	_quick_build_box = PanelContainer.new()
	_quick_build_box.position = Vector2(10.0, qb_y)
	_quick_build_box.size = Vector2(268.0, 96.0)
	_quick_build_box.visible = false
	_quick_build_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.13, 0.26, 0.94), ArtPalette.S3_ACCENT, 14, 2))
	_hud_layer.add_child(_quick_build_box)

	var qb_stack := VBoxContainer.new()
	qb_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	qb_stack.add_theme_constant_override("separation", 4)
	_quick_build_box.add_child(qb_stack)

	_qb_hint_lbl = Label.new()
	_qb_hint_lbl.text = "TAP AN ORBIT SLOT TO BUILD"
	_qb_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_qb_hint_lbl, 11, ArtPalette.S3_ACCENT, 3)
	qb_stack.add_child(_qb_hint_lbl)

	# 空槽位三建筑按钮行
	_qb_empty_row = HBoxContainer.new()
	_qb_empty_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_qb_empty_row.add_theme_constant_override("separation", 6)
	_qb_empty_row.visible = false
	qb_stack.add_child(_qb_empty_row)

	_qb_btn_gen = _make_quick_build_button("solar_gen", "GEN\n40", ArtPalette.BTN_BLUE)
	_qb_btn_turret = _make_quick_build_button("laser_turret", "TURRET\n45", ArtPalette.BTN_RED)
	_qb_btn_starport = _make_quick_build_button("starport", "ARK\n60", ArtPalette.BTN_GOLD)
	_qb_empty_row.add_child(_qb_btn_gen)
	_qb_empty_row.add_child(_qb_btn_turret)
	_qb_empty_row.add_child(_qb_btn_starport)

	# 已有建筑槽位：升级 / 50% 拆除行
	_qb_occ_row = HBoxContainer.new()
	_qb_occ_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_qb_occ_row.add_theme_constant_override("separation", 6)
	_qb_occ_row.visible = false
	qb_stack.add_child(_qb_occ_row)

	_qb_occ_info_lbl = Label.new()
	_qb_occ_info_lbl.custom_minimum_size = Vector2(68.0, 48.0)
	_qb_occ_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qb_occ_info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_qb_occ_info_lbl, 10, ArtPalette.GOLD, 2)
	_qb_occ_row.add_child(_qb_occ_info_lbl)

	_qb_btn_upgrade = Button.new()
	_qb_btn_upgrade.text = "UPGRADE"
	_qb_btn_upgrade.custom_minimum_size = Vector2(88.0, 52.0)
	UITheme.style_button(_qb_btn_upgrade, ArtPalette.BTN_GREEN, 11, false)
	_qb_btn_upgrade.pressed.connect(func() -> void: build_action_requested.emit("upgrade", ""))
	_qb_occ_row.add_child(_qb_btn_upgrade)

	_qb_btn_sell = Button.new()
	_qb_btn_sell.text = "SELL +50%"
	_qb_btn_sell.custom_minimum_size = Vector2(74.0, 52.0)
	UITheme.style_button(_qb_btn_sell, ArtPalette.BTN_RED, 11, false)
	_qb_btn_sell.pressed.connect(func() -> void: build_action_requested.emit("sell", ""))
	_qb_occ_row.add_child(_qb_btn_sell)


func _make_quick_build_button(btype: String, label_txt: String, col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(76.0, 62.0)
	btn.text = label_txt
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_button(btn, col, 10, false)

	var icon := _PreviewCanvas.new()
	icon.mode = "building"
	icon.building_id = btype
	icon.position = Vector2(4.0, 2.0)
	icon.size = Vector2(24.0, 24.0)
	btn.add_child(icon)

	btn.pressed.connect(func() -> void: build_action_requested.emit("build", btype))
	return btn


func _update_stage3_quick_build(snapshot: Dictionary, visible_now: bool) -> void:
	_quick_build_box.visible = visible_now
	if _thumb_ctrl != null:
		_thumb_ctrl.quick_build_rect = Rect2(_quick_build_box.position, _quick_build_box.size) if visible_now else Rect2()
	if not visible_now:
		return

	var sel := int(snapshot.get("selected_slot", -1))
	var energy := float(snapshot.get("planet_energy", 0.0))
	var has_arcane := bool(snapshot.get("has_arcane_spire", false))
	if sel < 0:
		_qb_hint_lbl.visible = true
		_qb_hint_lbl.text = "TAP AN ORBIT SLOT TO BUILD"
		_qb_empty_row.visible = false
		_qb_occ_row.visible = false
		return

	var sdata: Dictionary = snapshot.get("selected_slot_data", {})
	var btype := String(sdata.get("type", ""))
	var lvl := int(sdata.get("level", 0))

	if btype.is_empty():
		_qb_hint_lbl.visible = false
		_qb_empty_row.visible = true
		_qb_occ_row.visible = false
		var c_gen := GameConfig.get_building_cost("solar_gen", 1, has_arcane)
		var c_tur := GameConfig.get_building_cost("laser_turret", 1, has_arcane)
		var c_ark := GameConfig.get_building_cost("starport", 1, has_arcane)
		_qb_btn_gen.text = "GEN\n%d E" % c_gen
		_qb_btn_turret.text = "LASER\n%d E" % c_tur
		_qb_btn_starport.text = "ARK\n%d E" % c_ark
		_qb_btn_gen.disabled = energy < float(c_gen)
		_qb_btn_turret.disabled = energy < float(c_tur)
		_qb_btn_starport.disabled = energy < float(c_ark)
	else:
		_qb_hint_lbl.visible = false
		_qb_empty_row.visible = false
		_qb_occ_row.visible = true
		var bdef := GameConfig.get_building_def(btype)
		_qb_occ_info_lbl.text = "%s\nLV.%d" % [String(bdef.get("short_label", "BLDG")), lvl]
		var refund := GameConfig.get_dismantle_refund(btype, lvl, has_arcane)
		_qb_btn_sell.text = "SELL\n+%d E" % refund
		if lvl < 2:
			var up_cost := GameConfig.get_building_cost(btype, 2, has_arcane)
			_qb_btn_upgrade.text = "LV.2\n%d E" % up_cost
			_qb_btn_upgrade.disabled = energy < float(up_cost)
		else:
			_qb_btn_upgrade.text = "MAX\nLV.2"
			_qb_btn_upgrade.disabled = true


func _build_stage_banner() -> void:
	_stage_banner = PanelContainer.new()
	_stage_banner.name = "StageBanner"
	_stage_banner.position = Vector2(20.0, _safe_top + 114.0)
	_stage_banner.size = Vector2(350.0, 68.0)
	_stage_banner.visible = false
	_stage_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_banner.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.08, 0.13, 0.28, 0.94), ArtPalette.GOLD, 16, 3))
	_root.add_child(_stage_banner)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	_stage_banner.add_child(vbox)

	_stage_banner_title = Label.new()
	_stage_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_banner_title, 16, ArtPalette.GOLD, 4)
	vbox.add_child(_stage_banner_title)

	_stage_banner_obj = Label.new()
	_stage_banner_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_banner_obj, 12, ArtPalette.UI_TEXT, 3)
	vbox.add_child(_stage_banner_obj)


func _build_evolution_modal() -> void:
	_evo_modal = ColorRect.new()
	_evo_modal.name = "EvolutionModal"
	_evo_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_evo_modal.color = Color(0.04, 0.06, 0.14, 0.80)
	_evo_modal.visible = false
	_evo_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_evo_modal)

	var container := VBoxContainer.new()
	container.position = Vector2(18.0, _safe_top + 30.0)
	container.size = Vector2(354.0, GameConfig.VIEWPORT_SIZE.y - _safe_top - _safe_bottom - 50.0)
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 10)
	_evo_modal.add_child(container)

	_evo_title_lbl = Label.new()
	_evo_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_evo_title_lbl, 24, ArtPalette.GOLD, 5)
	container.add_child(_evo_title_lbl)

	_evo_subtitle_lbl = Label.new()
	_evo_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_evo_subtitle_lbl, 12, ArtPalette.UI_SUBTEXT, 3)
	container.add_child(_evo_subtitle_lbl)

	_evo_cards_holder = Control.new()
	_evo_cards_holder.custom_minimum_size = Vector2(354.0, 410.0)
	_evo_cards_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_child(_evo_cards_holder)


func _build_trait_stack(choices: Array) -> void:
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 12)
	_evo_cards_holder.add_child(stack)

	for item in choices:
		if not (item is Dictionary):
			continue
		var c: Dictionary = item
		var cid := String(c.get("id", ""))
		var aff := String(c.get("affinity", "apex"))

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(344.0, 118.0)
		card.add_theme_stylebox_override("panel", UITheme.make_mutation_card_style(aff, false))
		stack.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var icon := _PreviewCanvas.new()
		icon.mode = "mutation"
		icon.trait_id = cid
		icon.custom_minimum_size = Vector2(68.0, 84.0)
		row.add_child(icon)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", 3)
		row.add_child(text_col)

		var name_lbl := Label.new()
		name_lbl.text = String(c.get("name", cid.to_upper()))
		UITheme.style_label(name_lbl, 16, ArtPalette.UI_TEXT, 4)
		text_col.add_child(name_lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = String(c.get("tag", aff.to_upper()))
		UITheme.style_label(tag_lbl, 10, ArtPalette.get_affinity_color(aff), 2)
		text_col.add_child(tag_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(c.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(desc_lbl, 11, ArtPalette.UI_SUBTEXT, 2)
		text_col.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "PICK"
		pick_btn.custom_minimum_size = Vector2(70.0, 44.0)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.style_button(pick_btn, ArtPalette.get_affinity_color(aff), 13, false)
		pick_btn.pressed.connect(func() -> void: evolution_selected.emit(cid))
		row.add_child(pick_btn)


func _build_ultimate_grid(choices: Array, signature_form: String, _player_traits: Dictionary) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_evo_cards_holder.add_child(grid)

	for item in choices:
		if not (item is Dictionary):
			continue
		var c: Dictionary = item
		var fid := String(c.get("id", ""))
		var aff := String(c.get("affinity", "hybrid"))
		var is_sig := (fid == signature_form)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(170.0, 206.0)
		card.add_theme_stylebox_override("panel", UITheme.make_mutation_card_style(aff, is_sig))
		grid.add_child(card)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)

		if is_sig:
			var sig_lbl := Label.new()
			sig_lbl.text = "★ SIGNATURE +15% ★"
			sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UITheme.style_label(sig_lbl, 10, ArtPalette.GOLD, 3)
			col.add_child(sig_lbl)

		var preview := _PreviewCanvas.new()
		preview.mode = "organism"
		preview.stage = GameConfig.STAGE_COSMOS
		preview.form_id = fid
		preview.traits = {"ascension": fid}
		preview.scale_factor = 0.78
		preview.custom_minimum_size = Vector2(140.0, 82.0)
		col.add_child(preview)

		var name_lbl := Label.new()
		name_lbl.text = String(c.get("name", fid.to_upper()))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(name_lbl, 12, ArtPalette.GOLD if is_sig else ArtPalette.UI_TEXT, 3)
		col.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(c.get("desc", ""))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(desc_lbl, 9, ArtPalette.UI_SUBTEXT, 2)
		col.add_child(desc_lbl)

		var btn := Button.new()
		btn.text = "ASCEND!"
		btn.custom_minimum_size = Vector2(126.0, 34.0)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UITheme.style_button(btn, ArtPalette.BTN_GOLD if is_sig else ArtPalette.get_affinity_color(aff), 12, is_sig)
		btn.pressed.connect(func() -> void: evolution_selected.emit(fid))
		col.add_child(btn)


func _build_codex_modal() -> void:
	_codex_modal = ColorRect.new()
	_codex_modal.name = "CodexModal"
	_codex_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_modal.color = Color(0.03, 0.05, 0.12, 0.84)
	_codex_modal.visible = false
	_codex_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_codex_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, _safe_top + 28.0)
	panel.size = Vector2(358.0, GameConfig.VIEWPORT_SIZE.y - _safe_top - _safe_bottom - 56.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(ArtPalette.UI_PANEL_BG, ArtPalette.GOLD, 20, 3))
	_codex_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "EVOLUTION CODEX"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 22, ArtPalette.GOLD, 5)
	vbox.add_child(title)

	_codex_grid = GridContainer.new()
	_codex_grid.columns = 2
	_codex_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_codex_grid.add_theme_constant_override("h_separation", 8)
	_codex_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_codex_grid)

	_codex_footer_lbl = Label.new()
	_codex_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_codex_footer_lbl, 12, ArtPalette.UI_SUBTEXT, 3)
	vbox.add_child(_codex_footer_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(160.0, 44.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(close_btn, ArtPalette.BTN_BLUE, 16, false)
	close_btn.pressed.connect(func() -> void: _codex_modal.visible = false)
	vbox.add_child(close_btn)


func _build_pause_modal() -> void:
	_pause_modal = ColorRect.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_modal.color = Color(0.03, 0.05, 0.12, 0.78)
	_pause_modal.visible = false
	_pause_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_pause_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(45.0, 210.0)
	panel.size = Vector2(300.0, 390.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(ArtPalette.UI_PANEL_BG, ArtPalette.UI_PANEL_BORDER, 20, 3))
	_pause_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 26, ArtPalette.GOLD, 5)
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(210.0, 48.0)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(resume_btn, ArtPalette.BTN_GREEN, 18, true)
	resume_btn.pressed.connect(func() -> void: pause_toggled.emit())
	vbox.add_child(resume_btn)

	var retry_btn := Button.new()
	retry_btn.text = "RETRY STAGE"
	retry_btn.custom_minimum_size = Vector2(210.0, 44.0)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(retry_btn, ArtPalette.BTN_GOLD, 15, false)
	retry_btn.pressed.connect(func() -> void: retry_stage_pressed.emit())
	vbox.add_child(retry_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART RUN"
	restart_btn.custom_minimum_size = Vector2(210.0, 44.0)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(restart_btn, ArtPalette.BTN_BLUE, 15, false)
	restart_btn.pressed.connect(func() -> void: restart_run_pressed.emit())
	vbox.add_child(restart_btn)

	_pause_mute_btn = Button.new()
	_pause_mute_btn.text = "SOUND: ON"
	_pause_mute_btn.custom_minimum_size = Vector2(210.0, 42.0)
	_pause_mute_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_pause_mute_btn, ArtPalette.BTN_PURPLE, 14, false)
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vbox.add_child(_pause_mute_btn)

	var title_btn := Button.new()
	title_btn.text = "TITLE SCREEN"
	title_btn.custom_minimum_size = Vector2(210.0, 42.0)
	title_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(title_btn, ArtPalette.BTN_RED, 14, false)
	title_btn.pressed.connect(func() -> void: back_to_title_pressed.emit())
	vbox.add_child(title_btn)


func _build_end_modal() -> void:
	_end_modal = ColorRect.new()
	_end_modal.name = "EndModal"
	_end_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_modal.color = Color(0.03, 0.05, 0.12, 0.84)
	_end_modal.visible = false
	_end_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_end_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(28.0, 140.0)
	panel.size = Vector2(334.0, 520.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(ArtPalette.UI_PANEL_BG, ArtPalette.GOLD, 22, 3))
	_end_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_title_lbl, 24, ArtPalette.GOLD, 5)
	vbox.add_child(_end_title_lbl)

	_end_subtitle_lbl = Label.new()
	_end_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_subtitle_lbl, 14, ArtPalette.QUANTUM_PRIMARY, 3)
	vbox.add_child(_end_subtitle_lbl)

	_end_stars_canvas = _PreviewCanvas.new()
	_end_stars_canvas.mode = "stars"
	_end_stars_canvas.custom_minimum_size = Vector2(200.0, 54.0)
	vbox.add_child(_end_stars_canvas)

	_end_form_canvas = _PreviewCanvas.new()
	_end_form_canvas.mode = "organism"
	_end_form_canvas.scale_factor = 1.05
	_end_form_canvas.custom_minimum_size = Vector2(180.0, 118.0)
	vbox.add_child(_end_form_canvas)

	_end_new_badge = Label.new()
	_end_new_badge.text = "★ NEW FORM UNLOCKED IN CODEX! ★"
	_end_new_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_new_badge.visible = false
	UITheme.style_label(_end_new_badge, 12, ArtPalette.GOLD, 3)
	vbox.add_child(_end_new_badge)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_stats_lbl, 13, ArtPalette.UI_TEXT, 3)
	vbox.add_child(_end_stats_lbl)

	_end_primary_btn = Button.new()
	_end_primary_btn.text = "PLAY AGAIN"
	_end_primary_btn.custom_minimum_size = Vector2(220.0, 52.0)
	_end_primary_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_end_primary_btn, ArtPalette.BTN_GREEN, 18, true)
	_end_primary_btn.pressed.connect(func() -> void:
		if _end_is_victory:
			restart_run_pressed.emit()
		else:
			retry_stage_pressed.emit()
	)
	vbox.add_child(_end_primary_btn)

	_end_secondary_btn = Button.new()
	_end_secondary_btn.text = "NEW RUN"
	_end_secondary_btn.custom_minimum_size = Vector2(220.0, 44.0)
	_end_secondary_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_end_secondary_btn, ArtPalette.BTN_BLUE, 15, false)
	_end_secondary_btn.pressed.connect(func() -> void: restart_run_pressed.emit())
	vbox.add_child(_end_secondary_btn)

	_end_title_btn = Button.new()
	_end_title_btn.text = "TITLE SCREEN"
	_end_title_btn.custom_minimum_size = Vector2(220.0, 42.0)
	_end_title_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_button(_end_title_btn, ArtPalette.BTN_PURPLE, 14, false)
	_end_title_btn.pressed.connect(func() -> void: back_to_title_pressed.emit())
	vbox.add_child(_end_title_btn)


func _hide_all_modals() -> void:
	if _evo_modal != null:
		_evo_modal.visible = false
	if _codex_modal != null:
		_codex_modal.visible = false
	if _pause_modal != null:
		_pause_modal.visible = false
	if _end_modal != null:
		_end_modal.visible = false


func _any_modal_visible() -> bool:
	return (
		(_evo_modal != null and _evo_modal.visible)
		or (_codex_modal != null and _codex_modal.visible)
		or (_pause_modal != null and _pause_modal.visible)
		or (_end_modal != null and _end_modal.visible)
	)
