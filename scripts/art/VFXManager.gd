class_name VFXManager
extends Node2D

## Lightweight batched procedural VFX renderer (ZERO child nodes, ZERO leaks).
## Handles stylized Supercell starbursts, cartoon puffs, shockwave rings,
## laser/energy beams, evolution golden nova fanfares, floating outlined text,
## and camera shake impulse queries.

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _floats: Array[Dictionary] = []
var _sonar_waves: Array[Dictionary] = []

var _shake_amp: float = 0.0
var _shake_time: float = 0.0
var _shake_phase: float = 0.0
var _rng_seed: int = 1337


func step(dt: float) -> void:
	var dirty: bool = false

	# Update particles
	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["t"] = float(p["t"]) + dt
		if float(p["t"]) >= float(p["dur"]):
			_particles.remove_at(i)
		else:
			var vel: Vector2 = p["vel"]
			p["pos"] = Vector2(p["pos"]) + vel * dt
			p["vel"] = vel * maxf(0.0, 1.0 - float(p["drag"]) * dt)
			p["rot"] = float(p["rot"]) + float(p["spin"]) * dt
		dirty = true
		i -= 1

	# Update expanding shockwave rings
	i = _rings.size() - 1
	while i >= 0:
		var r: Dictionary = _rings[i]
		r["t"] = float(r["t"]) + dt
		if float(r["t"]) >= float(r["dur"]):
			_rings.remove_at(i)
		dirty = true
		i -= 1

	# Update bio-sonar traveling waves
	i = _sonar_waves.size() - 1
	while i >= 0:
		var sw: Dictionary = _sonar_waves[i]
		sw["t"] = float(sw["t"]) + dt
		if float(sw["t"]) >= float(sw["dur"]):
			var has_target: bool = bool(sw.get("has_target", false))
			if has_target:
				spawn_ring(sw["to"], sw["color"], 72.0, 0.34)
				spawn_ring(sw["to"], ArtPalette.S1_SONAR_GOLD, 48.0, 0.28)
			_sonar_waves.remove_at(i)
		dirty = true
		i -= 1

	# Update beams
	i = _beams.size() - 1
	while i >= 0:
		var b: Dictionary = _beams[i]
		b["t"] = float(b["t"]) + dt
		if float(b["t"]) >= float(b["dur"]):
			_beams.remove_at(i)
		dirty = true
		i -= 1

	# Update floating outlined text
	i = _floats.size() - 1
	while i >= 0:
		var f: Dictionary = _floats[i]
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) >= float(f["dur"]):
			_floats.remove_at(i)
		else:
			f["pos"] = Vector2(f["pos"]) + Vector2(0.0, -46.0 * dt)
		dirty = true
		i -= 1

	# Decay camera shake
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - dt)
		_shake_phase += dt * 48.0
		if _shake_time <= 0.0:
			_shake_amp = 0.0

	if dirty:
		queue_redraw()


func clear_all() -> void:
	_particles.clear()
	_rings.clear()
	_beams.clear()
	_floats.clear()
	_sonar_waves.clear()
	_shake_amp = 0.0
	_shake_time = 0.0
	queue_redraw()


func add_shake(amplitude: float = 6.0, duration: float = 0.18) -> void:
	_shake_amp = maxf(_shake_amp, amplitude)
	_shake_time = maxf(_shake_time, duration)


func get_shake_offset() -> Vector2:
	if _shake_time <= 0.0 or _shake_amp <= 0.01:
		return Vector2.ZERO
	var strength: float = _shake_amp * minf(1.0, _shake_time * 6.0)
	return Vector2(sin(_shake_phase * 1.7), cos(_shake_phase * 2.3)) * strength


func spawn_burst(pos: Vector2, color: Color, count: int = 12, radius: float = 32.0) -> void:
	var n: int = clampi(count, 1, 40)
	for k in range(n):
		var a: float = TAU * float(k) / float(n) + _randf(-0.22, 0.22)
		var spd: float = radius * _randf(2.2, 4.4)
		var kind: String = "star" if (k % 3 == 0) else "puff"
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * spd,
			"size": _randf(4.5, 9.5),
			"color": ArtPalette.lighten(color, 0.25) if (k % 2 == 0) else color,
			"kind": kind,
			"rot": _randf(0.0, TAU),
			"spin": _randf(-6.0, 6.0),
			"drag": 4.2,
			"t": 0.0,
			"dur": _randf(0.28, 0.52),
		})
	queue_redraw()


func spawn_ring(pos: Vector2, color: Color, max_radius: float = 120.0, duration: float = 0.36) -> void:
	_rings.append({
		"pos": pos,
		"color": color,
		"max_r": maxf(12.0, max_radius),
		"t": 0.0,
		"dur": maxf(0.08, duration),
		"width": clampf(max_radius * 0.055, 3.5, 9.0),
	})
	queue_redraw()


func spawn_sonar_wave(pos: Vector2, target_pos: Vector2, color: Color = ArtPalette.S1_SONAR_CYAN) -> void:
	# Expanding double cyan-gold sonar rings at emitter
	spawn_ring(pos, color, 155.0, 0.56)
	spawn_ring(pos, ArtPalette.S1_SONAR_GOLD, 112.0, 0.44)

	var diff: Vector2 = target_pos - pos
	var dist: float = diff.length()
	var has_target: bool = dist > 18.0
	var travel_dur: float = clampf(dist / 680.0, 0.32, 0.85) if has_target else 0.52
	_sonar_waves.append({
		"from": pos,
		"to": target_pos,
		"color": color,
		"has_target": has_target,
		"t": 0.0,
		"dur": travel_dur,
	})
	queue_redraw()


func spawn_float_text(pos: Vector2, text: String, color: Color) -> void:
	if text.is_empty():
		return
	_floats.append({
		"pos": pos,
		"text": text,
		"color": color,
		"t": 0.0,
		"dur": 0.85,
	})
	queue_redraw()


func spawn_beam(from_pos: Vector2, to_pos: Vector2, color: Color, width: float = 4.0, duration: float = 0.20) -> void:
	_beams.append({
		"from": from_pos,
		"to": to_pos,
		"color": color,
		"width": maxf(1.5, width),
		"t": 0.0,
		"dur": maxf(0.05, duration),
	})
	queue_redraw()


func spawn_evolution_fanfare(pos: Vector2, accent: Color) -> void:
	# Multi-ring golden + affinity nova explosion with starburst confetti!
	spawn_ring(pos, ArtPalette.GOLD, 165.0, 0.55)
	spawn_ring(pos, accent, 125.0, 0.44)
	spawn_ring(pos, Color.WHITE, 92.0, 0.32)
	spawn_burst(pos, ArtPalette.GOLD, 16, 64.0)
	spawn_burst(pos, accent, 14, 48.0)
	add_shake(7.5, 0.24)
	queue_redraw()


func spawn_absorb_ripple(pos: Vector2, color: Color) -> void:
	spawn_ring(pos, color, 42.0, 0.24)
	spawn_burst(pos, color, 5, 18.0)


func spawn_warp_streaks(pos: Vector2, color: Color = ArtPalette.QUANTUM_PRIMARY) -> void:
	for i in range(12):
		var a: float = TAU * float(i) / 12.0
		var dir := Vector2(cos(a), sin(a))
		spawn_beam(pos + dir * 24.0, pos + dir * 135.0, color, 3.2, 0.26)


func _draw() -> void:
	# 1. Expanding shockwave rings
	for r in _rings:
		var frac: float = clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - frac, 3.0)
		var rad: float = lerpf(8.0, float(r["max_r"]), ease_out)
		var alpha: float = (1.0 - frac) * 0.90
		var col: Color = r["color"]
		var pos: Vector2 = r["pos"]
		var w: float = float(r["width"]) * (1.0 - frac * 0.55)
		draw_arc(pos, rad, 0.0, TAU, 40, Color(col.r, col.g, col.b, alpha * 0.35), w * 2.1, true)
		draw_arc(pos, rad, 0.0, TAU, 40, Color(col.r, col.g, col.b, alpha), w, true)
		draw_arc(pos, rad, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, alpha * 0.65), maxf(1.2, w * 0.35), true)

	# 1b. Bio-sonar traveling directional pulse arcs
	for sw in _sonar_waves:
		var frac: float = clampf(float(sw["t"]) / float(sw["dur"]), 0.0, 1.0)
		var col: Color = sw["color"]
		var p0: Vector2 = sw["from"]
		var p1: Vector2 = sw["to"]
		var has_target: bool = bool(sw.get("has_target", false))
		var alpha: float = sin(frac * PI) * 0.95
		if has_target:
			var diff: Vector2 = p1 - p0
			var dist: float = diff.length()
			var ang: float = diff.angle()
			var dir: Vector2 = diff / maxf(1.0, dist)
			# Subtle faint bio-sonar guide line linking caller and kin
			draw_line(p0, p1, Color(col.r, col.g, col.b, alpha * 0.22), 2.2, true)
			# 3 nested curved sonar wave fronts racing along the trajectory
			for echo in range(3):
				var ef: float = clampf(frac - float(echo) * 0.11, 0.0, 1.0)
				if ef <= 0.01:
					continue
				var ea: float = (1.0 - float(echo) * 0.28) * (1.0 - ef * 0.25)
				var wave_center: Vector2 = p0 + dir * (ef * dist)
				var arc_r: float = 28.0 + ef * 24.0 - float(echo) * 6.0
				var ecol: Color = ArtPalette.S1_SONAR_GOLD if echo == 1 else col
				draw_arc(wave_center - dir * arc_r * 0.55, arc_r, ang - 0.72, ang + 0.72, 18, Color(ecol.r, ecol.g, ecol.b, ea * 0.36), 8.5, true)
				draw_arc(wave_center - dir * arc_r * 0.55, arc_r, ang - 0.72, ang + 0.72, 18, Color(ecol.r, ecol.g, ecol.b, ea), 4.0, true)
				draw_arc(wave_center - dir * arc_r * 0.55, arc_r, ang - 0.55, ang + 0.55, 14, Color(1.0, 1.0, 1.0, ea * 0.78), 1.6, true)
		else:
			# Omnidirectional extra bio-sonar echo ring
			var rad: float = lerpf(16.0, 210.0, 1.0 - pow(1.0 - frac, 2.5))
			draw_arc(p0, rad, 0.0, TAU, 44, Color(col.r, col.g, col.b, (1.0 - frac) * 0.85), 4.2, true)

	# 2. Glowing laser & lightning beams
	for b in _beams:
		var frac: float = clampf(float(b["t"]) / float(b["dur"]), 0.0, 1.0)
		var alpha: float = 1.0 - frac
		var col: Color = b["color"]
		var p0: Vector2 = b["from"]
		var p1: Vector2 = b["to"]
		var w: float = float(b["width"]) * (1.0 - frac * 0.45)
		draw_line(p0, p1, Color(col.r, col.g, col.b, alpha * 0.36), w * 2.6, true)
		draw_line(p0, p1, Color(col.r, col.g, col.b, alpha), w, true)
		draw_line(p0, p1, Color(1.0, 1.0, 1.0, alpha * 0.90), maxf(1.2, w * 0.42), true)
		draw_circle(p1, w * 1.15, Color(1.0, 1.0, 1.0, alpha * 0.85))

	# 3. Cartoon starbursts & puffy particles
	for p in _particles:
		var frac: float = clampf(float(p["t"]) / float(p["dur"]), 0.0, 1.0)
		var sc: float = 1.0 - frac * 0.72
		var alpha: float = 1.0 - frac * frac
		var sz: float = float(p["size"]) * sc
		var col: Color = p["color"]
		col.a = alpha
		var out_c := Color(ArtPalette.OUTLINE.r, ArtPalette.OUTLINE.g, ArtPalette.OUTLINE.b, alpha * 0.85)
		var pos: Vector2 = p["pos"]
		if String(p["kind"]) == "star":
			SupercellDraw.draw_star(self, pos, sz * 1.25, sz * 0.50, 4, col, out_c, 1.6, float(p["rot"]))
		else:
			draw_circle(pos, sz + 1.5, out_c)
			draw_circle(pos, sz, col)
			draw_circle(pos + Vector2(-sz * 0.25, -sz * 0.25), maxf(1.0, sz * 0.32), Color(1.0, 1.0, 1.0, alpha * 0.65))

	# 4. Crisp Supercell outlined floating pop-up text
	var font: Font = UITheme.get_bold_font()
	for f in _floats:
		var frac: float = clampf(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
		var alpha: float = 1.0 if frac < 0.62 else clampf(1.0 - (frac - 0.62) / 0.38, 0.0, 1.0)
		var col: Color = f["color"]
		col.a = alpha
		var out_c := Color(ArtPalette.OUTLINE.r, ArtPalette.OUTLINE.g, ArtPalette.OUTLINE.b, alpha)
		var pop_sz: int = 16 if frac < 0.14 else 14
		SupercellDraw.draw_outlined_text(self, font, f["pos"], String(f["text"]), pop_sz, col, out_c, 4)


func _randf(lo: float, hi: float) -> float:
	_rng_seed = (_rng_seed * 1103515245 + 12345) & 0x7fffffff
	var u: float = float(_rng_seed) / float(0x7fffffff)
	return lerpf(lo, hi, u)
