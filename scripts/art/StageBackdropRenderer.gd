class_name StageBackdropRenderer
extends Node2D

## Renders all 4 distinct Supercell-styled worlds (Tidepool, Continent,
## Planetary Orbit, Cosmic Sector) plus the dramatic 1.2s Seamless Scale
## Zoom-Out Transition with expanding DNA rings and warp streaks.

const WATER_CAUSTICS_SHADER_PATH := "res://assets/shaders/water_caustics.gdshader"
const _WATER_CAUSTICS_SHADER: Shader = preload("res://assets/shaders/water_caustics.gdshader")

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
	_caustic_mat.set_shader_parameter("time_scale", 0.62)
	_caustic_mat.set_shader_parameter("wave_density", 11.0)
	_caustic_mat.set_shader_parameter("caustic_intensity", 0.20)
	_caustic_overlay = ColorRect.new()
	_caustic_overlay.name = "WaterCausticsOverlay"
	_caustic_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caustic_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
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
	var cover := Rect2(_camera_pos - Vector2(1500.0, 1500.0), Vector2(3000.0, 3000.0))
	draw_rect(cover, ArtPalette.S1_DEEP_TRENCH, true)

	# 1. Multi-depth ocean gradient: sunlit shallow turquoise at north/top -> mid-reef teal -> deep abyssal navy at south/bottom
	var band_count: int = 12
	var span_y: float = _arena_radius * 2.35
	var top_y: float = -_arena_radius * 1.18
	var band_h: float = span_y / float(band_count)
	var span_w: float = _arena_radius * 2.80
	for b in range(band_count):
		var frac: float = float(b) / float(band_count - 1)
		var band_col: Color
		if frac < 0.45:
			band_col = ArtPalette.S1_SHALLOW_CYAN.lerp(ArtPalette.S1_MID_REEF, frac / 0.45)
		else:
			band_col = ArtPalette.S1_MID_REEF.lerp(ArtPalette.S1_DEEP_TRENCH, (frac - 0.45) / 0.55)
		draw_rect(Rect2(-span_w * 0.5, top_y + float(b) * band_h, span_w, band_h + 2.0), band_col, true)

	# Sunlit shallow emerald lagoon bloom near northern half
	draw_circle(Vector2(0.0, -_arena_radius * 0.52), _arena_radius * 0.72, Color(ArtPalette.S1_SUNLIT_EMERALD.r, ArtPalette.S1_SUNLIT_EMERALD.g, ArtPalette.S1_SUNLIT_EMERALD.b, 0.16))
	draw_circle(Vector2(0.0, -_arena_radius * 0.78), _arena_radius * 0.48, Color(ArtPalette.S1_SHALLOW_CYAN.r, ArtPalette.S1_SHALLOW_CYAN.g, ArtPalette.S1_SHALLOW_CYAN.b, 0.22))
	# Deep abyssal trench shadow glow in southern deep water
	draw_circle(Vector2(0.0, _arena_radius * 0.58), _arena_radius * 0.62, Color(0.02, 0.06, 0.16, 0.26))

	# Soft seabed depth contour rings
	draw_arc(Vector2.ZERO, _arena_radius * 0.74, 0.0, TAU, 72, Color(0.45, 0.90, 0.96, 0.09), 4.0, true)
	draw_arc(Vector2.ZERO, _arena_radius * 0.44, 0.0, TAU, 60, Color(0.55, 0.96, 1.0, 0.11), 3.0, true)

	# 2. Procedural water-surface refraction caustic light web (brighter in shallow north)
	for cc in _caustic_cells:
		var dir: Vector2 = cc["dir"]
		var d_frac: float = float(cc["dist_frac"])
		var ph: float = float(cc["phase"])
		var drift := Vector2(sin(_anim_t * 0.65 + ph) * 24.0, cos(_anim_t * 0.52 + ph * 1.3) * 18.0)
		var p: Vector2 = dir * (_arena_radius * d_frac) + drift
		var depth_f: float = clampf(1.0 - (p.y + _arena_radius) / (_arena_radius * 2.0), 0.22, 1.0)
		var rx: float = float(cc["rx"]) * (0.88 + 0.16 * sin(_anim_t * 1.1 + ph))
		var ry: float = float(cc["ry"]) * (0.88 + 0.16 * cos(_anim_t * 0.95 + ph))
		var rot: float = float(cc["rot"]) + sin(_anim_t * 0.38 + ph) * 0.18
		var cpts: PackedVector2Array = SupercellDraw.make_ellipse_points(p, rx, ry, 14, rot)
		var ring_pts := PackedVector2Array(cpts)
		ring_pts.append(cpts[0])
		draw_colored_polygon(cpts, Color(ArtPalette.S1_CAUSTIC_GLOW.r, ArtPalette.S1_CAUSTIC_GLOW.g, ArtPalette.S1_CAUSTIC_GLOW.b, 0.042 * depth_f))
		draw_polyline(ring_pts, Color(ArtPalette.S1_CAUSTIC_GLOW.r, ArtPalette.S1_CAUSTIC_GLOW.g, ArtPalette.S1_CAUSTIC_GLOW.b, 0.11 * depth_f), 2.0, true)

	# Drifting faint golden DNA double-helix silhouettes in deep background
	for h in range(4):
		var fh: float = float(h)
		var ang: float = fh * PI * 0.5 + 0.4
		var center: Vector2 = Vector2(cos(ang), sin(ang)) * (_arena_radius * 0.46)
		center += Vector2(sin(_anim_t * 0.4 + fh) * 18.0, cos(_anim_t * 0.35 + fh) * 14.0)
		_draw_bg_dna_silhouette(center, 66.0, ang + 0.6 + sin(_anim_t * 0.3 + fh) * 0.15)

	# Gentle sunlit caustic ripple rings
	for r in range(4):
		var phase: float = fmod(_anim_t * 0.22 + float(r) * 0.25, 1.0)
		var ring_r: float = lerpf(55.0, _arena_radius * 0.92, phase)
		var alpha: float = sin(phase * PI) * 0.11
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 56, Color(0.70, 0.98, 1.0, alpha), 3.0, true)

	# 3. Ocean Current Streams (3 warm speed lanes with flowing ribbons & directional chevron bubbles)
	var currents: Array = _extra_state.get("currents", _DEFAULT_CURRENTS)
	if currents.is_empty():
		currents = _DEFAULT_CURRENTS
	for c_item in currents:
		if c_item is Dictionary:
			_draw_ocean_current(c_item as Dictionary)

	# 4. Swaying Kelp Forest Patches (6 emerald shelter zones)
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

	# 5. Diagonal Tyndall Sunbeam Zones (aligned with the 4 photosynthesis/solar recharge zones)
	var sunbeams: Array = _extra_state.get("sunbeams", _DEFAULT_SUNBEAMS)
	if sunbeams.is_empty():
		sunbeams = _DEFAULT_SUNBEAMS
	for s_idx in range(sunbeams.size()):
		var sb = sunbeams[s_idx]
		if sb is Dictionary:
			_draw_sunbeam_zone(sb as Dictionary, s_idx)

	# 6. Northern Sunlit Shore (landfall beach & golden-emerald beacon when landfall_ready)
	var default_shore: Vector2 = _DEFAULT_SHORE_POS if _arena_radius >= 700.0 else Vector2(0.0, -_arena_radius * 0.89)
	var shore_pos: Vector2 = _extra_state.get("shore_pos", default_shore)
	var shore_r: float = float(_extra_state.get("shore_radius", _DEFAULT_SHORE_RADIUS))
	var landfall_ready: bool = bool(_extra_state.get("landfall_ready", false))
	_draw_northern_shore(shore_pos, shore_r, landfall_ready)

	# 7. Parallax depth plankton motes
	for mote in _plankton_motes:
		var base_p: Vector2 = mote["pos"]
		var par: float = float(mote["parallax"])
		var ph: float = float(mote["phase"])
		var p: Vector2 = base_p - _camera_pos * par + Vector2(sin(_anim_t * 0.8 + ph) * 10.0, cos(_anim_t * 0.6 + ph) * 8.0)
		if p.length() < _arena_radius * 1.15:
			var tw: float = 0.28 + 0.25 * sin(_anim_t * 2.1 + ph)
			var t_id: int = int(mote["tint"])
			var mc: Color = ArtPalette.S1_SUNLIT_EMERALD if t_id == 0 else (ArtPalette.S1_CAUSTIC_GLOW if t_id == 1 else ArtPalette.S1_SUNBEAM_GOLD)
			mc.a = tw
			draw_circle(p, float(mote["size"]), mc)

	# 8. Floating translucent plankton bubbles
	for b in _bubbles:
		var dir: Vector2 = b["dir"]
		var base: Vector2 = dir * (_arena_radius * float(b["dist_frac"]))
		var rad: float = float(b["radius"])
		var spd: float = float(b["speed"])
		var ph: float = float(b["phase"])
		var drift := Vector2(sin(_anim_t * 0.72 + ph) * 16.0, -fmod(_anim_t * spd + ph * 45.0, 150.0) + 75.0)
		var p: Vector2 = base + drift
		if p.length() < _arena_radius + 70.0:
			draw_circle(p, rad, Color(0.55, 0.96, 1.0, 0.14))
			draw_arc(p, rad, 0.0, TAU, 16, Color(0.80, 0.99, 1.0, 0.34), 1.6, true)
			draw_circle(p + Vector2(-rad * 0.32, -rad * 0.34), maxf(1.2, rad * 0.24), Color(1.0, 1.0, 1.0, 0.60))

	# 9. Soft reef rim & decorative rocks/corals outside arena_radius (leaving northern shore clear!)
	draw_arc(Vector2.ZERO, _arena_radius + 16.0, 0.0, TAU, 88, ArtPalette.S1_REEF, 32.0, true)
	for st in _reef_stones:
		var a: float = float(st["angle"])
		# Leave northern shoreline archway open so sandy beach feels inviting
		var dir := Vector2(cos(a), sin(a))
		if dir.y < -0.92 and absf(dir.x) < 0.30:
			continue
		var r_off: float = float(st["r_off"])
		var sr: float = float(st["radius"])
		var p: Vector2 = dir * (_arena_radius + r_off + sr * 0.45)
		var ck: int = int(st["coral_kind"])
		var col: Color = ArtPalette.S1_CORAL_PINK if ck == 0 else (ArtPalette.S1_CORAL_ORANGE if ck == 3 else ArtPalette.S1_REEF_TOP)
		SupercellDraw.draw_outlined_circle(self, p, sr, col, ArtPalette.S1_DEEP_TRENCH, 2.8, true)

	# Crisp glowing current perimeter ring
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 88, Color(0.46, 0.94, 1.0, 0.48), 4.5, true)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, _arena_radius - 12.0, Color(0.75, 0.99, 1.0, 0.26), 2.2, 42, _anim_t * 0.12)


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

	# Soft translucent cyan-white channel ribbon
	var ribbon := PackedVector2Array([
		p0 + perp * half_w,
		p1 + perp * half_w,
		p1 - perp * half_w,
		p0 - perp * half_w,
	])
	draw_colored_polygon(ribbon, Color(ArtPalette.S1_CURRENT_FLOW.r, ArtPalette.S1_CURRENT_FLOW.g, ArtPalette.S1_CURRENT_FLOW.b, 0.11))
	draw_line(p0 + perp * half_w, p1 + perp * half_w, Color(0.72, 0.98, 1.0, 0.22), 2.2, true)
	draw_line(p0 - perp * half_w, p1 - perp * half_w, Color(0.72, 0.98, 1.0, 0.22), 2.2, true)

	# 3 flowing wavy streamlines inside the current
	for lane in [-0.55, 0.0, 0.55]:
		var pts := PackedVector2Array()
		var segs: int = 16
		for s in range(segs + 1):
			var frac: float = float(s) / float(segs)
			var wave: float = sin(frac * TAU * 2.5 - _anim_t * 4.5 + lane * 2.1) * 5.5
			pts.append(p0 + dir * (frac * length) + perp * (lane * half_w * 0.85 + wave))
		var line_a: float = 0.24 if absf(lane) < 0.1 else 0.15
		draw_polyline(pts, Color(0.84, 0.99, 1.0, line_a), 2.6 if absf(lane) < 0.1 else 1.8, true)

	# Animated directional chevron arrows & rushing current bubbles
	var chev_count: int = maxi(4, int(length / 135.0))
	for c in range(chev_count):
		var phase: float = fmod(float(c) / float(chev_count) + _anim_t * 0.28, 1.0)
		var fade: float = sin(phase * PI)
		var cp: Vector2 = p0 + dir * (phase * length)
		var chev := PackedVector2Array([
			cp - dir * 10.0 + perp * (half_w * 0.42),
			cp + dir * 10.0,
			cp - dir * 10.0 - perp * (half_w * 0.42),
		])
		draw_polyline(chev, Color(0.86, 1.0, 1.0, 0.52 * fade), 3.4, true)
		# Tiny racing stream bubble alongside chevron
		var bp: Vector2 = cp - dir * 18.0 + perp * (sin(float(c) * 2.3) * half_w * 0.52)
		draw_circle(bp, 3.6, Color(0.85, 1.0, 1.0, 0.46 * fade))


func _draw_kelp_patch(center: Vector2, radius: float, seed_idx: int) -> void:
	# Soft emerald stealth shelter disc + subtle dashed hiding-zone indicator
	draw_circle(center, radius, Color(ArtPalette.S1_KELP_DARK.r, ArtPalette.S1_KELP_DARK.g, ArtPalette.S1_KELP_DARK.b, 0.34))
	draw_circle(center, radius * 0.72, Color(ArtPalette.S1_KELP_MID.r, ArtPalette.S1_KELP_MID.g, ArtPalette.S1_KELP_MID.b, 0.22))
	SupercellDraw.draw_dashed_circle(self, center, radius, Color(ArtPalette.S1_KELP_HALO.r, ArtPalette.S1_KELP_HALO.g, ArtPalette.S1_KELP_HALO.b, 0.48), 2.4, 20, _anim_t * 0.18 + float(seed_idx))

	# Seabed moss stones anchoring the kelp patch
	for r_i in range(3):
		var ra: float = float(seed_idx) * 1.4 + float(r_i) * 2.1
		var rp: Vector2 = center + Vector2(cos(ra) * radius * 0.28, sin(ra) * radius * 0.24 + radius * 0.18)
		SupercellDraw.draw_outlined_ellipse(self, rp, 13.0, 8.5, ra * 0.2, Color("#14494E"), ArtPalette.S1_DEEP_TRENCH, 2.0, false)

	# 8 layered swaying emerald kelp fronds with wavy leaves
	var frond_count: int = 8
	for f in range(frond_count):
		var ff: float = float(f)
		var base_ang: float = float(seed_idx) * 0.9 + TAU * ff / float(frond_count)
		var base_dist: float = radius * (0.18 + fmod(ff * 0.29, 0.46))
		var anchor: Vector2 = center + Vector2(cos(base_ang) * base_dist, sin(base_ang) * base_dist * 0.72 + radius * 0.22)
		var height: float = radius * (0.62 + fmod(ff * 0.19, 0.42))
		var phase: float = float(seed_idx) * 1.7 + ff * 0.85
		var col: Color = ArtPalette.S1_KELP_LIGHT if (f % 3 == 0) else (ArtPalette.S1_KELP_MID if (f % 2 == 0) else ArtPalette.S1_KELP_DARK)
		col.a = 0.86

		var stem := PackedVector2Array()
		var segs: int = 6
		for s in range(segs):
			var t: float = float(s) / float(segs - 1)
			var sway: float = sin(_anim_t * 2.15 + phase - t * 2.0) * (15.0 * t)
			var pt: Vector2 = anchor + Vector2(sway, -height * t)
			stem.append(pt)
			# Small swaying kelp blades along mid/upper stalk
			if s >= 2 and s < segs - 1:
				var leaf_side: float = 1.0 if (s % 2 == 0) else -1.0
				var leaf_c: Vector2 = pt + Vector2(leaf_side * 9.0, -2.0)
				SupercellDraw.draw_outlined_ellipse(self, leaf_c, 9.5, 4.2, leaf_side * 0.35 + sway * 0.015, col, ArtPalette.S1_DEEP_TRENCH, 1.4, false)

		draw_polyline(stem, ArtPalette.S1_DEEP_TRENCH, 6.2, true)
		draw_polyline(stem, col, 3.8, true)


func _draw_sunbeam_zone(sb: Dictionary, idx: int) -> void:
	var pos: Vector2 = sb.get("pos", Vector2.ZERO)
	var rad: float = float(sb.get("radius", 115.0))
	var sway: float = sin(_anim_t * 0.72 + float(idx) * 1.5) * 16.0
	var pulse: float = 0.88 + 0.12 * sin(_anim_t * 2.4 + float(idx) * 1.2)

	# Diagonal Tyndall sunbeam shaft streaming down from upper-left ocean surface
	var top_origin: Vector2 = pos + Vector2(-210.0 + sway, -430.0)
	var outer_shaft := PackedVector2Array([
		top_origin + Vector2(-rad * 0.62, 0.0),
		top_origin + Vector2(rad * 0.62, 0.0),
		pos + Vector2(rad * 1.04, 18.0),
		pos + Vector2(-rad * 1.04, 18.0),
	])
	var inner_shaft := PackedVector2Array([
		top_origin + Vector2(-rad * 0.30, 0.0),
		top_origin + Vector2(rad * 0.30, 0.0),
		pos + Vector2(rad * 0.56, 8.0),
		pos + Vector2(-rad * 0.56, 8.0),
	])
	draw_colored_polygon(outer_shaft, Color(ArtPalette.S1_SUNBEAM_GOLD.r, ArtPalette.S1_SUNBEAM_GOLD.g, ArtPalette.S1_SUNBEAM_GOLD.b, 0.085 * pulse))
	draw_colored_polygon(inner_shaft, Color(1.0, 0.99, 0.86, 0.11 * pulse))

	# Bright sunlit pool on seabed so players instantly recognize photosynthesis / solar recharge zone
	draw_circle(pos, rad, Color(ArtPalette.S1_SUNBEAM_GOLD.r, ArtPalette.S1_SUNBEAM_GOLD.g, ArtPalette.S1_SUNBEAM_GOLD.b, 0.16 * pulse))
	draw_circle(pos, rad * 0.68, Color(0.84, 1.0, 0.92, 0.17 * pulse))

	# Shimmering animated surface caustic rings inside the sunbeam circle
	for r_i in range(2):
		var rp: float = fmod(_anim_t * 0.36 + float(r_i) * 0.5 + float(idx) * 0.2, 1.0)
		var cr: float = lerpf(rad * 0.24, rad * 0.96, rp)
		var ca: float = sin(rp * PI) * 0.38
		draw_arc(pos, cr, 0.0, TAU, 36, Color(1.0, 0.97, 0.72, ca), 2.8, true)

	# Rotating dashed golden-cyan solar recharge border
	SupercellDraw.draw_dashed_circle(self, pos, rad, Color(1.0, 0.93, 0.52, 0.60 * pulse), 2.6, 22, _anim_t * 0.22 + float(idx))

	# Rising sunlit sparkles inside the beam
	for sp in range(5):
		var sp_phase: float = fmod(_anim_t * 0.45 + float(sp) * 0.2 + float(idx) * 0.31, 1.0)
		var sx: float = cos(float(sp) * 2.4 + float(idx)) * rad * 0.58 + sin(_anim_t * 1.8 + float(sp)) * 8.0
		var sy: float = lerpf(rad * 0.35, -rad * 0.55, sp_phase)
		var sa: float = sin(sp_phase * PI) * 0.75
		draw_circle(pos + Vector2(sx, sy), 3.0, Color(1.0, 0.98, 0.78, sa))


func _draw_northern_shore(pos: Vector2, rad: float, landfall_ready: bool) -> void:
	# Shallow sunlit turquoise reef shelf
	draw_circle(pos, rad * 1.38, Color(ArtPalette.S1_SUNLIT_EMERALD.r, ArtPalette.S1_SUNLIT_EMERALD.g, ArtPalette.S1_SUNLIT_EMERALD.b, 0.24))

	# Warm golden sandy beach bank (curved layered sand ellipses)
	SupercellDraw.draw_outlined_ellipse(self, pos + Vector2(0.0, -28.0), rad * 1.24, rad * 0.74, 0.0, ArtPalette.S1_SHORE_SAND, ArtPalette.S1_REEF, 3.2, false)
	var inner_sand: PackedVector2Array = SupercellDraw.make_ellipse_points(pos + Vector2(0.0, -40.0), rad * 0.98, rad * 0.54, 24, 0.0)
	draw_colored_polygon(inner_sand, ArtPalette.S1_SHORE_SAND_LIGHT)

	# Small cute coastal pebbles & coral starfish on the sandbar
	SupercellDraw.draw_outlined_circle(self, pos + Vector2(-rad * 0.52, -46.0), 8.5, Color("#CBD5E1"), ArtPalette.S1_OUTER, 2.0, true)
	SupercellDraw.draw_outlined_circle(self, pos + Vector2(rad * 0.48, -50.0), 7.0, Color("#E2E8F0"), ArtPalette.S1_OUTER, 1.8, true)
	SupercellDraw.draw_star(self, pos + Vector2(rad * 0.26, -34.0), 9.0, 4.2, 5, ArtPalette.S1_CORAL_ORANGE, ArtPalette.OUTLINE, 1.6, 0.3)

	# Gentle animated lapping shoreline wave foam arcs
	for w in range(3):
		var wave_p: float = fmod(_anim_t * 0.42 + float(w) * 0.33, 1.0)
		var wave_r: float = lerpf(rad * 0.78, rad * 1.20, wave_p)
		var wave_a: float = sin(wave_p * PI) * 0.65
		draw_arc(pos + Vector2(0.0, -24.0), wave_r, 0.22, PI - 0.22, 28, Color(ArtPalette.S1_SHORE_FOAM.r, ArtPalette.S1_SHORE_FOAM.g, ArtPalette.S1_SHORE_FOAM.b, wave_a), 3.6, true)

	var font: Font = UITheme.get_bold_font()
	if landfall_ready:
		# Epic pulsing golden-emerald beacon calling the Ocean Sovereign to step onto land!
		var pulse: float = 0.85 + 0.15 * sin(_anim_t * 5.0)
		draw_circle(pos, rad * (1.16 * pulse), Color(ArtPalette.S1_SHORE_BEACON.r, ArtPalette.S1_SHORE_BEACON.g, ArtPalette.S1_SHORE_BEACON.b, 0.24))
		draw_circle(pos, rad * 0.76, Color(ArtPalette.S1_SUNLIT_EMERALD.r, ArtPalette.S1_SUNLIT_EMERALD.g, ArtPalette.S1_SUNLIT_EMERALD.b, 0.28))

		# Expanding golden-emerald beacon rings
		for b in range(3):
			var bp: float = fmod(_anim_t * 0.75 + float(b) * 0.33, 1.0)
			var br: float = lerpf(rad * 0.35, rad * 1.48, bp)
			var ba: float = (1.0 - bp) * 0.88
			var bcol: Color = ArtPalette.S1_SHORE_BEACON if (b % 2 == 0) else ArtPalette.TITAN_PRIMARY
			bcol.a = ba
			draw_arc(pos, br, 0.0, TAU, 48, bcol, 4.2 * (1.0 - bp * 0.4), true)

		SupercellDraw.draw_dashed_circle(self, pos, rad, ArtPalette.GOLD, 3.6, 24, _anim_t * 0.85)
		SupercellDraw.draw_star(self, pos + Vector2(0.0, -14.0), 16.0 * pulse, 7.5 * pulse, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.4, _anim_t * 1.6)
		SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, 26.0), "登岸浅滩", 18, ArtPalette.GOLD, ArtPalette.OUTLINE, 5)
	else:
		SupercellDraw.draw_dashed_circle(self, pos, rad * 0.96, Color(ArtPalette.S1_SHORE_FOAM.r, ArtPalette.S1_SHORE_FOAM.g, ArtPalette.S1_SHORE_FOAM.b, 0.32), 2.0, 20, _anim_t * 0.14)
		SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, 22.0), "登岸浅滩", 13, Color(0.92, 0.98, 1.0, 0.62), ArtPalette.S1_DEEP_TRENCH, 3)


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
