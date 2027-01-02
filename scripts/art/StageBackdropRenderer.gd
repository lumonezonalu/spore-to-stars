class_name StageBackdropRenderer
extends Node2D

## Renders all 4 distinct Supercell-styled worlds (Tidepool, Continent,
## Planetary Orbit, Cosmic Sector) plus the dramatic 1.2s Seamless Scale
## Zoom-Out Transition with expanding DNA rings and warp streaks.

const WATER_CAUSTICS_SHADER_PATH := "res://assets/shaders/water_caustics.gdshader"
const _WATER_CAUSTICS_SHADER: Shader = preload("res://assets/shaders/water_caustics.gdshader")
const _OCEAN_BG_TEX: Texture2D = preload("res://assets/ocean/ocean_bg_tidepool.png")
const _SILHOUETTE_LEVIATHAN: Texture2D = preload("res://assets/ocean/abyssal_leviathan.png")

const _DEFAULT_SUNBEAMS: Array[Dictionary] = [
	{"id": "sun_nw", "pos": Vector2(-290.0, -300.0), "radius": 115.0},
	{"id": "sun_ne", "pos": Vector2(300.0, -240.0), "radius": 115.0},
	{"id": "sun_sw", "pos": Vector2(-240.0, 220.0), "radius": 110.0},
	{"id": "sun_se", "pos": Vector2(310.0, 250.0), "radius": 115.0},
]

const _DEFAULT_CURRENTS: Array[Dictionary] = [
	{"start": Vector2(-640.0, -180.0), "end": Vector2(640.0, -180.0), "width": 66.0},
	{"start": Vector2(580.0, 140.0), "end": Vector2(-580.0, 140.0), "width": 66.0},
	{"start": Vector2(-180.0, 560.0), "end": Vector2(-180.0, -560.0), "width": 66.0},
]

const _DEFAULT_KELP_PATCHES: Array[Dictionary] = [
	{"pos": Vector2(-460.0, -120.0), "radius": 82.0},
	{"pos": Vector2(440.0, -60.0), "radius": 82.0},
	{"pos": Vector2(-70.0, -390.0), "radius": 82.0},
	{"pos": Vector2(80.0, 380.0), "radius": 82.0},
	{"pos": Vector2(-430.0, 340.0), "radius": 82.0},
	{"pos": Vector2(470.0, 350.0), "radius": 82.0},
]

const _DEFAULT_SHORE_POS := Vector2(0.0, -790.0)
const _DEFAULT_SHORE_RADIUS := 120.0

var _stage: int = 1
var _camera_pos: Vector2 = Vector2.ZERO
var _anim_t: float = 0.0
var _transition_t: float = 0.0
var _from_stage: int = 1
var _to_stage: int = 1
var _arena_radius: float = 880.0
var _extra_state: Dictionary = {}

# Single managed water-caustics shader overlay (zero leaks, freed in _exit_tree)
var _caustic_overlay: ColorRect = null
var _caustic_mat: ShaderMaterial = null

# Deterministic decorative seeds (zero per-frame allocations)
var _stars: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _plankton_motes: Array[Dictionary] = []
var _caustic_cells: Array[Dictionary] = []
var _meadow_props: Array[Dictionary] = []
var _reef_stones: Array[Dictionary] = []


func _init() -> void:
	_build_deterministic_decor()


func _ready() -> void:
	_ensure_caustic_overlay()
	_sync_caustic_overlay()


func _exit_tree() -> void:
	if _caustic_overlay != null and is_instance_valid(_caustic_overlay):
		_caustic_overlay.queue_free()
	_caustic_overlay = null
	_caustic_mat = null


func _ensure_caustic_overlay() -> void:
	if _caustic_overlay != null and is_instance_valid(_caustic_overlay):
		return
	_caustic_mat = ShaderMaterial.new()
	_caustic_mat.shader = _WATER_CAUSTICS_SHADER
	_caustic_mat.set_shader_parameter("time_scale", 0.55)
	_caustic_mat.set_shader_parameter("wave_density", 11.0)
	_caustic_mat.set_shader_parameter("caustic_intensity", 0.10)
	_caustic_overlay = ColorRect.new()
	_caustic_overlay.name = "WaterCausticsOverlay"
	_caustic_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caustic_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
	_caustic_overlay.modulate = Color(1.0, 1.0, 1.0, 0.34)
	_caustic_overlay.material = _caustic_mat
	_caustic_overlay.size = Vector2(2200.0, 2200.0)
	_caustic_overlay.position = Vector2(-1100.0, -1100.0)
	add_child(_caustic_overlay)


func _sync_caustic_overlay() -> void:
	if _caustic_overlay == null or not is_instance_valid(_caustic_overlay):
		return
	var active_stage: int = _stage
	if _transition_t > 0.001 and _transition_t < 0.999:
		active_stage = _from_stage if _transition_t < 0.5 else _to_stage
	_caustic_overlay.visible = (active_stage == 1)
	if active_stage == 1:
		var overlay_sz := Vector2(2200.0, 2200.0)
		_caustic_overlay.size = overlay_sz
		_caustic_overlay.position = _camera_pos - overlay_sz * 0.5
		if _caustic_mat != null:
			# Keep caustic interference mesh anchored in world coordinates
			var world_off: Vector2 = _camera_pos / overlay_sz * 11.0
			_caustic_mat.set_shader_parameter("world_offset", world_off)


func _build_deterministic_decor() -> void:
	# Deterministic starfield for Stage 3 & Stage 4
	_stars.clear()
	for i in range(96):
		var fi: float = float(i)
		var ang: float = fmod(fi * 2.3999632, TAU)
		var dist: float = 95.0 + fmod(fi * 73.13, 860.0)
		_stars.append({
			"pos": Vector2(cos(ang), sin(ang)) * dist,
			"size": 1.4 + fmod(fi * 1.73, 2.8),
			"phase": fmod(fi * 0.91, TAU),
			"sparkle": (i % 7 == 0),
			"tint": i % 4,
		})

	# Deterministic plankton bubbles scaled proportionally to Stage 1 arena_radius
	_bubbles.clear()
	for i in range(62):
		var fi: float = float(i)
		var ang: float = fmod(fi * 1.917, TAU)
		var dist_frac: float = 0.08 + fmod(fi * 0.137, 0.96)
		_bubbles.append({
			"dir": Vector2(cos(ang), sin(ang)),
			"dist_frac": dist_frac,
			"radius": 4.2 + fmod(fi * 3.17, 11.0),
			"speed": 10.0 + fmod(fi * 2.7, 16.0),
			"phase": fmod(fi * 1.37, TAU),
		})

	# Parallax depth plankton motes for immersive underwater depth sensation
	_plankton_motes.clear()
	for i in range(72):
		var fi: float = float(i)
		var ang: float = fmod(fi * 2.39996, TAU)
		var dist: float = 70.0 + fmod(fi * 113.7, 960.0)
		_plankton_motes.append({
			"pos": Vector2(cos(ang), sin(ang)) * dist,
			"size": 1.8 + fmod(fi * 0.87, 3.0),
			"parallax": 0.12 + fmod(fi * 0.09, 0.18),
			"phase": fmod(fi * 1.19, TAU),
			"tint": i % 3,
		})

	# Procedural caustic refraction web cells across the upper & mid reef
	_caustic_cells.clear()
	for i in range(28):
		var fi: float = float(i)
		var ang: float = fmod(fi * 2.17, TAU)
		var dist_frac: float = 0.12 + fmod(fi * 0.173, 0.80)
		_caustic_cells.append({
			"dir": Vector2(cos(ang), sin(ang)),
			"dist_frac": dist_frac,
			"rx": 52.0 + fmod(fi * 23.1, 64.0),
			"ry": 26.0 + fmod(fi * 14.7, 34.0),
			"rot": fmod(fi * 0.77, PI),
			"phase": fmod(fi * 1.43, TAU),
		})

	# Deterministic perimeter bushes, rocks, and flowers for Stage 2
	_meadow_props.clear()
	for i in range(44):
		var fi: float = float(i)
		var ang: float = TAU * (fi / 44.0) + sin(fi * 1.7) * 0.05
		var dist: float = 478.0 + fmod(fi * 29.3, 145.0)
		_meadow_props.append({
			"pos": Vector2(cos(ang), sin(ang)) * dist,
			"kind": i % 4, # 0=tree, 1=bush, 2=boulder, 3=flower
			"scale": 0.82 + fmod(fi * 0.31, 0.55),
			"phase": fmod(fi * 1.13, TAU),
		})

	# Deterministic reef rim stones & corals for Stage 1
	_reef_stones.clear()
	for i in range(56):
		var fi: float = float(i)
		var ang: float = TAU * (fi / 56.0)
		_reef_stones.append({
			"angle": ang,
			"r_off": 14.0 + fmod(fi * 19.3, 44.0),
			"radius": 20.0 + fmod(fi * 13.7, 30.0),
			"coral_kind": i % 7, # 0=pink coral, 3=orange coral, else reef rock
		})


func set_stage_state(
	stage: int,
	camera_pos: Vector2,
	anim_t: float,
	transition_t: float,
	from_stage: int,
	to_stage: int,
	arena_radius: float,
	extra_state: Dictionary = {}
) -> void:
	_stage = stage
	_camera_pos = camera_pos
	_anim_t = anim_t
	_transition_t = clampf(transition_t, 0.0, 1.0)
	_from_stage = from_stage
	_to_stage = to_stage
	_arena_radius = maxf(120.0, arena_radius)
	_extra_state = extra_state
	_sync_caustic_overlay()
	queue_redraw()


func _draw() -> void:
	if _transition_t > 0.001 and _transition_t < 0.999:
		var active_stage: int = _from_stage if _transition_t < 0.5 else _to_stage
		_draw_stage_world(active_stage)
		_draw_zoom_transition(_transition_t)
	else:
		_draw_stage_world(_stage)


func _draw_stage_world(stage: int) -> void:
	match stage:
		1:
			_draw_stage1_tidepool()
		2:
			_draw_stage2_continent()
		3:
			_draw_stage3_orbit()
		4:
			_draw_stage4_cosmos()
		_:
			_draw_stage1_tidepool()


func _draw_stage1_tidepool() -> void:
	# Deep sea fallback cover behind parallaxed background (never flashes grey/black)
	var cover := Rect2(_camera_pos - Vector2(1600.0, 1600.0), Vector2(3200.0, 3200.0))
	draw_rect(cover, ArtPalette.S1_DEEP_TRENCH, true)

	# 1. Painted sunlit tidepool background covering the visible viewport cleanly with gentle parallax
	if _OCEAN_BG_TEX != null:
		var tex_sz: Vector2 = _OCEAN_BG_TEX.get_size()
		var aspect: float = tex_sz.x / maxf(1.0, tex_sz.y)
		# Sized generously (~1080 x 2337) so edges never clip even at 0.70 zoom or during 1.2s zoom-out
		var bg_h: float = 2340.0
		var bg_w: float = maxf(1080.0, bg_h * aspect)
		var bg_size := Vector2(bg_w, bg_h)
		# Gentle parallax relative to world origin while keeping camera comfortably centered inside the image
		var parallax_offset: Vector2 = -_camera_pos * 0.15
		parallax_offset.x = clampf(parallax_offset.x, -160.0, 160.0)
		parallax_offset.y = clampf(parallax_offset.y, -260.0, 260.0)
		var bg_center: Vector2 = _camera_pos + parallax_offset
		var bg_rect := Rect2(bg_center - bg_size * 0.5, bg_size)
		draw_texture_rect(_OCEAN_BG_TEX, bg_rect, false, Color.WHITE)

	# 2. Two subtle distant drifting _SILHOUETTE_LEVIATHAN silhouettes for classic Spore depth scale
	_draw_deep_silhouettes()

	# 3. Ocean Current Streams (ultra-subtle delicate glowing flowing motes/sparkles — zero harsh arrows/lines!)
	var currents: Array = _extra_state.get("currents", _DEFAULT_CURRENTS)
	if currents.is_empty():
		currents = _DEFAULT_CURRENTS
	for c_item in currents:
		if c_item is Dictionary:
			_draw_ocean_current(c_item as Dictionary)

	# 4. Soft Translucent Kelp Stealth Rings (no clunky dark kelp sticks over the painted kelp!)
	var kelp_patches: Array = _extra_state.get("kelp_patches", _DEFAULT_KELP_PATCHES)
	if kelp_patches.is_empty():
		kelp_patches = _DEFAULT_KELP_PATCHES
	for k_idx in range(kelp_patches.size()):
		var kp = kelp_patches[k_idx]
		var k_pos: Vector2 = Vector2.ZERO
		var k_rad: float = 82.0
		if kp is Dictionary:
			k_pos = (kp as Dictionary).get("pos", Vector2.ZERO)
			k_rad = float((kp as Dictionary).get("radius", 82.0))
		elif kp is Vector2:
			k_pos = kp
		_draw_kelp_patch(k_pos, k_rad, k_idx)

	# 5. Soft Golden Caustic Sunbeam Pools (photosynthesis zones stay clearly readable)
	var sunbeams: Array = _extra_state.get("sunbeams", _DEFAULT_SUNBEAMS)
	if sunbeams.is_empty():
		sunbeams = _DEFAULT_SUNBEAMS
	for s_idx in range(sunbeams.size()):
		var sb = sunbeams[s_idx]
		if sb is Dictionary:
			_draw_sunbeam_zone(sb as Dictionary, s_idx)

	# 5b. Sculpted 2.5D Submerged Reef Rock Obstacles (EoS2 tactical cover)
	var rocks: Array = _extra_state.get("rocks", GameConfig.STAGE1_ROCKS)
	if rocks.is_empty():
		rocks = GameConfig.STAGE1_ROCKS
	for r_idx in range(rocks.size()):
		var rk = rocks[r_idx]
		if rk is Dictionary:
			_draw_stage1_rock(rk as Dictionary, r_idx)

	# 6. Northern Sunlit Shore (golden beacon ONLY when landfall_ready == true + subtle warm halo)
	var default_shore: Vector2 = _DEFAULT_SHORE_POS if _arena_radius >= 700.0 else Vector2(0.0, -_arena_radius * 0.89)
	var shore_pos: Vector2 = _extra_state.get("shore_pos", default_shore)
	var shore_r: float = float(_extra_state.get("shore_radius", _DEFAULT_SHORE_RADIUS))
	var landfall_ready: bool = bool(_extra_state.get("landfall_ready", false))
	_draw_northern_shore(shore_pos, shore_r, landfall_ready)

	# 7. Very subtle drifting plankton motes
	for i in range(0, _plankton_motes.size(), 2):
		var mote: Dictionary = _plankton_motes[i]
		var base_p: Vector2 = mote["pos"]
		var par: float = float(mote["parallax"])
		var ph: float = float(mote["phase"])
		var p: Vector2 = base_p - _camera_pos * par + Vector2(sin(_anim_t * 0.7 + ph) * 10.0, cos(_anim_t * 0.55 + ph) * 8.0)
		if p.length() < _arena_radius * 1.15:
			var tw: float = 0.14 + 0.14 * sin(_anim_t * 1.9 + ph)
			var t_id: int = int(mote["tint"])
			var mc: Color = ArtPalette.S1_SUNLIT_EMERALD if t_id == 0 else (ArtPalette.S1_CAUSTIC_GLOW if t_id == 1 else ArtPalette.S1_SUNBEAM_GOLD)
			mc.a = tw
			draw_circle(p, float(mote["size"]) * 0.95, mc)

	# 8. Very subtle drifting bokeh bubbles
	for i in range(0, _bubbles.size(), 2):
		var b: Dictionary = _bubbles[i]
		var dir: Vector2 = b["dir"]
		var base: Vector2 = dir * (_arena_radius * float(b["dist_frac"]))
		var rad: float = float(b["radius"]) * 0.85
		var spd: float = float(b["speed"])
		var ph: float = float(b["phase"])
		var drift := Vector2(sin(_anim_t * 0.68 + ph) * 16.0, -fmod(_anim_t * spd + ph * 45.0, 150.0) + 75.0)
		var p: Vector2 = base + drift - _camera_pos * 0.06
		if p.length() < _arena_radius + 70.0:
			draw_circle(p, rad, Color(0.86, 0.99, 1.0, 0.07))
			draw_arc(p, rad, 0.0, TAU, 16, Color(0.94, 1.0, 1.0, 0.18), 1.0, true)
			draw_circle(p + Vector2(-rad * 0.30, -rad * 0.32), maxf(1.0, rad * 0.22), Color(1.0, 1.0, 1.0, 0.36))

	# Ultra-delicate arena edge shimmer (keeps painted seabed uncluttered)
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 96, Color(0.80, 0.99, 1.0, 0.16), 2.0, true)


func _draw_deep_silhouettes() -> void:
	if _SILHOUETTE_LEVIATHAN == null:
		return
	var tex_sz: Vector2 = _SILHOUETTE_LEVIATHAN.get_size()
	if tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		return
	var silhouettes: Array[Dictionary] = [
		{"base": Vector2(-340.0, -180.0), "vel": Vector2(14.0, 2.2), "len": 320.0, "parallax": 0.22, "alpha": 0.14, "phase": 0.0},
		{"base": Vector2(260.0, 260.0), "vel": Vector2(-11.0, -1.8), "len": 250.0, "parallax": 0.18, "alpha": 0.14, "phase": 2.4},
	]
	var wrap_span: float = _arena_radius * 2.5
	for sh in silhouettes:
		var base: Vector2 = sh["base"]
		var vel: Vector2 = sh["vel"]
		var target_len: float = float(sh["len"])
		var par: float = float(sh["parallax"])
		var alpha: float = float(sh["alpha"])
		var ph: float = float(sh["phase"])
		var px: float = fposmod(base.x + _anim_t * vel.x + wrap_span * 0.5, wrap_span) - wrap_span * 0.5
		var py: float = fposmod(base.y + _anim_t * vel.y + wrap_span * 0.5, wrap_span) - wrap_span * 0.5
		var center: Vector2 = Vector2(px, py) - _camera_pos * par
		var rot: float = vel.angle() + sin(_anim_t * 0.36 + ph) * 0.05
		var flip_y: float = -1.0 if cos(rot) < -0.05 else 1.0
		var longest: float = maxf(tex_sz.x, tex_sz.y)
		var draw_sz: Vector2 = tex_sz * (target_len / longest)
		var tint := Color(0.06, 0.28, 0.38, alpha)
		draw_set_transform(center, rot, Vector2(1.0, flip_y))
		draw_texture_rect(_SILHOUETTE_LEVIATHAN, Rect2(-draw_sz * 0.5, draw_sz), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ocean_current(cur: Dictionary) -> void:
	var p0: Vector2 = cur.get("start", Vector2.ZERO)
	var p1: Vector2 = cur.get("end", Vector2.RIGHT * 100.0)
	var width: float = float(cur.get("width", 66.0))
	var diff: Vector2 = p1 - p0
	var length: float = diff.length()
	if length < 10.0:
		return
	var dir: Vector2 = diff / length
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var half_w: float = width * 0.5

	# Delicate glowing flowing motes & sparkles along current path (no harsh geometric lines or arrows)
	var mote_count: int = maxi(8, int(length / 86.0))
	for c in range(mote_count):
		var fc: float = float(c)
		var phase: float = fmod(fc / float(mote_count) + _anim_t * 0.26, 1.0)
		var fade: float = sin(phase * PI)
		var lat: float = sin(fc * 2.3 + _anim_t * 1.1) * (half_w * 0.68)
		var cp: Vector2 = p0 + dir * (phase * length) + perp * lat
		var mr: float = 1.9 + fmod(fc * 1.1, 2.0)
		draw_circle(cp, mr * 2.2, Color(0.68, 0.98, 1.0, 0.09 * fade))
		draw_circle(cp, mr, Color(0.92, 1.0, 1.0, 0.34 * fade))
		if c % 3 == 0:
			var trail_p: Vector2 = cp - dir * 10.0
			draw_circle(trail_p, mr * 0.65, Color(0.82, 1.0, 1.0, 0.18 * fade))


func _draw_kelp_patch(center: Vector2, radius: float, seed_idx: int) -> void:
	# Soft translucent emerald stealth glow (zero clunky sticks over the painted kelp!)
	var pulse: float = 0.88 + 0.12 * sin(_anim_t * 1.9 + float(seed_idx) * 1.3)
	draw_circle(center, radius * 1.02, Color(0.18, 0.78, 0.56, 0.08 * pulse))
	draw_circle(center, radius * 0.72, Color(0.24, 0.86, 0.62, 0.07 * pulse))
	draw_arc(center, radius * 0.94, 0.0, TAU, 36, Color(0.46, 0.96, 0.74, 0.16 * pulse), 1.6, true)


func _draw_sunbeam_zone(sb: Dictionary, idx: int) -> void:
	var pos: Vector2 = sb.get("pos", Vector2.ZERO)
	var rad: float = float(sb.get("radius", 115.0))
	var pulse: float = 0.88 + 0.12 * sin(_anim_t * 2.0 + float(idx) * 1.2)

	# Soft luminous golden caustic pool on seabed (clear photosynthesis readability without harsh lines)
	draw_circle(pos, rad * 1.04, Color(ArtPalette.S1_SUNBEAM_GOLD.r, ArtPalette.S1_SUNBEAM_GOLD.g, ArtPalette.S1_SUNBEAM_GOLD.b, 0.11 * pulse))
	draw_circle(pos, rad * 0.68, Color(1.0, 0.97, 0.82, 0.13 * pulse))

	# Gentle animated golden caustic ring
	var rp: float = fmod(_anim_t * 0.28 + float(idx) * 0.25, 1.0)
	var cr: float = lerpf(rad * 0.28, rad * 0.96, rp)
	var ca: float = sin(rp * PI) * 0.22
	draw_arc(pos, cr, 0.0, TAU, 36, Color(1.0, 0.96, 0.74, ca), 1.8, true)

	# Soft rising sunlit sparkles inside the pool
	for sp in range(4):
		var sp_phase: float = fmod(_anim_t * 0.38 + float(sp) * 0.25 + float(idx) * 0.31, 1.0)
		var sx: float = cos(float(sp) * 2.4 + float(idx)) * rad * 0.56 + sin(_anim_t * 1.5 + float(sp)) * 7.0
		var sy: float = lerpf(rad * 0.32, -rad * 0.50, sp_phase)
		var sa: float = sin(sp_phase * PI) * 0.55
		draw_circle(pos + Vector2(sx, sy), 2.4, Color(1.0, 0.98, 0.82, sa))


func _draw_stage1_rock(rk: Dictionary, seed_idx: int) -> void:
	var pos: Vector2 = rk.get("pos", Vector2.ZERO)
	var r: float = maxf(16.0, float(rk.get("radius", 34.0)))
	var tint_key: String = String(rk.get("tint", "teal"))

	var base_col: Color
	var mid_col: Color
	var top_col: Color
	var rim_col: Color
	var tuft_col: Color
	match tint_key:
		"slate":
			base_col = Color(0.18, 0.31, 0.40, 0.90)
			mid_col = Color(0.28, 0.44, 0.54, 0.92)
			top_col = Color(0.46, 0.64, 0.72, 0.92)
			rim_col = Color(0.76, 0.94, 1.0, 0.65)
			tuft_col = Color(0.98, 0.62, 0.74, 0.82)
		"olive":
			base_col = Color(0.19, 0.33, 0.30, 0.90)
			mid_col = Color(0.30, 0.48, 0.40, 0.92)
			top_col = Color(0.50, 0.68, 0.54, 0.92)
			rim_col = Color(0.84, 0.98, 0.82, 0.62)
			tuft_col = Color(1.0, 0.74, 0.46, 0.82)
		_: # "teal"
			base_col = Color(0.12, 0.33, 0.40, 0.90)
			mid_col = Color(0.20, 0.48, 0.56, 0.92)
			top_col = Color(0.38, 0.69, 0.74, 0.92)
			rim_col = Color(0.78, 0.99, 1.0, 0.68)
			tuft_col = Color(0.44, 0.95, 0.76, 0.82)

	var fi: float = float(seed_idx)
	var sides: int = 9
	var rot_base: float = fi * 0.87

	# Soft underwater drop shadow + subtle aqua displacement halo
	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(r * 0.14, r * 0.24), r * 1.12, r * 0.92, 0.28)
	draw_circle(pos, r * 1.10, Color(0.56, 0.96, 1.0, 0.08))

	# Outer sculpted submerged boulder polygon
	var outer_pts := PackedVector2Array()
	var mid_pts := PackedVector2Array()
	var top_pts := PackedVector2Array()
	for i in range(sides):
		var a: float = rot_base + TAU * float(i) / float(sides)
		var jitter: float = 0.86 + 0.16 * sin(fi * 2.1 + float(i) * 2.3) + 0.06 * cos(fi * 1.4 - float(i) * 1.7)
		var pt_dir := Vector2(cos(a), sin(a))
		outer_pts.append(pos + pt_dir * (r * jitter))
		mid_pts.append(pos + Vector2(-r * 0.07, -r * 0.09) + pt_dir * (r * jitter * 0.78))
		top_pts.append(pos + Vector2(-r * 0.16, -r * 0.18) + pt_dir * (r * jitter * 0.50))

	var clean_outer: PackedVector2Array = SupercellDraw.clean_polygon(outer_pts)
	var clean_mid: PackedVector2Array = SupercellDraw.clean_polygon(mid_pts)
	var clean_top: PackedVector2Array = SupercellDraw.clean_polygon(top_pts)

	if clean_outer.size() >= 3:
		draw_colored_polygon(clean_outer, base_col)
		# Soft translucent rim border instead of harsh dark sticker outline
		var closed_outer := PackedVector2Array(clean_outer)
		closed_outer.append(clean_outer[0])
		draw_polyline(closed_outer, Color(0.06, 0.20, 0.28, 0.42), 2.0, true)

	if clean_mid.size() >= 3:
		draw_colored_polygon(clean_mid, mid_col)

	if clean_top.size() >= 3:
		draw_colored_polygon(clean_top, top_col)

	# Sunlit top-left highlight arc / facet rim
	var hi_pts := PackedVector2Array()
	for i in range(4):
		var ha: float = PI * 0.92 + float(i) * 0.38
		var hj: float = 0.82 + 0.08 * sin(fi + float(i) * 1.9)
		hi_pts.append(pos + Vector2(cos(ha), sin(ha)) * (r * hj * 0.88))
	draw_polyline(hi_pts, rim_col, 2.4, true)
	draw_circle(pos + Vector2(-r * 0.28, -r * 0.32), r * 0.11, Color(1.0, 1.0, 0.98, 0.45))

	# Subtle organic reef pores / texture pits
	var pore_dark := Color(base_col.r * 0.72, base_col.g * 0.76, base_col.b * 0.82, 0.46)
	var pore_light := Color(rim_col.r, rim_col.g, rim_col.b, 0.20)
	for p_i in range(4):
		var pa: float = fi * 1.7 + float(p_i) * 1.65
		var pd: float = r * (0.28 + 0.30 * fmod(fi * 0.37 + float(p_i) * 0.29, 1.0))
		var pp: Vector2 = pos + Vector2(cos(pa), sin(pa)) * pd
		var pr: float = r * (0.07 + 0.04 * float(p_i % 2))
		draw_circle(pp, pr, pore_dark)
		draw_circle(pp + Vector2(-pr * 0.25, -pr * 0.25), pr * 0.45, pore_light)

	# Tiny sprouting swaying coral / algae tufts on sunlit edges
	var tuft_count: int = 2 + (seed_idx % 2)
	for t_i in range(tuft_count):
		var ta: float = rot_base + float(t_i) * 2.25 + 0.4
		var base_tp: Vector2 = pos + Vector2(cos(ta), sin(ta)) * (r * 0.80)
		var out_dir := Vector2(cos(ta), sin(ta))
		var sway: float = sin(_anim_t * 2.2 + fi * 1.3 + float(t_i)) * 3.0
		var perp := Vector2(-out_dir.y, out_dir.x)
		var tip_a: Vector2 = base_tp + out_dir * (r * 0.24) + perp * (sway + 4.0)
		var tip_b: Vector2 = base_tp + out_dir * (r * 0.20) + perp * (sway - 4.0)
		draw_line(base_tp, tip_a, tuft_col, 2.6, true)
		draw_line(base_tp, tip_b, tuft_col, 2.2, true)
		draw_circle(tip_a, 2.6, Color(minf(1.0, tuft_col.r + 0.14), minf(1.0, tuft_col.g + 0.14), minf(1.0, tuft_col.b + 0.14), 0.90))
		draw_circle(tip_b, 2.1, Color(minf(1.0, tuft_col.r + 0.14), minf(1.0, tuft_col.g + 0.14), minf(1.0, tuft_col.b + 0.14), 0.86))


func _draw_northern_shore(pos: Vector2, rad: float, landfall_ready: bool) -> void:
	# Subtle warm sunlit halo always hinting at the northern sunlit shallows
	var warm_pulse: float = 0.88 + 0.12 * sin(_anim_t * 2.6)
	draw_circle(pos, rad * 1.15, Color(1.0, 0.92, 0.66, 0.09 * warm_pulse))

	if not landfall_ready:
		return

	# Golden beacon ONLY when landfall_ready == true
	var font: Font = UITheme.get_bold_font()
	var pulse: float = 0.86 + 0.14 * sin(_anim_t * 4.5)
	draw_circle(pos, rad * (1.22 * pulse), Color(ArtPalette.S1_SHORE_BEACON.r, ArtPalette.S1_SHORE_BEACON.g, ArtPalette.S1_SHORE_BEACON.b, 0.24))
	draw_circle(pos, rad * 0.78, Color(ArtPalette.S1_SUNLIT_EMERALD.r, ArtPalette.S1_SUNLIT_EMERALD.g, ArtPalette.S1_SUNLIT_EMERALD.b, 0.20))

	for b in range(3):
		var bp: float = fmod(_anim_t * 0.68 + float(b) * 0.33, 1.0)
		var br: float = lerpf(rad * 0.35, rad * 1.48, bp)
		var ba: float = (1.0 - bp) * 0.78
		var bcol: Color = ArtPalette.S1_SHORE_BEACON if (b % 2 == 0) else ArtPalette.S1_SUNLIT_EMERALD
		bcol.a = ba
		draw_arc(pos, br, 0.0, TAU, 44, bcol, 3.2 * (1.0 - bp * 0.4), true)

	draw_arc(pos, rad, 0.0, TAU, 44, Color(ArtPalette.GOLD.r, ArtPalette.GOLD.g, ArtPalette.GOLD.b, 0.68), 2.4, true)
	SupercellDraw.draw_star(self, pos + Vector2(0.0, -14.0), 14.0 * pulse, 6.5 * pulse, 4, ArtPalette.GOLD, Color(0.28, 0.18, 0.04, 0.50), 1.5, _anim_t * 1.4)
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, 26.0), "登岸浅滩", 18, ArtPalette.GOLD, ArtPalette.SOFT_OUTLINE_OCEAN, 3)


func _draw_bg_dna_silhouette(center: Vector2, length: float, rot: float) -> void:
	var up: Vector2 = Vector2(0.0, -1.0).rotated(rot)
	var side: Vector2 = Vector2(1.0, 0.0).rotated(rot)
	var strand_a := PackedVector2Array()
	var strand_b := PackedVector2Array()
	var col_a := Color(1.0, 0.88, 0.42, 0.10)
	var col_b := Color(0.52, 0.96, 1.0, 0.10)
	for i in range(9):
		var t: float = float(i) / 8.0
		var y: float = lerpf(-length, length, t)
		var w: float = sin(t * TAU + _anim_t * 0.8) * 16.0
		var pa: Vector2 = center + up * y + side * w
		var pb: Vector2 = center + up * y - side * w
		strand_a.append(pa)
		strand_b.append(pb)
		if i > 0 and i < 8:
			draw_line(pa, pb, Color(0.85, 0.97, 1.0, 0.08), 2.0, true)
	draw_polyline(strand_a, col_a, 3.0, true)
	draw_polyline(strand_b, col_b, 3.0, true)


func _draw_stage2_continent() -> void:
	var cover := Rect2(_camera_pos - Vector2(1300.0, 1300.0), Vector2(2600.0, 2600.0))
	draw_rect(cover, ArtPalette.S2_OUTER, true)

	# Sunlit emerald continent disc
	draw_circle(Vector2.ZERO, _arena_radius + 14.0, ArtPalette.S2_PATH_RIM)
	draw_circle(Vector2.ZERO, _arena_radius, ArtPalette.S2_INNER)

	# Soft low-noise checkerboard sunlit meadow tiles inside continent
	var tile_sz: float = 92.0
	for gx in range(-5, 6):
		for gy in range(-5, 6):
			if (gx + gy) % 2 == 0:
				var c := Vector2(float(gx) * tile_sz, float(gy) * tile_sz)
				if c.length() < _arena_radius - 52.0:
					var rect := Rect2(c - Vector2(tile_sz * 0.44, tile_sz * 0.44), Vector2(tile_sz * 0.88, tile_sz * 0.88))
					var rpts: PackedVector2Array = SupercellDraw.make_rounded_rect_points(rect, 18.0, 3)
					if rpts.size() >= 3:
						draw_colored_polygon(rpts, ArtPalette.S2_TILE_ALT)

	# Stylized rounded contour terrace rings
	draw_arc(Vector2.ZERO, _arena_radius * 0.72, 0.0, TAU, 64, Color(0.20, 0.56, 0.31, 0.25), 4.0, true)
	draw_arc(Vector2.ZERO, _arena_radius * 0.48, 0.0, TAU, 56, Color(0.70, 0.96, 0.62, 0.20), 3.0, true)

	# Warm sunlit sandy trails radiating from the central Obelisk Sanctuary
	for k in range(4):
		var ang: float = float(k) * PI * 0.5 + PI * 0.25
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var p1: Vector2 = dir * 130.0
		var p2: Vector2 = dir * (_arena_radius - 32.0)
		draw_line(p1, p2, ArtPalette.S2_PATH_RIM, 38.0, true)
		draw_line(p1, p2, ArtPalette.S2_PATH_WARM, 30.0, true)
		draw_circle(p2, 16.0, ArtPalette.S2_PATH_WARM)

	# Ancient stone sanctuary ring around Central Civilization Obelisk (r = 165 transfer aura)
	var sanc_r: float = 165.0
	draw_circle(Vector2.ZERO, sanc_r, Color(0.87, 0.76, 0.47, 0.26))
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, sanc_r, Color(1.0, 0.88, 0.38, 0.52), 3.0, 28, _anim_t * 0.14)
	# Carved stone plinth circle
	SupercellDraw.draw_outlined_circle(self, Vector2.ZERO, 66.0, ArtPalette.S2_STONE, ArtPalette.OUTLINE, 3.0, false)
	draw_circle(Vector2.ZERO, 54.0, ArtPalette.S2_STONE_LIGHT)
	for st in range(8):
		var a: float = TAU * float(st) / 8.0
		var p: Vector2 = Vector2(cos(a), sin(a)) * 58.0
		draw_circle(p, 4.0, Color(1.0, 0.85, 0.32, 0.65))

	# Continent perimeter border
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 72, ArtPalette.OUTLINE, 4.0, true)
	draw_arc(Vector2.ZERO, _arena_radius - 5.0, 0.0, TAU, 72, Color(0.96, 0.92, 0.66, 0.55), 3.0, true)

	# Decorative Supercell trees, bushes, boulders & wildflowers outside border
	for mp in _meadow_props:
		var pos: Vector2 = mp["pos"]
		var sc: float = mp["scale"]
		var kind: int = mp["kind"]
		var ph: float = mp["phase"]
		match kind:
			0: # Chunky sunlit tree
				SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(3.0, 14.0 * sc), 24.0 * sc, 11.0 * sc, 0.28)
				SupercellDraw.draw_outlined_circle(self, pos, 22.0 * sc, ArtPalette.S2_BUSH, ArtPalette.OUTLINE, 2.8, true)
				draw_circle(pos + Vector2(-6.0 * sc, -6.0 * sc), 10.0 * sc, ArtPalette.S2_INNER)
			1: # Rounded bush cluster
				SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(2.0, 9.0 * sc), 18.0 * sc, 8.0 * sc, 0.24)
				SupercellDraw.draw_outlined_circle(self, pos + Vector2(-8.0 * sc, 2.0), 12.0 * sc, ArtPalette.S2_BUSH, ArtPalette.OUTLINE, 2.4, false)
				SupercellDraw.draw_outlined_circle(self, pos + Vector2(7.0 * sc, 1.0), 11.0 * sc, ArtPalette.S2_INNER, ArtPalette.OUTLINE, 2.4, true)
			2: # Smooth rounded boulder
				SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(2.0, 8.0 * sc), 16.0 * sc, 7.0 * sc, 0.26)
				SupercellDraw.draw_outlined_ellipse(self, pos, 15.0 * sc, 11.0 * sc, 0.15, ArtPalette.S2_STONE, ArtPalette.OUTLINE, 2.5, true)
			3: # Tiny wildflower patch
				var sway: float = sin(_anim_t * 2.0 + ph) * 2.0
				var fp: Vector2 = pos + Vector2(sway, 0.0)
				draw_circle(fp, 5.0 * sc, ArtPalette.S2_ACCENT)
				draw_circle(fp + Vector2(7.0 * sc, 4.0 * sc), 4.0 * sc, Color("#FFF7ED"))


func _draw_stage3_orbit() -> void:
	var cover := Rect2(_camera_pos - Vector2(1200.0, 1200.0), Vector2(2400.0, 2400.0))
	draw_rect(cover, ArtPalette.S3_OUTER, true)

	# Deep indigo atmospheric nebula wash behind the planet
	draw_circle(Vector2(-140.0, -180.0), 340.0, Color(0.14, 0.26, 0.56, 0.26))
	draw_circle(Vector2(180.0, 160.0), 300.0, Color(0.28, 0.16, 0.52, 0.24))
	draw_circle(Vector2.ZERO, 245.0, Color(0.12, 0.45, 0.78, 0.18))

	# Sparkling starfield
	_draw_starfield(0.12, false)

	# Glowing orbital patrol tracks (shuttle cruises between r=155 and r=235)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, 124.0, Color(0.38, 0.78, 1.0, 0.30), 2.0, 24, _anim_t * 0.08)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, 185.0, Color(0.56, 0.88, 1.0, 0.22), 2.0, 32, -_anim_t * 0.06)
	draw_arc(Vector2.ZERO, 240.0, 0.0, TAU, 72, Color(0.35, 0.72, 1.0, 0.16), 2.0, true)

	# Outer defensive radar boundary ring
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 72, Color(0.35, 0.76, 1.0, 0.38), 3.0, true)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, _arena_radius - 12.0, Color(1.0, 0.42, 0.42, 0.22), 2.0, 36, _anim_t * 0.1)


func _draw_stage4_cosmos() -> void:
	var cover := Rect2(_camera_pos - Vector2(1400.0, 1400.0), Vector2(2800.0, 2800.0))
	draw_rect(cover, ArtPalette.S4_OUTER, true)

	# Lush multi-layered cosmic nebula clouds
	var clouds: Array[Dictionary] = [
		{"pos": Vector2(-280.0, -240.0), "r": 360.0, "col": Color(0.55, 0.16, 0.46, 0.22)},
		{"pos": Vector2(290.0, -220.0), "r": 340.0, "col": Color(0.10, 0.48, 0.56, 0.20)},
		{"pos": Vector2(-260.0, 260.0), "r": 350.0, "col": Color(0.36, 0.15, 0.62, 0.24)},
		{"pos": Vector2(270.0, 270.0), "r": 320.0, "col": Color(0.18, 0.36, 0.66, 0.22)},
		{"pos": Vector2.ZERO, "r": 290.0, "col": Color(0.45, 0.20, 0.60, 0.24)},
	]
	for cl in clouds:
		var cp: Vector2 = cl["pos"] - _camera_pos * 0.08
		var cr: float = cl["r"]
		var cc: Color = cl["col"]
		draw_circle(cp, cr, cc)
		var inner_c := Color(cc.r * 1.15, cc.g * 1.15, cc.b * 1.15, cc.a * 0.7)
		draw_circle(cp + Vector2(24.0, -18.0), cr * 0.62, inner_c)

	# Parallax twinkling stars
	_draw_starfield(0.18, true)

	# Warp lane constellations linking the 4 Alien World quadrants to the Supernova Nexus
	var quad_pts: Array[Vector2] = [
		Vector2(-330.0, -330.0),
		Vector2(330.0, -330.0),
		Vector2(330.0, 330.0),
		Vector2(-330.0, 330.0),
	]
	for i in range(4):
		var qp: Vector2 = quad_pts[i]
		var qn: Vector2 = quad_pts[(i + 1) % 4]
		draw_line(Vector2.ZERO, qp, Color(0.85, 0.62, 1.0, 0.16), 2.2, true)
		draw_line(qp, qn, Color(0.45, 0.78, 1.0, 0.11), 1.8, true)

	# Central blazing Supernova Nexus swirl under Void Dreadnought Boss
	var nexus_pulse: float = 1.0 + sin(_anim_t * 2.8) * 0.07
	draw_circle(Vector2.ZERO, 145.0 * nexus_pulse, Color(0.68, 0.22, 0.92, 0.14))
	draw_circle(Vector2.ZERO, 96.0 * nexus_pulse, Color(1.0, 0.78, 0.30, 0.16))
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, 128.0, Color(1.0, 0.84, 0.36, 0.34), 2.6, 18, _anim_t * 0.45)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, 84.0, Color(0.92, 0.46, 1.0, 0.42), 2.2, 14, -_anim_t * 0.7)
	# Swirling spiral arms
	for arm in range(4):
		var arm_pts := PackedVector2Array()
		var base_a: float = float(arm) * PI * 0.5 + _anim_t * 0.5
		for k in range(10):
			var frac: float = float(k) / 9.0
			var a: float = base_a + frac * 1.45
			var rad: float = 22.0 + frac * 108.0
			arm_pts.append(Vector2(cos(a), sin(a)) * rad)
		draw_polyline(arm_pts, Color(1.0, 0.84, 0.42, 0.22), 3.0, true)

	# Cosmic sector outer boundary
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 84, Color(0.86, 0.48, 1.0, 0.42), 4.0, true)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, _arena_radius - 12.0, Color(1.0, 0.84, 0.38, 0.28), 2.0, 42, -_anim_t * 0.08)


func _draw_starfield(parallax: float, cosmic_tint: bool) -> void:
	for st in _stars:
		var base_p: Vector2 = st["pos"]
		var p: Vector2 = base_p - _camera_pos * parallax
		var ph: float = st["phase"]
		var sz: float = st["size"]
		var tw: float = 0.55 + 0.45 * sin(_anim_t * 2.4 + ph)
		var col: Color = Color(0.94, 0.97, 1.0, tw)
		if cosmic_tint:
			var t_id: int = st["tint"]
			if t_id == 1:
				col = Color(1.0, 0.86, 0.58, tw)
			elif t_id == 2:
				col = Color(0.58, 0.94, 1.0, tw)
			elif t_id == 3:
				col = Color(0.95, 0.65, 1.0, tw)
		draw_circle(p, sz * (0.75 + tw * 0.35), col)
		if st["sparkle"]:
			var arm: float = sz * (2.2 + tw * 1.4)
			draw_line(p - Vector2(arm, 0.0), p + Vector2(arm, 0.0), Color(col.r, col.g, col.b, tw * 0.7), 1.3, true)
			draw_line(p - Vector2(0.0, arm), p + Vector2(0.0, arm), Color(col.r, col.g, col.b, tw * 0.7), 1.3, true)


func _draw_zoom_transition(t: float) -> void:
	# Epic 1.2s scale zoom-out warp: radial star streaks + expanding golden/cyan DNA rings + nova flash
	var center: Vector2 = _camera_pos
	var intensity: float = sin(t * PI)

	# Radial star-streak speed lines
	var streak_count: int = 24
	for i in range(streak_count):
		var a: float = TAU * float(i) / float(streak_count) + t * 0.35
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var r0: float = lerpf(40.0, 320.0, t) + float(i % 3) * 28.0
		var r1: float = r0 + 85.0 + intensity * 120.0
		var col: Color = ArtPalette.GOLD if (i % 2 == 0) else ArtPalette.QUANTUM_PRIMARY
		col.a = intensity * 0.72
		draw_line(center + dir * r0, center + dir * r1, col, 3.2, true)

	# 3 expanding concentric DNA-celebration zoom rings
	for ring in range(3):
		var local_t: float = clampf(t * 1.35 - float(ring) * 0.16, 0.0, 1.0)
		if local_t <= 0.0 or local_t >= 1.0:
			continue
		var rad: float = lerpf(28.0, 560.0, local_t)
		var ring_alpha: float = sin(local_t * PI) * 0.85
		var col: Color = ArtPalette.GOLD if (ring % 2 == 0) else ArtPalette.S1_ACCENT
		col.a = ring_alpha
		draw_arc(center, rad, 0.0, TAU, 64, col, 7.0 * (1.0 - local_t * 0.5), true)
		# Double-helix nodes riding along the zoom ring
		var nodes: int = 12
		for n in range(nodes):
			var na: float = TAU * float(n) / float(nodes) + local_t * 2.2
			var wobble: float = sin(na * 4.0 + local_t * 8.0) * 12.0
			var np: Vector2 = center + Vector2(cos(na), sin(na)) * (rad + wobble)
			draw_circle(np, 4.5, Color(1.0, 0.96, 0.82, ring_alpha))

	# Smooth golden-white peak transition bloom at t = 0.5
	var peak: float = pow(maxf(0.0, 1.0 - absf(t - 0.5) * 3.0), 2.0)
	if peak > 0.01:
		draw_circle(center, 620.0, Color(1.0, 0.96, 0.84, peak * 0.55))
