class_name HUDController
extends CanvasLayer

## Spore to Stars（孢子星途：万物飞升）竖屏单手 Style A 通透玻璃水世界中文 UI 与交互控制器（390x844 Portrait）
## 100% 使用内置字体 NotoSansSC-Bold.otf，零每帧 StyleBoxFlat 分配，
## 支持 Dynamic Island / Home Indicator 安全区适配、浮动玻璃虚拟摇杆、右侧折叠任务签条、
## Stage 1 海洋任务与动作按钮、繁衍基因突变弹窗、Stage 3 快速建造条、实时微缩渲染进化选择弹窗与主界面万物进化图鉴。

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
signal repro_pressed
signal kin_comm_pressed
signal landfall_pressed
signal quest_confirmed(quest_id: String)
signal mutation_resolved(mode: String)
signal active_skill_pressed(skill_id: String)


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
					var col := ArtPalette.GOLD if active else Color(0.28, 0.38, 0.48, 0.55)
					var rim := Color(1.0, 0.96, 0.78, 0.85) if active else Color(0.65, 0.80, 0.88, 0.32)
					var r := (21.0 if s == 1 else 17.0) * pulse
					SupercellDraw.draw_star(self, sc, r, r * 0.48, 5, col, rim, 1.8)


class _PetriDishRing extends Control:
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
		var r := minf(size.x, size.y) * 0.46
		# Soft deep ocean luminous dish interior
		draw_circle(c, r, Color(0.05, 0.25, 0.38, 0.72))
		draw_circle(c + Vector2(-r * 0.14, -r * 0.18), r * 0.70, Color(0.18, 0.62, 0.78, 0.16))
		# Subtle inner microscope reticle ticks
		draw_arc(c, r * 0.76, 0.0, TAU, 48, Color(0.58, 0.94, 1.0, 0.12), 1.0, true)
		var pulse_a := 0.55 + 0.16 * sin(_anim_t * 2.4)
		draw_arc(c, r, 0.0, TAU, 64, Color(0.52, 0.96, 1.0, pulse_a), 2.5, true)
		draw_arc(c, r + 4.0, _anim_t * 0.35, _anim_t * 0.35 + PI * 0.45, 24, Color(1.0, 0.88, 0.42, 0.55), 2.0, true)
		draw_arc(c, r + 4.0, _anim_t * 0.35 + PI, _anim_t * 0.35 + PI * 1.45, 24, Color(0.32, 0.95, 0.82, 0.48), 2.0, true)


class _ProgressBarCanvas extends Control:
	var ratio: float = 0.0
	var fill_color: Color = ArtPalette.S1_NUTRIENT_GREEN
	var label_text: String = ""
	var font_size: int = 10
	var glass_mode: bool = true
	var track_color: Color = Color(0.04, 0.16, 0.24, 0.46)
	var border_color: Color = Color(0.72, 0.96, 1.0, 0.44)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(new_ratio: float, new_color: Color, new_text: String) -> void:
		var clamped := clampf(new_ratio, 0.0, 1.0)
		var changed := absf(ratio - clamped) > 0.002 or fill_color != new_color or label_text != new_text
		ratio = clamped
		fill_color = new_color
		label_text = new_text
		if changed:
			queue_redraw()

	func _draw() -> void:
		if size.x <= 4.0 or size.y <= 4.0:
			return
		if glass_mode:
			var pad := 1.0
			var w := size.x - pad * 2.0
			var h := size.y - pad * 2.0
			var r := h * 0.5
			# Translucent frosted-glass track pill
			_draw_capsule(Rect2(pad, pad, w, h), r, track_color)
			# Inner fill capsule with subtle top specular sheen
			var fill_w := w * ratio
			if fill_w > 2.0:
				var fw := maxf(h * 0.72, minf(fill_w, w))
				var fcol := Color(fill_color.r, fill_color.g, fill_color.b, 0.88)
				_draw_capsule(Rect2(pad + 1.0, pad + 1.0, maxf(2.0, fw - 2.0), maxf(2.0, h - 2.0)), maxf(1.0, r - 1.0), fcol)
				# Top glass gloss highlight strip
				var sheen_w := maxf(0.0, fw - h * 0.7)
				if sheen_w > 4.0:
					var sy := pad + maxf(2.0, h * 0.22)
					draw_line(
						Vector2(pad + r * 0.65, sy),
						Vector2(pad + r * 0.65 + sheen_w, sy),
						Color(1.0, 1.0, 1.0, 0.42),
						maxf(1.5, h * 0.14),
						true
					)
			# Luminous thin glass rim
			_draw_capsule_outline(Rect2(pad, pad, w, h), r, border_color, 1.2)
			if not label_text.is_empty():
				var font := UITheme.get_bold_font()
				SupercellDraw.draw_outlined_text(
					self, font, Vector2(size.x * 0.5, size.y * 0.5 + float(font_size) * 0.36),
					label_text, font_size, Color("#F8FEFF"), Color(0.03, 0.14, 0.22, 0.72), 2
				)
		else:
			SupercellDraw.draw_hp_bar(self, size * 0.5, size.x - 4.0, size.y - 4.0, ratio, fill_color)
			if not label_text.is_empty():
				var font := UITheme.get_bold_font()
				SupercellDraw.draw_outlined_text(
					self, font, Vector2(size.x * 0.5, size.y * 0.5 + float(font_size) * 0.36),
					label_text, font_size, ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 3
				)

	func _draw_capsule(rect: Rect2, radius: float, col: Color) -> void:
		var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
		var mid_w := rect.size.x - r * 2.0
		var cy := rect.position.y + rect.size.y * 0.5
		if mid_w > 0.0:
			draw_rect(Rect2(rect.position.x + r, rect.position.y, mid_w, rect.size.y), col, true)
		draw_circle(Vector2(rect.position.x + r, cy), r, col)
		draw_circle(Vector2(rect.position.x + rect.size.x - r, cy), r, col)

	func _draw_capsule_outline(rect: Rect2, radius: float, col: Color, width: float) -> void:
		var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
		var lx := rect.position.x + r
		var rx := rect.position.x + rect.size.x - r
		var ty := rect.position.y
		var by := rect.position.y + rect.size.y
		var cy := rect.position.y + rect.size.y * 0.5
		if rx > lx:
			draw_line(Vector2(lx, ty), Vector2(rx, ty), col, width, true)
			draw_line(Vector2(lx, by), Vector2(rx, by), col, width, true)
		draw_arc(Vector2(lx, cy), r, PI * 0.5, PI * 1.5, 14, col, width, true)
		draw_arc(Vector2(rx, cy), r, -PI * 0.5, PI * 0.5, 14, col, width, true)


class _BuddyDotsCanvas extends Control:
	var count: int = 0
	var max_count: int = 3

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_count(new_count: int, new_max: int = 3) -> void:
		var clamped_max := maxi(1, new_max)
		var clamped := clampi(new_count, 0, clamped_max)
		if clamped != count or clamped_max != max_count:
			count = clamped
			max_count = clamped_max
			queue_redraw()

	func _draw() -> void:
		var n := max_count
		var dot_r := 4.4
		var spacing := 11.5
		var total_w := float(n - 1) * spacing
		var start_x := (size.x - total_w) * 0.5
		var cy := size.y * 0.5
		for i in range(n):
			var c := Vector2(start_x + float(i) * spacing, cy)
			if i < count:
				# Bright cyan-gold glowing active avatar dot
				draw_circle(c, dot_r + 2.0, Color(0.38, 0.96, 1.0, 0.30))
				draw_circle(c, dot_r, Color("#6CF7FF"))
				draw_circle(c + Vector2(-1.1, -1.2), dot_r * 0.42, Color("#FFF3B0"))
				draw_arc(c, dot_r, 0.0, TAU, 16, Color(1.0, 0.96, 0.80, 0.88), 1.0, true)
			else:
				# Soft translucent empty glass dot
				draw_circle(c, dot_r, Color(0.08, 0.24, 0.32, 0.38))
				draw_arc(c, dot_r, 0.0, TAU, 16, Color(0.72, 0.96, 1.0, 0.40), 1.0, true)


class _DietDotCanvas extends Control:
	var dot_color: Color = ArtPalette.DIET_OMNI

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_color(col: Color) -> void:
		if col != dot_color:
			dot_color = col
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.36
		draw_circle(c, r + 1.8, Color(dot_color.r, dot_color.g, dot_color.b, 0.30))
		draw_circle(c, r, dot_color)
		draw_circle(c + Vector2(-r * 0.28, -r * 0.28), r * 0.36, Color(1.0, 1.0, 1.0, 0.72))


class _ThumbControl extends Control:
	signal pulse_tapped
	signal world_tap(pos: Vector2)

	var active_gameplay: bool = false
	var current_stage: int = 1
	var pulse_ready_ratio: float = 1.0
	var pulse_cd: float = 0.0
	var pulse_accent: Color = ArtPalette.QUANTUM_PRIMARY
	var pulse_label: String = "脉冲"
	var pulse_center: Vector2 = GameConfig.PULSE_BTN_CENTER
	var quick_build_rect: Rect2 = Rect2()
	var excluded_rects: Array[Rect2] = []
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
		# 忽略 Stage 1 任务签条/抽屉与快捷操作按钮热区
		for ex_rect in excluded_rects:
			if ex_rect.size.x > 1.0 and ex_rect.has_point(pos):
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

		# 1. Style A 通透玻璃浮动虚拟摇杆视觉
		if _joy_active:
			var base_r := GameConfig.JOYSTICK_BASE_RADIUS
			var knob_r := GameConfig.JOYSTICK_KNOB_RADIUS
			# Frosted translucent glass base disc
			draw_circle(_joy_origin, base_r, Color(0.06, 0.24, 0.34, 0.26))
			draw_arc(_joy_origin, base_r, 0.0, TAU, 40, Color(0.76, 0.97, 1.0, 0.48), 1.6, true)
			# Upper inner specular highlight arc
			draw_arc(_joy_origin, base_r - 3.5, -PI * 0.85, -PI * 0.15, 24, Color(1.0, 1.0, 1.0, 0.34), 1.8, true)
			# Translucent luminous knob (no thick black comic outline)
			draw_circle(_joy_current + Vector2(0.0, 2.0), knob_r, Color(0.02, 0.10, 0.16, 0.28))
			draw_circle(_joy_current, knob_r, Color(pulse_accent.r, pulse_accent.g, pulse_accent.b, 0.52))
			draw_arc(_joy_current, knob_r, 0.0, TAU, 32, Color(0.90, 0.99, 1.0, 0.78), 1.6, true)
			draw_arc(_joy_current, knob_r * 0.72, -PI * 0.82, -PI * 0.18, 18, Color(1.0, 1.0, 1.0, 0.58), 2.0, true)
		elif current_stage != GameConfig.STAGE_PLANET:
			var hint_c := Vector2(76.0, pulse_center.y)
			draw_circle(hint_c, 34.0, Color(0.06, 0.26, 0.36, 0.10))
			draw_arc(hint_c, 34.0, 0.0, TAU, 36, Color(0.80, 0.98, 1.0, 0.22), 1.2, true)
			draw_arc(hint_c, 34.0 - 3.0, -PI * 0.80, -PI * 0.20, 16, Color(1.0, 1.0, 1.0, 0.20), 1.5, true)
			draw_circle(hint_c, 11.0, Color(0.75, 0.97, 1.0, 0.16))
			draw_arc(hint_c, 11.0, 0.0, TAU, 20, Color(0.88, 0.99, 1.0, 0.28), 1.0, true)

		# 2. Style A 右下角通透玻璃发光 脉冲 / 新星 按钮
		var ready := pulse_ready_ratio >= 0.999
		var r := GameConfig.PULSE_BTN_DIAMETER * 0.5
		var scale_btn := 1.0 - _pulse_pressed_anim * 0.10
		var draw_r := r * scale_btn

		# Soft drop shadow + breathing halo when ready
		draw_circle(pulse_center + Vector2(0.0, 4.0), draw_r + 1.0, Color(0.02, 0.11, 0.18, 0.28))
		if ready:
			var halo_r := draw_r + 6.5 + sin(_anim_t * 5.2) * 2.8
			draw_circle(pulse_center, halo_r, Color(pulse_accent.r, pulse_accent.g, pulse_accent.b, 0.18))

		# Frosted translucent glass disc
		var fill_col := Color(pulse_accent.r, pulse_accent.g, pulse_accent.b, 0.44) if ready else Color(0.08, 0.22, 0.30, 0.34)
		draw_circle(pulse_center, draw_r, fill_col)
		# Soft inner glow core
		if ready:
			draw_circle(pulse_center, draw_r * 0.68, Color(lerpf(pulse_accent.r, 1.0, 0.35), lerpf(pulse_accent.g, 1.0, 0.35), lerpf(pulse_accent.b, 1.0, 0.35), 0.22))
		# Thin luminous glass rim border
		var rim_col := Color(lerpf(pulse_accent.r, 1.0, 0.65), lerpf(pulse_accent.g, 1.0, 0.65), lerpf(pulse_accent.b, 1.0, 0.65), 0.82) if ready else Color(0.70, 0.90, 0.96, 0.38)
		draw_arc(pulse_center, draw_r, 0.0, TAU, 44, rim_col, 1.8, true)
		# Upper inner highlight arc (glass dome sheen)
		draw_arc(pulse_center, draw_r - 4.0, -PI * 0.84, -PI * 0.16, 26, Color(1.0, 1.0, 1.0, 0.56 if ready else 0.28), 2.4, true)

		# Smooth golden/cyan cooldown progress ring
		var arc_col := ArtPalette.GLASS_GOLD_BORDER if ready else Color(ArtPalette.QUANTUM_PRIMARY.r, ArtPalette.QUANTUM_PRIMARY.g, ArtPalette.QUANTUM_PRIMARY.b, 0.88)
		var track_ring := Color(0.72, 0.94, 1.0, 0.16)
		draw_arc(pulse_center, r + 4.5, 0.0, TAU, 48, track_ring, 2.8, true)
		if pulse_ready_ratio > 0.005:
			draw_arc(pulse_center, r + 4.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(pulse_ready_ratio, 0.0, 1.0), 48, arc_col, 3.0, true)

		var font := UITheme.get_bold_font()
		if ready:
			SupercellDraw.draw_outlined_text(self, font, pulse_center + Vector2(0.0, 5.0), pulse_label, 14, Color("#F8FEFF"), Color(0.03, 0.14, 0.22, 0.65), 2)
		else:
			var cd_txt := "%.1fs" % maxf(0.1, pulse_cd)
			SupercellDraw.draw_outlined_text(self, font, pulse_center + Vector2(0.0, 5.0), cd_txt, 13, Color(0.84, 0.95, 0.99, 0.90), Color(0.03, 0.14, 0.22, 0.60), 2)


# ==============================================================================
# HUDController 主体节点与缓存控件引用
# ==============================================================================

var _root: Control
var _safe_top: float = GameConfig.SAFE_TOP
var _safe_bottom: float = GameConfig.SAFE_BOTTOM

# Pre-allocated Style A glass StyleBoxFlat cache (zero per-frame allocations)
var _sb_glass_pill_main: StyleBoxFlat
var _sb_glass_pill_buddy: StyleBoxFlat
var _sb_glass_pill_score: StyleBoxFlat
var _sb_glass_pill_status: StyleBoxFlat
var _sb_glass_pill_gold: StyleBoxFlat
var _sb_glass_tab_normal: StyleBoxFlat
var _sb_glass_tab_hover: StyleBoxFlat
var _sb_glass_tab_gold: StyleBoxFlat
var _sb_glass_tab_gold_hover: StyleBoxFlat
var _sb_glass_drawer: StyleBoxFlat
var _quest_row_normal_sb: StyleBoxFlat
var _quest_row_done_sb: StyleBoxFlat

# 1. Title Overlay
var _title_panel: Control
var _title_play_btn: Button
var _title_codex_btn: Button
var _title_mute_btn: Button
var _title_stats_lbl: Label

# 2. Gameplay HUD (Style A Single Frosted-Glass Top Bar + Buddy Pill + Slim Status Pill)
var _hud_layer: Control
var _stage_pill_lbl: Label
var _goal_bar: _ProgressBarCanvas
var _score_pill: PanelContainer
var _score_lbl: Label
var _hp_bar: _ProgressBarCanvas
var _status_pill: PanelContainer
var _affinity_lbl: Label
var _diet_dot: _DietDotCanvas
var _diet_lbl: Label
var _sub_hint_lbl: Label
var _starport_banner: PanelContainer
var _starport_banner_lbl: Label
var _hud_mute_btn: Button
var _hud_pause_btn: Button
var _thumb_ctrl: _ThumbControl

# 2B. Stage 1 Ocean V2.1 Compact HUD Controls (100% 预分配，零每帧分配)
var _buddy_pill: PanelContainer
var _buddy_dots: _BuddyDotsCanvas
var _ocean_pack_lbl: Label
var _ocean_tier_lbl: Label
var _ocean_boss_box: Control
var _ocean_boss_bar: _ProgressBarCanvas

# Right-Edge Collapsible Quest Tab & Drawer (collapsed by default)
var _quest_drawer_open: bool = false
var _quest_tab_btn: Button
var _quest_quick_confirm_btn: Button
var _quest_panel: PanelContainer
var _quest_close_btn: Button
var _quest_rows: Array[Dictionary] = []
var _quest_row_is_done: Array[bool] = []
var _quest_tab_is_gold: bool = false
var _completed_quest_id: String = ""

var _ocean_action_box: VBoxContainer
var _btn_kin_comm: Button
var _btn_repro: Button
var _btn_landfall: Button
var _skill_row: HBoxContainer
var _skill_slots: Array[Dictionary] = []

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

# 5. Modals (Evolution Picker / Mutation Picker / Codex / Pause / Victory-Defeat)
var _evo_modal: ColorRect
var _evo_title_lbl: Label
var _evo_subtitle_lbl: Label
var _evo_cards_holder: Control

var _mutation_modal: ColorRect
var _mut_current_lbl: Label
var _mut_icon_canvas: _PreviewCanvas
var _mut_name_lbl: Label
var _mut_tag_lbl: Label
var _mut_desc_lbl: Label
var _mut_inherit_btn: Button
var _mut_offspring_btn: Button

var _codex_modal: ColorRect
var _codex_grid: GridContainer
var _codex_footer_lbl: Label
var _codex_sub_grid: GridContainer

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
			_stage_banner.modulate.a = clampf(_banner_timer / 0.45, 0.0, 1.0) * 0.90
		else:
			_stage_banner.modulate.a = 0.90

	if _starport_banner != null and _starport_banner.visible:
		var pulse := 0.76 + 0.24 * sin(Time.get_ticks_msec() * 0.008)
		_starport_banner.modulate.a = pulse

	if _btn_landfall != null and _btn_landfall.visible:
		var lp := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.009)
		_btn_landfall.modulate = Color(1.0, lp + 0.10, lp, 1.0)

	if _quest_tab_is_gold and _quest_tab_btn != null and _quest_tab_btn.visible:
		var gp := 0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.007)
		_quest_tab_btn.modulate = Color(1.0, gp + 0.08, gp, 1.0)
	elif _quest_tab_btn != null and _quest_tab_btn.modulate != Color.WHITE:
		_quest_tab_btn.modulate = Color.WHITE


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
# 公共 HUD 接口（100% 对齐 PRD 6.4 & V2.1）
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


func is_codex_open() -> bool:
	return _codex_modal != null and _codex_modal.visible


func hide_codex() -> void:
	if _codex_modal != null:
		_codex_modal.visible = false


func show_title(save_data: Dictionary) -> void:
	_hide_all_modals()
	_hud_layer.visible = false
	_stage_banner.visible = false
	_quest_drawer_open = false
	_title_panel.visible = true
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()

	var forms: Array = save_data.get("unlocked_forms", [])
	var subs: Array = save_data.get("unlocked_subspecies", [])
	var high_score := int(save_data.get("high_score", 0))
	var best_stars := int(save_data.get("best_stars", 0))
	_title_codex_btn.text = "进化图鉴 (%d/4)" % forms.size()
	_title_stats_lbl.text = "最高分 %d • 最佳 %d★ • 亚种 %d/8" % [high_score, best_stars, subs.size()]
	update_mute_state(bool(save_data.get("muted", _is_muted)))


func show_hud() -> void:
	_title_panel.visible = false
	_hide_all_modals()
	_quest_drawer_open = false
	_hud_layer.visible = true
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = true


func update_hud(snapshot: Dictionary) -> void:
	_last_snapshot = snapshot
	if _hud_layer == null:
		return

	var stage := int(snapshot.get("stage", 1))
	var is_stage1 := (stage == GameConfig.STAGE_TIDEPOOL)
	var phase := String(snapshot.get("phase", "playing"))
	var active := (phase == "playing")
	var boss_active := is_stage1 and bool(snapshot.get("ocean_boss_active", false))

	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = active and not _any_modal_visible()
		_thumb_ctrl.current_stage = stage
		_thumb_ctrl.safe_top_y = _safe_top + (96.0 if boss_active else 72.0)
		_thumb_ctrl.pulse_ready_ratio = float(snapshot.get("pulse_ready_ratio", 1.0))
		_thumb_ctrl.pulse_cd = float(snapshot.get("pulse_cd", 0.0))
		_thumb_ctrl.pulse_accent = ArtPalette.get_affinity_color(String(snapshot.get("dominant_affinity", "quantum")))
		_thumb_ctrl.pulse_label = _resolve_pulse_label(stage, snapshot)

	_stage_pill_lbl.text = _get_stage_badge_text(stage)
	_goal_bar.set_values(
		float(snapshot.get("goal_ratio", 0.0)),
		snapshot.get("goal_color", ArtPalette.S1_NUTRIENT_GREEN) as Color,
		String(snapshot.get("goal_label", "基因 0/320"))
	)
	_score_pill.visible = not is_stage1
	_score_lbl.text = "分 %d" % int(snapshot.get("score", 0))

	var hp_r := float(snapshot.get("hp_ratio", 1.0))
	var hp_col := ArtPalette.TITAN_PRIMARY if hp_r > 0.45 else (ArtPalette.GOLD if hp_r > 0.22 else ArtPalette.DANGER)
	var hp_lbl := String(snapshot.get("hp_label", "生命 100/100"))
	# Compact label inside main glass pill bar
	if hp_lbl.begins_with("生命 "):
		hp_lbl = hp_lbl.substr(3)
	elif hp_lbl.begins_with("星球 "):
		hp_lbl = "星" + hp_lbl.substr(3)
	_hp_bar.set_values(hp_r, hp_col, hp_lbl)

	if is_stage1:
		_affinity_lbl.visible = false
		_diet_dot.visible = true
		_diet_lbl.visible = true
		_ocean_tier_lbl.visible = true
		var metab := String(snapshot.get("metabolism", ""))
		var diet_info := _get_diet_info(metab)
		_diet_lbl.text = String(diet_info[0])
		_diet_lbl.add_theme_color_override("font_color", diet_info[1] as Color)
		_diet_dot.set_color(diet_info[1] as Color)
		_sub_hint_lbl.text = _build_stage1_status_hint(snapshot)
	else:
		_affinity_lbl.visible = true
		_diet_dot.visible = false
		_diet_lbl.visible = false
		_ocean_tier_lbl.visible = false
		var aff: Dictionary = snapshot.get("affinity", {})
		_affinity_lbl.text = "掠%d 韧%d 灵%d" % [int(aff.get("apex", 0)), int(aff.get("titan", 0)), int(aff.get("quantum", 0))]
		_sub_hint_lbl.text = String(snapshot.get("sub_hint", ""))

	var show_sp_hint := bool(snapshot.get("starport_hint", false)) and stage == GameConfig.STAGE_PLANET and active
	_starport_banner.visible = show_sp_hint

	_update_stage1_ocean_hud(snapshot, is_stage1, active)
	_update_stage3_quick_build(snapshot, stage == GameConfig.STAGE_PLANET and active)


func show_stage_banner(stage: int, title: String, objective: String) -> void:
	_stage_banner_title.text = title
	_stage_banner_obj.text = objective
	_stage_banner_title.add_theme_color_override("font_color", ArtPalette.GOLD if stage >= 3 else Color("#F8FEFF"))
	_stage_banner.visible = true
	_stage_banner.modulate.a = 0.90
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
	var is_s1_lab := pick_id in ["s1_metabolism", "s1_organ_1", "s1_organ_2", "s1_organ_3"]
	if is_ultimate:
		_evo_title_lbl.text = "终极宇宙飞升！四选一"
		_evo_subtitle_lbl.text = "选择终极飞升形态（标志形态 +15%）"
		_build_ultimate_grid(choices, signature_form, player_traits)
	elif is_s1_lab:
		match pick_id:
			"s1_metabolism":
				_evo_title_lbl.text = "培育皿 • 早期代谢演化"
				_evo_subtitle_lbl.text = "点选路线实时预览，确认后立即进化"
			_:
				_evo_title_lbl.text = "培育皿 • 海洋器官装配"
				_evo_subtitle_lbl.text = "点选器官实时长在生物体上，预览四维加成"
		_build_stage1_petri_lab(pick_id, choices, player_traits)
	else:
		match pick_id:
			"s1_end":
				_evo_title_lbl.text = "登岸蜕变！选择陆地形态"
				_evo_subtitle_lbl.text = "挥别深海，迈向陆地部落纪元"
			"s2_mid":
				_evo_title_lbl.text = "部落战斗演化"
				_evo_subtitle_lbl.text = "选择 1 项陆地战斗特质强化部落"
			"s2_end":
				_evo_title_lbl.text = "星球文明觉醒"
				_evo_subtitle_lbl.text = "选择 1 项文明核心设施迈入太空"
			_:
				_evo_title_lbl.text = "基因进化选择"
				_evo_subtitle_lbl.text = "选择 1 项特质进化你的生物"
		_build_trait_stack(choices)

	_evo_modal.visible = true


func hide_evolution_picker() -> void:
	_evo_modal.visible = false
	if _thumb_ctrl != null and _hud_layer.visible and not _any_modal_visible():
		_thumb_ctrl.active_gameplay = true


func show_mutation_picker(
	mutation_def: Dictionary,
	current_subspecies_name: String,
	_player_traits: Dictionary = {}
) -> void:
	if _thumb_ctrl != null:
		_thumb_ctrl.active_gameplay = false
		_thumb_ctrl.reset_input()

	var sub_id := String(mutation_def.get("id", ""))
	var sub_name := String(mutation_def.get("name", "未知亚种"))
	var sub_tag := String(mutation_def.get("tag", "基因突变"))
	var sub_desc := String(mutation_def.get("desc", ""))
	var sub_col := ArtPalette.get_subspecies_color(sub_id)

	_mut_current_lbl.text = "当前主体：%s" % (current_subspecies_name if not current_subspecies_name.is_empty() else "原生海洋体")
	_mut_icon_canvas.trait_id = sub_id
	_mut_icon_canvas.queue_redraw()
	_mut_name_lbl.text = sub_name
	_mut_name_lbl.add_theme_color_override("font_color", sub_col)
	_mut_tag_lbl.text = sub_tag
	_mut_desc_lbl.text = sub_desc
	_mutation_modal.visible = true


func hide_mutation_picker() -> void:
	if _mutation_modal != null:
		_mutation_modal.visible = false
	if _thumb_ctrl != null and _hud_layer.visible and not _any_modal_visible():
		_thumb_ctrl.active_gameplay = true


func show_codex(save_data: Dictionary) -> void:
	for child in _codex_grid.get_children():
		child.queue_free()
	for child in _codex_sub_grid.get_children():
		child.queue_free()

	var unlocked_forms: Array = save_data.get("unlocked_forms", [])
	var unlocked_traits: Array = save_data.get("unlocked_traits", [])
	var unlocked_subs: Array = save_data.get("unlocked_subspecies", [])
	var runs := int(save_data.get("runs_completed", 0))
	var high_score := int(save_data.get("high_score", 0))

	for fid in GameConfig.ULTIMATE_FORMS:
		var fdef := GameConfig.get_form_def(fid)
		var unlocked := unlocked_forms.has(fid)
		var aff := String(fdef.get("affinity", ""))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(158.0, 154.0)
		var accent := ArtPalette.get_affinity_color(aff) if unlocked else Color(0.55, 0.72, 0.80, 0.30)
		var border := Color(accent.r, accent.g, accent.b, 0.72 if unlocked else 0.32)
		var tint := Color(0.06, 0.22, 0.32).lerp(accent, 0.14 if unlocked else 0.0)
		card.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(tint, border, 16, 0.72 if unlocked else 0.48))

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 3)
		card.add_child(vbox)

		var preview := _PreviewCanvas.new()
		preview.custom_minimum_size = Vector2(124.0, 84.0)
		preview.mode = "organism"
		preview.stage = GameConfig.STAGE_COSMOS
		preview.form_id = fid
		preview.traits = {"ascension": fid}
		preview.locked = not unlocked
		preview.scale_factor = 0.80
		vbox.add_child(preview)

		var name_lbl := Label.new()
		name_lbl.text = String(fdef.get("name", fid)) if unlocked else "未解锁形态"
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(name_lbl, 12, ArtPalette.GOLD if unlocked else ArtPalette.UI_SUBTEXT, 2)
		vbox.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = _affinity_cn(String(fdef.get("affinity", "hybrid"))) if unlocked else "通关飞升解锁"
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(sub_lbl, 10, accent if unlocked else Color(0.68, 0.82, 0.88, 0.65), 2)
		vbox.add_child(sub_lbl)

		_codex_grid.add_child(card)

	# 8 大深海亚种收集玻璃芯片列表
	for sid in GameConfig.ALL_SUBSPECIES_IDS:
		var sdef := GameConfig.get_subspecies_def(sid)
		var sub_unlocked := unlocked_subs.has(sid)
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(78.0, 28.0)
		var border_c := ArtPalette.get_subspecies_color(sid) if sub_unlocked else Color(0.55, 0.72, 0.80, 0.28)
		var chip_border := Color(border_c.r, border_c.g, border_c.b, 0.72 if sub_unlocked else 0.30)
		var chip_sb := UITheme.make_glass_pill_style(chip_border, 0.44 if sub_unlocked else 0.22, 10)
		chip_sb.content_margin_left = 6.0
		chip_sb.content_margin_right = 6.0
		chip_sb.content_margin_top = 3.0
		chip_sb.content_margin_bottom = 3.0
		chip.add_theme_stylebox_override("panel", chip_sb)
		var lbl := Label.new()
		var short_name := String(sdef.get("name", sid)).replace("亚种", "")
		lbl.text = short_name if sub_unlocked else "???"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UITheme.style_label(lbl, 10, border_c if sub_unlocked else Color(0.68, 0.82, 0.88, 0.60), 2)
		chip.add_child(lbl)
		_codex_sub_grid.add_child(chip)

	_codex_footer_lbl.text = "通关 %d 次 • 基因 %d/%d • 海洋亚种 %d/8 • 最高分 %d" % [
		runs, unlocked_traits.size(), GameConfig.ALL_TRAIT_IDS.size(), unlocked_subs.size(), high_score
	]
	_codex_modal.visible = true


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
		_end_title_lbl.text = "飞升胜利！"
		UITheme.style_label(_end_title_lbl, 26, ArtPalette.GOLD, 5)
		_end_subtitle_lbl.text = "%s 统御星海！" % String(fdef.get("name", "终极形态"))
		_end_stars_canvas.visible = true
		_end_stars_canvas.stars_earned = stars
		_end_stars_canvas.queue_redraw()
		_end_form_canvas.visible = true
		_end_form_canvas.stage = GameConfig.STAGE_COSMOS
		_end_form_canvas.form_id = form_id if not form_id.is_empty() else "star_dragon"
		_end_form_canvas.traits = {"ascension": _end_form_canvas.form_id}
		_end_form_canvas.locked = false
		_end_new_badge.visible = newly_unlocked
		_end_stats_lbl.text = "最终得分 %d • 用时 %02d:%02d\n异星核心 %d/4" % [score_val, mins, secs, cores]
		_end_primary_btn.text = "再玩一局"
		_end_secondary_btn.visible = false
	else:
		_end_title_lbl.text = "进化受挫"
		UITheme.style_label(_end_title_lbl, 26, ArtPalette.DANGER, 5)
		var reason := String(summary.get("defeat_reason", ""))
		_end_subtitle_lbl.text = reason if not reason.is_empty() else "生命值耗尽，演化中断"
		_end_stars_canvas.visible = false
		_end_form_canvas.visible = false
		_end_new_badge.visible = false
		_end_stats_lbl.text = "抵达阶段 %d/4\n得分 %d • 用时 %02d:%02d" % [stage_reached, score_val, mins, secs]
		_end_primary_btn.text = "重开本阶段"
		_end_secondary_btn.visible = true
		_end_secondary_btn.text = "再玩一局"

	_end_modal.visible = true


func update_mute_state(muted: bool) -> void:
	_is_muted = muted
	if _title_mute_btn != null:
		_title_mute_btn.text = "静音" if muted else "音效"
	if _hud_mute_btn != null:
		_hud_mute_btn.text = "×" if muted else "♫"
	if _pause_mute_btn != null:
		_pause_mute_btn.text = "音效：关" if muted else "音效：开"


# ==============================================================================
# 内部热路径状态刷新（严格零分配）
# ==============================================================================

func _get_stage_badge_text(stage: int) -> String:
	match stage:
		1:
			return "S1"
		2:
			return "S2"
		3:
			return "S3"
		4:
			return "S4"
		_:
			return "S1"


func _get_diet_info(metabolism: String) -> Array:
	match metabolism:
		"autotroph":
			return ["草食", ArtPalette.DIET_HERB]
		"heterotroph":
			return ["肉食", ArtPalette.DIET_CARN]
		_:
			return ["杂食", ArtPalette.DIET_OMNI]


func _apply_quest_tab_style(highlighted: bool) -> void:
	if _quest_tab_btn == null or _quest_tab_is_gold == highlighted:
		return
	_quest_tab_is_gold = highlighted
	if highlighted:
		_quest_tab_btn.add_theme_stylebox_override("normal", _sb_glass_tab_gold)
		_quest_tab_btn.add_theme_stylebox_override("hover", _sb_glass_tab_gold_hover)
		_quest_tab_btn.add_theme_stylebox_override("pressed", _sb_glass_tab_gold_hover)
		_quest_tab_btn.add_theme_color_override("font_color", ArtPalette.GOLD)
	else:
		_quest_tab_btn.add_theme_stylebox_override("normal", _sb_glass_tab_normal)
		_quest_tab_btn.add_theme_stylebox_override("hover", _sb_glass_tab_hover)
		_quest_tab_btn.add_theme_stylebox_override("pressed", _sb_glass_tab_hover)
		_quest_tab_btn.add_theme_color_override("font_color", Color("#E8FBFF"))


func _resolve_pulse_label(stage: int, snapshot: Dictionary) -> String:
	if stage == GameConfig.STAGE_COSMOS:
		return "新星"
	if stage == GameConfig.STAGE_TRIBE:
		var t_map: Variant = snapshot.get("traits", {})
		var body_t := String(snapshot.get("body_trait", ""))
		if body_t.is_empty() and t_map is Dictionary:
			body_t = String((t_map as Dictionary).get("body", ""))
		if body_t == "spike_fangs":
			return "咬波"
		if body_t == "shell_carapace":
			return "震甲"
		if body_t == "ion_flagella":
			return "电弧"
	var snap_lbl := String(snapshot.get("pulse_label", ""))
	if not snap_lbl.is_empty() and snap_lbl != "PULSE" and snap_lbl != "NOVA":
		return snap_lbl
	return "脉冲"


func _build_stage1_status_hint(snapshot: Dictionary) -> String:
	if bool(snapshot.get("in_kelp_stealth", false)):
		return "海藻隐蔽"
	if bool(snapshot.get("in_sunbeam", false)):
		var metab := String(snapshot.get("metabolism", ""))
		if metab == "mixotroph":
			return "光能 %d%%" % int(round(float(snapshot.get("bio_energy", 0.0))))
		return "阳光光合"
	var ev_lbl := String(snapshot.get("ocean_event_label", ""))
	if not ev_lbl.is_empty():
		return ev_lbl
	var bio_e := float(snapshot.get("bio_energy", 0.0))
	if String(snapshot.get("metabolism", "")) == "mixotroph" and bio_e >= 1.0:
		return "光能 %d%%" % int(round(bio_e))
	var repro_e := float(snapshot.get("repro_energy", 0.0))
	if repro_e >= 1.0:
		return "繁衍 %d%%" % mini(100, int(round(repro_e)))
	return "探索中"


func _update_stage1_ocean_hud(snapshot: Dictionary, is_stage1: bool, active: bool) -> void:
	_buddy_pill.visible = is_stage1
	if not is_stage1:
		_ocean_boss_box.visible = false
		_quest_tab_btn.visible = false
		_quest_quick_confirm_btn.visible = false
		_quest_panel.visible = false
		_ocean_action_box.visible = false
		if _skill_row != null:
			_skill_row.visible = false
		if _thumb_ctrl != null:
			_thumb_ctrl.excluded_rects.clear()
		return

	# 1. 体型阶梯 + 亚种标签（显示在次级细条内）+ 顶部 Buddy 玻璃胶囊
	var tier_name := String(snapshot.get("ocean_tier_name", "原始细菌"))
	var sub_name := String(snapshot.get("subspecies_name", "")).replace("亚种", "")
	if not sub_name.is_empty():
		_ocean_tier_lbl.text = "%s • %s" % [tier_name, sub_name]
	else:
		_ocean_tier_lbl.text = tier_name

	var b_cnt := int(snapshot.get("buddies_count", 0))
	var b_max := int(snapshot.get("buddies_max", 3))
	_buddy_dots.set_count(b_cnt, b_max)
	_ocean_pack_lbl.text = "好朋友 %d/%d" % [b_cnt, b_max]

	# 2. 深渊利维坦 Boss 纤细玻璃血条与护盾提示
	var boss_active := bool(snapshot.get("ocean_boss_active", false))
	_ocean_boss_box.visible = boss_active
	if boss_active:
		var boss_hp_r := float(snapshot.get("ocean_boss_hp_ratio", 1.0))
		var shield := float(snapshot.get("ocean_boss_shield", 0.65))
		if shield <= 0.005:
			_ocean_boss_bar.set_values(boss_hp_r, ArtPalette.GOLD, "护盾已破！合围击杀！")
		else:
			var pct := int(round(shield * 100.0))
			_ocean_boss_bar.set_values(boss_hp_r, ArtPalette.S1_LEVIATHAN_CRIMSON, "深渊利维坦 • 护盾 %d%%" % pct)

	# 3. 右侧折叠任务签条与抽屉（默认收起，最多 3 项预建行，零每帧分配）
	var raw_quests: Variant = snapshot.get("active_quests", [])
	var shown_count := 0
	var completed_count := 0
	_completed_quest_id = ""
	if raw_quests is Array:
		for q_item in (raw_quests as Array):
			if shown_count >= _quest_rows.size():
				break
			if not (q_item is Dictionary):
				continue
			var q: Dictionary = q_item
			var st := String(q.get("status", "active"))
			if st == "claimed":
				continue
			var row: Dictionary = _quest_rows[shown_count]
			var qid := String(q.get("id", ""))
			row["quest_id"] = qid
			var row_panel: PanelContainer = row["panel"]
			var row_lbl: Label = row["title_lbl"]
			var row_btn: Button = row["confirm_btn"]

			var q_title := String(q.get("title", "同类委托"))
			var prog := int(floor(float(q.get("progress", 0.0))))
			var targ := maxi(1, int(ceil(float(q.get("target", 1.0)))))
			var is_done := (st == "completed")
			if is_done:
				completed_count += 1
				if _completed_quest_id.is_empty():
					_completed_quest_id = qid

			row_panel.visible = true
			row_lbl.text = "%s %d/%d" % [q_title, mini(prog, targ), targ]
			row_lbl.modulate = ArtPalette.GOLD if is_done else Color("#F0FCFF")
			if shown_count < _quest_row_is_done.size() and _quest_row_is_done[shown_count] != is_done:
				_quest_row_is_done[shown_count] = is_done
				row_panel.add_theme_stylebox_override("panel", _quest_row_done_sb if is_done else _quest_row_normal_sb)
			row_btn.visible = is_done
			row_btn.disabled = not (is_done and active)
			shown_count += 1

	for i in range(shown_count, _quest_rows.size()):
		var row: Dictionary = _quest_rows[i]
		row["quest_id"] = ""
		(row["panel"] as PanelContainer).visible = false

	var has_completed := completed_count > 0
	var tab_y := _safe_top + (100.0 if boss_active else 92.0)

	# 抽屉打开时隐藏签条与快捷按钮；收起时显示签条（有完成任务时金光高亮并显示快捷确认条）
	_quest_tab_btn.visible = active and not _quest_drawer_open
	if _quest_tab_btn.visible:
		_quest_tab_btn.position.y = tab_y
		_apply_quest_tab_style(has_completed)
		if has_completed:
			_quest_tab_btn.text = "✓ 确认"
		elif shown_count > 0:
			_quest_tab_btn.text = "任务 %d/%d" % [completed_count, shown_count]
		else:
			_quest_tab_btn.text = "任务"

	_quest_quick_confirm_btn.visible = active and not _quest_drawer_open and has_completed
	if _quest_quick_confirm_btn.visible:
		_quest_quick_confirm_btn.position.y = tab_y + 36.0

	_quest_panel.visible = active and _quest_drawer_open
	if _quest_panel.visible:
		_quest_panel.position.y = tab_y

	# 4. 右侧海洋情境按钮（声呐通信 / 繁衍突变 / 登岸进化）
	var show_comm := active and bool(snapshot.get("nearby_kin_available", false))
	var show_repro := active and bool(snapshot.get("repro_ready", false))
	var show_land := active and bool(snapshot.get("landfall_ready", false))
	_btn_kin_comm.visible = show_comm
	_btn_repro.visible = show_repro
	_btn_landfall.visible = show_land
	_ocean_action_box.visible = show_comm or show_repro or show_land

	# 4B. Stage 1 V3.0 主动技能快捷圆槽（毒云 / 电击 / 喷射）
	var raw_skills: Variant = snapshot.get("active_skills", [])
	var skill_count := 0
	if _skill_row != null and raw_skills is Array:
		for s_item in (raw_skills as Array):
			if skill_count >= _skill_slots.size():
				break
			if not (s_item is Dictionary):
				continue
			var sd: Dictionary = s_item
			var sid := String(sd.get("id", ""))
			var sname := String(sd.get("name", sid))
			var cd := float(sd.get("cd", 0.0))
			var slot: Dictionary = _skill_slots[skill_count]
			slot["skill_id"] = sid
			var sbtn: Button = slot["btn"]
			var ready := (cd <= 0.01)
			sbtn.visible = active
			sbtn.disabled = not (active and ready)
			sbtn.text = sname if ready else "%.1f" % cd
			skill_count += 1
		for i in range(skill_count, _skill_slots.size()):
			var slot: Dictionary = _skill_slots[i]
			slot["skill_id"] = ""
			(slot["btn"] as Button).visible = false
		_skill_row.visible = active and skill_count > 0

	# 5. 更新摇杆排除热区，确保点击签条/抽屉/快捷确认/操作按钮/技能圆槽绝不误触摇杆
	if _thumb_ctrl != null:
		_thumb_ctrl.excluded_rects.clear()
		if _quest_tab_btn.visible:
			_thumb_ctrl.excluded_rects.append(_quest_tab_btn.get_global_rect())
		if _quest_quick_confirm_btn.visible:
			_thumb_ctrl.excluded_rects.append(_quest_quick_confirm_btn.get_global_rect())
		if _quest_panel.visible:
			_thumb_ctrl.excluded_rects.append(_quest_panel.get_global_rect())
		if _ocean_action_box.visible:
			if _btn_kin_comm.visible:
				_thumb_ctrl.excluded_rects.append(_btn_kin_comm.get_global_rect())
			if _btn_repro.visible:
				_thumb_ctrl.excluded_rects.append(_btn_repro.get_global_rect())
			if _btn_landfall.visible:
				_thumb_ctrl.excluded_rects.append(_btn_landfall.get_global_rect())
		if _skill_row != null and _skill_row.visible:
			for i in range(skill_count):
				var sbtn: Button = _skill_slots[i]["btn"]
				if sbtn.visible:
					_thumb_ctrl.excluded_rects.append(sbtn.get_global_rect())


func _affinity_cn(aff: String) -> String:
	match aff.to_lower():
		"apex":
			return "掠食亲和"
		"titan":
			return "泰坦亲和"
		"quantum":
			return "灵能亲和"
		_:
			return "均衡亲和"


# ==============================================================================
# 内部 UI 构建（严格 390x844 安全区布局）
# ==============================================================================

func _build_ui() -> void:
	# 预分配全部 Style A 毛玻璃样式盒（运行时零 StyleBoxFlat 分配）
	_sb_glass_pill_main = UITheme.make_glass_pill_style(ArtPalette.GLASS_BORDER, 0.36, 19)
	_sb_glass_pill_main.content_margin_left = 8.0
	_sb_glass_pill_main.content_margin_right = 6.0
	_sb_glass_pill_main.content_margin_top = 4.0
	_sb_glass_pill_main.content_margin_bottom = 4.0

	_sb_glass_pill_buddy = UITheme.make_glass_pill_style(Color(0.54, 0.96, 1.0, 0.56), 0.34, 19)
	_sb_glass_pill_buddy.content_margin_left = 8.0
	_sb_glass_pill_buddy.content_margin_right = 8.0
	_sb_glass_pill_buddy.content_margin_top = 3.0
	_sb_glass_pill_buddy.content_margin_bottom = 3.0

	_sb_glass_pill_score = UITheme.make_glass_pill_style(ArtPalette.GLASS_GOLD_BORDER, 0.32, 19)
	_sb_glass_pill_score.content_margin_left = 10.0
	_sb_glass_pill_score.content_margin_right = 10.0
	_sb_glass_pill_score.content_margin_top = 4.0
	_sb_glass_pill_score.content_margin_bottom = 4.0

	_sb_glass_pill_status = UITheme.make_glass_pill_style(Color(0.72, 0.96, 1.0, 0.34), 0.28, 12)
	_sb_glass_pill_status.content_margin_left = 10.0
	_sb_glass_pill_status.content_margin_right = 10.0
	_sb_glass_pill_status.content_margin_top = 2.0
	_sb_glass_pill_status.content_margin_bottom = 2.0

	_sb_glass_pill_gold = UITheme.make_glass_pill_style(ArtPalette.GLASS_GOLD_BORDER, 0.42, 14)
	_sb_glass_pill_gold.content_margin_left = 12.0
	_sb_glass_pill_gold.content_margin_right = 12.0
	_sb_glass_pill_gold.content_margin_top = 4.0
	_sb_glass_pill_gold.content_margin_bottom = 4.0

	_sb_glass_tab_normal = UITheme.make_glass_tab_style(false)
	_sb_glass_tab_hover = UITheme.make_glass_tab_style(false)
	_sb_glass_tab_hover.bg_color = Color(0.12, 0.34, 0.46, 0.68)

	_sb_glass_tab_gold = UITheme.make_glass_tab_style(true)
	_sb_glass_tab_gold_hover = UITheme.make_glass_tab_style(true)
	_sb_glass_tab_gold_hover.bg_color = Color(0.42, 0.32, 0.10, 0.78)

	_sb_glass_drawer = UITheme.make_glass_panel_style(Color("#0A2A3B"), ArtPalette.GLASS_BORDER, 16, 0.80)
	_sb_glass_drawer.border_width_right = 0
	_sb_glass_drawer.corner_radius_top_right = 0
	_sb_glass_drawer.corner_radius_bottom_right = 0
	_sb_glass_drawer.content_margin_left = 10.0
	_sb_glass_drawer.content_margin_right = 10.0
	_sb_glass_drawer.content_margin_top = 8.0
	_sb_glass_drawer.content_margin_bottom = 8.0

	_quest_row_normal_sb = UITheme.make_glass_panel_style(Color("#0D3347"), Color(0.58, 0.94, 1.0, 0.36), 11, 0.56)
	_quest_row_normal_sb.content_margin_left = 8.0
	_quest_row_normal_sb.content_margin_right = 8.0
	_quest_row_normal_sb.content_margin_top = 5.0
	_quest_row_normal_sb.content_margin_bottom = 5.0

	_quest_row_done_sb = UITheme.make_glass_panel_style(Color("#3C2E0C"), ArtPalette.GLASS_GOLD_BORDER, 11, 0.72)
	_quest_row_done_sb.content_margin_left = 8.0
	_quest_row_done_sb.content_margin_right = 8.0
	_quest_row_done_sb.content_margin_top = 5.0
	_quest_row_done_sb.content_margin_bottom = 5.0

	_root = Control.new()
	_root.name = "UIRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_hud_layer()
	_build_stage_banner()
	_build_title_overlay()
	_build_evolution_modal()
	_build_mutation_modal()
	_build_codex_modal()
	_build_pause_modal()
	_build_end_modal()


func _build_title_overlay() -> void:
	_title_panel = Control.new()
	_title_panel.name = "TitleOverlay"
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_title_panel)

	# 顶部右上角通透玻璃静音键
	_title_mute_btn = Button.new()
	_title_mute_btn.text = "音效"
	_title_mute_btn.position = Vector2(314.0, _safe_top + 6.0)
	_title_mute_btn.size = Vector2(64.0, 36.0)
	UITheme.style_glass_button(_title_mute_btn, ArtPalette.BTN_CYAN, 13, 18)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	_title_panel.add_child(_title_mute_btn)

	# 顶部主标题卡片区（清爽通透水光排版）
	var title_box := VBoxContainer.new()
	title_box.position = Vector2(18.0, _safe_top + 52.0)
	title_box.size = Vector2(354.0, 118.0)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 6)
	_title_panel.add_child(title_box)

	var crest_lbl := Label.new()
	crest_lbl.text = "孢子星途"
	crest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(crest_lbl, 42, ArtPalette.GOLD, 4)
	crest_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.16, 0.24, 0.72))
	title_box.add_child(crest_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "万物飞升 • 四阶段进化史诗"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(sub_lbl, 14, ArtPalette.S1_ACCENT, 3)
	sub_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.16, 0.24, 0.65))
	title_box.add_child(sub_lbl)

	# 中下部按钮区（中间留出视野给实时动态演化生物展示！）
	var bottom_y := GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 206.0
	var cta_box := VBoxContainer.new()
	cta_box.position = Vector2(30.0, bottom_y)
	cta_box.size = Vector2(330.0, 194.0)
	cta_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_box.add_theme_constant_override("separation", 11)
	_title_panel.add_child(cta_box)

	var stats_pill := PanelContainer.new()
	stats_pill.add_theme_stylebox_override("panel", _sb_glass_pill_gold)
	_title_stats_lbl = Label.new()
	_title_stats_lbl.text = "最高分 0 • 最佳 0★ • 亚种 0/8"
	_title_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_title_stats_lbl, 11, Color("#F8FEFF"), 2)
	stats_pill.add_child(_title_stats_lbl)
	cta_box.add_child(stats_pill)

	_title_play_btn = Button.new()
	_title_play_btn.text = "开始进化"
	_title_play_btn.custom_minimum_size = Vector2(228.0, 58.0)
	_title_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_title_play_btn, ArtPalette.BTN_GREEN, 21, 29)
	_title_play_btn.pressed.connect(func() -> void: play_pressed.emit())
	cta_box.add_child(_title_play_btn)

	_title_codex_btn = Button.new()
	_title_codex_btn.text = "进化图鉴 (0/4)"
	_title_codex_btn.custom_minimum_size = Vector2(204.0, 44.0)
	_title_codex_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_title_codex_btn, ArtPalette.BTN_CYAN, 15, 22)
	_title_codex_btn.pressed.connect(func() -> void: codex_opened.emit())
	cta_box.add_child(_title_codex_btn)


func _build_hud_layer() -> void:
	_hud_layer = Control.new()
	_hud_layer.name = "GameplayHUD"
	_hud_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.visible = false
	_root.add_child(_hud_layer)

	# 浮动玻璃摇杆与右下角 脉冲 按钮绘制层
	_thumb_ctrl = _ThumbControl.new()
	_thumb_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_thumb_ctrl.safe_top_y = _safe_top + 72.0
	_thumb_ctrl.safe_bottom_y = GameConfig.VIEWPORT_SIZE.y - _safe_bottom
	_thumb_ctrl.pulse_center = Vector2(330.0, GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 68.0)
	_thumb_ctrl.pulse_tapped.connect(func() -> void: pulse_pressed.emit())
	_thumb_ctrl.world_tap.connect(func(p: Vector2) -> void: world_tapped.emit(p))
	_hud_layer.add_child(_thumb_ctrl)

	# ------------------------------------------------------------------
	# Row 1: Style A 单行毛玻璃浮岛主栏 + 右侧 Buddy / Score 胶囊（height 38px）
	# ------------------------------------------------------------------
	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(8.0, _safe_top + 4.0)
	top_bar.size = Vector2(374.0, 38.0)
	top_bar.add_theme_constant_override("separation", 6)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(top_bar)

	var main_pill := PanelContainer.new()
	main_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_pill.custom_minimum_size = Vector2(0.0, 38.0)
	main_pill.add_theme_stylebox_override("panel", _sb_glass_pill_main)
	top_bar.add_child(main_pill)

	var main_row := HBoxContainer.new()
	main_row.alignment = BoxContainer.ALIGNMENT_CENTER
	main_row.add_theme_constant_override("separation", 5)
	main_pill.add_child(main_row)

	_stage_pill_lbl = Label.new()
	_stage_pill_lbl.text = "S1"
	_stage_pill_lbl.custom_minimum_size = Vector2(20.0, 0.0)
	_stage_pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_pill_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_pill_lbl, 11, ArtPalette.GOLD, 2)
	_stage_pill_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.72))
	main_row.add_child(_stage_pill_lbl)

	_hp_bar = _ProgressBarCanvas.new()
	_hp_bar.custom_minimum_size = Vector2(62.0, 20.0)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.font_size = 9
	main_row.add_child(_hp_bar)

	_goal_bar = _ProgressBarCanvas.new()
	_goal_bar.custom_minimum_size = Vector2(102.0, 20.0)
	_goal_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_goal_bar.font_size = 9
	main_row.add_child(_goal_bar)

	_hud_mute_btn = Button.new()
	_hud_mute_btn.text = "♫"
	_hud_mute_btn.custom_minimum_size = Vector2(28.0, 28.0)
	_hud_mute_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_hud_mute_btn, ArtPalette.BTN_CYAN, 12, 14)
	_hud_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	main_row.add_child(_hud_mute_btn)

	_hud_pause_btn = Button.new()
	_hud_pause_btn.text = "||"
	_hud_pause_btn.custom_minimum_size = Vector2(28.0, 28.0)
	_hud_pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_hud_pause_btn, ArtPalette.BTN_GOLD, 11, 14)
	_hud_pause_btn.pressed.connect(func() -> void: pause_toggled.emit())
	main_row.add_child(_hud_pause_btn)

	# 右侧紧凑好朋友毛玻璃胶囊（Stage 1 专属：3 个发光圆点 + 好朋友 X/3）
	_buddy_pill = PanelContainer.new()
	_buddy_pill.custom_minimum_size = Vector2(82.0, 38.0)
	_buddy_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buddy_pill.add_theme_stylebox_override("panel", _sb_glass_pill_buddy)
	top_bar.add_child(_buddy_pill)

	var buddy_col := VBoxContainer.new()
	buddy_col.alignment = BoxContainer.ALIGNMENT_CENTER
	buddy_col.add_theme_constant_override("separation", 0)
	buddy_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buddy_pill.add_child(buddy_col)

	_buddy_dots = _BuddyDotsCanvas.new()
	_buddy_dots.custom_minimum_size = Vector2(46.0, 14.0)
	_buddy_dots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buddy_col.add_child(_buddy_dots)

	_ocean_pack_lbl = Label.new()
	_ocean_pack_lbl.text = "好朋友 0/3"
	_ocean_pack_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_ocean_pack_lbl, 9, Color("#F0FCFF"), 2)
	_ocean_pack_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.72))
	buddy_col.add_child(_ocean_pack_lbl)

	# 右侧分数毛玻璃胶囊（Stage 2~4 使用）
	_score_pill = PanelContainer.new()
	_score_pill.custom_minimum_size = Vector2(72.0, 38.0)
	_score_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score_pill.visible = false
	_score_pill.add_theme_stylebox_override("panel", _sb_glass_pill_score)
	top_bar.add_child(_score_pill)

	_score_lbl = Label.new()
	_score_lbl.text = "分 0"
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_score_lbl, 11, ArtPalette.GOLD, 2)
	_score_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.72))
	_score_pill.add_child(_score_lbl)

	# ------------------------------------------------------------------
	# Row 2: 纤细单行毛玻璃次级状态胶囊（height 20px — V3.0 精简瘦身）
	# ------------------------------------------------------------------
	_status_pill = PanelContainer.new()
	_status_pill.position = Vector2(12.0, _safe_top + 43.0)
	_status_pill.size = Vector2(366.0, 20.0)
	_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_pill.add_theme_stylebox_override("panel", _sb_glass_pill_status)
	_hud_layer.add_child(_status_pill)

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 6)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_pill.add_child(status_row)

	_ocean_tier_lbl = Label.new()
	_ocean_tier_lbl.text = "原始细菌"
	_ocean_tier_lbl.clip_text = true
	UITheme.style_label(_ocean_tier_lbl, 10, ArtPalette.S1_ACCENT, 2)
	_ocean_tier_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
	status_row.add_child(_ocean_tier_lbl)

	_diet_dot = _DietDotCanvas.new()
	_diet_dot.custom_minimum_size = Vector2(10.0, 10.0)
	_diet_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(_diet_dot)

	_diet_lbl = Label.new()
	_diet_lbl.text = "杂食"
	UITheme.style_label(_diet_lbl, 10, ArtPalette.DIET_OMNI, 2)
	_diet_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
	status_row.add_child(_diet_lbl)

	_affinity_lbl = Label.new()
	_affinity_lbl.text = "掠0 韧0 灵0"
	_affinity_lbl.visible = false
	UITheme.style_label(_affinity_lbl, 10, ArtPalette.GOLD, 2)
	_affinity_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
	status_row.add_child(_affinity_lbl)

	_sub_hint_lbl = Label.new()
	_sub_hint_lbl.text = "探索中"
	_sub_hint_lbl.clip_text = true
	_sub_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UITheme.style_label(_sub_hint_lbl, 10, Color("#F0FCFF"), 2)
	_sub_hint_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
	status_row.add_child(_sub_hint_lbl)

	# ------------------------------------------------------------------
	# Row 3: Stage 1 深渊利维坦 Boss 纤细毛玻璃血条（仅 Boss 战可见）
	# ------------------------------------------------------------------
	_ocean_boss_box = Control.new()
	_ocean_boss_box.position = Vector2(24.0, _safe_top + 72.0)
	_ocean_boss_box.size = Vector2(342.0, 20.0)
	_ocean_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ocean_boss_box.visible = false
	_hud_layer.add_child(_ocean_boss_box)

	_ocean_boss_bar = _ProgressBarCanvas.new()
	_ocean_boss_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ocean_boss_bar.font_size = 9
	_ocean_boss_bar.border_color = Color(1.0, 0.72, 0.78, 0.56)
	_ocean_boss_box.add_child(_ocean_boss_bar)

	# ------------------------------------------------------------------
	# 右侧折叠任务签条（Right-Edge Collapsible Quest Tab，默认收起）
	# ------------------------------------------------------------------
	_quest_tab_btn = Button.new()
	_quest_tab_btn.name = "QuestTabButton"
	_quest_tab_btn.text = "任务"
	_quest_tab_btn.position = Vector2(390.0 - 82.0, _safe_top + 96.0)
	_quest_tab_btn.size = Vector2(82.0, 32.0)
	_quest_tab_btn.focus_mode = Control.FOCUS_NONE
	_quest_tab_btn.add_theme_font_override("font", UITheme.get_bold_font())
	_quest_tab_btn.add_theme_font_size_override("font_size", 11)
	_quest_tab_btn.add_theme_color_override("font_color", Color("#E8FBFF"))
	_quest_tab_btn.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.70))
	_quest_tab_btn.add_theme_constant_override("outline_size", 2)
	_quest_tab_btn.add_theme_stylebox_override("normal", _sb_glass_tab_normal)
	_quest_tab_btn.add_theme_stylebox_override("hover", _sb_glass_tab_hover)
	_quest_tab_btn.add_theme_stylebox_override("pressed", _sb_glass_tab_hover)
	_quest_tab_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_quest_tab_btn.visible = false
	_quest_tab_btn.pressed.connect(func() -> void:
		_quest_drawer_open = not _quest_drawer_open
		if not _last_snapshot.is_empty():
			_update_stage1_ocean_hud(_last_snapshot, true, String(_last_snapshot.get("phase", "")) == "playing")
	)
	_hud_layer.add_child(_quest_tab_btn)

	# 签条正下方的金色快捷确认条（仅在任务完成且抽屉收起时显示，一键直接确认通知）
	_quest_quick_confirm_btn = Button.new()
	_quest_quick_confirm_btn.name = "QuestQuickConfirmBtn"
	_quest_quick_confirm_btn.text = "✓ 确认通知"
	_quest_quick_confirm_btn.position = Vector2(390.0 - 94.0, _safe_top + 132.0)
	_quest_quick_confirm_btn.size = Vector2(90.0, 28.0)
	UITheme.style_glass_button(_quest_quick_confirm_btn, ArtPalette.BTN_GOLD, 10, 14)
	_quest_quick_confirm_btn.visible = false
	_quest_quick_confirm_btn.pressed.connect(func() -> void:
		if not _completed_quest_id.is_empty():
			quest_confirmed.emit(_completed_quest_id)
	)
	_hud_layer.add_child(_quest_quick_confirm_btn)

	# 展开态：右侧毛玻璃任务抽屉（最多 3 项预建行）
	_quest_panel = PanelContainer.new()
	_quest_panel.name = "QuestDrawer"
	_quest_panel.position = Vector2(390.0 - 202.0, _safe_top + 96.0)
	_quest_panel.custom_minimum_size = Vector2(202.0, 56.0)
	_quest_panel.size = Vector2(202.0, 74.0)
	_quest_panel.visible = false
	_quest_panel.add_theme_stylebox_override("panel", _sb_glass_drawer)
	_hud_layer.add_child(_quest_panel)

	var q_vbox := VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 5)
	_quest_panel.add_child(q_vbox)

	var q_hdr_row := HBoxContainer.new()
	q_hdr_row.add_theme_constant_override("separation", 4)
	q_vbox.add_child(q_hdr_row)

	var q_hdr := Label.new()
	q_hdr.text = "同类声呐委托"
	q_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(q_hdr, 11, ArtPalette.S1_SONAR_CYAN, 2)
	q_hdr.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.72))
	q_hdr_row.add_child(q_hdr)

	_quest_close_btn = Button.new()
	_quest_close_btn.text = "×"
	_quest_close_btn.custom_minimum_size = Vector2(24.0, 24.0)
	UITheme.style_glass_button(_quest_close_btn, ArtPalette.BTN_CYAN, 11, 12)
	_quest_close_btn.pressed.connect(func() -> void:
		_quest_drawer_open = false
		if not _last_snapshot.is_empty():
			_update_stage1_ocean_hud(_last_snapshot, true, String(_last_snapshot.get("phase", "")) == "playing")
	)
	q_hdr_row.add_child(_quest_close_btn)

	_quest_rows.clear()
	_quest_row_is_done.clear()
	for r_idx in range(3):
		var r_panel := PanelContainer.new()
		r_panel.visible = false
		r_panel.add_theme_stylebox_override("panel", _quest_row_normal_sb)
		q_vbox.add_child(r_panel)

		var r_col := VBoxContainer.new()
		r_col.add_theme_constant_override("separation", 4)
		r_panel.add_child(r_col)

		var r_lbl := Label.new()
		r_lbl.text = ""
		r_lbl.clip_text = true
		UITheme.style_label(r_lbl, 10, Color("#F0FCFF"), 2)
		r_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
		r_col.add_child(r_lbl)

		var r_btn := Button.new()
		r_btn.text = "确认通知"
		r_btn.custom_minimum_size = Vector2(160.0, 26.0)
		r_btn.visible = false
		UITheme.style_glass_button(r_btn, ArtPalette.BTN_GOLD, 11, 13)
		var captured_idx := r_idx
		r_btn.pressed.connect(func() -> void:
			if captured_idx < _quest_rows.size():
				var qid := String(_quest_rows[captured_idx].get("quest_id", ""))
				if not qid.is_empty():
					quest_confirmed.emit(qid)
		)
		r_col.add_child(r_btn)

		_quest_rows.append({
			"panel": r_panel,
			"title_lbl": r_lbl,
			"confirm_btn": r_btn,
			"quest_id": "",
		})
		_quest_row_is_done.append(false)

	# ------------------------------------------------------------------
	# Stage 1 右侧情境玻璃胶囊按钮（叠放于 脉冲 按钮正上方，仅可操作时显示）
	# ------------------------------------------------------------------
	_ocean_action_box = VBoxContainer.new()
	_ocean_action_box.position = Vector2(272.0, GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 246.0)
	_ocean_action_box.size = Vector2(108.0, 128.0)
	_ocean_action_box.alignment = BoxContainer.ALIGNMENT_END
	_ocean_action_box.add_theme_constant_override("separation", 6)
	_ocean_action_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ocean_action_box.visible = false
	_hud_layer.add_child(_ocean_action_box)

	_btn_landfall = Button.new()
	_btn_landfall.text = "登岸进化"
	_btn_landfall.custom_minimum_size = Vector2(104.0, 36.0)
	_btn_landfall.visible = false
	UITheme.style_glass_button(_btn_landfall, ArtPalette.BTN_GREEN, 13, 18)
	_btn_landfall.pressed.connect(func() -> void: landfall_pressed.emit())
	_ocean_action_box.add_child(_btn_landfall)

	_btn_repro = Button.new()
	_btn_repro.text = "繁衍突变"
	_btn_repro.custom_minimum_size = Vector2(104.0, 36.0)
	_btn_repro.visible = false
	UITheme.style_glass_button(_btn_repro, ArtPalette.BTN_PURPLE, 13, 18)
	_btn_repro.pressed.connect(func() -> void: repro_pressed.emit())
	_ocean_action_box.add_child(_btn_repro)

	_btn_kin_comm = Button.new()
	_btn_kin_comm.text = "声呐通信"
	_btn_kin_comm.custom_minimum_size = Vector2(104.0, 36.0)
	_btn_kin_comm.visible = false
	UITheme.style_glass_button(_btn_kin_comm, ArtPalette.BTN_CYAN, 13, 18)
	_btn_kin_comm.pressed.connect(func() -> void: kin_comm_pressed.emit())
	_ocean_action_box.add_child(_btn_kin_comm)

	# Stage 1 V3.0 主动技能快捷圆槽（位于脉冲左侧，仅进化出对应器官时显现）
	_skill_row = HBoxContainer.new()
	_skill_row.position = Vector2(128.0, GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 90.0)
	_skill_row.size = Vector2(156.0, 48.0)
	_skill_row.alignment = BoxContainer.ALIGNMENT_END
	_skill_row.add_theme_constant_override("separation", 8)
	_skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_row.visible = false
	_hud_layer.add_child(_skill_row)

	_skill_slots.clear()
	var skill_accents := [ArtPalette.BTN_GREEN, ArtPalette.BTN_CYAN, ArtPalette.BTN_GOLD]
	for sk_idx in range(3):
		var sbtn := Button.new()
		sbtn.text = ""
		sbtn.custom_minimum_size = Vector2(44.0, 44.0)
		sbtn.visible = false
		UITheme.style_glass_button(sbtn, skill_accents[sk_idx], 10, 22)
		var cap_idx := sk_idx
		sbtn.pressed.connect(func() -> void:
			if cap_idx < _skill_slots.size():
				var sid := String(_skill_slots[cap_idx].get("skill_id", ""))
				if not sid.is_empty():
					active_skill_pressed.emit(sid)
		)
		_skill_row.add_child(sbtn)
		_skill_slots.append({"btn": sbtn, "skill_id": ""})

	# Stage 3 星港防卡死闪烁玻璃指引条
	_starport_banner = PanelContainer.new()
	_starport_banner.position = Vector2(50.0, _safe_top + 76.0)
	_starport_banner.size = Vector2(290.0, 28.0)
	_starport_banner.visible = false
	_starport_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_starport_banner.add_theme_stylebox_override("panel", _sb_glass_pill_gold)
	_starport_banner_lbl = Label.new()
	_starport_banner_lbl.text = "点击空槽位 → 建造星港！"
	_starport_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_starport_banner_lbl, 11, ArtPalette.GOLD, 2)
	_starport_banner.add_child(_starport_banner_lbl)
	_hud_layer.add_child(_starport_banner)

	# Stage 3 底部毛玻璃快速建造条（位于左下-中左，不遮挡右下角 脉冲）
	var qb_y := GameConfig.VIEWPORT_SIZE.y - _safe_bottom - 104.0
	_quick_build_box = PanelContainer.new()
	_quick_build_box.position = Vector2(10.0, qb_y)
	_quick_build_box.size = Vector2(268.0, 96.0)
	_quick_build_box.visible = false
	_quick_build_box.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#0A2438"), Color(0.56, 0.88, 1.0, 0.48), 16, 0.78))
	_hud_layer.add_child(_quick_build_box)

	var qb_stack := VBoxContainer.new()
	qb_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	qb_stack.add_theme_constant_override("separation", 4)
	_quick_build_box.add_child(qb_stack)

	_qb_hint_lbl = Label.new()
	_qb_hint_lbl.text = "点击轨道槽位建造建筑"
	_qb_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_qb_hint_lbl, 11, ArtPalette.S3_ACCENT, 2)
	qb_stack.add_child(_qb_hint_lbl)

	# 空槽位三建筑按钮行
	_qb_empty_row = HBoxContainer.new()
	_qb_empty_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_qb_empty_row.add_theme_constant_override("separation", 6)
	_qb_empty_row.visible = false
	qb_stack.add_child(_qb_empty_row)

	_qb_btn_gen = _make_quick_build_button("solar_gen", "电站 40", ArtPalette.BTN_BLUE)
	_qb_btn_turret = _make_quick_build_button("laser_turret", "激光塔 45", ArtPalette.BTN_RED)
	_qb_btn_starport = _make_quick_build_button("starport", "星港 60", ArtPalette.BTN_GOLD)
	_qb_empty_row.add_child(_qb_btn_gen)
	_qb_empty_row.add_child(_qb_btn_turret)
	_qb_empty_row.add_child(_qb_btn_starport)

	# 已有建筑槽位：升级 / 50% 拆解行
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
	_qb_btn_upgrade.text = "升级"
	_qb_btn_upgrade.custom_minimum_size = Vector2(88.0, 50.0)
	UITheme.style_glass_button(_qb_btn_upgrade, ArtPalette.BTN_GREEN, 11, 14)
	_qb_btn_upgrade.pressed.connect(func() -> void: build_action_requested.emit("upgrade", ""))
	_qb_occ_row.add_child(_qb_btn_upgrade)

	_qb_btn_sell = Button.new()
	_qb_btn_sell.text = "拆解+50%"
	_qb_btn_sell.custom_minimum_size = Vector2(74.0, 50.0)
	UITheme.style_glass_button(_qb_btn_sell, ArtPalette.BTN_RED, 11, 14)
	_qb_btn_sell.pressed.connect(func() -> void: build_action_requested.emit("sell", ""))
	_qb_occ_row.add_child(_qb_btn_sell)


func _make_quick_build_button(btype: String, label_txt: String, col: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(76.0, 62.0)
	btn.text = label_txt
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_glass_button(btn, col, 10, 14)

	var icon := _PreviewCanvas.new()
	icon.mode = "building"
	icon.building_id = btype
	icon.position = Vector2(4.0, 2.0)
	icon.size = Vector2(22.0, 22.0)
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
		_qb_hint_lbl.text = "点击轨道槽位建造建筑"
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
		_qb_btn_gen.text = "电站 %d" % c_gen
		_qb_btn_turret.text = "激光塔 %d" % c_tur
		_qb_btn_starport.text = "星港 %d" % c_ark
		_qb_btn_gen.disabled = energy < float(c_gen)
		_qb_btn_turret.disabled = energy < float(c_tur)
		_qb_btn_starport.disabled = energy < float(c_ark)
	else:
		_qb_hint_lbl.visible = false
		_qb_empty_row.visible = false
		_qb_occ_row.visible = true
		var bdef := GameConfig.get_building_def(btype)
		_qb_occ_info_lbl.text = "%s\nLv.%d" % [String(bdef.get("short_label", "建筑")), lvl]
		var refund := GameConfig.get_dismantle_refund(btype, lvl, has_arcane)
		_qb_btn_sell.text = "拆解+%d" % refund
		if lvl < 2:
			var up_cost := GameConfig.get_building_cost(btype, 2, has_arcane)
			_qb_btn_upgrade.text = "升级 %d" % up_cost
			_qb_btn_upgrade.disabled = energy < float(up_cost)
		else:
			_qb_btn_upgrade.text = "已满级"
			_qb_btn_upgrade.disabled = true


func _build_stage_banner() -> void:
	_stage_banner = PanelContainer.new()
	_stage_banner.name = "StageBanner"
	_stage_banner.position = Vector2(40.0, _safe_top + 150.0)
	_stage_banner.size = Vector2(310.0, 56.0)
	_stage_banner.visible = false
	_stage_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_banner.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#0A2C3E"), ArtPalette.GLASS_GOLD_BORDER, 18, 0.85))
	_root.add_child(_stage_banner)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	_stage_banner.add_child(vbox)

	_stage_banner_title = Label.new()
	_stage_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_banner_title, 15, ArtPalette.GOLD, 2)
	_stage_banner_title.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.72))
	vbox.add_child(_stage_banner_title)

	_stage_banner_obj = Label.new()
	_stage_banner_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_stage_banner_obj, 11, Color("#F0FCFF"), 2)
	_stage_banner_obj.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.65))
	vbox.add_child(_stage_banner_obj)


func _build_evolution_modal() -> void:
	_evo_modal = ColorRect.new()
	_evo_modal.name = "EvolutionModal"
	_evo_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_evo_modal.color = Color(0.02, 0.10, 0.16, 0.82)
	_evo_modal.visible = false
	_evo_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_evo_modal)

	var container := VBoxContainer.new()
	container.position = Vector2(18.0, _safe_top + 48.0)
	container.size = Vector2(354.0, GameConfig.VIEWPORT_SIZE.y - _safe_top - _safe_bottom - 68.0)
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 10)
	_evo_modal.add_child(container)

	_evo_title_lbl = Label.new()
	_evo_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_evo_title_lbl, 22, ArtPalette.GOLD, 3)
	_evo_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.78))
	container.add_child(_evo_title_lbl)

	_evo_subtitle_lbl = Label.new()
	_evo_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_evo_subtitle_lbl, 12, Color("#D8F6FC"), 2)
	_evo_subtitle_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
	container.add_child(_evo_subtitle_lbl)

	_evo_cards_holder = Control.new()
	_evo_cards_holder.custom_minimum_size = Vector2(354.0, 410.0)
	_evo_cards_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_child(_evo_cards_holder)


func _build_stage1_petri_lab(pick_id: String, choices: Array, player_traits: Dictionary) -> void:
	var root_col := VBoxContainer.new()
	root_col.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_col.alignment = BoxContainer.ALIGNMENT_CENTER
	root_col.add_theme_constant_override("separation", 10)
	_evo_cards_holder.add_child(root_col)

	var valid_choices: Array[Dictionary] = []
	for item in choices:
		if item is Dictionary:
			valid_choices.append(item as Dictionary)
	if valid_choices.is_empty():
		return

	var base_traits: Dictionary = player_traits.duplicate(true)
	var base_organs: Array = []
	if base_traits.has("organs") and base_traits["organs"] is Array:
		base_organs = (base_traits["organs"] as Array).duplicate()
	base_traits["organs"] = base_organs
	if not base_traits.has("ocean_tier"):
		base_traits["ocean_tier"] = maxi(1 if pick_id != "s1_metabolism" else 0, int(_last_snapshot.get("ocean_tier", 1)))

	# Upper section: circular frosted Petri-dish live organism preview
	var dish_wrap := CenterContainer.new()
	dish_wrap.custom_minimum_size = Vector2(354.0, 174.0)
	root_col.add_child(dish_wrap)

	var dish_box := Control.new()
	dish_box.custom_minimum_size = Vector2(170.0, 170.0)
	dish_wrap.add_child(dish_box)

	var dish_ring := _PetriDishRing.new()
	dish_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	dish_box.add_child(dish_ring)

	var preview_canvas := _PreviewCanvas.new()
	preview_canvas.mode = "organism"
	preview_canvas.stage = GameConfig.STAGE_TIDEPOOL
	preview_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_canvas.scale_factor = 1.65
	preview_canvas.traits = base_traits.duplicate(true)
	dish_box.add_child(preview_canvas)

	# 4-stat live preview strip
	var stat_pill := PanelContainer.new()
	stat_pill.custom_minimum_size = Vector2(344.0, 34.0)
	stat_pill.add_theme_stylebox_override("panel", _sb_glass_pill_status)
	root_col.add_child(stat_pill)

	var stat_lbl := Label.new()
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(stat_lbl, 11, Color("#E8FBFF"), 2)
	stat_pill.add_child(stat_lbl)

	# Selected choice state holder (mutable via Dictionary inside lambdas)
	var state := {"selected_id": String(valid_choices[0].get("id", ""))}
	var card_buttons: Array[Dictionary] = []

	var cards_stack := VBoxContainer.new()
	cards_stack.add_theme_constant_override("separation", 8)
	root_col.add_child(cards_stack)

	var confirm_btn := Button.new()
	confirm_btn.text = "确认进化"
	confirm_btn.custom_minimum_size = Vector2(220.0, 44.0)
	confirm_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(confirm_btn, ArtPalette.BTN_GOLD, 15, 22)

	var refresh_preview := func() -> void:
		var sel_id := String(state["selected_id"])
		var sel_def: Dictionary = {}
		for d in valid_choices:
			if String(d.get("id", "")) == sel_id:
				sel_def = d
				break
		var next_traits: Dictionary = base_traits.duplicate(true)
		var next_organs: Array = base_organs.duplicate()
		if pick_id == "s1_metabolism":
			next_traits["metabolism"] = sel_id
		else:
			if not next_organs.has(sel_id):
				next_organs.append(sel_id)
			next_traits["organs"] = next_organs
			next_traits["ocean_tier"] = maxi(1, int(next_traits.get("ocean_tier", 1)))
		preview_canvas.traits = next_traits
		preview_canvas.queue_redraw()
		stat_lbl.text = _format_petri_stats(sel_def)

		for cb in card_buttons:
			var is_sel := (String(cb["id"]) == sel_id)
			var panel: PanelContainer = cb["panel"]
			var accent: Color = cb["accent"]
			var tint := Color(0.06, 0.22, 0.32).lerp(accent, 0.26 if is_sel else 0.12)
			var border := Color(1.0, 0.90, 0.46, 0.95) if is_sel else Color(lerpf(accent.r, 1.0, 0.45), lerpf(accent.g, 1.0, 0.45), lerpf(accent.b, 1.0, 0.45), 0.55)
			panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(tint, border, 15, 0.86 if is_sel else 0.72))
			var sel_badge: Label = cb["badge"]
			sel_badge.visible = is_sel

		var sel_name := String(sel_def.get("name", "进化"))
		confirm_btn.text = "确认装配 • %s" % sel_name

	for c in valid_choices:
		var cid := String(c.get("id", ""))
		var aff := String(c.get("affinity", "apex"))
		var accent := ArtPalette.get_affinity_color(aff)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(344.0, 76.0)
		cards_stack.add_child(card)

		var click_btn := Button.new()
		click_btn.flat = true
		click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		click_btn.add_theme_stylebox_override("normal", empty_sb)
		click_btn.add_theme_stylebox_override("hover", empty_sb)
		click_btn.add_theme_stylebox_override("pressed", empty_sb)
		click_btn.add_theme_stylebox_override("focus", empty_sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var icon := _PreviewCanvas.new()
		icon.mode = "mutation"
		icon.trait_id = cid
		icon.custom_minimum_size = Vector2(48.0, 56.0)
		row.add_child(icon)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", 1)
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text_col)

		var hdr_row := HBoxContainer.new()
		hdr_row.add_theme_constant_override("separation", 6)
		hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(hdr_row)

		var name_lbl := Label.new()
		name_lbl.text = String(c.get("name", cid))
		UITheme.style_label(name_lbl, 14, Color("#F8FEFF"), 2)
		hdr_row.add_child(name_lbl)

		var badge := Label.new()
		badge.text = "● 预览中"
		badge.visible = false
		UITheme.style_label(badge, 10, ArtPalette.GOLD, 2)
		hdr_row.add_child(badge)

		var desc_lbl := Label.new()
		desc_lbl.text = String(c.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(desc_lbl, 10, Color("#D8F4FA"), 1)
		text_col.add_child(desc_lbl)

		card.add_child(click_btn)
		var cap_id := cid
		click_btn.pressed.connect(func() -> void:
			state["selected_id"] = cap_id
			refresh_preview.call()
		)

		card_buttons.append({
			"id": cid,
			"panel": card,
			"accent": accent,
			"badge": badge,
		})

	confirm_btn.pressed.connect(func() -> void:
		evolution_selected.emit(String(state["selected_id"]))
	)
	root_col.add_child(confirm_btn)
	refresh_preview.call()


func _format_petri_stats(def: Dictionary) -> String:
	var hp_add := int(round(float(def.get("max_hp_bonus", 0.0))))
	var spd_pct := int(round(float(def.get("speed_mult", 0.0)) * 100.0))
	var atk_pct := int(round(float(def.get("bite_dmg_mult", 0.0)) * 100.0))
	var def_pct := int(round(float(def.get("dmg_reduction", 0.0)) * 100.0))
	var refl := int(round(float(def.get("reflect_dmg", 0.0))))
	var p_dmg := int(round(float(def.get("poison_dmg", 0.0))))
	var e_dmg := int(round(float(def.get("electric_dmg", 0.0))))
	var parts: Array[String] = []
	parts.append("生命 +%d" % hp_add if hp_add > 0 else "生命 稳")
	parts.append("速度 +%d%%" % spd_pct if spd_pct > 0 else "速度 稳")
	if atk_pct > 0:
		parts.append("撕咬 +%d%%" % atk_pct)
	elif p_dmg > 0:
		parts.append("毒伤 %d" % p_dmg)
	elif e_dmg > 0:
		parts.append("电击 %d" % e_dmg)
	elif refl > 0:
		parts.append("反伤 %d" % refl)
	else:
		parts.append("攻击 稳")
	parts.append("减伤 +%d%%" % def_pct if def_pct > 0 else "防御 稳")
	return "  |  ".join(parts)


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
		var accent := ArtPalette.get_affinity_color(aff)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(344.0, 120.0)
		var tint := Color(0.06, 0.22, 0.32).lerp(accent, 0.16)
		var border := Color(lerpf(accent.r, 1.0, 0.45), lerpf(accent.g, 1.0, 0.45), lerpf(accent.b, 1.0, 0.45), 0.72)
		card.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(tint, border, 18, 0.80))
		stack.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var icon := _PreviewCanvas.new()
		icon.mode = "mutation"
		icon.trait_id = cid
		icon.custom_minimum_size = Vector2(64.0, 82.0)
		row.add_child(icon)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.alignment = BoxContainer.ALIGNMENT_CENTER
		text_col.add_theme_constant_override("separation", 3)
		row.add_child(text_col)

		var name_lbl := Label.new()
		name_lbl.text = String(c.get("name", cid))
		UITheme.style_label(name_lbl, 16, Color("#F8FEFF"), 2)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.68))
		text_col.add_child(name_lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = String(c.get("tag", _affinity_cn(aff)))
		UITheme.style_label(tag_lbl, 10, accent, 2)
		text_col.add_child(tag_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(c.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(desc_lbl, 11, Color("#E0F6FA"), 2)
		text_col.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "选择"
		pick_btn.custom_minimum_size = Vector2(66.0, 42.0)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.style_glass_button(pick_btn, accent, 14, 18)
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
		var accent := ArtPalette.get_affinity_color(aff)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(170.0, 206.0)
		var tint := Color(0.06, 0.22, 0.32).lerp(ArtPalette.GOLD if is_sig else accent, 0.16)
		var border := ArtPalette.GLASS_GOLD_BORDER if is_sig else Color(lerpf(accent.r, 1.0, 0.42), lerpf(accent.g, 1.0, 0.42), lerpf(accent.b, 1.0, 0.42), 0.70)
		card.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(tint, border, 18, 0.80))
		grid.add_child(card)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		card.add_child(col)

		if is_sig:
			var sig_lbl := Label.new()
			sig_lbl.text = "★ 标志形态 +15% ★"
			sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UITheme.style_label(sig_lbl, 10, ArtPalette.GOLD, 2)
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
		name_lbl.text = String(c.get("name", fid))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.style_label(name_lbl, 13, ArtPalette.GOLD if is_sig else Color("#F8FEFF"), 2)
		col.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(c.get("desc", ""))
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(desc_lbl, 9, Color("#DDF5FA"), 2)
		col.add_child(desc_lbl)

		var btn := Button.new()
		btn.text = "飞升！"
		btn.custom_minimum_size = Vector2(126.0, 34.0)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UITheme.style_glass_button(btn, ArtPalette.BTN_GOLD if is_sig else accent, 13, 17)
		btn.pressed.connect(func() -> void: evolution_selected.emit(fid))
		col.add_child(btn)


func _build_mutation_modal() -> void:
	_mutation_modal = ColorRect.new()
	_mutation_modal.name = "MutationModal"
	_mutation_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mutation_modal.color = Color(0.02, 0.10, 0.16, 0.70)
	_mutation_modal.visible = false
	_mutation_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_mutation_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(22.0, 152.0)
	panel.size = Vector2(346.0, 504.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#0B2A3B"), ArtPalette.GLASS_GOLD_BORDER, 24, 0.86))
	_mutation_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "繁衍成功！触发随机基因突变！"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 18, ArtPalette.GOLD, 3)
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.74))
	vbox.add_child(title)

	_mut_current_lbl = Label.new()
	_mut_current_lbl.text = "当前主体：原生海洋体"
	_mut_current_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_mut_current_lbl, 11, Color("#D8F5FA"), 2)
	vbox.add_child(_mut_current_lbl)

	_mut_icon_canvas = _PreviewCanvas.new()
	_mut_icon_canvas.mode = "mutation"
	_mut_icon_canvas.trait_id = "luminous_eel"
	_mut_icon_canvas.custom_minimum_size = Vector2(120.0, 116.0)
	_mut_icon_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_mut_icon_canvas)

	_mut_name_lbl = Label.new()
	_mut_name_lbl.text = "荧光电鳗亚种"
	_mut_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_mut_name_lbl, 22, ArtPalette.S1_SONAR_CYAN, 3)
	vbox.add_child(_mut_name_lbl)

	_mut_tag_lbl = Label.new()
	_mut_tag_lbl.text = "灵能突变 • 高压电弧"
	_mut_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_mut_tag_lbl, 12, ArtPalette.GOLD, 2)
	vbox.add_child(_mut_tag_lbl)

	_mut_desc_lbl = Label.new()
	_mut_desc_lbl.text = ""
	_mut_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mut_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_label(_mut_desc_lbl, 13, Color("#F2FCFF"), 2)
	vbox.add_child(_mut_desc_lbl)

	_mut_inherit_btn = Button.new()
	_mut_inherit_btn.text = "继承突变 · 化为新亚种"
	_mut_inherit_btn.custom_minimum_size = Vector2(288.0, 50.0)
	_mut_inherit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_mut_inherit_btn, ArtPalette.BTN_PURPLE, 15, 25)
	_mut_inherit_btn.pressed.connect(func() -> void: mutation_resolved.emit("inherit"))
	vbox.add_child(_mut_inherit_btn)

	_mut_offspring_btn = Button.new()
	_mut_offspring_btn.text = "保留主体 · 幼体编入护卫"
	_mut_offspring_btn.custom_minimum_size = Vector2(288.0, 50.0)
	_mut_offspring_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_mut_offspring_btn, ArtPalette.BTN_CYAN, 15, 25)
	_mut_offspring_btn.pressed.connect(func() -> void: mutation_resolved.emit("offspring"))
	vbox.add_child(_mut_offspring_btn)


func _build_codex_modal() -> void:
	_codex_modal = ColorRect.new()
	_codex_modal.name = "CodexModal"
	_codex_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_modal.color = Color(0.02, 0.10, 0.16, 0.72)
	_codex_modal.visible = false
	_codex_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_codex_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(14.0, _safe_top + 14.0)
	panel.size = Vector2(362.0, GameConfig.VIEWPORT_SIZE.y - _safe_top - _safe_bottom - 28.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#092636"), ArtPalette.GLASS_BORDER, 22, 0.86))
	_codex_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "万物进化图鉴"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 22, ArtPalette.GOLD, 3)
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.74))
	vbox.add_child(title)

	_codex_grid = GridContainer.new()
	_codex_grid.columns = 2
	_codex_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_codex_grid.add_theme_constant_override("h_separation", 8)
	_codex_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_codex_grid)

	_codex_footer_lbl = Label.new()
	_codex_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codex_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_label(_codex_footer_lbl, 11, Color("#D8F5FA"), 2)
	vbox.add_child(_codex_footer_lbl)

	var sub_hdr := Label.new()
	sub_hdr.text = "海洋突变亚种收集"
	sub_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(sub_hdr, 12, ArtPalette.S1_SONAR_CYAN, 2)
	vbox.add_child(sub_hdr)

	_codex_sub_grid = GridContainer.new()
	_codex_sub_grid.columns = 4
	_codex_sub_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_codex_sub_grid.add_theme_constant_override("h_separation", 5)
	_codex_sub_grid.add_theme_constant_override("v_separation", 5)
	vbox.add_child(_codex_sub_grid)

	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(156.0, 42.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(close_btn, ArtPalette.BTN_CYAN, 16, 21)
	close_btn.pressed.connect(func() -> void: hide_codex())
	vbox.add_child(close_btn)


func _build_pause_modal() -> void:
	_pause_modal = ColorRect.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_modal.color = Color(0.02, 0.10, 0.16, 0.66)
	_pause_modal.visible = false
	_pause_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_pause_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(45.0, 210.0)
	panel.size = Vector2(300.0, 390.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#0A2838"), ArtPalette.GLASS_BORDER, 22, 0.84))
	_pause_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "游戏暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 26, ArtPalette.GOLD, 3)
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.14, 0.22, 0.74))
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "继续游戏"
	resume_btn.custom_minimum_size = Vector2(210.0, 48.0)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(resume_btn, ArtPalette.BTN_GREEN, 18, 24)
	resume_btn.pressed.connect(func() -> void: pause_toggled.emit())
	vbox.add_child(resume_btn)

	var retry_btn := Button.new()
	retry_btn.text = "重开本阶段"
	retry_btn.custom_minimum_size = Vector2(210.0, 44.0)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(retry_btn, ArtPalette.BTN_GOLD, 15, 22)
	retry_btn.pressed.connect(func() -> void: retry_stage_pressed.emit())
	vbox.add_child(retry_btn)

	var restart_btn := Button.new()
	restart_btn.text = "重新开始"
	restart_btn.custom_minimum_size = Vector2(210.0, 44.0)
	restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(restart_btn, ArtPalette.BTN_BLUE, 15, 22)
	restart_btn.pressed.connect(func() -> void: restart_run_pressed.emit())
	vbox.add_child(restart_btn)

	_pause_mute_btn = Button.new()
	_pause_mute_btn.text = "音效：开"
	_pause_mute_btn.custom_minimum_size = Vector2(210.0, 42.0)
	_pause_mute_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_pause_mute_btn, ArtPalette.BTN_CYAN, 14, 21)
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vbox.add_child(_pause_mute_btn)

	var title_btn := Button.new()
	title_btn.text = "返回标题"
	title_btn.custom_minimum_size = Vector2(210.0, 42.0)
	title_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(title_btn, ArtPalette.BTN_RED, 14, 21)
	title_btn.pressed.connect(func() -> void: back_to_title_pressed.emit())
	vbox.add_child(title_btn)


func _build_end_modal() -> void:
	_end_modal = ColorRect.new()
	_end_modal.name = "EndModal"
	_end_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_modal.color = Color(0.02, 0.10, 0.16, 0.72)
	_end_modal.visible = false
	_end_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_end_modal)

	var panel := PanelContainer.new()
	panel.position = Vector2(28.0, 140.0)
	panel.size = Vector2(334.0, 520.0)
	panel.add_theme_stylebox_override("panel", UITheme.make_glass_panel_style(Color("#0A2838"), ArtPalette.GLASS_GOLD_BORDER, 24, 0.86))
	_end_modal.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_title_lbl, 26, ArtPalette.GOLD, 3)
	vbox.add_child(_end_title_lbl)

	_end_subtitle_lbl = Label.new()
	_end_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_subtitle_lbl, 14, ArtPalette.QUANTUM_PRIMARY, 2)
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
	_end_new_badge.text = "★ 新终极形态解锁！ ★"
	_end_new_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_new_badge.visible = false
	UITheme.style_label(_end_new_badge, 12, ArtPalette.GOLD, 2)
	vbox.add_child(_end_new_badge)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_end_stats_lbl, 13, Color("#F2FCFF"), 2)
	vbox.add_child(_end_stats_lbl)

	_end_primary_btn = Button.new()
	_end_primary_btn.text = "再玩一局"
	_end_primary_btn.custom_minimum_size = Vector2(220.0, 50.0)
	_end_primary_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_end_primary_btn, ArtPalette.BTN_GREEN, 18, 25)
	_end_primary_btn.pressed.connect(func() -> void:
		if _end_is_victory:
			restart_run_pressed.emit()
		else:
			retry_stage_pressed.emit()
	)
	vbox.add_child(_end_primary_btn)

	_end_secondary_btn = Button.new()
	_end_secondary_btn.text = "再玩一局"
	_end_secondary_btn.custom_minimum_size = Vector2(220.0, 44.0)
	_end_secondary_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_end_secondary_btn, ArtPalette.BTN_BLUE, 15, 22)
	_end_secondary_btn.pressed.connect(func() -> void: restart_run_pressed.emit())
	vbox.add_child(_end_secondary_btn)

	_end_title_btn = Button.new()
	_end_title_btn.text = "返回标题"
	_end_title_btn.custom_minimum_size = Vector2(220.0, 42.0)
	_end_title_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.style_glass_button(_end_title_btn, ArtPalette.BTN_CYAN, 14, 21)
	_end_title_btn.pressed.connect(func() -> void: back_to_title_pressed.emit())
	vbox.add_child(_end_title_btn)


func _hide_all_modals() -> void:
	if _evo_modal != null:
		_evo_modal.visible = false
	if _mutation_modal != null:
		_mutation_modal.visible = false
	if _codex_modal != null:
		_codex_modal.visible = false
	if _pause_modal != null:
		_pause_modal.visible = false
	if _end_modal != null:
		_end_modal.visible = false


func _any_modal_visible() -> bool:
	return (
		(_evo_modal != null and _evo_modal.visible)
		or (_mutation_modal != null and _mutation_modal.visible)
		or (_codex_modal != null and _codex_modal.visible)
		or (_pause_modal != null and _pause_modal.visible)
		or (_end_modal != null and _end_modal.visible)
	)
