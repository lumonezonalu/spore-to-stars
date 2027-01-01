class_name WorldEntityRenderer
extends Node2D

## Renders all stage-specific world entities, projectiles, Stage 2 Civilization Obelisk,
## Stage 4 Alien Worlds, the 2-phase Void Dreadnought Boss, and navigation guide arrows.

var _state: Dictionary = {}


func set_world_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()


func _draw() -> void:
	if _state.is_empty():
		return

	var stage: int = int(_state.get("stage", 1))
	var anim_t: float = float(_state.get("anim_t", 0.0))
	var player_pos: Vector2 = _state.get("player_pos", Vector2.ZERO)

	# Stage 2: Central Civilization Obelisk
	if stage == 2:
		var ob: Dictionary = _state.get("obelisk", {})
		if not ob.is_empty():
			_draw_obelisk(ob, anim_t)

	# Stage 4: 4 distinct Alien Worlds
	if stage == 4:
		var worlds: Array = _state.get("alien_worlds", [])
		for w in worlds:
			if w is Dictionary:
				_draw_alien_world(w, anim_t)

	# All dynamic entities
	var entities: Array = _state.get("entities", [])
	for ent in entities:
		if ent is Dictionary:
			_draw_entity(ent, anim_t)

	# Projectiles (drawn crisply above entities)
	var projectiles: Array = _state.get("projectiles", [])
	for proj in projectiles:
		if proj is Dictionary:
			_draw_projectile(proj, anim_t)

	# Directional navigation guide arrow (toward Obelisk or nearest unharvested Alien World)
	if bool(_state.get("guide_active", false)):
		var g_target: Vector2 = _state.get("guide_target", Vector2.ZERO)
		var g_col: Color = _state.get("guide_color", ArtPalette.GOLD)
		_draw_guide_arrow(player_pos, g_target, g_col, anim_t)


# ==============================================================================
# STAGE 2: CENTRAL CIVILIZATION OBELISK
# ==============================================================================

func _draw_obelisk(ob: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = ob.get("pos", Vector2.ZERO)
	var energy: float = float(ob.get("energy", 0.0))
	var target: float = maxf(1.0, float(ob.get("target", 120.0)))
	var ratio: float = clampf(energy / target, 0.0, 1.0)
	var beam_active: bool = bool(ob.get("beam_active", false))
	var player_pos: Vector2 = ob.get("player_pos", Vector2.ZERO)

	# Energy transfer beam from player to Obelisk
	if beam_active:
		var mid: Vector2 = (player_pos + pos) * 0.5 + Vector2(0.0, -14.0)
		var wobble: float = sin(anim_t * 24.0) * 6.0
		var perp: Vector2 = (pos - player_pos).normalized().rotated(PI * 0.5)
		var pts := PackedVector2Array([player_pos, mid + perp * wobble, pos])
		draw_polyline(pts, Color(1.0, 0.84, 0.25, 0.35), 14.0, true)
		draw_polyline(pts, ArtPalette.GOLD, 6.5, true)
		draw_polyline(pts, Color.WHITE, 2.5, true)

	# Progress charge ring around plinth
	SupercellDraw.draw_ring_arc(self, pos, 50.0, ratio, ArtPalette.GOLD, 6.0, Color(0.08, 0.12, 0.22, 0.55))

	# Base shadow + tiered plinth
	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, 20.0), 34.0, 14.0, 0.32)
	var base_hex: PackedVector2Array = SupercellDraw.make_regular_polygon(pos + Vector2(0.0, 6.0), 28.0, 6, 0.0)
	SupercellDraw.draw_outlined_polygon(self, base_hex, ArtPalette.S2_STONE, ArtPalette.OUTLINE, 3.0)

	# Obelisk stone spire (2.5D tapered monolith)
	var spire := PackedVector2Array([
		pos + Vector2(0.0, -54.0),
		pos + Vector2(15.0, -34.0),
		pos + Vector2(19.0, 12.0),
		pos + Vector2(-19.0, 12.0),
		pos + Vector2(-15.0, -34.0),
	])
	SupercellDraw.draw_outlined_polygon(self, spire, ArtPalette.S2_STONE_LIGHT, ArtPalette.OUTLINE, 3.2)

	# Rising golden rune core bar inside Obelisk
	var core_h: float = lerpf(8.0, 38.0, ratio)
	var core_rect := Rect2(pos + Vector2(-6.0, 6.0 - core_h), Vector2(12.0, core_h))
	draw_rect(core_rect, ArtPalette.GOLD, true)
	draw_rect(Rect2(pos + Vector2(-3.0, 6.0 - core_h), Vector2(4.0, core_h)), Color("#FFFBEB"), true)

	# Golden capstone crystal pulsing faster as charge increases
	var pulse: float = 1.0 + sin(anim_t * (4.0 + ratio * 6.0)) * 0.14
	var cap_pos: Vector2 = pos + Vector2(0.0, -48.0)
	draw_circle(cap_pos, (14.0 + ratio * 12.0) * pulse, Color(1.0, 0.85, 0.25, 0.24 + ratio * 0.28))
	SupercellDraw.draw_crystal_icon(self, cap_pos, 11.5 * pulse, ArtPalette.GOLD)

	# Progress label
	var font: Font = UITheme.get_bold_font()
	var txt: String = "%d/%d" % [int(round(energy)), int(round(target))]
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, 36.0), txt, 12, ArtPalette.GOLD, ArtPalette.OUTLINE, 3)


# ==============================================================================
# STAGE 4: 4 DISTINCT ALIEN WORLDS
# ==============================================================================

func _draw_alien_world(w: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = w.get("pos", Vector2.ZERO)
	var wid: String = String(w.get("id", ""))
	var wname: String = String(w.get("name", "WORLD"))
	var ckey: String = String(w.get("color_key", wid))
	var harvested: bool = bool(w.get("harvested", false))
	var progress: float = clampf(float(w.get("progress", 0.0)), 0.0, 1.0)
	var base_col: Color = ArtPalette.get_alien_color(ckey)
	var wr: float = 34.0

	# Harvest zone aura ring (88px harvest range)
	if not harvested:
		var pulse_a: float = 0.24 + 0.14 * sin(anim_t * 3.8)
		draw_circle(pos, 72.0, Color(base_col.r, base_col.g, base_col.b, pulse_a * 0.35))
		SupercellDraw.draw_dashed_circle(self, pos, 74.0, Color(base_col.r, base_col.g, base_col.b, 0.65), 2.5, 20, anim_t * 0.45)
		if progress > 0.01:
			SupercellDraw.draw_ring_arc(self, pos, 54.0, progress, ArtPalette.GOLD, 6.0, Color(0.06, 0.09, 0.20, 0.55))
	else:
		draw_arc(pos, 46.0, 0.0, TAU, 32, Color(1.0, 0.86, 0.30, 0.35), 2.5, true)

	# World sphere + unique biome features
	SupercellDraw.draw_outlined_circle(self, pos, wr, base_col, ArtPalette.OUTLINE, 3.2, true)

	match wid:
		"ignis_prime":
			# Molten Ember World: glowing lava veins + volcanic crest
			var lava_pts := PackedVector2Array([
				pos + Vector2(-18.0, 6.0),
				pos + Vector2(-4.0, -5.0),
				pos + Vector2(10.0, 8.0),
				pos + Vector2(20.0, -4.0),
			])
			draw_polyline(lava_pts, Color("#FFF3B0"), 3.2, true)
			draw_circle(pos + Vector2(8.0, -14.0), 6.0, ArtPalette.DANGER)
		"verdant_eden":
			# Lush Emerald World: bright leafy continents & orbiting bloom
			SupercellDraw.draw_outlined_ellipse(self, pos + Vector2(-8.0, 4.0), 13.0, 8.0, -0.3, Color("#6EE7B7"), ArtPalette.OUTLINE, 1.8, false)
			SupercellDraw.draw_outlined_ellipse(self, pos + Vector2(11.0, -8.0), 10.0, 6.5, 0.4, Color("#A7F3D0"), ArtPalette.OUTLINE, 1.8, false)
		"chrono_prism":
			# Crystal Time World: tilted Saturn crystal ring + facets
			var ring_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(pos, wr * 1.48, wr * 0.42, 28, -0.38)
			var rc := PackedVector2Array(ring_pts)
			rc.append(ring_pts[0])
			draw_polyline(rc, Color("#E9D5FF"), 4.0, true)
			SupercellDraw.draw_crystal_icon(self, pos, 12.0, Color("#F5D0FE"))
		"aether_forge":
			# Storm Plasma World: metallic forge band + electric swirl
			draw_arc(pos, wr * 0.66, anim_t, anim_t + PI * 1.2, 16, Color("#CFFAFE"), 3.5, true)
			draw_arc(pos, wr * 0.42, -anim_t * 1.4, -anim_t * 1.4 + PI, 14, ArtPalette.GOLD, 2.5, true)

	# Harvestable Starlight Core floating orb (or golden checkmark star when harvested)
	if not harvested:
		var bob: float = sin(anim_t * 4.5 + pos.x * 0.01) * 4.0
		SupercellDraw.draw_star(self, pos + Vector2(0.0, -wr - 14.0 + bob), 10.5, 5.0, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.0, anim_t * 1.8)
	else:
		SupercellDraw.draw_star(self, pos + Vector2(wr * 0.65, -wr * 0.65), 11.0, 5.5, 5, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.0)

	# Outlined world name label
	var font: Font = UITheme.get_bold_font()
	var lbl_col: Color = ArtPalette.GOLD if harvested else ArtPalette.UI_TEXT
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, wr + 20.0), wname, 11, lbl_col, ArtPalette.OUTLINE, 3)


# ==============================================================================
# DYNAMIC ENTITIES ACROSS ALL 4 STAGES
# ==============================================================================

func _draw_entity(ent: Dictionary, anim_t: float) -> void:
	var kind: String = String(ent.get("kind", ""))
	var pos: Vector2 = ent.get("pos", Vector2.ZERO)
	var rot: float = float(ent.get("rot", 0.0))
	var radius: float = float(ent.get("radius", 14.0))
	var hp_ratio: float = float(ent.get("hp_ratio", 1.0))
	var hit_flash: float = float(ent.get("hit_flash", 0.0))

	match kind:
		"nutrient_green":
			_draw_nutrient_green(pos, radius, anim_t)
		"nutrient_gold":
			_draw_nutrient_gold(pos, radius, anim_t)
		"microbe_small":
			_draw_microbe_small(pos, rot, radius, anim_t, hit_flash)
		"microbe_predator":
			_draw_microbe_predator(pos, rot, radius, hp_ratio, anim_t, hit_flash)
		"energy_crystal":
			_draw_energy_crystal(pos, radius, hp_ratio, anim_t, hit_flash)
		"tribal_beast":
			_draw_tribal_beast(pos, rot, radius, hp_ratio, anim_t, hit_flash, false)
		"alpha_beast":
			_draw_tribal_beast(pos, rot, radius, hp_ratio, anim_t, hit_flash, true)
		"meteor_small":
			_draw_meteor(pos, rot, radius, hp_ratio, anim_t, hit_flash, false)
		"meteor_heavy":
			_draw_meteor(pos, rot, radius, hp_ratio, anim_t, hit_flash, true)
		"star_shard":
			_draw_star_shard(pos, radius, anim_t)
		"void_fighter":
			_draw_void_fighter(pos, rot, radius, hp_ratio, anim_t, hit_flash)
		"void_dreadnought", "boss":
			_draw_void_dreadnought_boss(ent, anim_t)
		_:
			SupercellDraw.draw_outlined_circle(self, pos, radius, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.5, true)

	# Status effect rings (slow / stun / burn)
	if float(ent.get("slow_timer", 0.0)) > 0.05:
		draw_arc(pos, radius + 5.0, 0.0, TAU, 20, Color(0.22, 0.90, 1.0, 0.75), 2.5, true)
	if float(ent.get("stun_timer", 0.0)) > 0.05:
		for s in range(3):
			var sa: float = anim_t * 6.0 + TAU * float(s) / 3.0
			var sp: Vector2 = pos + Vector2(cos(sa) * radius * 0.85, -radius - 6.0 + sin(sa) * 4.0)
			SupercellDraw.draw_star(self, sp, 4.5, 2.0, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 1.2)
	if float(ent.get("burn_timer", 0.0)) > 0.05:
		draw_circle(pos + Vector2(sin(anim_t * 18.0) * 4.0, -radius * 0.5), 4.5, Color(1.0, 0.45, 0.12, 0.85))


func _draw_nutrient_green(pos: Vector2, r: float, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 4.5 + pos.x * 0.07) * 0.09
	var rr: float = r * pulse
	draw_circle(pos, rr * 1.45, Color(0.30, 0.94, 0.46, 0.18))
	SupercellDraw.draw_outlined_circle(self, pos, rr, ArtPalette.S1_NUTRIENT_GREEN, ArtPalette.OUTLINE, 2.2, true)
	draw_circle(pos + Vector2(rr * 0.15, rr * 0.10), rr * 0.32, Color("#BBF7D0"))


func _draw_nutrient_gold(pos: Vector2, r: float, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 5.5 + pos.y * 0.06) * 0.11
	draw_circle(pos, r * 1.65 * pulse, Color(1.0, 0.85, 0.24, 0.26))
	SupercellDraw.draw_outlined_circle(self, pos, r * pulse, ArtPalette.S1_NUTRIENT_GOLD, ArtPalette.OUTLINE, 2.6, true)
	SupercellDraw.draw_dna_icon(self, pos, r * 0.72, Color("#FFF7ED"), ArtPalette.APEX_PRIMARY, anim_t * 0.9)


func _draw_microbe_small(pos: Vector2, rot: float, r: float, anim_t: float, hit_flash: float) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var wig: float = sin(anim_t * 14.0 + pos.x * 0.1) * 4.5
	SupercellDraw.draw_outlined_capsule(self, pos - fwd * (r * 0.6), pos - fwd * (r * 1.5) + right * wig, 3.0, ArtPalette.S1_MICROBE_SMALL, ArtPalette.OUTLINE, 2.0)
	var col: Color = Color.WHITE if hit_flash > 0.02 else ArtPalette.S1_MICROBE_SMALL
	SupercellDraw.draw_outlined_ellipse(self, pos, r * 1.1, r * 0.88, rot, col, ArtPalette.OUTLINE, 2.4, true)
	SupercellDraw.draw_cute_eye(self, pos + fwd * (r * 0.38) + right * (r * 0.34), 3.0, fwd)
	SupercellDraw.draw_cute_eye(self, pos + fwd * (r * 0.38) - right * (r * 0.34), 3.0, fwd)


func _draw_microbe_predator(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var col: Color = Color.WHITE if hit_flash > 0.02 else ArtPalette.S1_PREDATOR

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.85), r * 0.98, r * 0.42, 0.26)
	# Spiky radial outer ring
	for i in range(8):
		var sa: float = rot + TAU * float(i) / 8.0 + sin(anim_t * 6.0 + float(i)) * 0.06
		var sd := Vector2(cos(sa), sin(sa))
		var sp := Vector2(-sd.y, sd.x)
		var spike := PackedVector2Array([
			pos + sd * (r * 0.72) - sp * (r * 0.22),
			pos + sd * (r * 1.32),
			pos + sd * (r * 0.72) + sp * (r * 0.22),
		])
		SupercellDraw.draw_outlined_polygon(self, spike, ArtPalette.APEX_DARK if hit_flash <= 0.02 else Color.WHITE, ArtPalette.OUTLINE, 2.0)

	SupercellDraw.draw_outlined_circle(self, pos, r, col, ArtPalette.OUTLINE, 3.0, true)

	# Snapping jaws + angry eyes
	var snap: float = absf(sin(anim_t * 8.0)) * 0.22
	for sd in [-1.0, 1.0]:
		var jdir: Vector2 = (fwd + right * (sd * (0.36 + snap))).normalized()
		var jp: Vector2 = pos + jdir * (r * 0.92)
		var fang := PackedVector2Array([jp - right * (sd * 3.0), jp + fwd * 7.0, jp + right * (sd * 3.0)])
		SupercellDraw.draw_outlined_polygon(self, fang, Color("#FFF7ED"), ArtPalette.OUTLINE, 1.6)

	var e1: Vector2 = pos + fwd * (r * 0.35) + right * (r * 0.34)
	var e2: Vector2 = pos + fwd * (r * 0.35) - right * (r * 0.34)
	SupercellDraw.draw_cute_eye(self, e1, 4.0, fwd, Color("#7F1D1D"))
	SupercellDraw.draw_cute_eye(self, e2, 4.0, fwd, Color("#7F1D1D"))
	# Angry slanted eyebrows
	draw_line(e1 + fwd * 3.5 - right * 4.0, e1 + fwd * 1.5 + right * 4.5, ArtPalette.OUTLINE, 2.4, true)
	draw_line(e2 + fwd * 3.5 + right * 4.0, e2 + fwd * 1.5 - right * 4.5, ArtPalette.OUTLINE, 2.4, true)

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 12.0), r * 1.9, 6.0, hp_ratio, ArtPalette.DANGER)


func _draw_energy_crystal(pos: Vector2, r: float, hp_ratio: float, anim_t: float, hit_flash: float) -> void:
	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.72), r * 1.05, r * 0.45, 0.28)
	var col: Color = Color.WHITE if hit_flash > 0.02 else ArtPalette.S2_CRYSTAL
	# Multi-shard crystal cluster
	SupercellDraw.draw_crystal_icon(self, pos + Vector2(-r * 0.48, r * 0.14), r * 0.72, ArtPalette.darken(col, 0.16))
	SupercellDraw.draw_crystal_icon(self, pos + Vector2(r * 0.46, r * 0.18), r * 0.66, ArtPalette.lighten(col, 0.12))
	SupercellDraw.draw_crystal_icon(self, pos + Vector2(0.0, -r * 0.14), r * 1.08, col)
	# Twinkling sparkle star
	var spark_s: float = 0.6 + 0.4 * sin(anim_t * 6.5 + pos.x * 0.05)
	SupercellDraw.draw_star(self, pos + Vector2(-r * 0.35, -r * 0.85), 5.5 * spark_s, 2.0 * spark_s, 4, Color("#FFFBEB"), ArtPalette.OUTLINE, 1.0)
	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 12.0), 30.0, 5.5, hp_ratio, ArtPalette.QUANTUM_PRIMARY)


func _draw_tribal_beast(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, is_alpha: bool) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var base_c: Color = ArtPalette.S2_ALPHA if is_alpha else ArtPalette.S2_BEAST
	var col: Color = Color.WHITE if hit_flash > 0.02 else base_c

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.85), r * 1.12, r * 0.50, 0.34)
	if is_alpha:
		draw_circle(pos, r * 1.48, Color(1.0, 0.28, 0.20, 0.18 + 0.08 * sin(anim_t * 6.0)))
		SupercellDraw.draw_dashed_circle(self, pos, r * 1.32, ArtPalette.GOLD, 2.5, 14, anim_t * 1.4)

	# Stomping legs
	var step: float = sin(anim_t * 10.0) * 4.5
	var leg_c: Color = ArtPalette.darken(base_c, 0.28)
	for sd in [-1.0, 1.0]:
		SupercellDraw.draw_outlined_circle(self, pos + fwd * (r * 0.3 + step * sd) + right * (sd * r * 0.78), r * 0.26, leg_c, ArtPalette.OUTLINE, 2.2, false)
		SupercellDraw.draw_outlined_circle(self, pos - fwd * (r * 0.35 + step * sd) + right * (sd * r * 0.74), r * 0.24, leg_c, ArtPalette.OUTLINE, 2.2, false)

	# Main chunky beast body
	SupercellDraw.draw_outlined_ellipse(self, pos, r * 1.08, r * 0.92, rot, col, ArtPalette.OUTLINE, 3.2, true)

	# Curved ivory horns / tusks
	for sd in [-1.0, 1.0]:
		var hp: Vector2 = pos + fwd * (r * 0.65) + right * (sd * r * 0.48)
		var horn := PackedVector2Array([
			hp - fwd * 4.0,
			hp + fwd * (r * 0.62) + right * (sd * r * 0.42),
			hp + fwd * 3.0 - right * (sd * 3.0),
		])
		SupercellDraw.draw_outlined_polygon(self, horn, ArtPalette.GOLD if is_alpha else Color("#FFF7ED"), ArtPalette.OUTLINE, 2.2)

	# Fierce eyes
	var e1: Vector2 = pos + fwd * (r * 0.42) + right * (r * 0.34)
	var e2: Vector2 = pos + fwd * (r * 0.42) - right * (r * 0.34)
	SupercellDraw.draw_cute_eye(self, e1, r * 0.21, fwd, Color("#7F1D1D"))
	SupercellDraw.draw_cute_eye(self, e2, r * 0.21, fwd, Color("#7F1D1D"))

	if is_alpha:
		SupercellDraw.draw_crown(self, pos + Vector2(0.0, -r * 0.78), 16.0, ArtPalette.GOLD, ArtPalette.OUTLINE)

	if hp_ratio < 0.99 or is_alpha:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - (18.0 if is_alpha else 12.0)), r * 2.2, 7.5 if is_alpha else 6.0, hp_ratio, ArtPalette.DANGER)


func _draw_meteor(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, heavy: bool) -> void:
	var to_center: Vector2 = (-pos).normalized() if pos.length_squared() > 1.0 else Vector2.DOWN
	var trail_dir: Vector2 = -to_center

	# Dashed warning trajectory line toward the planet
	var warn_end: Vector2 = pos + to_center * minf(90.0, maxf(0.0, pos.length() - 96.0))
	if pos.length() > 110.0:
		draw_line(pos, warn_end, Color(1.0, 0.32, 0.28, 0.36), 2.2, true)

	# Blazing flame tail behind meteoroid
	var flen: float = r * (2.2 + sin(anim_t * 22.0 + pos.x) * 0.35)
	var perp: Vector2 = Vector2(-trail_dir.y, trail_dir.x)
	var flame_outer := PackedVector2Array([
		pos + perp * (r * 0.72),
		pos + trail_dir * flen,
		pos - perp * (r * 0.72),
	])
	var flame_inner := PackedVector2Array([
		pos + perp * (r * 0.38),
		pos + trail_dir * (flen * 0.65),
		pos - perp * (r * 0.38),
	])
	draw_colored_polygon(flame_outer, Color(1.0, 0.34, 0.16, 0.85))
	draw_colored_polygon(flame_inner, Color(1.0, 0.86, 0.26, 0.92))

	# Jagged chunky cartoon rock polygon (convex 7-gon)
	var rock_pts := PackedVector2Array()
	var sides: int = 7
	for i in range(sides):
		var a: float = rot + anim_t * (1.2 if not heavy else 0.7) + TAU * float(i) / float(sides)
		var jitter: float = 0.86 + 0.18 * float((i * 3) % 2)
		rock_pts.append(pos + Vector2(cos(a), sin(a)) * (r * jitter))
	var fill_c: Color = Color.WHITE if hit_flash > 0.02 else (ArtPalette.S3_METEOR_ROCK if heavy else ArtPalette.S3_METEOR)
	SupercellDraw.draw_outlined_polygon(self, rock_pts, fill_c, ArtPalette.OUTLINE, 3.0)
	if hit_flash <= 0.02:
		draw_circle(pos + Vector2(-r * 0.24, -r * 0.20), r * 0.24, Color("#F97316"))
		draw_circle(pos + Vector2(r * 0.22, r * 0.24), r * 0.18, ArtPalette.darken(fill_c, 0.30))

	if hp_ratio < 0.99 or heavy:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 12.0), r * 2.0, 6.0, hp_ratio, ArtPalette.DANGER)


func _draw_star_shard(pos: Vector2, r: float, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 6.0 + pos.x) * 0.12
	draw_circle(pos, r * 1.55 * pulse, Color(0.24, 0.88, 1.0, 0.22))
	SupercellDraw.draw_star(self, pos, r * 1.15 * pulse, r * 0.52 * pulse, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.4, anim_t * 1.8)
	draw_circle(pos, r * 0.30, Color("#E0F2FE"))


func _draw_void_fighter(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var hull_c: Color = Color.WHITE if hit_flash > 0.02 else ArtPalette.VOID_ARMOR

	# Sharp swept void wings
	var ship := PackedVector2Array([
		pos + fwd * (r * 1.28),
		pos - fwd * (r * 0.55) + right * (r * 1.18),
		pos - fwd * (r * 0.82) + right * (r * 0.26),
		pos - fwd * (r * 0.82) - right * (r * 0.26),
		pos - fwd * (r * 0.55) - right * (r * 1.18),
	])
	SupercellDraw.draw_outlined_polygon(self, ship, hull_c, ArtPalette.OUTLINE, 2.6)
	if hit_flash <= 0.02:
		draw_circle(pos + fwd * (r * 0.18), r * 0.34, ArtPalette.VOID_CORE)
		draw_circle(pos - fwd * (r * 0.72), 3.0 + sin(anim_t * 20.0), ArtPalette.VOID_SHIELD)
	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 10.0), 30.0, 5.5, hp_ratio, ArtPalette.VOID_CORE)


# ==============================================================================
# STAGE 4 FINAL BOSS: 2-PHASE VOID DREADNOUGHT
# ==============================================================================

func _draw_void_dreadnought_boss(ent: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = ent.get("pos", Vector2.ZERO)
	var rot: float = float(ent.get("rot", PI * 0.5))
	var r: float = maxf(40.0, float(ent.get("radius", 48.0)))
	var hp_ratio: float = float(ent.get("hp_ratio", 1.0))
	var hit_flash: float = float(ent.get("hit_flash", 0.0))
	var state: String = String(ent.get("state", "idle"))
	var tele_dir: Vector2 = ent.get("telegraph_dir", Vector2.RIGHT)
	var phase2: bool = bool(ent.get("phase2", hp_ratio < 0.5))
	var shield_ratio: float = float(ent.get("shield_ratio", 0.0))

	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)

	# Gravity Dash lock-on telegraph laser line!
	if state == "telegraph" or state == "dash_telegraph" or state == "charge_telegraph" or state == "barrage_telegraph":
		var dir: Vector2 = tele_dir.normalized() if tele_dir.length_squared() > 0.001 else fwd
		var warn_alpha: float = 0.55 + 0.40 * sin(anim_t * 26.0)
		draw_line(pos, pos + dir * 280.0, Color(1.0, 0.22, 0.30, warn_alpha * 0.45), 14.0, true)
		draw_line(pos, pos + dir * 280.0, Color(1.0, 0.32, 0.38, warn_alpha), 4.0, true)
		draw_arc(pos, r * 1.45, 0.0, TAU, 36, Color(1.0, 0.25, 0.32, warn_alpha), 4.0, true)

	# Menacing dark-violet / enraged crimson boss aura
	var aura_col: Color = Color(1.0, 0.18, 0.26, 0.22) if phase2 else Color(0.55, 0.20, 0.90, 0.20)
	draw_circle(pos, r * (1.58 + sin(anim_t * 5.0) * 0.06), aura_col)

	var hull_c: Color = Color.WHITE if hit_flash > 0.02 else ArtPalette.VOID_HULL
	var armor_c: Color = Color.WHITE if hit_flash > 0.02 else (Color("#7F1D3A") if phase2 else ArtPalette.VOID_ARMOR)
	var trim_c: Color = ArtPalette.VOID_ENRAGED if phase2 else ArtPalette.VOID_TRIM

	# Twin heavy dreadnought weapon sponsons & pincer prow
	for sd in [-1.0, 1.0]:
		var sponson := PackedVector2Array([
			pos + fwd * (r * 0.95) + right * (sd * r * 0.58),
			pos + fwd * (r * 0.18) + right * (sd * r * 1.24),
			pos - fwd * (r * 0.78) + right * (sd * r * 1.05),
			pos - fwd * (r * 0.65) + right * (sd * r * 0.48),
		])
		SupercellDraw.draw_outlined_polygon(self, sponson, armor_c, ArtPalette.OUTLINE, 3.4)
		# Cannon muzzle glow
		draw_circle(pos + fwd * (r * 0.85) + right * (sd * r * 0.66), 6.0, trim_c)

	# Main armored dreadnought octagonal fortress hull
	var main_hull: PackedVector2Array = SupercellDraw.make_regular_polygon(pos, r * 0.96, 8, rot + PI / 8.0)
	SupercellDraw.draw_outlined_polygon(self, main_hull, hull_c, ArtPalette.OUTLINE, 4.0)

	# Inner layered armor crest
	var crest: PackedVector2Array = SupercellDraw.make_regular_polygon(pos, r * 0.66, 6, rot)
	SupercellDraw.draw_outlined_polygon(self, crest, armor_c, ArtPalette.OUTLINE, 2.8)

	# Phase 2 enraged molten energy cracks radiating from core
	if phase2 and hit_flash <= 0.02:
		for c in range(6):
			var ca: float = rot + TAU * float(c) / 6.0
			draw_line(pos + Vector2(cos(ca), sin(ca)) * (r * 0.28), pos + Vector2(cos(ca), sin(ca)) * (r * 0.86), Color("#FF5E57"), 3.2, true)

	# Colossal glowing pulsing Crimson Dreadnought Eye!
	var eye_pulse: float = 1.0 + sin(anim_t * (9.0 if phase2 else 4.5)) * 0.12
	var eye_c: Color = ArtPalette.VOID_ENRAGED if phase2 else ArtPalette.VOID_CORE
	SupercellDraw.draw_outlined_circle(self, pos, r * 0.36 * eye_pulse, eye_c, ArtPalette.OUTLINE, 3.0, true)
	# Slit pupil
	var slit := PackedVector2Array([
		pos + fwd * (r * 0.24),
		pos + right * (r * 0.09),
		pos - fwd * (r * 0.24),
		pos - right * (r * 0.09),
	])
	draw_colored_polygon(slit, Color("#FFF1F2"))

	# 4 Rotating Void Shield Segments (shatter visibly as Starlight Cores are harvested!)
	var active_shields: int = 0
	if shield_ratio > 0.42:
		active_shields = clampi(int(ceil(shield_ratio * 4.0)), 1, 4)
	elif shield_ratio > 0.01:
		active_shields = clampi(int(round(shield_ratio * 10.0)), 1, 4)

	if active_shields > 0:
		var sh_r: float = r * 1.32
		var base_rot: float = anim_t * 1.15
		for s in range(active_shields):
			var a0: float = base_rot + float(s) * (PI * 0.5) + 0.14
			var a1: float = a0 + (PI * 0.5) - 0.28
			draw_arc(pos, sh_r, a0, a1, 14, ArtPalette.OUTLINE, 10.0, true)
			draw_arc(pos, sh_r, a0, a1, 14, ArtPalette.VOID_SHIELD, 6.0, true)
			draw_arc(pos, sh_r, a0 + 0.08, a1 - 0.08, 10, Color("#F5D0FE"), 2.2, true)

	# Thick Boss HP bar + label
	var bar_col: Color = ArtPalette.VOID_ENRAGED if phase2 else ArtPalette.VOID_CORE
	SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 22.0), 108.0, 11.0, hp_ratio, bar_col)
	var font: Font = UITheme.get_bold_font()
	var tag: String = "VOID DREADNOUGHT [ENRAGED]" if phase2 else "VOID DREADNOUGHT"
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, -r - 33.0), tag, 10, ArtPalette.GOLD if phase2 else ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 3)


# ==============================================================================
# PROJECTILES & DIRECTIONAL GUIDE ARROW
# ==============================================================================

func _draw_projectile(proj: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = proj.get("pos", Vector2.ZERO)
	var vel: Vector2 = proj.get("vel", Vector2.RIGHT)
	var r: float = maxf(3.0, float(proj.get("radius", 6.0)))
	var col: Color = proj.get("color", ArtPalette.QUANTUM_PRIMARY)
	var friendly: bool = bool(proj.get("friendly", true))
	var kind: String = String(proj.get("kind", ""))

	var dir: Vector2 = vel.normalized() if vel.length_squared() > 0.01 else Vector2.RIGHT

	if not friendly:
		# Enemy Void Orb: glowing crimson-violet orb with smoky trail
		draw_line(pos, pos - dir * (r * 2.2), Color(col.r, col.g, col.b, 0.42), r * 1.1, true)
		SupercellDraw.draw_outlined_circle(self, pos, r, col, ArtPalette.OUTLINE, 2.2, false)
		draw_circle(pos, r * 0.46, Color("#FFE4E6"))
		return

	# Friendly stylized bolts
	match kind:
		"torpedo", "railgun":
			SupercellDraw.draw_outlined_capsule(self, pos - dir * (r * 1.4), pos + dir * (r * 1.2), r * 0.72, col, ArtPalette.OUTLINE, 2.0)
			draw_circle(pos + dir * (r * 0.6), r * 0.35, Color.WHITE)
		"prism", "seraph":
			var rot: float = dir.angle()
			SupercellDraw.draw_star(self, pos, r * 1.35, r * 0.55, 4, col, ArtPalette.OUTLINE, 1.8, rot + anim_t * 4.0)
		_:
			draw_line(pos, pos - dir * (r * 2.4), Color(col.r, col.g, col.b, 0.48), r * 1.05, true)
			SupercellDraw.draw_outlined_circle(self, pos, r, col, ArtPalette.OUTLINE, 2.0, true)


func _draw_guide_arrow(player_pos: Vector2, target_pos: Vector2, col: Color, anim_t: float) -> void:
	var diff: Vector2 = target_pos - player_pos
	var dist: float = diff.length()
	if dist < 68.0:
		return
	var dir: Vector2 = diff / dist
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var bob: float = sin(anim_t * 7.5) * 6.0
	var base: Vector2 = player_pos + dir * (56.0 + bob)
	# Draw as convex shaft + convex arrowhead to avoid concave triangulation!
	var shaft := PackedVector2Array([
		base - dir * 12.0 + perp * 4.5,
		base + dir * 1.0 + perp * 4.5,
		base + dir * 1.0 - perp * 4.5,
		base - dir * 12.0 - perp * 4.5,
	])
	var head := PackedVector2Array([
		base + dir * 16.0,
		base - dir * 2.0 + perp * 11.5,
		base - dir * 2.0 - perp * 11.5,
	])
	SupercellDraw.draw_outlined_polygon(self, shaft, col, ArtPalette.OUTLINE, 2.2)
	SupercellDraw.draw_outlined_polygon(self, head, ArtPalette.lighten(col, 0.12), ArtPalette.OUTLINE, 2.4)
