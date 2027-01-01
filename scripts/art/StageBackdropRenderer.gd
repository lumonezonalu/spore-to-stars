class_name StageBackdropRenderer
extends Node2D

## Renders all 4 distinct Supercell-styled worlds (Tidepool, Continent,
## Planetary Orbit, Cosmic Sector) plus the dramatic 1.2s Seamless Scale
## Zoom-Out Transition with expanding DNA rings and warp streaks.

var _stage: int = 1
var _camera_pos: Vector2 = Vector2.ZERO
var _anim_t: float = 0.0
var _transition_t: float = 0.0
var _from_stage: int = 1
var _to_stage: int = 1
var _arena_radius: float = 420.0

# Deterministic decorative seeds (zero per-frame allocations)
var _stars: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _meadow_props: Array[Dictionary] = []
var _reef_stones: Array[Dictionary] = []


func _init() -> void:
	_build_deterministic_decor()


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

	# Deterministic plankton bubbles for Stage 1
	_bubbles.clear()
	for i in range(38):
		var fi: float = float(i)
		var ang: float = fmod(fi * 1.917, TAU)
		var dist: float = 45.0 + fmod(fi * 59.3, 410.0)
		_bubbles.append({
			"base": Vector2(cos(ang), sin(ang)) * dist,
			"radius": 4.5 + fmod(fi * 3.17, 11.5),
			"speed": 9.0 + fmod(fi * 2.7, 14.0),
			"phase": fmod(fi * 1.37, TAU),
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

	# Deterministic reef rim stones for Stage 1
	_reef_stones.clear()
	for i in range(36):
		var fi: float = float(i)
		var ang: float = TAU * (fi / 36.0)
		_reef_stones.append({
			"angle": ang,
			"r_off": 12.0 + fmod(fi * 17.3, 38.0),
			"radius": 18.0 + fmod(fi * 11.9, 26.0),
			"coral": (i % 5 == 0),
		})


func set_stage_state(
	stage: int,
	camera_pos: Vector2,
	anim_t: float,
	transition_t: float,
	from_stage: int,
	to_stage: int,
	arena_radius: float
) -> void:
	_stage = stage
	_camera_pos = camera_pos
	_anim_t = anim_t
	_transition_t = clampf(transition_t, 0.0, 1.0)
	_from_stage = from_stage
	_to_stage = to_stage
	_arena_radius = maxf(120.0, arena_radius)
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
	var cover := Rect2(_camera_pos - Vector2(1200.0, 1200.0), Vector2(2400.0, 2400.0))
	draw_rect(cover, ArtPalette.S1_OUTER, true)

	# Concentric luminous shallow-water gradient
	var layers: int = 5
	for i in range(layers):
		var frac: float = 1.0 - float(i) / float(layers)
		var rad: float = _arena_radius * (0.28 + frac * 0.88)
		var col: Color = ArtPalette.S1_INNER.lerp(ArtPalette.S1_LIGHT, (1.0 - frac) * 0.58)
		col.a = 0.42
		draw_circle(Vector2.ZERO, rad, col)

	# Drifting faint golden DNA double-helix silhouettes in deep background
	for h in range(4):
		var fh: float = float(h)
		var ang: float = fh * PI * 0.5 + 0.4
		var center: Vector2 = Vector2(cos(ang), sin(ang)) * (_arena_radius * 0.48)
		center += Vector2(sin(_anim_t * 0.4 + fh) * 18.0, cos(_anim_t * 0.35 + fh) * 14.0)
		_draw_bg_dna_silhouette(center, 58.0, ang + 0.6 + sin(_anim_t * 0.3 + fh) * 0.15)

	# Diagonal sunlit caustic water shafts
	for s in range(5):
		var fs: float = float(s)
		var sway: float = sin(_anim_t * 0.55 + fs * 1.4) * 32.0
		var x0: float = -340.0 + fs * 170.0 + sway
		var shaft := PackedVector2Array([
			Vector2(x0 - 38.0, -520.0),
			Vector2(x0 + 42.0, -520.0),
			Vector2(x0 + 185.0, 520.0),
			Vector2(x0 + 85.0, 520.0),
		])
		draw_colored_polygon(shaft, Color(0.60, 0.97, 1.0, 0.065))

	# Gentle sunlit caustic ripple rings
	for r in range(4):
		var phase: float = fmod(_anim_t * 0.24 + float(r) * 0.25, 1.0)
		var ring_r: float = lerpf(40.0, _arena_radius * 0.92, phase)
		var alpha: float = sin(phase * PI) * 0.14
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 48, Color(0.70, 0.98, 1.0, alpha), 3.0, true)

	# Floating translucent plankton bubbles
	for b in _bubbles:
		var base: Vector2 = b["base"]
		var rad: float = b["radius"]
		var spd: float = b["speed"]
		var ph: float = b["phase"]
		var drift := Vector2(sin(_anim_t * 0.7 + ph) * 14.0, -fmod(_anim_t * spd + ph * 40.0, 120.0) + 60.0)
		var p: Vector2 = base + drift
		if p.length() < _arena_radius + 80.0:
			draw_circle(p, rad, Color(0.55, 0.96, 1.0, 0.15))
			draw_arc(p, rad, 0.0, TAU, 16, Color(0.78, 0.99, 1.0, 0.34), 1.6, true)
			draw_circle(p + Vector2(-rad * 0.32, -rad * 0.34), maxf(1.2, rad * 0.24), Color(1.0, 1.0, 1.0, 0.58))

	# Soft reef rim & decorative rocks outside arena_radius
	draw_arc(Vector2.ZERO, _arena_radius + 14.0, 0.0, TAU, 72, ArtPalette.S1_REEF, 28.0, true)
	for st in _reef_stones:
		var a: float = st["angle"]
		var r_off: float = st["r_off"]
		var sr: float = st["radius"]
		var p: Vector2 = Vector2(cos(a), sin(a)) * (_arena_radius + r_off + sr * 0.45)
		var col: Color = Color("#F472B6") if st["coral"] else ArtPalette.S1_REEF_TOP
		SupercellDraw.draw_outlined_circle(self, p, sr, col, ArtPalette.S1_OUTER, 2.5, true)

	# Crisp glowing current perimeter ring
	draw_arc(Vector2.ZERO, _arena_radius, 0.0, TAU, 72, Color(0.50, 0.96, 1.0, 0.52), 4.5, true)
	SupercellDraw.draw_dashed_circle(self, Vector2.ZERO, _arena_radius - 10.0, Color(0.75, 0.99, 1.0, 0.28), 2.0, 32, _anim_t * 0.15)


func _draw_bg_dna_silhouette(center: Vector2, length: float, rot: float) -> void:
	var up: Vector2 = Vector2(0.0, -1.0).rotated(rot)
	var side: Vector2 = Vector2(1.0, 0.0).rotated(rot)
	var strand_a := PackedVector2Array()
	var strand_b := PackedVector2Array()
	var col_a := Color(1.0, 0.88, 0.42, 0.12)
	var col_b := Color(0.52, 0.96, 1.0, 0.12)
	for i in range(9):
		var t: float = float(i) / 8.0
		var y: float = lerpf(-length, length, t)
		var w: float = sin(t * TAU + _anim_t * 0.8) * 16.0
		var pa: Vector2 = center + up * y + side * w
		var pb: Vector2 = center + up * y - side * w
		strand_a.append(pa)
		strand_b.append(pb)
		if i > 0 and i < 8:
			draw_line(pa, pb, Color(0.85, 0.97, 1.0, 0.09), 2.0, true)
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
