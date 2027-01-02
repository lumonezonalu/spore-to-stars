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

	# Stage 1: draw Pack Hunt tether beams, Good-Friend Buddies, and Subspecies Brood Allies
	var render_traits: Dictionary = traits
	if stage == 1:
		var buddies: Array = _state.get("buddies", [])
		var brood_allies: Array = _state.get("brood_allies", [])
		var pack_target: Dictionary = _state.get("pack_hunt_target", {})
		_draw_stage1_pack_tethers(self, player_pos, buddies, pack_target, anim_t)
		for b_item in buddies:
			if b_item is Dictionary and bool((b_item as Dictionary).get("alive", true)):
				_draw_stage1_buddy(self, b_item as Dictionary, anim_t)
		for a_item in brood_allies:
			if a_item is Dictionary and bool((a_item as Dictionary).get("alive", true)):
				_draw_stage1_brood_ally(self, a_item as Dictionary, String(_state.get("subspecies", "")), anim_t)

		# Merge Stage 1 Ocean V2 fields from _state into a shallow traits copy for draw_organism
		render_traits = traits.duplicate(false)
		if _state.has("ocean_tier"):
			render_traits["ocean_tier"] = int(_state.get("ocean_tier", 0))
		if _state.has("metabolism") and not String(_state.get("metabolism", "")).is_empty():
			render_traits["metabolism"] = String(_state.get("metabolism", ""))
		if _state.has("organs"):
			render_traits["organs"] = _state.get("organs", [])
		if _state.has("subspecies") and not String(_state.get("subspecies", "")).is_empty():
			render_traits["subspecies"] = String(_state.get("subspecies", ""))
		if _state.has("in_kelp_stealth"):
			render_traits["in_kelp_stealth"] = bool(_state.get("in_kelp_stealth", false))
		if _state.has("in_sunbeam"):
			render_traits["in_sunbeam"] = bool(_state.get("in_sunbeam", false))
		if _state.has("bio_energy"):
			render_traits["bio_energy"] = float(_state.get("bio_energy", 0.0))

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

	# Pulse aura ring behind player (only when actively pulsing)
	if pulse_flash > 0.01:
		var p_col: Color = _resolve_primary_color(stage, render_traits)
		if stage == 1:
			var rip_r: float = player_radius * (1.18 + (1.0 - pulse_flash) * 1.65)
			draw_circle(player_pos, rip_r, Color(p_col.r, p_col.g, p_col.b, pulse_flash * 0.14))
			draw_arc(player_pos, rip_r, 0.0, TAU, 36, Color(0.86, 1.0, 1.0, pulse_flash * 0.58), 2.4 * pulse_flash + 0.8, true)
			draw_arc(player_pos, rip_r * 0.84, 0.0, TAU, 28, Color(p_col.r, p_col.g, p_col.b, pulse_flash * 0.36), 1.6, true)
		else:
			draw_circle(player_pos, player_radius * (1.7 + (1.0 - pulse_flash) * 0.9), Color(p_col.r, p_col.g, p_col.b, pulse_flash * 0.38))

	# Main evolving player organism
	var base_ref_r: float = 18.0 if stage <= 2 else (20.0 if stage == 3 else 26.0)
	var scale_f: float = clampf(player_radius / base_ref_r, 0.72, 2.05)
	var form_id: String = String(traits.get("ascension", ""))

	# Invulnerability subtle white blink halo
	if invuln_flash > 0.01 and int(anim_t * 20.0) % 2 == 0:
		draw_circle(player_pos, player_radius * 1.32, Color(1.0, 1.0, 1.0, 0.45))

	draw_organism(
		self,
		player_pos,
		player_rot,
		stage,
		render_traits,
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
		_draw_stage1_spore(ci, pos, rot, traits, anim_t, s, locked_silhouette)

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
# STAGE 1: OCEANIC EVOLUTION V2.0 (TIERS 0..4, 3 METABOLISMS, 7 ORGANS, 8 SUBSPECIES)
# ==============================================================================

static func _draw_stage1_pack_tethers(
	ci: CanvasItem,
	player_pos: Vector2,
	buddies: Array,
	pack_target: Dictionary,
	anim_t: float
) -> void:
	var has_global_target: bool = (not pack_target.is_empty()) and bool(pack_target.get("active", true)) and pack_target.has("pos")
	var global_pos: Vector2 = pack_target.get("pos", Vector2.ZERO) if has_global_target else Vector2.ZERO
	var global_rad: float = float(pack_target.get("radius", 34.0)) if has_global_target else 34.0
	var active_links: int = 0

	for b_item in buddies:
		if not (b_item is Dictionary):
			continue
		var bd := b_item as Dictionary
		if not bool(bd.get("alive", true)):
			continue
		var b_pos: Vector2 = bd.get("pos", Vector2.ZERO)
		var t_pos: Vector2 = Vector2.ZERO
		var linked: bool = false
		if bd.has("target_pos") and bool(bd.get("flanking", bd.get("attacking", true))):
			t_pos = bd.get("target_pos", Vector2.ZERO)
			linked = true
		elif has_global_target:
			t_pos = global_pos
			linked = true
		if not linked or b_pos.distance_squared_to(t_pos) < 16.0:
			continue
		active_links += 1
		_draw_single_pack_tether(ci, b_pos, t_pos, anim_t, float(active_links) * 0.7)

	if has_global_target and active_links > 0:
		# Glowing cyan-gold Pack Hunt lock reticle around giant prey / Leviathan
		var pulse_r: float = global_rad + 14.0 + sin(anim_t * 8.0) * 3.0
		SupercellDraw.draw_dashed_circle(ci, global_pos, pulse_r, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.78), 3.0, 12, anim_t * 1.4)
		ci.draw_arc(global_pos, pulse_r + 5.0, 0.0, TAU, 32, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.45), 2.0, true)
		if active_links >= 2 and player_pos.distance_to(global_pos) < 360.0:
			_draw_single_pack_tether(ci, player_pos, global_pos, anim_t, 2.5)


static func _draw_single_pack_tether(ci: CanvasItem, from_p: Vector2, to_p: Vector2, anim_t: float, phase: float) -> void:
	var diff: Vector2 = to_p - from_p
	var dist: float = diff.length()
	if dist < 8.0:
		return
	var dir: Vector2 = diff / dist
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var mid: Vector2 = (from_p + to_p) * 0.5 + perp * (sin(anim_t * 9.0 + phase) * 8.0)
	var pts := PackedVector2Array([from_p, mid, to_p])
	ci.draw_polyline(pts, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.30), 9.0, true)
	ci.draw_polyline(pts, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.84), 3.5, true)
	ci.draw_polyline(pts, Color(1.0, 1.0, 0.94, 0.85), 1.4, true)
	# Energy spark racing along tether toward prey
	var pulse_f: float = fmod(anim_t * 1.6 + phase * 0.3, 1.0)
	var spark_p: Vector2 = from_p.lerp(to_p, pulse_f)
	ci.draw_circle(spark_p, 4.2, ArtPalette.GOLD)
	ci.draw_circle(spark_p, 2.0, Color.WHITE)


static func _draw_stage1_buddy(ci: CanvasItem, bd: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = bd.get("pos", Vector2.ZERO)
	var rot: float = float(bd.get("rot", -PI * 0.5))
	var r: float = maxf(9.5, float(bd.get("radius", 14.0)))
	var hp_ratio: float = float(bd.get("hp_ratio", 1.0))
	var phase: float = pos.x * 0.04 + pos.y * 0.03

	# Cohesive translucent teal/mint/gold gelatinous buddy microbe
	_draw_stage1_gel_ally(
		ci,
		pos,
		rot,
		r,
		Color("#4CE8D8"),
		Color("#FFE07A"),
		anim_t,
		phase,
		true
	)

	# Subtle gold heart/link pip bobbing gently above buddy
	var heart_p: Vector2 = pos + Vector2(0.0, -r - 9.5 + sin(anim_t * 5.0 + phase) * 2.0)
	_draw_mini_heart(ci, heart_p, 4.4, Color("#FFD86B"))

	if hp_ratio < 0.98:
		SupercellDraw.draw_hp_bar(ci, pos + Vector2(0.0, -r - 19.0), 26.0, 4.5, hp_ratio, ArtPalette.TITAN_PRIMARY)


static func _draw_stage1_brood_ally(ci: CanvasItem, ally: Dictionary, fallback_sub: String, anim_t: float) -> void:
	var pos: Vector2 = ally.get("pos", Vector2.ZERO)
	var rot: float = float(ally.get("rot", -PI * 0.5))
	var r: float = maxf(7.0, float(ally.get("radius", 10.0)))
	var sub_id: String = String(ally.get("subspecies", fallback_sub))
	var accent: Color = ArtPalette.get_subspecies_color(sub_id) if not sub_id.is_empty() else Color("#6BF2DE")
	var body_col: Color = Color("#5AE8D8").lerp(accent, 0.38)
	var phase: float = pos.x * 0.05 + pos.y * 0.07

	_draw_stage1_gel_ally(
		ci,
		pos,
		rot,
		r,
		body_col,
		accent.lerp(Color.WHITE, 0.35),
		anim_t,
		phase,
		false
	)


static func _draw_stage1_gel_ally(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	r: float,
	body_col: Color,
	nucleus_col: Color,
	anim_t: float,
	phase: float,
	is_buddy: bool
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var s: float = r / 14.0
	var swim: float = sin(anim_t * (6.8 if is_buddy else 8.2) + phase)

	# Tight soft halo (no big cluttered concentric ring)
	ci.draw_circle(pos, r * (1.22 + swim * 0.04), Color(body_col.r, body_col.g, body_col.b, 0.14))

	# Tiny undulating translucent tail lobe
	var tail_c: Vector2 = pos - fwd * (r * 0.86) + right * (swim * 3.4 * s)
	var tail_rim: Color = body_col.lerp(Color.WHITE, 0.62)
	tail_rim.a = 0.72
	_draw_stage1_gel_segment(
		ci,
		tail_c,
		r * 0.56,
		r * 0.42,
		rot + swim * 0.28,
		body_col.lerp(Color("#C9FFFF"), 0.25),
		tail_rim,
		Color(1.0, 1.0, 1.0, 0.40),
		0.88,
		s
	)

	# Delicate trailing whip wisp
	var whip := PackedVector2Array()
	for k in range(4):
		var fk: float = float(k) / 3.0
		var wv: float = sin(anim_t * 9.0 + phase - fk * 3.2) * (3.2 * s * fk)
		whip.append(tail_c - fwd * (r * (0.28 + fk * 0.72)) + right * wv)
	ci.draw_polyline(whip, Color(tail_rim.r, tail_rim.g, tail_rim.b, 0.55), maxf(1.2, 2.0 * s), true)

	# Soft side nub fins
	for sd in [-1.0, 1.0]:
		var fin_p: Vector2 = pos - fwd * (r * 0.10) + right * (sd * r * 0.86)
		var fin_ang: float = rot + sd * (0.65 + swim * 0.18)
		var fpts: PackedVector2Array = SupercellDraw.make_ellipse_points(fin_p, r * 0.34, r * 0.18, 10, fin_ang)
		ci.draw_colored_polygon(fpts, Color(body_col.r, body_col.g, body_col.b, 0.48))

	# Main translucent gelatinous head sphere
	var head_rim: Color = body_col.lerp(Color.WHITE, 0.68)
	head_rim.a = 0.84
	_draw_stage1_gel_segment(
		ci,
		pos,
		r * 0.94,
		r * 0.82,
		rot,
		body_col,
		head_rim,
		Color(1.0, 1.0, 1.0, 0.56),
		0.95,
		s
	)

	# Subtle warm glowing nucleus inside
	var nuc_p: Vector2 = pos - fwd * (r * 0.12)
	ci.draw_circle(nuc_p, r * 0.36, Color(nucleus_col.r, nucleus_col.g, nucleus_col.b, 0.28))
	ci.draw_circle(nuc_p, r * 0.21, Color(nucleus_col.r, nucleus_col.g, nucleus_col.b, 0.76))

	# Cute twin bright EoS2 eyes
	var eye_spread: float = r * 0.34
	var eye_fwd: float = r * 0.34
	var eye_r: float = maxf(2.2, r * 0.22)
	for sd in [-1.0, 1.0]:
		var ep: Vector2 = pos + fwd * eye_fwd + right * (sd * eye_spread)
		_draw_stage1_eye(ci, ep, eye_r, fwd, 0.96, Color("#FFE89A") if is_buddy else body_col)


static func _draw_mini_heart(ci: CanvasItem, center: Vector2, sz: float, col: Color) -> void:
	var rim := Color(0.18, 0.32, 0.40, 0.42)
	ci.draw_circle(center + Vector2(-sz * 0.34, -sz * 0.16), sz * 0.42, rim)
	ci.draw_circle(center + Vector2(sz * 0.34, -sz * 0.16), sz * 0.42, rim)
	var tri_out := PackedVector2Array([
		center + Vector2(-sz * 0.74, -sz * 0.04),
		center + Vector2(sz * 0.74, -sz * 0.04),
		center + Vector2(0.0, sz * 0.88),
	])
	ci.draw_colored_polygon(tri_out, rim)
	ci.draw_circle(center + Vector2(-sz * 0.32, -sz * 0.16), sz * 0.34, col)
	ci.draw_circle(center + Vector2(sz * 0.32, -sz * 0.16), sz * 0.34, col)
	var tri := PackedVector2Array([
		center + Vector2(-sz * 0.62, -sz * 0.05),
		center + Vector2(sz * 0.62, -sz * 0.05),
		center + Vector2(0.0, sz * 0.72),
	])
	ci.draw_colored_polygon(tri, col)


static func _resolve_stage1_palette(
	metabolism: String,
	subspecies: String,
	in_kelp_stealth: bool,
	in_sunbeam: bool
) -> Dictionary:
	# Base sunlit tidepool translucent palette (pure starter cell)
	var body_col := Color("#4BE2DE")
	var core_col := Color("#C9FFFF")
	var rim_col := Color("#E2FFFF")
	var nuc_col := Color("#FFE27A")
	var spot_col := Color("#9EFFF2")

	match metabolism:
		"heterotroph":
			body_col = body_col.lerp(Color("#FF858D"), 0.42)
			core_col = core_col.lerp(Color("#FFD7DC"), 0.38)
			nuc_col = Color("#FFBF69")
			spot_col = Color("#FFB8C2")
		"autotroph":
			body_col = body_col.lerp(Color("#54EB9E"), 0.44)
			core_col = core_col.lerp(Color("#D4FFE4"), 0.40)
			nuc_col = Color("#FFE67D")
			spot_col = Color("#A8FFCB")
		"mixotroph":
			body_col = body_col.lerp(Color("#62C8FF"), 0.40)
			core_col = core_col.lerp(Color("#D9ECFF"), 0.38)
			nuc_col = Color("#A3F7FF")
			spot_col = Color("#C4D9FF")

	if not subspecies.is_empty():
		var sub_col: Color = ArtPalette.get_subspecies_color(subspecies)
		body_col = body_col.lerp(sub_col.lerp(Color.WHITE, 0.16), 0.48)
		spot_col = spot_col.lerp(sub_col.lerp(Color.WHITE, 0.45), 0.55)
		rim_col = rim_col.lerp(sub_col.lerp(Color.WHITE, 0.72), 0.38)

	if in_kelp_stealth:
		body_col = body_col.lerp(Color("#6BE8C0"), 0.30)
	elif in_sunbeam:
		body_col = body_col.lerp(Color("#FFF0A6"), 0.22)
		rim_col = rim_col.lerp(Color("#FFF7CC"), 0.40)

	return {
		"body": body_col,
		"core": core_col,
		"rim": rim_col,
		"nucleus": nuc_col,
		"spot": spot_col,
	}


static func _draw_stage1_gel_segment(
	ci: CanvasItem,
	center: Vector2,
	rx: float,
	ry: float,
	rot: float,
	body_col: Color,
	rim_col: Color,
	sheen_col: Color,
	alpha_mul: float,
	s: float
) -> void:
	# Soft outer translucent membrane halo
	var halo_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(center, rx + 2.2 * s, ry + 2.2 * s, 22, rot)
	ci.draw_colored_polygon(halo_pts, Color(body_col.r, body_col.g, body_col.b, 0.14 * alpha_mul))

	# Main translucent gelatinous body fill
	var body_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(center, rx, ry, 24, rot)
	ci.draw_colored_polygon(body_pts, Color(body_col.r, body_col.g, body_col.b, 0.56 * alpha_mul))

	# Subtle deeper rim shading inside bottom edge for spherical jelly volume
	var inner_off: Vector2 = Vector2(cos(rot - PI * 0.65), sin(rot - PI * 0.65)) * (minf(rx, ry) * 0.18)
	var inner_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(center + inner_off, rx * 0.72, ry * 0.68, 18, rot)
	var core_tint: Color = body_col.lerp(Color.WHITE, 0.48)
	ci.draw_colored_polygon(inner_pts, Color(core_tint.r, core_tint.g, core_tint.b, 0.34 * alpha_mul))

	# Soft translucent teal outline for crisp readability against sunlit water (never heavy black!)
	var closed := PackedVector2Array(body_pts)
	closed.append(body_pts[0])
	var soft_edge: Color = body_col.lerp(Color("#0E4A5C"), 0.45)
	ci.draw_polyline(closed, Color(soft_edge.r, soft_edge.g, soft_edge.b, 0.42 * alpha_mul), maxf(1.4, 2.5 * s), true)
	ci.draw_polyline(closed, Color(rim_col.r, rim_col.g, rim_col.b, 0.78 * alpha_mul), maxf(1.0, 1.45 * s), true)

	# Glossy EoS2 specular crescent highlight on dorsal curve
	var hi_off: Vector2 = Vector2(-ry * 0.24, -ry * 0.34).rotated(rot * 0.22)
	var hi_pts: PackedVector2Array = SupercellDraw.make_ellipse_points(
		center + hi_off,
		rx * 0.46,
		ry * 0.19,
		14,
		rot - 0.36
	)
	ci.draw_colored_polygon(hi_pts, Color(sheen_col.r, sheen_col.g, sheen_col.b, sheen_col.a * alpha_mul))

	# Crisp tiny bubble glint dot
	var glint_p: Vector2 = center + hi_off + Vector2(-rx * 0.20, -ry * 0.04).rotated(rot - 0.25)
	ci.draw_circle(glint_p, maxf(1.1, minf(rx, ry) * 0.10), Color(1.0, 1.0, 1.0, 0.78 * alpha_mul))


static func _draw_stage1_eye(
	ci: CanvasItem,
	center: Vector2,
	eye_r: float,
	look_dir: Vector2,
	alpha_mul: float,
	rim_accent: Color
) -> void:
	# Soft translucent socket rim
	ci.draw_circle(center, eye_r * 1.18, Color(rim_accent.r, rim_accent.g, rim_accent.b, 0.38 * alpha_mul))
	ci.draw_circle(center, eye_r, Color(0.97, 0.99, 1.0, 0.95 * alpha_mul))
	var eye_edge := Color(0.08, 0.32, 0.42, 0.50 * alpha_mul)
	ci.draw_arc(center, eye_r, 0.0, TAU, 16, eye_edge, maxf(0.8, eye_r * 0.20), true)

	# Dark ocean-indigo pupil slightly shifted forward
	var p_off: Vector2 = look_dir.normalized() * (eye_r * 0.22)
	var pupil_r: float = eye_r * 0.54
	ci.draw_circle(center + p_off, pupil_r, Color(0.05, 0.16, 0.26, 0.96 * alpha_mul))

	# Glossy twin cartoon sparkle highlights
	ci.draw_circle(center + p_off + Vector2(-eye_r * 0.20, -eye_r * 0.24), maxf(0.9, eye_r * 0.28), Color(1.0, 1.0, 1.0, 0.94 * alpha_mul))
	ci.draw_circle(center + p_off + Vector2(eye_r * 0.20, eye_r * 0.22), maxf(0.6, eye_r * 0.14), Color(0.76, 1.0, 1.0, 0.72 * alpha_mul))


static func _draw_stage1_subspecies_pattern(
	ci: CanvasItem,
	seg_centers: Array[Vector2],
	seg_radii: Array[Vector2],
	fwd: Vector2,
	right: Vector2,
	rot: float,
	subspecies: String,
	anim_t: float,
	alpha_mul: float,
	s: float
) -> void:
	if subspecies.is_empty() or seg_centers.is_empty():
		return
	var sub_col: Color = ArtPalette.get_subspecies_color(subspecies)
	var head_c: Vector2 = seg_centers[0]
	var head_rx: float = seg_radii[0].x
	var head_ry: float = seg_radii[0].y

	match subspecies:
		"luminous_eel":
			# Glowing electric chevron bands along body segments
			for i in range(seg_centers.size()):
				var c: Vector2 = seg_centers[i]
				var ry: float = seg_radii[i].y
				var band := PackedVector2Array([
					c + right * (-ry * 0.72) - fwd * (2.0 * s),
					c + fwd * (3.5 * s),
					c + right * (ry * 0.72) - fwd * (2.0 * s),
				])
				ci.draw_polyline(band, Color(0.56, 1.0, 1.0, 0.72 * alpha_mul), maxf(1.2, 2.0 * s), true)
		"venom_coral":
			# Soft rose-coral polka spots nestled inside segments
			for i in range(seg_centers.size()):
				var c: Vector2 = seg_centers[i]
				var ry: float = seg_radii[i].y
				for sd in [-1.0, 1.0]:
					var sp: Vector2 = c + right * (sd * ry * 0.42)
					ci.draw_circle(sp, maxf(1.6, ry * 0.20), Color(sub_col.r, sub_col.g, sub_col.b, 0.56 * alpha_mul))
					ci.draw_circle(sp, maxf(0.8, ry * 0.10), Color(1.0, 0.88, 0.94, 0.65 * alpha_mul))
		"abyss_maw":
			# Bioluminescent golden angler-lure filament curving ahead of snout
			var sway: float = sin(anim_t * 6.5) * 3.5 * s
			var base_p: Vector2 = head_c + fwd * (head_rx * 0.68)
			var mid_p: Vector2 = base_p + fwd * (head_rx * 0.52) + right * sway
			var tip_p: Vector2 = base_p + fwd * (head_rx * 0.92) + right * (sway * 1.4)
			ci.draw_polyline(PackedVector2Array([base_p, mid_p, tip_p]), Color(0.82, 0.62, 1.0, 0.72 * alpha_mul), maxf(1.1, 1.7 * s), true)
			ci.draw_circle(tip_p, 5.2 * s, Color(1.0, 0.88, 0.45, 0.26 * alpha_mul))
			ci.draw_circle(tip_p, 2.6 * s, Color(1.0, 0.96, 0.68, 0.90 * alpha_mul))
		"solar_crystal":
			# Luminous faceted diamond glint on dorsal ridge
			var dia_r: float = head_ry * 0.40
			var dia := PackedVector2Array([
				head_c + fwd * dia_r,
				head_c + right * (dia_r * 0.62),
				head_c - fwd * dia_r,
				head_c - right * (dia_r * 0.62),
			])
			ci.draw_colored_polygon(dia, Color(0.95, 1.0, 0.88, 0.42 * alpha_mul))
			var dia_c := PackedVector2Array(dia)
			dia_c.append(dia[0])
			ci.draw_polyline(dia_c, Color(1.0, 0.96, 0.62, 0.76 * alpha_mul), maxf(1.0, 1.4 * s), true)
		"phantom_ray":
			# Swept translucent manta wing membranes flanking head/mid
			var flap: float = sin(anim_t * 5.2) * 0.16
			for sd in [-1.0, 1.0]:
				var wing := PackedVector2Array([
					head_c + fwd * (head_rx * 0.35) + right * (sd * head_ry * 0.65),
					head_c - fwd * (head_rx * 0.18) + right * (sd * head_ry * (1.88 + flap)),
					head_c - fwd * (head_rx * 0.78) + right * (sd * head_ry * 0.78),
				])
				ci.draw_colored_polygon(wing, Color(sub_col.r, sub_col.g, sub_col.b, 0.30 * alpha_mul))
				var wc := PackedVector2Array(wing)
				wc.append(wing[0])
				ci.draw_polyline(wc, Color(0.76, 0.96, 1.0, 0.56 * alpha_mul), maxf(1.0, 1.4 * s), true)
		"iron_nautilus":
			# Golden spiral shell sheen across torso
			var spiral_c: Vector2 = seg_centers[mini(1, seg_centers.size() - 1)]
			var sr: float = seg_radii[mini(1, seg_radii.size() - 1)].y * 0.62
			ci.draw_arc(spiral_c, sr, rot - 0.4, rot + TAU * 0.78, 16, Color(1.0, 0.90, 0.55, 0.65 * alpha_mul), maxf(1.1, 1.8 * s), true)
			ci.draw_arc(spiral_c, sr * 0.52, rot + 0.8, rot + TAU * 0.85, 12, Color(0.95, 1.0, 0.86, 0.55 * alpha_mul), maxf(0.9, 1.4 * s), true)
		"sonic_dolphin":
			# Sleek twin cyan-gold sonar crests tucked behind forehead
			for i_arc in range(2):
				var off_f: float = head_rx * (0.12 + float(i_arc) * 0.22)
				var arc_r: float = head_ry * (0.68 + float(i_arc) * 0.22)
				var arc_col: Color = Color(0.84, 1.0, 1.0, (0.58 - float(i_arc) * 0.16) * alpha_mul)
				ci.draw_arc(head_c + fwd * off_f, arc_r, rot - 0.62, rot + 0.62, 12, arc_col, maxf(1.0, 1.5 * s), true)
		"crimson_shark":
			# Bold streamlined crimson dorsal chevron stripe
			for i in range(seg_centers.size()):
				var c: Vector2 = seg_centers[i]
				var ry: float = seg_radii[i].y
				var stripe := PackedVector2Array([
					c - right * (ry * 0.62) - fwd * (2.5 * s),
					c + fwd * (4.0 * s),
					c + right * (ry * 0.62) - fwd * (2.5 * s),
				])
				ci.draw_polyline(stripe, Color(sub_col.r, sub_col.g, sub_col.b, 0.58 * alpha_mul), maxf(1.2, 2.2 * s), true)


static func _draw_stage1_spore(
	ci: CanvasItem,
	pos: Vector2,
	rot: float,
	traits: Dictionary,
	anim_t: float,
	s: float,
	locked_silhouette: bool = false
) -> void:
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var ocean_tier: int = clampi(int(traits.get("ocean_tier", 0)), 0, 4)
	var metabolism: String = String(traits.get("metabolism", ""))
	var subspecies: String = String(traits.get("subspecies", ""))
	var in_kelp_stealth: bool = bool(traits.get("in_kelp_stealth", false))
	var in_sunbeam: bool = bool(traits.get("in_sunbeam", false))

	var organs_raw = traits.get("organs", [])
	var has_jaws: bool = false
	var has_spines: bool = false
	var has_scales: bool = false
	var has_jets: bool = false
	var has_streamline: bool = false
	var has_vision: bool = false
	var has_nerves: bool = false
	var has_poison: bool = false
	var has_electric: bool = false
	var organ_count: int = 0
	if organs_raw is Array:
		for og in organs_raw:
			match String(og):
				"organ_jaws":
					has_jaws = true
					organ_count += 1
				"organ_spines":
					has_spines = true
					organ_count += 1
				"organ_scales":
					has_scales = true
					organ_count += 1
				"organ_jets":
					has_jets = true
					organ_count += 1
				"organ_streamline":
					has_streamline = true
					organ_count += 1
				"organ_vision":
					has_vision = true
					organ_count += 1
				"organ_nerves":
					has_nerves = true
					organ_count += 1
				"organ_poison":
					has_poison = true
					organ_count += 1
				"organ_electric":
					has_electric = true
					organ_count += 1

	var r: float = 18.0 * s
	var is_pure_starter: bool = (ocean_tier == 0 and organ_count == 0 and subspecies.is_empty())

	# Silhouette preview mode for locked codex cards (procedural translucent silhouette)
	if locked_silhouette:
		var sil_col := Color(0.08, 0.22, 0.34, 0.78)
		var sil_rim := Color(0.32, 0.62, 0.74, 0.45)
		_draw_stage1_gel_segment(ci, pos, r * 0.98, r * 0.90, rot, sil_col, sil_rim, Color(0.6, 0.85, 0.95, 0.16), 1.0, s)
		if ocean_tier > 0:
			_draw_stage1_gel_segment(ci, pos - fwd * (r * 0.85), r * 0.66, r * 0.56, rot, sil_col, sil_rim, Color(0.6, 0.85, 0.95, 0.12), 1.0, s)
		return

	var alpha_mul: float = 0.54 if in_kelp_stealth else 1.0
	var pal: Dictionary = _resolve_stage1_palette(metabolism, subspecies, in_kelp_stealth, in_sunbeam)
	var body_col: Color = pal["body"]
	var core_col: Color = pal["core"]
	var rim_col: Color = pal["rim"]
	var nuc_col: Color = pal["nucleus"]
	var spot_col: Color = pal["spot"]
	var out_col := Color(ArtPalette.SOFT_OUTLINE_OCEAN.r, ArtPalette.SOFT_OUTLINE_OCEAN.g, ArtPalette.SOFT_OUTLINE_OCEAN.b, ArtPalette.SOFT_OUTLINE_OCEAN.a * alpha_mul)

	# 1. Tight subtle breathing glow ONLY (no cluttered permanent big concentric circles!)
	var breath: float = sin(anim_t * 3.8)
	var glow_r: float = r * (1.20 + breath * 0.04)
	ci.draw_circle(pos, glow_r, Color(body_col.r, body_col.g, body_col.b, (0.12 if is_pure_starter else 0.14) * alpha_mul))
	if in_sunbeam:
		ci.draw_circle(pos, r * 1.30, Color(1.0, 0.94, 0.56, 0.16))
	elif in_kelp_stealth:
		ci.draw_circle(pos, r * 1.28, Color(0.32, 0.90, 0.68, 0.12))

	# Soft underwater drop shadow
	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, r * 0.88), r * (0.94 + float(ocean_tier) * 0.14), r * 0.34, 0.13 * alpha_mul)

	# 2. Pure Round Transparent Starter Cell (ocean_tier == 0 and no organs)
	if is_pure_starter:
		var sq_x: float = 1.0 + breath * 0.025
		var sq_y: float = 1.0 - breath * 0.025
		var cell_rx: float = r * 0.98 * sq_x
		var cell_ry: float = r * 0.94 * sq_y

		# Delicate faint membrane rim shimmer (no long bug legs!)
		for ci_i in range(6):
			var ca: float = rot + TAU * float(ci_i) / 6.0 + sin(anim_t * 4.5 + float(ci_i)) * 0.10
			var cdir := Vector2(cos(ca), sin(ca))
			var nub_p: Vector2 = pos + cdir * (r * 0.98)
			ci.draw_line(nub_p - cdir * (1.2 * s), nub_p + cdir * (2.4 * s), Color(rim_col.r, rim_col.g, rim_col.b, 0.42 * alpha_mul), maxf(0.9, 1.3 * s), true)

		# Transparent membrane sphere
		_draw_stage1_gel_segment(ci, pos, cell_rx, cell_ry, rot, body_col, rim_col, Color(1.0, 1.0, 1.0, 0.62), alpha_mul, s)

		# Subtle internal cytoplasm tint ring
		ci.draw_arc(pos, r * 0.72, 0.0, TAU, 24, Color(core_col.r, core_col.g, core_col.b, 0.24 * alpha_mul), maxf(0.9, 1.4 * s), true)

		# 3 tiny drifting translucent vacuoles
		var vac_defs: Array[Vector3] = [
			Vector3(-0.34, 0.30, 0.15),
			Vector3(0.32, 0.34, 0.12),
			Vector3(-0.22, -0.34, 0.11),
		]
		for vi in range(vac_defs.size()):
			var vd: Vector3 = vac_defs[vi]
			var drift := Vector2(sin(anim_t * 2.1 + float(vi) * 2.2), cos(anim_t * 1.9 + float(vi) * 1.7)) * (1.4 * s)
			var vp: Vector2 = pos + fwd * (vd.x * r) + right * (vd.y * r) + drift
			var vr: float = vd.z * r
			ci.draw_circle(vp, vr, Color(core_col.r, core_col.g, core_col.b, 0.28 * alpha_mul))
			ci.draw_arc(vp, vr, 0.0, TAU, 10, Color(1.0, 1.0, 1.0, 0.50 * alpha_mul), maxf(0.7, 0.9 * s), true)

		# Tiny faint organelle specks inside cytoplasm
		for oi in range(2):
			var oa: float = anim_t * 0.9 + float(oi) * PI + 0.5
			var op: Vector2 = pos + Vector2(cos(oa), sin(oa)) * (r * 0.44)
			var opts: PackedVector2Array = SupercellDraw.make_ellipse_points(op, r * 0.14, r * 0.07, 8, oa + 0.6)
			ci.draw_colored_polygon(opts, Color(spot_col.r, spot_col.g, spot_col.b, 0.34 * alpha_mul))

		# Pulsing golden/cyan nucleus in center
		var nuc_p: Vector2 = pos - fwd * (r * 0.06)
		var nuc_pulse: float = 1.0 + sin(anim_t * 4.8) * 0.08
		ci.draw_circle(nuc_p, r * 0.42 * nuc_pulse, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.22 * alpha_mul))
		ci.draw_circle(nuc_p, r * 0.28 * nuc_pulse, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.62 * alpha_mul))
		ci.draw_circle(nuc_p, r * 0.16 * nuc_pulse, Color(1.0, 0.99, 0.88, 0.86 * alpha_mul))

		# Subtle cute translucent eyes near front rim
		var eye_r: float = r * 0.16
		for sd in [-1.0, 1.0]:
			var ep: Vector2 = pos + fwd * (r * 0.42) + right * (sd * r * 0.28)
			_draw_stage1_eye(ci, ep, eye_r, fwd, alpha_mul * 0.95, rim_col)
		return

	# 3. Multi-segmented Gelatinous Growth (ocean_tier 0..4 -> 1..5 undulating lobes)
	var seg_count: int = 1 + ocean_tier
	var head_rx: float = r * (0.98 + float(ocean_tier) * 0.06)
	var head_ry: float = r * (0.86 + float(ocean_tier) * 0.04)
	if has_streamline:
		head_rx *= 1.12
		head_ry *= 0.92

	var seg_centers: Array[Vector2] = []
	var seg_radii: Array[Vector2] = []
	var seg_rots: Array[float] = []

	var swim_phase: float = anim_t * (6.2 + float(ocean_tier) * 0.4)
	var head_sway: float = sin(swim_phase) * (0.04 if seg_count <= 2 else 0.07)
	seg_centers.append(pos + fwd * (r * 0.16 * float(mini(seg_count - 1, 2))))
	seg_radii.append(Vector2(head_rx, head_ry))
	seg_rots.append(rot + head_sway)

	var accum_back: float = head_rx * 0.62
	for i in range(1, seg_count):
		var frac: float = float(i) / maxf(1.0, float(seg_count - 1))
		var lobe_rx: float = head_rx * lerpf(0.76, 0.42, frac)
		var lobe_ry: float = head_ry * lerpf(0.84, 0.44, frac)
		accum_back += lobe_rx * 0.72
		var wave_amp: float = (3.6 + float(i) * 1.4) * s
		var wave_val: float = sin(swim_phase - float(i) * 0.95)
		var lc: Vector2 = seg_centers[0] - fwd * accum_back + right * (wave_val * wave_amp)
		var l_rot: float = rot + wave_val * 0.24
		seg_centers.append(lc)
		seg_radii.append(Vector2(lobe_rx, lobe_ry))
		seg_rots.append(l_rot)
		accum_back += lobe_rx * 0.24

	var tail_c: Vector2 = seg_centers[seg_centers.size() - 1]
	var tail_rx: float = seg_radii[seg_radii.size() - 1].x
	var tail_ry: float = seg_radii[seg_radii.size() - 1].y

	# 3a. Behind-body organs: whip flagellum tail, dorsal foil fin, hydro-jet paddles, side thorns
	if has_streamline:
		# Graceful undulating whip flagellum tail
		var whip_pts := PackedVector2Array()
		var whip_len: float = r * (1.85 + float(ocean_tier) * 0.18)
		for k in range(7):
			var fk: float = float(k) / 6.0
			var wv: float = sin(anim_t * 11.5 - fk * 4.6) * (6.2 * s * fk)
			whip_pts.append(tail_c - fwd * (tail_rx * 0.55 + fk * whip_len) + right * wv)
		ci.draw_polyline(whip_pts, Color(body_col.r, body_col.g, body_col.b, 0.34 * alpha_mul), maxf(3.0, 5.2 * s), true)
		ci.draw_polyline(whip_pts, Color(rim_col.r, rim_col.g, rim_col.b, 0.82 * alpha_mul), maxf(1.4, 2.2 * s), true)

	if has_jets:
		# Twin flared glowing cyan-mint hydro-jet thruster fins + subtle bubble puffs
		var jet_base_i: int = mini(1, seg_centers.size() - 1)
		var jc: Vector2 = seg_centers[jet_base_i]
		var jry: float = seg_radii[jet_base_i].y
		var jet_col := Color(0.32, 0.96, 0.92, 0.68 * alpha_mul)
		var jet_rim := Color(0.86, 1.0, 1.0, 0.86 * alpha_mul)
		for sd in [-1.0, 1.0]:
			var flap: float = sin(anim_t * 12.0 + sd * 0.6) * 0.18
			var pod_root: Vector2 = jc + right * (sd * jry * 0.72)
			var paddle := PackedVector2Array([
				pod_root + fwd * (4.5 * s),
				pod_root - fwd * (6.5 * s) + right * (sd * (10.5 + flap * 4.0) * s),
				pod_root - fwd * (11.0 * s) + right * (sd * 6.0 * s),
				pod_root - fwd * (4.0 * s),
			])
			SupercellDraw.draw_outlined_polygon(ci, paddle, jet_col, jet_rim, maxf(1.0, 1.3 * s))
			# Tiny hydro-jet thruster bubbles
			for bi in range(2):
				var bp: float = fmod(anim_t * 2.4 + float(bi) * 0.5 + (0.2 if sd > 0.0 else 0.0), 1.0)
				var bpos: Vector2 = pod_root - fwd * ((10.0 + bp * 16.0) * s) + right * (sd * (5.0 - bp * 2.0) * s)
				var br: float = (3.0 - bp * 1.6) * s
				ci.draw_circle(bpos, br, Color(0.76, 1.0, 1.0, (1.0 - bp) * 0.52 * alpha_mul))

	if has_spines:
		# Crisp lateral defensive bone thorns sticking out from body flanks
		var spine_fill := Color(0.95, 0.99, 0.96, 0.88 * alpha_mul)
		var spine_edge := Color(0.32, 0.68, 0.76, 0.76 * alpha_mul)
		for i in range(seg_centers.size()):
			var sc_p: Vector2 = seg_centers[i]
			var sry: float = seg_radii[i].y
			var s_len: float = (9.5 - float(i) * 1.0) * s
			for sd in [-1.0, 1.0]:
				var s_dir: Vector2 = (right * sd - fwd * 0.28).normalized()
				var s_perp: Vector2 = Vector2(-s_dir.y, s_dir.x)
				var base_p: Vector2 = sc_p + right * (sd * sry * 0.76)
				var thorn := PackedVector2Array([
					base_p - s_perp * (2.6 * s),
					base_p + s_dir * s_len,
					base_p + s_perp * (2.6 * s),
				])
				SupercellDraw.draw_outlined_polygon(ci, thorn, spine_fill, spine_edge, maxf(0.9, 1.15 * s))

	# 3b. Draw gelatinous undulating lobes back-to-front (tail -> head)
	for idx in range(seg_count - 1, -1, -1):
		var c: Vector2 = seg_centers[idx]
		var rad: Vector2 = seg_radii[idx]
		var seg_rot: float = seg_rots[idx]
		var t_frac: float = float(idx) / maxf(1.0, float(seg_count - 1))
		var seg_col: Color = body_col.lerp(spot_col, t_frac * 0.24)
		_draw_stage1_gel_segment(ci, c, rad.x, rad.y, seg_rot, seg_col, rim_col, Color(1.0, 1.0, 1.0, 0.56), alpha_mul, s)

		# Subtle organic cytoplasm speckles inside mid/tail segments
		if idx > 0:
			var spot_r: float = maxf(1.4, rad.y * 0.16)
			ci.draw_circle(c, spot_r * 1.3, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.20 * alpha_mul))
			ci.draw_circle(c, spot_r * 0.75, Color(core_col.r, core_col.g, core_col.b, 0.42 * alpha_mul))

	# Small cute tail fin tuft even without streamline when tier >= 1
	if not has_streamline and ocean_tier >= 1:
		var fin_wave: float = sin(swim_phase - float(seg_count) * 0.9) * 0.26
		var tdir: Vector2 = -fwd.rotated(fin_wave)
		var tperp: Vector2 = Vector2(-tdir.y, tdir.x)
		var tuft := PackedVector2Array([
			tail_c + tdir * (tail_rx * 0.62),
			tail_c + tdir * (tail_rx * 1.35) + tperp * (tail_ry * 0.48),
			tail_c + tdir * (tail_rx * 1.06),
			tail_c + tdir * (tail_rx * 1.35) - tperp * (tail_ry * 0.48),
		])
		ci.draw_colored_polygon(tuft, Color(body_col.r, body_col.g, body_col.b, 0.42 * alpha_mul))
		var tuft_c := PackedVector2Array(tuft)
		tuft_c.append(tuft[0])
		ci.draw_polyline(tuft_c, Color(rim_col.r, rim_col.g, rim_col.b, 0.66 * alpha_mul), maxf(0.9, 1.2 * s), true)

	# 3c. Tasteful Subspecies tint/pattern overlay on top of segments
	_draw_stage1_subspecies_pattern(ci, seg_centers, seg_radii, fwd, right, rot, subspecies, anim_t, alpha_mul, s)

	# 3d. Dorsal & Internal Head Details (Nucleus + Organ Overlays)
	var head_c: Vector2 = seg_centers[0]
	var nuc_p: Vector2 = head_c - fwd * (head_rx * 0.14)
	var nuc_pulse: float = 1.0 + sin(anim_t * 4.8) * 0.08
	ci.draw_circle(nuc_p, head_ry * 0.44 * nuc_pulse, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.22 * alpha_mul))
	ci.draw_circle(nuc_p, head_ry * 0.27 * nuc_pulse, Color(nuc_col.r, nuc_col.g, nuc_col.b, 0.62 * alpha_mul))
	ci.draw_circle(nuc_p, head_ry * 0.14 * nuc_pulse, Color(1.0, 0.99, 0.90, 0.85 * alpha_mul))

	# Organ Scales: overlapping iridescent carapace shield plates hugging dorsal segments
	if has_scales:
		for i in range(seg_count):
			var sc_p: Vector2 = seg_centers[i]
			var srx: float = seg_radii[i].x * 0.72
			var sry: float = seg_radii[i].y * 0.72
			var plate := PackedVector2Array([
				sc_p + fwd * (srx * 0.62),
				sc_p + right * (sry * 0.82),
				sc_p - fwd * (srx * 0.42) + right * (sry * 0.56),
				sc_p - fwd * (srx * 0.68),
				sc_p - fwd * (srx * 0.42) - right * (sry * 0.56),
				sc_p - right * (sry * 0.82),
			])
			ci.draw_colored_polygon(plate, Color(0.56, 0.96, 0.96, 0.24 * alpha_mul))
			var pc := PackedVector2Array(plate)
			pc.append(plate[0])
			ci.draw_polyline(pc, Color(0.84, 1.0, 0.98, 0.68 * alpha_mul), maxf(1.0, 1.5 * s), true)

	# Organ Streamline: elongated swept dorsal foil fin
	if has_streamline:
		var fin_base: Vector2 = head_c - fwd * (head_rx * 0.12)
		var d_fin := PackedVector2Array([
			fin_base + fwd * (head_rx * 0.42),
			fin_base - fwd * (head_rx * 0.65) + right * (sin(swim_phase) * 2.5 * s),
			fin_base - fwd * (head_rx * 0.26),
		])
		ci.draw_colored_polygon(d_fin, Color(0.76, 1.0, 1.0, 0.46 * alpha_mul))
		var dfc := PackedVector2Array(d_fin)
		dfc.append(d_fin[0])
		ci.draw_polyline(dfc, Color(0.92, 1.0, 1.0, 0.78 * alpha_mul), maxf(0.9, 1.3 * s), true)

	# Organ Poison: pulsing neon lime-emerald translucent venom gland sacs on both flanks
	if has_poison:
		var p_fill := Color(ArtPalette.POISON_GREEN.r, ArtPalette.POISON_GREEN.g, ArtPalette.POISON_GREEN.b, 0.74 * alpha_mul)
		var p_glow := Color(ArtPalette.POISON_GREEN.r, ArtPalette.POISON_GREEN.g, ArtPalette.POISON_GREEN.b, 0.24 * alpha_mul)
		var p_idx: int = mini(1, seg_count - 1)
		var pc_base: Vector2 = seg_centers[p_idx]
		var pry: float = seg_radii[p_idx].y
		for sd in [-1.0, 1.0]:
			for g_i in range(2):
				var gp: Vector2 = pc_base - fwd * (float(g_i) * 6.0 * s) + right * (sd * pry * (0.94 - float(g_i) * 0.10))
				var gr: float = (4.2 - float(g_i) * 0.7) * s * (0.92 + 0.10 * sin(anim_t * 5.6 + float(g_i) + sd))
				ci.draw_circle(gp, gr * 1.55, p_glow)
				ci.draw_circle(gp, gr, p_fill)
				ci.draw_circle(gp + Vector2(-gr * 0.25, -gr * 0.28), gr * 0.32, Color(0.92, 1.0, 0.88, 0.80 * alpha_mul))
				var bp: float = fmod(anim_t * 0.9 + float(g_i) * 0.45 + (0.25 if sd > 0.0 else 0.0), 1.0)
				var bpos: Vector2 = gp - fwd * (bp * 13.0 * s) + right * (sd * sin(bp * PI) * 5.5 * s)
				ci.draw_circle(bpos, (2.2 - bp * 1.1) * s, Color(ArtPalette.POISON_GREEN.r, ArtPalette.POISON_GREEN.g, ArtPalette.POISON_GREEN.b, (1.0 - bp) * 0.56 * alpha_mul))

	# Organ Electric: bright cyan bio-electric crystal nodes + crackling arcs along body ridge
	if has_electric:
		var e_col := Color(ArtPalette.ELECTRIC_CYAN.r, ArtPalette.ELECTRIC_CYAN.g, ArtPalette.ELECTRIC_CYAN.b, 0.88 * alpha_mul)
		var e_glow := Color(ArtPalette.ELECTRIC_CYAN.r, ArtPalette.ELECTRIC_CYAN.g, ArtPalette.ELECTRIC_CYAN.b, 0.26 * alpha_mul)
		for i in range(seg_count):
			var nc: Vector2 = seg_centers[i]
			var nr: float = (3.4 - float(i) * 0.3) * s
			ci.draw_circle(nc, nr * 1.7, e_glow)
			var c_pts: PackedVector2Array = SupercellDraw.make_regular_polygon(nc, nr, 4, anim_t * 0.8 + float(i))
			ci.draw_colored_polygon(c_pts, e_col)
			ci.draw_circle(nc, nr * 0.45, Color(1.0, 1.0, 1.0, 0.90 * alpha_mul))
		# Crackling arc lines between nodes or along flanks
		for sd in [-1.0, 1.0]:
			var p0: Vector2 = head_c + fwd * (head_rx * 0.42) + right * (sd * head_ry * 0.86)
			var p1: Vector2 = head_c - fwd * (head_rx * 0.22) + right * (sd * head_ry * (1.12 + sin(anim_t * 28.0 + sd * 2.0) * 0.16))
			var p2: Vector2 = tail_c + right * (sd * tail_ry * 0.84)
			var arc_pts := PackedVector2Array([p0, p1, p2])
			ci.draw_polyline(arc_pts, e_glow, 4.0 * s, true)
			ci.draw_polyline(arc_pts, e_col, maxf(1.2, 1.7 * s), true)
			ci.draw_polyline(arc_pts, Color(1.0, 1.0, 1.0, 0.86 * alpha_mul), maxf(0.6, 0.9 * s), true)

	# Organ Jaws: articulated translucent-amber/coral serrated pincer jaws at snout
	if has_jaws:
		var chomp: float = absf(sin(anim_t * 9.5)) * 0.26
		var jaw_fill := Color("#FFB07C")
		jaw_fill.a = 0.86 * alpha_mul
		var jaw_edge := Color("#E86A58")
		jaw_edge.a = 0.82 * alpha_mul
		for sd in [-1.0, 1.0]:
			var jbase: Vector2 = head_c + fwd * (head_rx * 0.78) + right * (sd * head_ry * (0.36 + chomp * 0.28))
			var tip_in: float = sd * (0.14 - chomp * 0.34)
			var pincer := PackedVector2Array([
				jbase - right * (sd * 2.8 * s),
				jbase + fwd * (5.5 * s) + right * (sd * 4.4 * s),
				jbase + fwd * (11.5 * s) - right * (tip_in * 10.0 * s + sd * 1.4 * s),
				jbase + fwd * (6.2 * s) - right * (sd * 0.6 * s),
			])
			SupercellDraw.draw_outlined_polygon(ci, pincer, jaw_fill, jaw_edge, maxf(0.9, 1.25 * s))

	# Organ Nerves: delicate glowing curved sensory antennae whiskers sweeping forward
	if has_nerves:
		var pulse_n: float = 0.68 + 0.32 * sin(anim_t * 10.5)
		for sd in [-1.0, 1.0]:
			var a_pts := PackedVector2Array()
			for k in range(5):
				var fk: float = float(k) / 4.0
				var sw: float = sin(anim_t * 6.0 + sd * 1.2 + fk * 2.2) * (2.6 * s * fk)
				var ap: Vector2 = head_c + fwd * (head_rx * (0.72 + fk * 0.88)) + right * (sd * head_ry * (0.32 + fk * 0.56) + sw)
				a_pts.append(ap)
			ci.draw_polyline(a_pts, Color(0.55, 0.98, 1.0, 0.35 * pulse_n * alpha_mul), maxf(2.4, 3.6 * s), true)
			ci.draw_polyline(a_pts, Color(0.84, 1.0, 1.0, 0.84 * alpha_mul), maxf(1.0, 1.4 * s), true)
			var tip_a: Vector2 = a_pts[a_pts.size() - 1]
			ci.draw_circle(tip_a, maxf(1.6, 2.3 * s), Color(1.0, 0.96, 0.72, 0.88 * alpha_mul))

	# 3e. Expressive EoS2 Eyes (enlarged + cute lateral eye-stalks when organ_vision is equipped)
	var eye_r: float = (head_ry * 0.27) if has_vision else (head_ry * 0.21)
	var eye_fwd: float = head_rx * 0.42
	var eye_spread: float = head_ry * (0.42 if has_vision else 0.34)
	for sd in [-1.0, 1.0]:
		var ep: Vector2 = head_c + fwd * eye_fwd + right * (sd * eye_spread)
		if has_vision:
			# Cute tiny translucent lateral eye-stalk connecting eye
			var stalk_root: Vector2 = head_c + fwd * (head_rx * 0.26) + right * (sd * head_ry * 0.26)
			ci.draw_line(stalk_root, ep, Color(rim_col.r, rim_col.g, rim_col.b, 0.72 * alpha_mul), maxf(2.0, 3.4 * s), true)
		_draw_stage1_eye(ci, ep, eye_r, fwd, alpha_mul, rim_col)
		if has_vision:
			# Cute secondary tiny lateral ocelli pair
			var op: Vector2 = head_c + fwd * (head_rx * 0.08) + right * (sd * head_ry * 0.66)
			_draw_stage1_eye(ci, op, eye_r * 0.56, (fwd + right * sd * 0.6).normalized(), alpha_mul, ArtPalette.S1_SONAR_CYAN)

	# 3f. Tier 3/4 subtle regal crest shimmer
	if ocean_tier >= 4:
		var crown_p: Vector2 = head_c + Vector2(0.0, -head_ry * 1.18)
		SupercellDraw.draw_crown(ci, crown_p, 11.5 * s, ArtPalette.GOLD, out_col)
	elif ocean_tier == 3:
		var star_p: Vector2 = head_c + Vector2(0.0, -head_ry * 1.14)
		var star_s: float = (5.4 + sin(anim_t * 5.0) * 1.1) * s
		SupercellDraw.draw_star(ci, star_p, star_s, star_s * 0.45, 4, Color("#FFF4B8"), Color(0.28, 0.44, 0.52, 0.32), 1.0, anim_t * 0.7)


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
		# --- Ocean V2.0: 3 Metabolisms ---
		"heterotroph":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.66, ArtPalette.APEX_PRIMARY, ArtPalette.OUTLINE, 2.6, true)
			for sd in [-1.0, 1.0]:
				var fang := PackedVector2Array([
					center + Vector2(sd * r * 0.14, -r * 0.34),
					center + Vector2(sd * r * 0.56, -r * 0.24),
					center + Vector2(sd * r * 0.28, r * 0.44),
				])
				SupercellDraw.draw_outlined_polygon(ci, fang, Color("#FFF7ED"), ArtPalette.OUTLINE, 2.0)
		"autotroph":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.66, ArtPalette.TITAN_PRIMARY, ArtPalette.OUTLINE, 2.6, true)
			SupercellDraw.draw_outlined_ellipse(ci, center + Vector2(-r * 0.22, -r * 0.05), r * 0.34, r * 0.18, -0.65, ArtPalette.S1_KELP_LIGHT, ArtPalette.OUTLINE, 1.8, false)
			SupercellDraw.draw_outlined_ellipse(ci, center + Vector2(r * 0.22, -r * 0.05), r * 0.34, r * 0.18, 0.65, ArtPalette.S1_KELP_LIGHT, ArtPalette.OUTLINE, 1.8, false)
			SupercellDraw.draw_star(ci, center + Vector2(0.0, -r * 0.38), r * 0.28, r * 0.13, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 1.4)
		"mixotroph":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.62, ArtPalette.QUANTUM_PRIMARY, ArtPalette.OUTLINE, 2.6, true)
			ci.draw_arc(center, r * 0.84, 0.0, TAU, 24, ArtPalette.QUANTUM_VIOLET, 3.0, true)
			SupercellDraw.draw_outlined_circle(ci, center + Vector2(-r * 0.26, -r * 0.14), r * 0.22, ArtPalette.S1_KELP_LIGHT, ArtPalette.OUTLINE, 1.6, true)
			SupercellDraw.draw_outlined_circle(ci, center + Vector2(r * 0.26, r * 0.16), r * 0.22, ArtPalette.QUANTUM_VIOLET, ArtPalette.OUTLINE, 1.6, true)
		# --- Ocean V2.0: 7 Modular Organs ---
		"organ_jaws":
			for sd in [-1.0, 1.0]:
				var jaw := PackedVector2Array([
					center + Vector2(sd * r * 0.10, -r * 0.66),
					center + Vector2(sd * r * 0.72, -r * 0.12),
					center + Vector2(sd * r * 0.26, r * 0.68),
				])
				SupercellDraw.draw_outlined_polygon(ci, jaw, Color("#FFF7ED"), ArtPalette.OUTLINE, 2.4)
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.26, ArtPalette.APEX_PRIMARY, ArtPalette.OUTLINE, 2.0, true)
		"organ_spines":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.42, ArtPalette.APEX_PRIMARY, ArtPalette.OUTLINE, 2.4, true)
			for i in range(6):
				var a: float = TAU * float(i) / 6.0 - PI * 0.5
				var d := Vector2(cos(a), sin(a))
				var p := Vector2(-d.y, d.x)
				var sp := PackedVector2Array([
					center + d * (r * 0.36) - p * (r * 0.16),
					center + d * (r * 0.94),
					center + d * (r * 0.36) + p * (r * 0.16),
				])
				SupercellDraw.draw_outlined_polygon(ci, sp, ArtPalette.APEX_GOLD, ArtPalette.OUTLINE, 1.8)
		"organ_scales":
			for row in range(2):
				var y_off: float = (float(row) - 0.5) * r * 0.42
				var hex: PackedVector2Array = SupercellDraw.make_regular_polygon(center + Vector2(0.0, y_off), r * 0.48, 6, 0.0)
				SupercellDraw.draw_outlined_polygon(ci, hex, ArtPalette.TITAN_PRIMARY if row == 0 else ArtPalette.TITAN_STEEL, ArtPalette.OUTLINE, 2.4)
		"organ_jets":
			for sd in [-1.0, 1.0]:
				var pod_c: Vector2 = center + Vector2(sd * r * 0.38, -r * 0.12)
				SupercellDraw.draw_outlined_capsule(ci, pod_c + Vector2(0.0, -r * 0.38), pod_c + Vector2(0.0, r * 0.28), r * 0.20, ArtPalette.BTN_BLUE, ArtPalette.OUTLINE, 2.2)
				ci.draw_circle(pod_c + Vector2(0.0, r * 0.62), r * 0.18, ArtPalette.S1_CURRENT_FLOW)
				ci.draw_circle(pod_c + Vector2(0.0, r * 0.84), r * 0.11, Color.WHITE)
		"organ_streamline":
			SupercellDraw.draw_outlined_ellipse(ci, center, r * 0.80, r * 0.34, -0.35, ArtPalette.QUANTUM_PRIMARY, ArtPalette.OUTLINE, 2.5, true)
			ci.draw_line(center + Vector2(-r * 0.82, r * 0.46), center + Vector2(r * 0.55, -r * 0.05), Color("#E0FCFF"), 2.4, true)
			ci.draw_line(center + Vector2(-r * 0.68, -r * 0.05), center + Vector2(r * 0.45, -r * 0.46), Color("#E0FCFF"), 2.0, true)
		"organ_vision":
			ci.draw_arc(center, r * 0.84, 0.0, TAU, 24, ArtPalette.S1_SONAR_CYAN, 2.4, true)
			SupercellDraw.draw_cute_eye(ci, center, r * 0.52, Vector2(0.5, -0.3), Color("#0E7490"))
		"organ_nerves":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.64, Color("#0E3B59"), ArtPalette.OUTLINE, 2.4, false)
			var bolt := PackedVector2Array([
				center + Vector2(-r * 0.36, -r * 0.44),
				center + Vector2(r * 0.18, -r * 0.06),
				center + Vector2(-r * 0.16, r * 0.08),
				center + Vector2(r * 0.38, r * 0.48),
			])
			ci.draw_polyline(bolt, ArtPalette.OUTLINE, 6.2, true)
			ci.draw_polyline(bolt, ArtPalette.S1_SONAR_GOLD, 3.2, true)
		"organ_poison":
			# Glowing emerald-lime venom gland cluster + drifting spore puffs
			ci.draw_circle(center, r * 0.78, Color(ArtPalette.POISON_GREEN.r, ArtPalette.POISON_GREEN.g, ArtPalette.POISON_GREEN.b, 0.24))
			SupercellDraw.draw_outlined_circle(ci, center + Vector2(-r * 0.24, r * 0.14), r * 0.36, ArtPalette.POISON_GREEN, ArtPalette.SOFT_OUTLINE_OCEAN, 1.5, true)
			SupercellDraw.draw_outlined_circle(ci, center + Vector2(r * 0.26, r * 0.18), r * 0.30, ArtPalette.lighten(ArtPalette.POISON_GREEN, 0.16), ArtPalette.SOFT_OUTLINE_OCEAN, 1.4, true)
			SupercellDraw.draw_outlined_circle(ci, center + Vector2(0.0, -r * 0.24), r * 0.28, Color("#B9FF9E"), ArtPalette.SOFT_OUTLINE_OCEAN, 1.4, true)
			ci.draw_circle(center + Vector2(r * 0.46, -r * 0.42), r * 0.12, Color(ArtPalette.POISON_GREEN.r, ArtPalette.POISON_GREEN.g, ArtPalette.POISON_GREEN.b, 0.85))
			ci.draw_circle(center + Vector2(-r * 0.44, -r * 0.36), r * 0.09, Color(0.84, 1.0, 0.78, 0.85))
		"organ_electric":
			# Bright electric cyan-white plasma prongs & lightning bolt
			ci.draw_circle(center, r * 0.82, Color(ArtPalette.ELECTRIC_CYAN.r, ArtPalette.ELECTRIC_CYAN.g, ArtPalette.ELECTRIC_CYAN.b, 0.26))
			ci.draw_arc(center, r * 0.70, 0.0, TAU, 24, ArtPalette.ELECTRIC_CYAN, 2.2, true)
			var eb := PackedVector2Array([
				center + Vector2(r * 0.12, -r * 0.68),
				center + Vector2(-r * 0.32, r * 0.04),
				center + Vector2(r * 0.10, r * 0.04),
				center + Vector2(-r * 0.16, r * 0.68),
			])
			ci.draw_polyline(eb, ArtPalette.SOFT_OUTLINE_OCEAN, 5.2, true)
			ci.draw_polyline(eb, ArtPalette.ELECTRIC_CYAN, 3.0, true)
			ci.draw_polyline(eb, Color.WHITE, 1.4, true)
		# --- Ocean V2.0: 8 Subspecies Icons ---
		"luminous_eel":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.68, ArtPalette.SUB_LUMINOUS_EEL, ArtPalette.OUTLINE, 2.5, true)
			var z := PackedVector2Array([
				center + Vector2(-r * 0.32, -r * 0.42),
				center + Vector2(r * 0.22, -r * 0.04),
				center + Vector2(-r * 0.18, r * 0.08),
				center + Vector2(r * 0.34, r * 0.44),
			])
			ci.draw_polyline(z, ArtPalette.GOLD, 3.6, true)
		"venom_coral":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.62, ArtPalette.SUB_VENOM_CORAL, ArtPalette.OUTLINE, 2.5, true)
			for i in range(5):
				var a: float = TAU * float(i) / 5.0 - PI * 0.5
				SupercellDraw.draw_outlined_circle(ci, center + Vector2(cos(a), sin(a)) * (r * 0.58), r * 0.20, ArtPalette.S1_CORAL_ORANGE, ArtPalette.OUTLINE, 1.6, false)
		"abyss_maw":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.68, ArtPalette.SUB_ABYSS_MAW, ArtPalette.OUTLINE, 2.6, true)
			SupercellDraw.draw_star(ci, center + Vector2(0.0, -r * 0.26), r * 0.32, r * 0.15, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 1.5)
			for sd in [-1.0, 1.0]:
				var tf := PackedVector2Array([center + Vector2(sd * r * 0.14, r * 0.08), center + Vector2(sd * r * 0.44, r * 0.08), center + Vector2(sd * r * 0.28, r * 0.52)])
				SupercellDraw.draw_outlined_polygon(ci, tf, Color.WHITE, ArtPalette.OUTLINE, 1.5)
		"solar_crystal":
			SupercellDraw.draw_crystal_icon(ci, center, r * 0.82, ArtPalette.SUB_SOLAR_CRYSTAL)
			SupercellDraw.draw_star(ci, center, r * 0.30, r * 0.14, 4, ArtPalette.GOLD, ArtPalette.OUTLINE, 1.3)
		"phantom_ray":
			var ray_pts := PackedVector2Array([
				center + Vector2(0.0, -r * 0.66),
				center + Vector2(r * 0.86, r * 0.10),
				center + Vector2(0.0, r * 0.62),
				center + Vector2(-r * 0.86, r * 0.10),
			])
			SupercellDraw.draw_outlined_polygon(ci, ray_pts, ArtPalette.SUB_PHANTOM_RAY, ArtPalette.OUTLINE, 2.5)
			ci.draw_circle(center, r * 0.22, Color("#E0FCFF"))
		"iron_nautilus":
			SupercellDraw.draw_outlined_circle(ci, center, r * 0.70, ArtPalette.SUB_IRON_NAUTILUS, ArtPalette.OUTLINE, 2.6, true)
			ci.draw_arc(center, r * 0.44, 0.0, TAU * 0.84, 18, ArtPalette.GOLD, 3.2, true)
			ci.draw_arc(center, r * 0.22, 0.5, TAU * 0.86, 12, Color("#FEF3C7"), 2.4, true)
		"sonic_dolphin":
			SupercellDraw.draw_outlined_ellipse(ci, center + Vector2(-r * 0.12, 0.0), r * 0.54, r * 0.36, -0.25, ArtPalette.SUB_SONIC_DOLPHIN, ArtPalette.OUTLINE, 2.4, true)
			ci.draw_arc(center + Vector2(r * 0.18, 0.0), r * 0.48, -0.8, 0.8, 12, ArtPalette.S1_SONAR_GOLD, 2.8, true)
			ci.draw_arc(center + Vector2(r * 0.28, 0.0), r * 0.68, -0.7, 0.7, 12, ArtPalette.S1_SONAR_CYAN, 2.4, true)
		"crimson_shark":
			var fin := PackedVector2Array([
				center + Vector2(-r * 0.58, r * 0.55),
				center + Vector2(r * 0.16, -r * 0.72),
				center + Vector2(r * 0.58, r * 0.55),
			])
			SupercellDraw.draw_outlined_polygon(ci, fin, ArtPalette.SUB_CRIMSON_SHARK, ArtPalette.OUTLINE, 2.6)
			ci.draw_line(center + Vector2(-r * 0.18, r * 0.12), center + Vector2(r * 0.18, r * 0.12), Color("#FFF1F2"), 2.4, true)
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
	if stage == 1:
		var sub_id: String = String(traits.get("subspecies", ""))
		if not sub_id.is_empty():
			return ArtPalette.get_subspecies_color(sub_id)
		match String(traits.get("metabolism", "")):
			"heterotroph":
				return ArtPalette.APEX_PRIMARY
			"autotroph":
				return ArtPalette.TITAN_PRIMARY
			"mixotroph":
				return ArtPalette.QUANTUM_PRIMARY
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
