class_name OrganismRenderer
extends Node2D

## Modular Procedural Body Rig & Spinning 2.5D Planetary System Renderer.
## Renders live evolving creatures across all 4 stages (including all 12 traits,
## 3 mini-tribe followers, spinning cartoon planet + 6 orbital slots, and all
## 4 iconic Ultimate Ascension Forms) AND provides static rendering hooks for
## the Title Codex & Evolution Picker cards!

var _state: Dictionary = {}


func set_render_state(state: Dictionary) -> void:
	_state = state
	queue_redraw()


func _draw() -> void:
	if _state.is_empty():
		return

	var stage: int = int(_state.get("stage", 1))
	var player_pos: Vector2 = _state.get("player_pos", Vector2.ZERO)
	var player_rot: float = float(_state.get("player_rot", -PI * 0.5))
	var player_radius: float = float(_state.get("player_radius", 18.0))
	var player_hp_ratio: float = float(_state.get("player_hp_ratio", 1.0))
	var player_shield_ratio: float = float(_state.get("player_shield_ratio", 0.0))
	var traits: Dictionary = _state.get("traits", {})
	var anim_t: float = float(_state.get("anim_t", 0.0))
	var pulse_flash: float = float(_state.get("pulse_flash", 0.0))
	var invuln_flash: float = float(_state.get("invuln_flash", 0.0))
	var carried_energy: int = int(_state.get("carried_energy", 0))

	# Stage 3: draw central spinning 2.5D Planet + 6 orbital slots first
	if stage == 3:
		var ps: Dictionary = _state.get("planet_state", {})
		draw_planet_system(
			self,
			Vector2.ZERO,
			float(ps.get("hp_ratio", 1.0)),
			float(ps.get("ark_progress", 0.0)),
			ps.get("slots", []),
			int(ps.get("selected_slot", -1)),
			String(ps.get("civ_trait", String(traits.get("civ", "")))),
			anim_t
		)

	# Stage 2: draw 3 adorable Mini-Tribe Followers
	if stage == 2:
		var followers: Array = _state.get("followers", [])
		for f_item in followers:
			if not (f_item is Dictionary):
				continue
			if not bool(f_item.get("alive", true)):
				continue
			_draw_tribe_follower(
				self,
				f_item.get("pos", Vector2.ZERO),
				float(f_item.get("rot", 0.0)),
				float(f_item.get("hp_ratio", 1.0)),
				traits,
				anim_t
			)

	# Stage 4: draw Aether Forge orbiting laser drones
	if stage == 4:
		var drones: Array = _state.get("drones", [])
		for d_pos in drones:
			if d_pos is Vector2:
				_draw_orbit_drone(self, d_pos, anim_t)

	# Pulse aura ring behind player
	if pulse_flash > 0.01:
		var p_col: Color = _resolve_primary_color(stage, traits)
		draw_circle(player_pos, player_radius * (1.7 + (1.0 - pulse_flash) * 0.9), Color(p_col.r, p_col.g, p_col.b, pulse_flash * 0.38))

	# Main evolving player organism
	var base_ref_r: float = 18.0 if stage <= 2 else (20.0 if stage == 3 else 26.0)
	var scale_f: float = clampf(player_radius / base_ref_r, 0.72, 1.85)
	var form_id: String = String(traits.get("ascension", ""))

	# Invulnerability subtle white blink halo
	if invuln_flash > 0.01 and int(anim_t * 20.0) % 2 == 0:
		draw_circle(player_pos, player_radius * 1.32, Color(1.0, 1.0, 1.0, 0.45))

	draw_organism(
		self,
		player_pos,
		player_rot,
		stage,
		traits,
		form_id,
		anim_t,
		scale_f,
		player_hp_ratio,
		player_shield_ratio,
		false
	)

	# Stage 2 carried crystal backpack glow
	if stage == 2 and carried_energy > 0:
		var back_pos: Vector2 = player_pos - Vector2(cos(player_rot), sin(player_rot)) * (player_radius * 0.92)
		var count: int = clampi(1 + int(carried_energy / 14), 1, 3)
		for c in range(count):
			var off := Vector2(float(c - 1) * 5.5, -6.0 - float(c % 2) * 3.0)
			SupercellDraw.draw_crystal_icon(self, back_pos + off, 6.2, ArtPalette.GOLD)

	# Player world-space HP bar when damaged
	if player_hp_ratio < 0.99 and stage != 3:
		var hp_col: Color = ArtPalette.TITAN_PRIMARY if player_hp_ratio > 0.4 else ArtPalette.DANGER
		SupercellDraw.draw_hp_bar(self, player_pos + Vector2(0.0, -player_radius - 15.0), 42.0, 7.0, player_hp_ratio, hp_col)


# ==============================================================================
# STATIC PUBLIC DRAWING API (PRD 6.3 — Gameplay + Title Codex + Pick Cards!)
# ==============================================================================

static func draw_organism(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	stage: int,
	traits: Dictionary,
	form_id: String,
	anim_t: float,
	scale_factor: float = 1.0,
	_hp_ratio: float = 1.0,
	shield_ratio: float = 0.0,
	locked_silhouette: bool = false
) -> void:
	var s: float = maxf(0.25, scale_factor)
	var effective_form: String = form_id if not form_id.is_empty() else String(traits.get("ascension", ""))

	if stage == 4 or (not effective_form.is_empty() and stage >= 4):
		var resolved_form: String = effective_form if not effective_form.is_empty() else "star_dragon"
		_draw_ultimate_form(ci, pos, rot, resolved_form, anim_t, s, locked_silhouette)
	elif stage == 3:
		_draw_stage3_shuttle(ci, pos, rot, traits, anim_t, s)
	elif stage == 2:
		_draw_stage2_creature(ci, pos, rot, traits, anim_t, s)
	else:
		_draw_stage1_spore(ci, pos, rot, traits, anim_t, s)

	# Active protective shield bubble
	if shield_ratio > 0.01 and not locked_silhouette:
		var sh_r: float = (26.0 if stage <= 2 else 34.0) * s
		var sh_col := Color(0.24, 0.94, 0.62, 0.24 + 0.12 * sin(anim_t * 6.0))
		ci.draw_circle(pos, sh_r, sh_col)
		ci.draw_arc(pos, sh_r, 0.0, TAU, 32, ArtPalette.TITAN_PRIMARY, 2.8, true)
		SupercellDraw.draw_ring_arc(ci, pos, sh_r + 3.0, shield_ratio, ArtPalette.QUANTUM_PRIMARY, 2.4, Color(0, 0, 0, 0))


static func draw_planet_system(
	ci: CanvasItem,
	center: Vector2,
	planet_hp_ratio: float,
	ark_progress: float,
	slots: Array,
	selected_slot: int,
	civ_trait: String,
	anim_t: float
) -> void:
	var pr: float = 94.0

	# Soft atmospheric halo
	ci.draw_circle(center, pr + 20.0, Color(0.22, 0.78, 1.0, 0.12))
	ci.draw_circle(center, pr + 10.0, Color(0.36, 0.88, 1.0, 0.22))

	# Base ocean sphere with thick Supercell outline
	SupercellDraw.draw_outlined_circle(ci, center, pr, ArtPalette.S3_OCEAN, ArtPalette.OUTLINE, 4.0, false)
	# Bright sunlit ocean hemisphere
	ci.draw_circle(center + Vector2(-14.0, -16.0), pr * 0.76, Color(0.33, 0.76, 1.0, 0.32))

	# Spinning 2.5D continents (clipped cleanly inside planet radius via longitude cosine)
	var spin: float = anim_t * 0.34
	var continents: Array[Dictionary] = [
		{"lon": 0.0, "lat": -0.28, "rx": 34.0, "ry": 21.0},
		{"lon": 1.65, "lat": 0.22, "rx": 38.0, "ry": 22.0},
		{"lon": 3.25, "lat": -0.10, "rx": 30.0, "ry": 24.0},
		{"lon": 4.85, "lat": 0.32, "rx": 28.0, "ry": 17.0},
	]
	for cont in continents:
		var lon: float = fmod(float(cont["lon"]) + spin, TAU)
		var front: float = cos(lon)
		if front > -0.15:
			var sx: float = sin(lon) * (pr * 0.66)
			var sy: float = float(cont["lat"]) * (pr * 0.72)
			var width_scale: float = clampf(front * 0.85 + 0.25, 0.18, 1.0)
			var crx: float = float(cont["rx"]) * width_scale
			var cry: float = float(cont["ry"]) * (0.72 + width_scale * 0.28)
			var cp: Vector2 = center + Vector2(sx, sy)
			# Ensure stays neatly inside ocean sphere
			if cp.distance_to(center) + maxf(crx, cry) < pr - 3.0:
				var cpts: PackedVector2Array = SupercellDraw.make_ellipse_points(cp, crx, cry, 16, 0.12)
				SupercellDraw.draw_outlined_polygon(ci, cpts, ArtPalette.S3_LAND, ArtPalette.OUTLINE, 2.2)
				var hi_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(cp + Vector2(-crx * 0.15, -cry * 0.22), crx * 0.56, cry * 0.45, 12, 0.12)
				ci.draw_colored_polygon(hi_pts, ArtPalette.S3_LAND_LIGHT)

	# Drifting puffy white cartoon cloud puffs
	for cl in range(4):
		var clon: float = fmod(float(cl) * 1.57 + anim_t * 0.52, TAU)
		var cfront: float = cos(clon)
		if cfront > 0.05:
			var cx: float = sin(clon) * (pr * 0.62)
			var cy: float = (-0.42 + float(cl % 3) * 0.36) * (pr * 0.62)
			var cp: Vector2 = center + Vector2(cx, cy)
			var csc: float = clampf(cfront, 0.25, 1.0)
			var c_col := Color(1.0, 1.0, 1.0, 0.78 * csc)
			ci.draw_circle(cp, 11.0 * csc, c_col)
			ci.draw_circle(cp + Vector2(9.0 * csc, 2.0), 8.5 * csc, c_col)
			ci.draw_circle(cp + Vector2(-8.0 * csc, 2.0), 8.0 * csc, c_col)

	# Soft crescent night shadow on bottom-right for 2.5D spherical depth
	ci.draw_arc(center + Vector2(7.0, 7.0), pr * 0.85, -0.15, 1.85, 24, Color(0.05, 0.10, 0.28, 0.26), 16.0, true)
	# Glossy planet specular highlight
	var shine: PackedVector2Array = SupercellDraw.make_ellipse_points(center + Vector2(-34.0, -38.0), 22.0, 11.0, 14, -0.58)
	ci.draw_colored_polygon(shine, Color(1.0, 1.0, 1.0, 0.42))

	# Civilization trait planetary aura overlay (Pick 4: war_forge / bio_dome / arcane_spire)
	match civ_trait:
		"war_forge":
			# Glowing molten crimson-gold forge bands & equatorial cannon nodes
			for f in range(3):
				var fa: float = anim_t * 0.4 + float(f) * TAU / 3.0
				var p1: Vector2 = center + Vector2(cos(fa), sin(fa)) * 34.0
				var p2: Vector2 = center + Vector2(cos(fa + 0.5), sin(fa + 0.5)) * 68.0
				ci.draw_line(p1, p2, Color(1.0, 0.42, 0.22, 0.72), 4.0, true)
				ci.draw_circle(p2, 5.5, ArtPalette.APEX_GOLD)
			ci.draw_arc(center, pr + 2.0, 0.0, TAU, 48, Color(1.0, 0.35, 0.28, 0.55), 3.0, true)
		"bio_dome":
			# Glowing emerald hexagonal eco-dome shield
			ci.draw_circle(center, pr + 5.0, Color(0.18, 0.84, 0.45, 0.16))
			ci.draw_arc(center, pr + 6.0, 0.0, TAU, 48, Color(0.28, 0.96, 0.55, 0.72), 3.2, true)
			var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(center, pr * 0.58, 6, anim_t * 0.18)
			var hex_closed := PackedVector2Array(hex)
			hex_closed.append(hex[0])
			ci.draw_polyline(hex_closed, Color(0.55, 1.0, 0.72, 0.35), 2.2, true)
		"arcane_spire":
			# Tilted luminous cyan-violet arcane energy ring + crystal spire poles
			var ring_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(center, pr + 18.0, pr * 0.36, 36, -0.32)
			var rc := PackedVector2Array(ring_pts)
			rc.append(ring_pts[0])
			ci.draw_polyline(rc, Color(0.68, 0.38, 1.0, 0.62), 3.5, true)
			SupercellDraw.draw_crystal_icon(ci, center + Vector2(0.0, -pr - 6.0), 10.0, ArtPalette.QUANTUM_PRIMARY)

	# Planet HP inner rim arc + Star Ark outer progress halo
	var hp_col: Color = ArtPalette.TITAN_PRIMARY if planet_hp_ratio > 0.45 else (ArtPalette.GOLD if planet_hp_ratio > 0.22 else ArtPalette.DANGER)
	SupercellDraw.draw_ring_arc(ci, center, pr - 6.0, planet_hp_ratio, hp_col, 4.0, Color(0.04, 0.08, 0.18, 0.45))

	var ark_ratio: float = clampf(ark_progress / GameConfig.STAGE3_TARGET_ARK, 0.0, 1.0)
	SupercellDraw.draw_ring_arc(ci, center, pr + 12.0, ark_ratio, ArtPalette.GOLD, 5.0, Color(0.08, 0.14, 0.28, 0.55))

	# Rising Star Ark starship constructing at planet's north pole as Ark builds!
	if ark_ratio > 0.02:
		var ark_pos: Vector2 = center + Vector2(0.0, -pr - 14.0 - ark_ratio * 12.0)
		var sc: float = 0.55 + ark_ratio * 0.65
		var ark_pts := PackedVector2Array([
			ark_pos + Vector2(0.0, -14.0 * sc),
			ark_pos + Vector2(9.0 * sc, 5.0 * sc),
			ark_pos + Vector2(0.0, 9.0 * sc),
			ark_pos + Vector2(-9.0 * sc, 5.0 * sc),
		])
		SupercellDraw.draw_outlined_polygon(ci, ark_pts, ArtPalette.GOLD, ArtPalette.OUTLINE, 2.2)
		if ark_ratio > 0.5:
			ci.draw_circle(ark_pos + Vector2(0.0, 9.0 * sc), 4.5 * sc, ArtPalette.QUANTUM_PRIMARY)

	# 6 Orbital Buildable Slots
	for i in range(slots.size()):
		var slot = slots[i]
		if not (slot is Dictionary):
			continue
		var spos: Vector2 = slot.get("pos", center + Vector2(124.0, 0.0).rotated(TAU * float(i) / 6.0))
		var stype: String = String(slot.get("type", ""))
		var slevel: int = int(slot.get("level", 1))
		var is_sel: bool = (i == selected_slot)

		# Subtle tether strut connecting slot pad to planet surface
		var radial: Vector2 = (spos - center).normalized()
		ci.draw_line(center + radial * (pr - 2.0), spos, Color(0.45, 0.80, 1.0, 0.42), 3.0, true)

		# Selection pulse ring
		if is_sel:
			var sel_r: float = 25.0 + sin(anim_t * 7.0) * 2.5
			ci.draw_circle(spos, sel_r, Color(1.0, 0.86, 0.28, 0.24))
			ci.draw_arc(spos, sel_r, 0.0, TAU, 28, ArtPalette.GOLD, 3.5, true)

		if stype.is_empty():
			# Empty buildable pad with inviting "+" marker
			var pulse_a: float = 0.55 + 0.30 * sin(anim_t * 3.5 + float(i))
			ci.draw_circle(spos, 17.0, Color(0.10, 0.18, 0.36, 0.82))
			ci.draw_arc(spos, 17.0, 0.0, TAU, 22, Color(0.44, 0.86, 1.0, pulse_a), 2.5, true)
			ci.draw_line(spos - Vector2(6.5, 0.0), spos + Vector2(6.5, 0.0), Color(0.85, 0.98, 1.0, pulse_a), 3.0, true)
			ci.draw_line(spos - Vector2(0.0, 6.5), spos + Vector2(0.0, 6.5), Color(0.85, 0.98, 1.0, pulse_a), 3.0, true)
		else:
			draw_building_icon(ci, stype, spos, 18.0, slevel)


# ==============================================================================
# STAGE 1: TIDEPOOL SPORE
# ==============================================================================

static func _draw_stage1_spore(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	traits: Dictionary,
	anim_t: float,
	s: float
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 18.0 * s
	var wobble: float = sin(anim_t * 6.5) * 0.07
	var loco: String = String(traits.get("locomotion", ""))
	var body_t: String = String(traits.get("body", ""))

	# Soft underwater drop shadow
	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, r * 0.95), r * 0.95, r * 0.42, 0.22)

	# Locomotion attachments (drawn behind body)
	match loco:
		"whip_tail":
			# Expressive undulating crimson-gold whip flagellum
			var whip_pts := PackedVector2Array()
			for k in range(8):
				var t: float = float(k) / 7.0
				var wave: float = sin(anim_t * 12.0 - t * 5.2) * (6.5 * s * t)
				whip_pts.append(pos - fwd * (r * 0.72 + t * 26.0 * s) + right * wave)
			ci.draw_polyline(whip_pts, ArtPalette.OUTLINE, 7.5 * s, true)
			ci.draw_polyline(whip_pts, ArtPalette.APEX_PRIMARY, 4.5 * s, true)
			ci.draw_circle(whip_pts[whip_pts.size() - 1], 3.5 * s, ArtPalette.APEX_GOLD)
		"gel_fin":
			# Translucent fluttering emerald jelly side fins
			var flap: float = sin(anim_t * 8.0) * 0.28
			for side_sign in [-1.0, 1.0]:
				var fin_dir: Vector2 = (right * side_sign - fwd * 0.35).normalized().rotated(flap * side_sign)
				var fc: Vector2 = pos + fin_dir * (r * 0.95)
				SupercellDraw.draw_outlined_ellipse(
					ci, fc, 11.0 * s, 6.2 * s, fin_dir.angle(),
					Color(0.24, 0.90, 0.56, 0.85), ArtPalette.OUTLINE, 2.2 * s, true
				)
		"ion_cilia":
			# Electric cyan glowing cilia halo + vibrating hairs
			ci.draw_circle(pos, r * 1.38, Color(0.0, 0.86, 0.92, 0.16))
			for i in range(12):
				var ca: float = rot + TAU * float(i) / 12.0 + sin(anim_t * 10.0 + float(i)) * 0.12
				var d: Vector2 = Vector2(cos(ca), sin(ca))
				ci.draw_line(pos + d * (r * 0.95), pos + d * (r * 1.48), ArtPalette.QUANTUM_PRIMARY, 2.4 * s, true)
				ci.draw_circle(pos + d * (r * 1.50), 2.0 * s, Color(0.85, 1.0, 1.0, 0.9))
		_:
			# Cute tiny starter wiggle tail
			var tail_wave: float = sin(anim_t * 10.0) * 4.0 * s
			var t0: Vector2 = pos - fwd * (r * 0.78)
			var t1: Vector2 = pos - fwd * (r * 1.55) + right * tail_wave
			SupercellDraw.draw_outlined_capsule(ci, t0, t1, 3.2 * s, Color("#67E8F9"), ArtPalette.OUTLINE, 2.0 * s)

	# Main translucent jelly cell membrane
	var fill_col: Color = Color("#2DE1E8")
	if loco == "whip_tail" or body_t == "spike_fangs":
		fill_col = Color("#48E5C2").lerp(ArtPalette.APEX_PRIMARY, 0.28)
	elif loco == "gel_fin" or body_t == "shell_carapace":
		fill_col = Color("#3EE896")
	elif loco == "ion_cilia" or body_t == "ion_flagella":
		fill_col = Color("#24E0F5")

	SupercellDraw.draw_outlined_ellipse(
		ci, pos, r * (1.06 + wobble), r * (0.94 - wobble), rot,
		fill_col, ArtPalette.OUTLINE, 3.0 * s, true
	)

	# Glowing inner nucleus & little organelles
	var nuc_col: Color = ArtPalette.GOLD
	if loco == "whip_tail":
		nuc_col = ArtPalette.APEX_GOLD
	elif loco == "gel_fin":
		nuc_col = ArtPalette.TITAN_PRIMARY
	elif loco == "ion_cilia":
		nuc_col = ArtPalette.QUANTUM_VIOLET
	ci.draw_circle(pos - fwd * (r * 0.22), r * 0.36, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.55))
	ci.draw_circle(pos - fwd * (r * 0.22), r * 0.20, ArtPalette.lighten(nuc_col, 0.45))

	# Early body previews if already picked
	if body_t == "spike_fangs":
		for sd in [-1.0, 1.0]:
			var fp: Vector2 = pos + fwd * (r * 0.85) + right * (sd * r * 0.42)
			var fang := PackedVector2Array([
				fp + right * (-sd * 3.0 * s),
				fp + fwd * (8.5 * s),
				fp + right * (sd * 3.5 * s),
			])
			SupercellDraw.draw_outlined_polygon(ci, fang, Color("#FFF7ED"), ArtPalette.OUTLINE, 1.8 * s)
	elif body_t == "shell_carapace":
		var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(pos - fwd * (r * 0.14), r * 0.56, 6, rot)
		SupercellDraw.draw_outlined_polygon(ci, hex, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 2.0 * s)

	# Big adorable shiny Supercell eyes
	var eye_fwd: Vector2 = fwd * (r * 0.40)
	var eye_sep: Vector2 = right * (r * 0.36)
	SupercellDraw.draw_cute_eye(ci, pos + eye_fwd + eye_sep, 4.6 * s, fwd)
	SupercellDraw.draw_cute_eye(ci, pos + eye_fwd - eye_sep, 4.6 * s, fwd)


# ==============================================================================
# STAGE 2: LAND CREATURE & MINI-TRIBE FOLLOWERS
# ==============================================================================

static func _draw_stage2_creature(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	traits: Dictionary,
	anim_t: float,
	s: float
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 20.0 * s
	var loco: String = String(traits.get("locomotion", ""))
	var body_t: String = String(traits.get("body", ""))
	var off_t: String = String(traits.get("offense", ""))

	# Ground drop shadow
	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, r * 0.88), r * 1.05, r * 0.50, 0.30)

	# Thorn Aura rotating emerald leaf ring (Pick 3: thorn_aura)
	if off_t == "thorn_aura":
		var aura_r: float = r * 1.95
		ci.draw_arc(pos, aura_r, 0.0, TAU, 32, Color(0.22, 0.90, 0.48, 0.35), 2.2 * s, true)
		for l in range(6):
			var la: float = anim_t * 2.8 + TAU * float(l) / 6.0
			var lp: Vector2 = pos + Vector2(cos(la), sin(la)) * aura_r
			var ld: Vector2 = Vector2(cos(la + 0.5), sin(la + 0.5))
			var leaf := PackedVector2Array([
				lp + ld * (7.5 * s),
				lp + Vector2(-ld.y, ld.x) * (3.8 * s),
				lp - ld * (5.5 * s),
				lp - Vector2(-ld.y, ld.x) * (3.8 * s),
			])
			SupercellDraw.draw_outlined_polygon(ci, leaf, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 1.8 * s)

	# Body color by Pick 2 mutation
	var main_col: Color = Color("#36D399")
	if body_t == "spike_fangs":
		main_col = ArtPalette.APEX_PRIMARY
	elif body_t == "shell_carapace":
		main_col = ArtPalette.TITAN_PRIMARY
	elif body_t == "ion_flagella":
		main_col = ArtPalette.QUANTUM_PRIMARY

	# Animated walking stubby legs (or glowing hover ring for ion_flagella)
	if body_t == "ion_flagella":
		var hover_r: float = r * 1.15
		ci.draw_arc(pos, hover_r, 0.0, TAU, 24, ArtPalette.QUANTUM_VIOLET, 3.5 * s, true)
		# Floating plasma tentacles trailing behind
		for t_i in [-1.0, 0.0, 1.0]:
			var t_pts := PackedVector2Array()
			for k in range(5):
				var frac: float = float(k) / 4.0
				var w: float = sin(anim_t * 9.0 + t_i * 1.6 - frac * 3.5) * 4.5 * s
				t_pts.append(pos - fwd * (r * 0.7 + frac * 18.0 * s) + right * (t_i * 7.0 * s + w))
			ci.draw_polyline(t_pts, ArtPalette.OUTLINE, 5.5 * s, true)
			ci.draw_polyline(t_pts, ArtPalette.QUANTUM_VIOLET, 3.2 * s, true)
	else:
		var step: float = sin(anim_t * 11.0) * 5.2 * s
		var leg_col: Color = ArtPalette.darken(main_col, 0.25)
		var leg_positions: Array[Vector2] = [
			pos + fwd * (r * 0.34 + step) + right * (r * 0.82),
			pos + fwd * (r * 0.34 - step) - right * (r * 0.82),
			pos - fwd * (r * 0.44 - step) + right * (r * 0.78),
			pos - fwd * (r * 0.44 + step) - right * (r * 0.78),
		]
		for lp in leg_positions:
			SupercellDraw.draw_outlined_circle(ci, lp, 5.6 * s, leg_col, ArtPalette.OUTLINE, 2.2 * s, false)

	# Carry over Stage 1 whip tail if picked
	if loco == "whip_tail":
		var w_end: Vector2 = pos - fwd * (r * 1.65) + right * (sin(anim_t * 11.0) * 6.5 * s)
		SupercellDraw.draw_outlined_capsule(ci, pos - fwd * (r * 0.75), w_end, 4.0 * s, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 2.2 * s)
	elif loco == "gel_fin":
		for sd in [-1.0, 1.0]:
			var fp: Vector2 = pos - fwd * (r * 0.1) + right * (sd * r * 1.02)
			SupercellDraw.draw_outlined_circle(ci, fp, 6.2 * s, Color("#5EEAD4"), ArtPalette.OUTLINE, 2.0 * s, true)

	# Chunky main torso
	SupercellDraw.draw_outlined_ellipse(ci, pos, r * 1.12, r * 0.94, rot, main_col, ArtPalette.OUTLINE, 3.2 * s, true)

	# Pick 2 signature visual gear
	match body_t:
		"spike_fangs":
			# Crimson-gold dorsal spine spikes + protruding white jaws/fangs
			for sp in range(3):
				var sp_pos: Vector2 = pos - fwd * (r * (-0.10 + float(sp) * 0.38))
				var spike := PackedVector2Array([
					sp_pos - right * (4.5 * s),
					sp_pos - fwd * (6.5 * s),
					sp_pos + right * (4.5 * s),
				])
				SupercellDraw.draw_outlined_polygon(ci, spike, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 2.0 * s)
			for sd in [-1.0, 1.0]:
				var jaw_base: Vector2 = pos + fwd * (r * 0.85) + right * (sd * r * 0.42)
				var fang := PackedVector2Array([
					jaw_base - right * (sd * 3.5 * s),
					jaw_base + fwd * (10.5 * s) - right * (sd * 1.2 * s),
					jaw_base + right * (sd * 3.5 * s),
				])
				SupercellDraw.draw_outlined_polygon(ci, fang, Color("#FFFBEB"), ArtPalette.OUTLINE, 2.0 * s)
		"shell_carapace":
			# Hexagonal emerald armored shell backplate + steel studs
			var shell_c: Vector2 = pos - fwd * (r * 0.14)
			var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(shell_c, r * 0.72, 6, rot)
			SupercellDraw.draw_outlined_polygon(ci, hex, ArtPalette.TITAN_STEEL, ArtPalette.OUTLINE, 2.6 * s)
			var inner_hex: PackedVector2Array = SupercellDraw.make_regular_polygon(shell_c, r * 0.50, 6, rot)
			SupercellDraw.draw_outlined_polygon(ci, inner_hex, ArtPalette.lighten(ArtPalette.TITAN_PRIMARY, 0.15), ArtPalette.OUTLINE, 1.8 * s)
		"ion_flagella":
			# Glowing quantum core crest
			SupercellDraw.draw_star(ci, pos - fwd * (r * 0.12), 8.5 * s, 4.2 * s, 4, ArtPalette.QUANTUM_VIOLET, ArtPalette.OUTLINE, 1.8 * s, anim_t * 2.0)

	# Pick 3 Offense visual signifier
	if off_t == "claw_pack":
		# Fierce cute golden tribal horns
		for sd in [-1.0, 1.0]:
			var h_base: Vector2 = pos + fwd * (r * 0.48) + right * (sd * r * 0.55)
			var horn := PackedVector2Array([
				h_base - fwd * (3.0 * s),
				h_base + fwd * (6.0 * s) + right * (sd * 9.0 * s),
				h_base + fwd * (4.0 * s),
			])
			SupercellDraw.draw_outlined_polygon(ci, horn, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 1.8 * s)
	elif off_t == "prism_beam":
		# Hovering cyan-violet prism crystal above head
		var p_pos: Vector2 = pos + Vector2(0.0, -r * 1.08 + sin(anim_t * 5.0) * 2.5 * s)
		SupercellDraw.draw_crystal_icon(ci, p_pos, 8.0 * s, ArtPalette.QUANTUM_PRIMARY)

	# Cute expressive eyes
	var ef: Vector2 = fwd * (r * 0.48)
	var es: Vector2 = right * (r * 0.36)
	SupercellDraw.draw_cute_eye(ci, pos + ef + es, 4.8 * s, fwd)
	SupercellDraw.draw_cute_eye(ci, pos + ef - es, 4.8 * s, fwd)


static func _draw_tribe_follower(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	hp_ratio: float,
	traits: Dictionary,
	anim_t: float
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 10.5
	var body_t: String = String(traits.get("body", ""))
	var off_t: String = String(traits.get("offense", ""))
	var col: Color = Color("#5AE4A8")
	if body_t == "spike_fangs":
		col = Color("#FF6B81")
	elif body_t == "shell_carapace":
		col = Color("#2ED573")
	elif body_t == "ion_flagella":
		col = Color("#22D3EE")

	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, r * 0.85), r * 0.95, r * 0.45, 0.25)
	if off_t == "thorn_aura":
		ci.draw_arc(pos, r * 1.55, 0.0, TAU, 16, Color(0.22, 0.90, 0.48, 0.42), 2.0, true)

	# Cute bobbing walk
	var bob: float = absf(sin(anim_t * 10.0 + pos.x * 0.05)) * 2.2
	var bp: Vector2 = pos + Vector2(0.0, -bob)
	SupercellDraw.draw_outlined_circle(ci, bp, r, col, ArtPalette.OUTLINE, 2.4, true)

	# Claw Pack war horns & gold stripe
	if off_t == "claw_pack":
		for sd in [-1.0, 1.0]:
			var hp: Vector2 = bp + fwd * 4.0 + right * (sd * 6.5)
			var tri := PackedVector2Array([hp, hp + fwd * 5.0 + right * (sd * 5.0), hp - fwd * 2.0])
			SupercellDraw.draw_outlined_polygon(ci, tri, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 1.5)

	# Tiny adorable eyes
	SupercellDraw.draw_cute_eye(ci, bp + fwd * 4.2 + right * 3.6, 2.9, fwd)
	SupercellDraw.draw_cute_eye(ci, bp + fwd * 4.2 - right * 3.6, 2.9, fwd)

	if hp_ratio < 0.98:
		SupercellDraw.draw_hp_bar(ci, pos + Vector2(0.0, -r - 8.0), 22.0, 4.5, hp_ratio, ArtPalette.TITAN_PRIMARY)


# ==============================================================================
# STAGE 3: ORBITAL COMMANDER SHUTTLE
# ==============================================================================

static func _draw_stage3_shuttle(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	traits: Dictionary,
	anim_t: float,
	s: float
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 19.0 * s
	var accent: Color = _resolve_primary_color(3, traits)

	# Twin flickering ion thruster plumes
	var flame_len: float = (13.0 + sin(anim_t * 28.0) * 4.0) * s
	for sd in [-1.0, 1.0]:
		var eng: Vector2 = pos - fwd * (r * 0.72) + right * (sd * r * 0.45)
		var flame := PackedVector2Array([
			eng - right * (3.5 * s),
			eng - fwd * flame_len,
			eng + right * (3.5 * s),
		])
		ci.draw_colored_polygon(flame, ArtPalette.QUANTUM_PRIMARY)
		ci.draw_circle(eng - fwd * (flame_len * 0.35), 2.8 * s, Color(1.0, 0.98, 0.85, 0.92))

	# Swept-back side wings
	for sd in [-1.0, 1.0]:
		var wing := PackedVector2Array([
			pos + fwd * (r * 0.25) + right * (sd * r * 0.45),
			pos - fwd * (r * 0.78) + right * (sd * r * 1.28),
			pos - fwd * (r * 0.88) + right * (sd * r * 0.40),
		])
		SupercellDraw.draw_outlined_polygon(ci, wing, accent, ArtPalette.OUTLINE, 2.6 * s)

	# Chunky main shuttle fuselage
	var hull := PackedVector2Array([
		pos + fwd * (r * 1.22),
		pos + fwd * (r * 0.35) + right * (r * 0.65),
		pos - fwd * (r * 0.85) + right * (r * 0.56),
		pos - fwd * (r * 0.95) - right * (r * 0.56),
		pos + fwd * (r * 0.35) - right * (r * 0.65),
	])
	SupercellDraw.draw_outlined_polygon(ci, hull, Color("#E2E8F0"), ArtPalette.OUTLINE, 3.0 * s)

	# Glass cockpit canopy with cute pilot glint
	SupercellDraw.draw_outlined_circle(ci, pos + fwd * (r * 0.22), r * 0.46, Color("#38BDF8"), ArtPalette.OUTLINE, 2.2 * s, true)
	# Tiny cute eyes inside cockpit
	SupercellDraw.draw_cute_eye(ci, pos + fwd * (r * 0.32) + right * (r * 0.16), 2.3 * s, fwd)
	SupercellDraw.draw_cute_eye(ci, pos + fwd * (r * 0.32) - right * (r * 0.16), 2.3 * s, fwd)


# ==============================================================================
# STAGE 4: ALL 4 ICONIC ULTIMATE ASCENSION FORMS (Live Gameplay + Codex!)
# ==============================================================================

static func _draw_ultimate_form(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	form_id: String,
	anim_t: float,
	s: float,
	locked: bool
) -> void:
	match form_id:
		"star_dragon":
			_draw_form_star_dragon(ci, pos, rot, anim_t, s, locked)
		"gaia_titan":
			_draw_form_gaia_titan(ci, pos, rot, anim_t, s, locked)
		"cyber_leviathan":
			_draw_form_cyber_leviathan(ci, pos, rot, anim_t, s, locked)
		"quantum_seraph":
			_draw_form_quantum_seraph(ci, pos, rot, anim_t, s, locked)
		_:
			_draw_form_star_dragon(ci, pos, rot, anim_t, s, locked)

	if locked:
		_draw_codex_lock_badge(ci, pos, 14.0 * s)


static func _draw_form_star_dragon(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	anim_t: float,
	s: float,
	locked: bool
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 24.0 * s
	var flap: float = sin(anim_t * 5.8) * 0.22

	var sil_fill := Color("#121A34")
	var sil_line := Color("#334155")
	var body_c: Color = sil_fill if locked else ArtPalette.APEX_PRIMARY
	var gold_c: Color = sil_fill if locked else ArtPalette.APEX_GOLD
	var flame_c: Color = sil_fill if locked else Color("#FF7A1A")
	var line_c: Color = sil_line if locked else ArtPalette.OUTLINE

	if not locked:
		ci.draw_circle(pos, r * 1.65, Color(1.0, 0.42, 0.16, 0.16 + 0.06 * sin(anim_t * 5.0)))

	# Undulating multi-segment fiery dragon tail with golden comet tip
	var tail_prev: Vector2 = pos - fwd * (r * 0.65)
	for k in range(1, 6):
		var fk: float = float(k) / 5.0
		var sway: float = sin(anim_t * 7.0 - fk * 4.0) * (10.0 * s * fk)
		var tp: Vector2 = pos - fwd * (r * 0.65 + fk * 30.0 * s) + right * sway
		var seg_r: float = lerpf(8.5 * s, 3.8 * s, fk)
		SupercellDraw.draw_outlined_capsule(ci, tail_prev, tp, seg_r, body_c if k < 4 else flame_c, line_c, 2.2 * s)
		tail_prev = tp
	if not locked:
		SupercellDraw.draw_star(ci, tail_prev, 8.5 * s, 4.0 * s, 4, gold_c, line_c, 1.8 * s, anim_t * 2.5)

	# Sweeping cosmic fire wings
	for sd in [-1.0, 1.0]:
		var w_dir: Vector2 = (right * sd - fwd * 0.15).normalized().rotated(flap * sd)
		var w_tip: Vector2 = pos + w_dir * (r * 1.95)
		var w_mid: Vector2 = pos + w_dir * (r * 1.25) + fwd * (r * 0.55)
		var w_back: Vector2 = pos - fwd * (r * 0.72) + right * (sd * r * 1.05)
		var wing_pts := PackedVector2Array([
			pos + right * (sd * r * 0.35),
			w_mid,
			w_tip,
			w_back,
		])
		SupercellDraw.draw_outlined_polygon(ci, wing_pts, body_c, line_c, 2.8 * s)
		if not locked:
			var inner_w := PackedVector2Array([
				pos + right * (sd * r * 0.45),
				w_mid - fwd * (r * 0.15),
				w_tip - w_dir * (r * 0.35),
				w_back + fwd * (r * 0.18),
			])
			SupercellDraw.draw_outlined_polygon(ci, inner_w, gold_c, line_c, 1.6 * s)

	# Armored dragon chest & royal mane
	SupercellDraw.draw_outlined_ellipse(ci, pos, r * 0.95, r * 0.74, rot, body_c, line_c, 3.0 * s, not locked)
	if not locked:
		SupercellDraw.draw_star(ci, pos, 9.0 * s, 4.5 * s, 5, gold_c, line_c, 1.6 * s, rot)

	# Horned dragon head + royal golden horns
	var head_p: Vector2 = pos + fwd * (r * 0.88)
	for sd in [-1.0, 1.0]:
		var horn := PackedVector2Array([
			head_p - fwd * (r * 0.15) + right * (sd * r * 0.28),
			head_p - fwd * (r * 0.58) + right * (sd * r * 0.78),
			head_p + fwd * (r * 0.18) + right * (sd * r * 0.34),
		])
		SupercellDraw.draw_outlined_polygon(ci, horn, gold_c, line_c, 2.2 * s)
	SupercellDraw.draw_outlined_ellipse(ci, head_p, r * 0.58, r * 0.48, rot, body_c, line_c, 2.8 * s, not locked)
	if not locked:
		# Glowing golden dragon eyes & tiny crown spark
		SupercellDraw.draw_cute_eye(ci, head_p + fwd * (r * 0.20) + right * (r * 0.24), 4.0 * s, fwd, Color("#B91C1C"))
		SupercellDraw.draw_cute_eye(ci, head_p + fwd * (r * 0.20) - right * (r * 0.24), 4.0 * s, fwd, Color("#B91C1C"))
		SupercellDraw.draw_crown(ci, head_p - fwd * (r * 0.12), 11.0 * s, gold_c, line_c)


static func _draw_form_gaia_titan(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	anim_t: float,
	s: float,
	locked: bool
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 24.0 * s
	var breathe: float = sin(anim_t * 3.8) * 0.08

	var sil_fill := Color("#121A34")
	var sil_line := Color("#334155")
	var em_c: Color = sil_fill if locked else ArtPalette.TITAN_PRIMARY
	var gold_c: Color = sil_fill if locked else ArtPalette.GOLD
	var leaf_c: Color = sil_fill if locked else Color("#5EF29A")
	var line_c: Color = sil_line if locked else ArtPalette.OUTLINE

	if not locked:
		ci.draw_circle(pos, r * 1.72, Color(0.18, 0.88, 0.46, 0.16))
		# Counter-rotating golden ecological rings
		SupercellDraw.draw_dashed_circle(ci, pos, r * 1.52, Color(1.0, 0.86, 0.32, 0.65), 2.5 * s, 10, anim_t * 0.9)
		SupercellDraw.draw_dashed_circle(ci, pos, r * 1.26, Color(0.36, 0.98, 0.62, 0.55), 2.0 * s, 8, -anim_t * 1.3)

	# Blooming crystalline leaf wings (4 lush petals)
	for sd in [-1.0, 1.0]:
		for tier in range(2):
			var spread: float = (0.55 + float(tier) * 0.45) * sd
			var ldir: Vector2 = (right * spread - fwd * (0.12 + float(tier) * 0.38)).normalized()
			var lc: Vector2 = pos + ldir * (r * (1.28 + breathe))
			SupercellDraw.draw_outlined_ellipse(
				ci, lc, r * 0.72, r * 0.34, ldir.angle(),
				leaf_c if tier == 0 else em_c, line_c, 2.5 * s, not locked
			)

	# Living-planet emerald armored colossus body
	SupercellDraw.draw_outlined_circle(ci, pos, r * 1.02, em_c, line_c, 3.2 * s, not locked)
	# Golden world-tree breastplate hexagon
	var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(pos, r * 0.64, 6, rot)
	SupercellDraw.draw_outlined_polygon(ci, hex, gold_c, line_c, 2.2 * s)
	if not locked:
		SupercellDraw.draw_outlined_circle(ci, pos, r * 0.40, Color("#38BDF8"), line_c, 1.8 * s, true)

	# Orbiting crystal mini-moons
	for m in range(2):
		var ma: float = anim_t * 2.1 + float(m) * PI
		var mp: Vector2 = pos + Vector2(cos(ma), sin(ma)) * (r * 1.54)
		SupercellDraw.draw_outlined_circle(ci, mp, 5.2 * s, gold_c if m == 0 else leaf_c, line_c, 2.0 * s, not locked)

	# Crowned celestial guardian face
	var head_p: Vector2 = pos + fwd * (r * 0.62)
	SupercellDraw.draw_outlined_circle(ci, head_p, r * 0.44, leaf_c, line_c, 2.5 * s, not locked)
	if not locked:
		SupercellDraw.draw_cute_eye(ci, head_p + fwd * (r * 0.14) + right * (r * 0.18), 3.6 * s, fwd, Color("#065F46"))
		SupercellDraw.draw_cute_eye(ci, head_p + fwd * (r * 0.14) - right * (r * 0.18), 3.6 * s, fwd, Color("#065F46"))
		SupercellDraw.draw_crown(ci, head_p - fwd * (r * 0.18), 13.5 * s, gold_c, line_c)


static func _draw_form_cyber_leviathan(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	anim_t: float,
	s: float,
	locked: bool
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 24.0 * s

	var sil_fill := Color("#121A34")
	var sil_line := Color("#334155")
	var hull_c: Color = sil_fill if locked else ArtPalette.BTN_BLUE
	var steel_c: Color = sil_fill if locked else Color("#CBD5E1")
	var cyan_c: Color = sil_fill if locked else ArtPalette.QUANTUM_PRIMARY
	var line_c: Color = sil_line if locked else ArtPalette.OUTLINE

	if not locked:
		ci.draw_circle(pos, r * 1.55, Color(0.0, 0.78, 1.0, 0.16))

	# Sweeping holographic plasma whale tail-flukes
	var fluke_wiggle: float = sin(anim_t * 6.0) * 3.5 * s
	var tail_base: Vector2 = pos - fwd * (r * 1.05) + right * fluke_wiggle
	for sd in [-1.0, 1.0]:
		var fluke := PackedVector2Array([
			tail_base,
			tail_base - fwd * (r * 0.58) + right * (sd * r * 1.10),
			tail_base - fwd * (r * 0.85) + right * (sd * r * 0.55),
			tail_base - fwd * (r * 0.35),
		])
		SupercellDraw.draw_outlined_polygon(ci, fluke, cyan_c, line_c, 2.2 * s)

	# Twin heavy side railgun / thruster nacelles with plasma plumes
	var jet: float = (14.0 + sin(anim_t * 24.0) * 4.5) * s
	for sd in [-1.0, 1.0]:
		var nac: Vector2 = pos - fwd * (r * 0.08) + right * (sd * r * 1.08)
		if not locked:
			var plume := PackedVector2Array([
				nac - fwd * (r * 0.45) - right * (3.5 * s),
				nac - fwd * (r * 0.45 + jet),
				nac - fwd * (r * 0.45) + right * (3.5 * s),
			])
			ci.draw_colored_polygon(plume, Color("#38E8FF"))
		SupercellDraw.draw_outlined_capsule(
			ci, nac + fwd * (r * 0.58), nac - fwd * (r * 0.52), 6.2 * s,
			steel_c, line_c, 2.4 * s
		)
		if not locked:
			ci.draw_circle(nac + fwd * (r * 0.58), 3.4 * s, cyan_c)

	# Sleek armored battleship-whale fuselage
	var body_pts := PackedVector2Array([
		pos + fwd * (r * 1.38),
		pos + fwd * (r * 0.65) + right * (r * 0.82),
		pos - fwd * (r * 0.52) + right * (r * 0.72),
		pos - fwd * (r * 1.12) + right * (r * 0.28),
		pos - fwd * (r * 1.12) - right * (r * 0.28),
		pos - fwd * (r * 0.52) - right * (r * 0.72),
		pos + fwd * (r * 0.65) - right * (r * 0.82),
	])
	SupercellDraw.draw_outlined_polygon(ci, body_pts, hull_c, line_c, 3.0 * s)

	# Upper dorsal armor spine + glowing core reactor + cyber visor
	if not locked:
		var spine := PackedVector2Array([
			pos + fwd * (r * 0.96),
			pos + fwd * (r * 0.30) + right * (r * 0.42),
			pos - fwd * (r * 0.68) + right * (r * 0.28),
			pos - fwd * (r * 0.68) - right * (r * 0.28),
			pos + fwd * (r * 0.30) - right * (r * 0.42),
		])
		SupercellDraw.draw_outlined_polygon(ci, spine, steel_c, line_c, 2.0 * s)
		SupercellDraw.draw_outlined_circle(ci, pos - fwd * (r * 0.08), 6.5 * s, cyan_c, line_c, 2.0 * s, true)
		# Sleek glowing cyan visor
		var visor := PackedVector2Array([
			pos + fwd * (r * 1.05),
			pos + fwd * (r * 0.68) + right * (r * 0.48),
			pos + fwd * (r * 0.52) + right * (r * 0.34),
			pos + fwd * (r * 0.78),
			pos + fwd * (r * 0.52) - right * (r * 0.34),
			pos + fwd * (r * 0.68) - right * (r * 0.48),
		])
		ci.draw_colored_polygon(visor, Color("#7FF5FF"))


static func _draw_form_quantum_seraph(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	anim_t: float,
	s: float,
	locked: bool
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var r: float = 24.0 * s
	var pulse: float = sin(anim_t * 4.5) * 0.12

	var sil_fill := Color("#121A34")
	var sil_line := Color("#334155")
	var vio_c: Color = sil_fill if locked else ArtPalette.QUANTUM_VIOLET
	var cyan_c: Color = sil_fill if locked else ArtPalette.QUANTUM_PRIMARY
	var gold_c: Color = sil_fill if locked else ArtPalette.GOLD
	var line_c: Color = sil_line if locked else ArtPalette.OUTLINE

	if not locked:
		ci.draw_circle(pos, r * 1.85, Color(0.66, 0.33, 0.96, 0.16))
		# Concentric rotating golden star halos
		SupercellDraw.draw_dashed_circle(ci, pos, r * 1.56, Color(1.0, 0.86, 0.36, 0.72), 2.5 * s, 12, anim_t * 1.2)
		SupercellDraw.draw_dashed_circle(ci, pos, r * 1.18, Color(0.32, 0.96, 1.0, 0.60), 2.0 * s, 8, -anim_t * 1.7)

	# Six floating translucent geometric energy wings (3 feathered tiers per side!)
	for sd in [-1.0, 1.0]:
		for tier in range(3):
			var ft: float = float(tier)
			var ang_off: float = (0.32 + ft * 0.44 + pulse * 0.35) * sd
			var wdir: Vector2 = (right * sd).rotated(-ang_off * 0.45 - ft * 0.24 * sd)
			var wlen: float = r * (1.88 - ft * 0.26)
			var w_base: Vector2 = pos + right * (sd * r * 0.48) - fwd * (ft * r * 0.24)
			var w_tip: Vector2 = w_base + wdir * wlen
			var w_perp: Vector2 = Vector2(-wdir.y, wdir.x)
			var wing := PackedVector2Array([
				w_base,
				w_base + wdir * (wlen * 0.45) + w_perp * (sd * r * 0.28),
				w_tip,
				w_base + wdir * (wlen * 0.45) - w_perp * (sd * r * 0.14),
			])
			var wc: Color = cyan_c if (tier == 1) else vio_c
			if not locked:
				wc.a = 0.88
			SupercellDraw.draw_outlined_polygon(ci, wing, wc, line_c, 2.2 * s)

	# Radiant central geometric diamond core
	var body_diam := PackedVector2Array([
		pos + fwd * (r * 1.24),
		pos + right * (r * 0.72),
		pos - fwd * (r * 1.05),
		pos - right * (r * 0.72),
	])
	SupercellDraw.draw_outlined_polygon(ci, body_diam, vio_c, line_c, 3.0 * s)

	if not locked:
		var inner_diam := PackedVector2Array([
			pos + fwd * (r * 0.74),
			pos + right * (r * 0.42),
			pos - fwd * (r * 0.62),
			pos - right * (r * 0.42),
		])
		SupercellDraw.draw_outlined_polygon(ci, inner_diam, cyan_c, line_c, 1.8 * s)
		SupercellDraw.draw_star(ci, pos + fwd * (r * 0.12), 9.5 * s, 4.5 * s, 4, gold_c, line_c, 1.8 * s, anim_t * 2.4)
		# Floating golden angelic halo crown at front
		var halo_p: Vector2 = pos + fwd * (r * 1.05)
		ci.draw_arc(halo_p, 8.5 * s, 0.0, TAU, 18, gold_c, 3.0 * s, true)


static func _draw_codex_lock_badge(ci: CanvasItem, center: Vector2, r: float) -> void:
	# Golden shackle arc + dark-outlined golden lock body
	ci.draw_arc(center + Vector2(0.0, -r * 0.42), r * 0.46, PI, TAU, 14, ArtPalette.OUTLINE, 6.0, true)
	ci.draw_arc(center + Vector2(0.0, -r * 0.42), r * 0.46, PI, TAU, 14, ArtPalette.GOLD, 3.0, true)
	var body_rect := Rect2(center + Vector2(-r * 0.62, -r * 0.35), Vector2(r * 1.24, r * 1.05))
	SupercellDraw.draw_beveled_rect(ci, body_rect, ArtPalette.GOLD, 4.0, ArtPalette.OUTLINE, 2.4, 3.0)
	ci.draw_circle(center + Vector2(0.0, r * 0.12), maxf(2.0, r * 0.18), ArtPalette.OUTLINE)


static func _draw_orbit_drone(ci: CanvasItem, pos: Vector2, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 8.0) * 0.12
	ci.draw_circle(pos, 10.5 * pulse, Color(0.0, 0.85, 0.92, 0.25))
	SupercellDraw.draw_star(ci, pos, 9.0, 5.0, 4, ArtPalette.QUANTUM_PRIMARY, ArtPalette.OUTLINE, 2.0, anim_t * 3.0)
	ci.draw_circle(pos, 3.2, Color.WHITE)


# ==============================================================================
# HELPER ICONS FOR EVOLUTION CARDS & STAGE 3 QUICK-BUILD BAR
# ==============================================================================

static func draw_mutation_icon(ci: CanvasItem, trait_id: String, center: Vector2, radius: float) -> void:
	var r: float = maxf(8.0, radius)
	match trait_id:
		"whip_tail":
			var pts := PackedVector2Array([
				center + Vector2(-r * 0.65, r * 0.55),
				center + Vector2(-r * 0.10, -r * 0.20),
				center + Vector2(r * 0.35, r * 0.25),
				center + Vector2(r * 0.72, -r * 0.55),
			])
			ci.draw_polyline(pts, ArtPalette.OUTLINE, 8.0, true)
			ci.draw_polyline(pts, ArtPalette.APEX_PRIMARY, 4.5, true)
			SupercellDraw.draw_star(ci, pts[3], r * 0.34, r * 0.16, 4, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 1.6)
		"gel_fin":
			SupercellDraw.draw_outlined_ellipse(ci, center + Vector2(-r * 0.32, 0.0), r * 0.45, r * 0.26, -0.5, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 2.4, true)
			SupercellDraw.draw_outlined_ellipse(ci, center + Vector2(r * 0.32, 0.0), r * 0.45, r * 0.26, 0.5, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 2.4, true)
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.34, Color("#6EE7B7"), ArtPalette.OUTLINE, 2.2, true)
		"ion_cilia":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.48, ArtPalette.QUANTUM_PRIMARY, ArtPalette.OUTLINE, 2.4, true)
			for i in range(8):
				var a: float = TAU * float(i) / 8.0
				var d := Vector2(cos(a), sin(a))
				ci.draw_line(center + d * (r * 0.58), center + d * (r * 0.92), ArtPalette.QUANTUM_PRIMARY, 2.6, true)
		"spike_fangs":
			for sd in [-1.0, 1.0]:
				var tri := PackedVector2Array([
					center + Vector2(sd * r * 0.15, -r * 0.55),
					center + Vector2(sd * r * 0.68, -r * 0.25),
					center + Vector2(sd * r * 0.34, r * 0.72),
				])
				SupercellDraw.draw_outlined_polygon(ci, tri, Color("#FFF7ED"), ArtPalette.OUTLINE, 2.4)
			SupercellDraw.draw_star(ci, center + Vector2(0.0, -r * 0.12), r * 0.40, r * 0.20, 5, ArtPalette.APEX_PRIMARY, ArtPalette.OUTLINE, 2.0)
		"shell_carapace":
			var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(center, r * 0.80, 6, -PI * 0.5)
			SupercellDraw.draw_outlined_polygon(ci, hex, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 2.8)
			var inner: PackedVector2Array = SupercellDraw.make_regular_polygon(center, r * 0.48, 6, -PI * 0.5)
			SupercellDraw.draw_outlined_polygon(ci, inner, ArtPalette.TITAN_STEEL, ArtPalette.OUTLINE, 2.0)
		"ion_flagella":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.42, ArtPalette.QUANTUM_VIOLET, ArtPalette.OUTLINE, 2.4, true)
			ci.draw_arc(center, r * 0.76, 0.0, TAU, 24, ArtPalette.QUANTUM_PRIMARY, 3.2, true)
			SupercellDraw.draw_star(ci, center, r * 0.34, r * 0.15, 4, Color.WHITE, ArtPalette.OUTLINE, 1.4)
		"claw_pack":
			for i in range(3):
				var off: float = float(i - 1) * r * 0.42
				SupercellDraw.draw_outlined_capsule(
					ci,
					center + Vector2(off - r * 0.18, r * 0.55),
					center + Vector2(off + r * 0.22, -r * 0.58),
					r * 0.16,
					ArtPalette.APEX_GOLD if i == 1 else ArtPalette.APEX_PRIMARY,
					ArtPalette.OUTLINE,
					2.2
				)
		"thorn_aura":
			ci.draw_arc(center, r * 0.68, 0.0, TAU, 24, ArtPalette.TITAN_PRIMARY, 3.5, true)
			for i in range(6):
				var a: float = TAU * float(i) / 6.0
				var p: Vector2 = center + Vector2(cos(a), sin(a)) * (r * 0.72)
				SupercellDraw.draw_outlined_circle(ci, p, r * 0.22, Color("#6EE7B7"), ArtPalette.OUTLINE, 1.8, false)
		"prism_beam":
			SupercellDraw.draw_crystal_icon(ci, center, r * 0.84, ArtPalette.QUANTUM_PRIMARY)
			ci.draw_line(center + Vector2(-r * 0.85, 0.0), center + Vector2(r * 0.85, 0.0), ArtPalette.QUANTUM_VIOLET, 2.6, true)
		"war_forge":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.72, ArtPalette.APEX_PRIMARY, ArtPalette.OUTLINE, 2.8, true)
			SupercellDraw.draw_star(ci, center, r * 0.52, r * 0.26, 6, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 1.8)
		"bio_dome":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.76, Color("#2ED573"), ArtPalette.OUTLINE, 2.8, true)
			ci.draw_arc(center, r * 0.52, PI, TAU, 16, Color(0.85, 1.0, 0.90, 0.85), 3.0, true)
		"arcane_spire":
			SupercellDraw.draw_crystal_icon(ci, center, r * 0.78, ArtPalette.QUANTUM_VIOLET)
			ci.draw_arc(center, r * 0.78, 0.0, TAU, 24, ArtPalette.QUANTUM_PRIMARY, 2.5, true)
		_:
			SupercellDraw.draw_dna_icon(ci, center, r * 0.75)


static func draw_building_icon(
	ci: CanvasItem,
	bldg_id: String,
	center: Vector2,
	radius: float,
	level: int = 1
) -> void:
	var r: float = maxf(8.0, radius)
	var is_lv2: bool = level >= 2
	if is_lv2:
		ci.draw_circle(center, r * 1.18, Color(1.0, 0.86, 0.28, 0.26))
		ci.draw_arc(center, r * 1.12, 0.0, TAU, 24, ArtPalette.GOLD, 2.4, true)

	match bldg_id:
		"solar_gen":
			# Blue-gold solar wing generator
			var wing_rect := Rect2(center - Vector2(r * 0.96, r * 0.42), Vector2(r * 1.92, r * 0.84))
			SupercellDraw.draw_beveled_rect(ci, wing_rect, ArtPalette.S3_SOLAR, 4.0, ArtPalette.OUTLINE, 2.4, 2.5)
			ci.draw_line(center + Vector2(-r * 0.35, -r * 0.38), center + Vector2(-r * 0.35, r * 0.38), ArtPalette.OUTLINE, 2.0, true)
			ci.draw_line(center + Vector2(r * 0.35, -r * 0.38), center + Vector2(r * 0.35, r * 0.38), ArtPalette.OUTLINE, 2.0, true)
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.42, ArtPalette.GOLD if is_lv2 else Color("#FDE047"), ArtPalette.OUTLINE, 2.2, true)
		"laser_turret":
			# Chunky armored defense laser turret
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.74, ArtPalette.TITAN_STEEL, ArtPalette.OUTLINE, 2.6, true)
			SupercellDraw.draw_outlined_capsule(
				ci, center, center + Vector2(0.0, -r * 0.95), r * 0.24,
				ArtPalette.GOLD if is_lv2 else ArtPalette.S3_TURRET, ArtPalette.OUTLINE, 2.2
			)
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.38, ArtPalette.S3_TURRET, ArtPalette.OUTLINE, 2.0, true)
		"starport":
			# Golden orbital Star Ark shipyard
			var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(center, r * 0.82, 6, -PI * 0.5)
			SupercellDraw.draw_outlined_polygon(ci, hex, ArtPalette.S3_STARPORT, ArtPalette.OUTLINE, 2.6)
			var ship := PackedVector2Array([
				center + Vector2(0.0, -r * 0.58),
				center + Vector2(r * 0.38, r * 0.32),
				center + Vector2(0.0, r * 0.16),
				center + Vector2(-r * 0.38, r * 0.32),
			])
			SupercellDraw.draw_outlined_polygon(ci, ship, Color.WHITE if is_lv2 else ArtPalette.QUANTUM_PRIMARY, ArtPalette.OUTLINE, 1.8)
		_:
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.70, ArtPalette.BTN_BLUE, ArtPalette.OUTLINE, 2.4, true)


static func _resolve_primary_color(stage: int, traits: Dictionary) -> Color:
	if stage == 4:
		match String(traits.get("ascension", "")):
			"star_dragon":
				return ArtPalette.APEX_PRIMARY
			"gaia_titan":
				return ArtPalette.TITAN_PRIMARY
			"cyber_leviathan":
				return ArtPalette.BTN_BLUE
			"quantum_seraph":
				return ArtPalette.QUANTUM_VIOLET
	match String(traits.get("body", "")):
		"spike_fangs":
			return ArtPalette.APEX_PRIMARY
		"shell_carapace":
			return ArtPalette.TITAN_PRIMARY
		"ion_flagella":
			return ArtPalette.QUANTUM_PRIMARY
	match String(traits.get("locomotion", "")):
		"whip_tail":
			return ArtPalette.APEX_PRIMARY
		"gel_fin":
			return ArtPalette.TITAN_PRIMARY
		"ion_cilia":
			return ArtPalette.QUANTUM_PRIMARY
	return ArtPalette.QUANTUM_PRIMARY
