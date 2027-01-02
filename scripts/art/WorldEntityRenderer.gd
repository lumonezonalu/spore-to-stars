class_name WorldEntityRenderer
extends Node2D

## Renders all stage-specific world entities, projectiles, Stage 2 Civilization Obelisk,
## Stage 4 Alien Worlds, the 2-phase Void Dreadnought Boss, and navigation guide arrows.

const TEX_ECO_KIN: Texture2D = preload("res://assets/ocean_v3/eco_kin_friendly.png")
const TEX_ECO_RIVAL_DART: Texture2D = preload("res://assets/ocean_v3/eco_rival_dart.png")
const TEX_ECO_RIVAL_VENOM: Texture2D = preload("res://assets/ocean_v3/eco_rival_venom.png")
const TEX_ECO_PREDATOR: Texture2D = preload("res://assets/ocean_v3/eco_predator_crimson.png")
const TEX_ECO_JELLY: Texture2D = preload("res://assets/ocean_v3/eco_jelly_violet.png")
const TEX_ECO_LEVIATHAN: Texture2D = preload("res://assets/ocean_v3/eco_leviathan_boss.png")

const TEX_FOOD_PEARL: Texture2D = preload("res://assets/ocean_v3/food_pearl_spore.png")
const TEX_FOOD_SPIRAL: Texture2D = preload("res://assets/ocean_v3/food_spiral_algae.png")
const TEX_FOOD_STAR: Texture2D = preload("res://assets/ocean_v3/food_star_diatom.png")
const TEX_FOOD_AMBER: Texture2D = preload("res://assets/ocean_v3/food_amber_rods.png")
const TEX_FOOD_CORAL: Texture2D = preload("res://assets/ocean_v3/food_coral_bud.png")
const TEX_FOOD_PRISM: Texture2D = preload("res://assets/ocean_v3/food_prism_crystal.png")
const TEX_FOOD_MEAT: Texture2D = preload("res://assets/ocean_v3/food_meat_chunk.png")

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

	# Stage 1 Feeding Tendril / Proboscis Beams
	if stage == 1:
		var feeding_beams: Array = _state.get("feeding_beams", [])
		if not feeding_beams.is_empty():
			_draw_feeding_beams(feeding_beams, anim_t)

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

	# Stage 1 Vision Radar Pings (organ_vision / active Boss / shore / kin edge pips around player)
	if stage == 1:
		var radar_pings: Array = _state.get("radar_pings", [])
		if not radar_pings.is_empty():
			_draw_stage1_radar_pings(player_pos, radar_pings, anim_t)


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
	var wname: String = String(w.get("name", "异星"))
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
	var player_tier: int = int(_state.get("player_tier", _state.get("ocean_tier", 0)))

	match kind:
		"nutrient_green":
			_draw_nutrient_green(pos, radius, anim_t)
		"nutrient_spiral":
			_draw_nutrient_spiral(pos, radius, anim_t)
		"nutrient_star":
			_draw_nutrient_star(pos, radius, anim_t)
		"nutrient_gold":
			_draw_nutrient_gold(pos, radius, anim_t)
		"nutrient_coral":
			_draw_nutrient_coral(pos, radius, anim_t)
		"nutrient_crystal":
			_draw_nutrient_crystal(pos, radius, anim_t)
		"meat_chunk":
			_draw_meat_chunk(pos, rot, radius, anim_t)
		"plankton_diatom":
			_draw_plankton_diatom(pos, radius, anim_t)
		"microbe_small":
			_draw_microbe_small(pos, rot, radius, anim_t, hit_flash)
			_draw_stage1_threat_badge(pos, radius, int(ent.get("tier", 1)), player_tier, false)
		"sting_jelly":
			_draw_sting_jelly(pos, radius, hp_ratio, anim_t, hit_flash)
			_draw_stage1_threat_badge(pos, radius, int(ent.get("tier", 2)), player_tier, false)
		"microbe_predator":
			var pred_tier: int = int(ent.get("tier", 2))
			var pred_danger: bool = bool(ent.get("dangerous", false)) or pred_tier > player_tier
			_draw_microbe_predator(pos, rot, radius, hp_ratio, anim_t, hit_flash, pred_danger)
			_draw_stage1_threat_badge(pos, radius, pred_tier, player_tier, pred_danger)
		"reef_stalker":
			var stalk_tier: int = int(ent.get("tier", 3))
			var stalk_danger: bool = bool(ent.get("dangerous", false)) or stalk_tier > player_tier
			_draw_reef_stalker(pos, rot, radius, hp_ratio, anim_t, hit_flash, stalk_danger)
			_draw_stage1_threat_badge(pos, radius, stalk_tier, player_tier, stalk_danger)
		"ocean_kin":
			_draw_ocean_kin(ent, anim_t)
			_draw_stage1_threat_badge(pos, radius, int(ent.get("tier", maxi(1, player_tier))), player_tier, false, true)
		"rival_dart":
			var rd_tier: int = int(ent.get("tier", 1))
			var rd_danger: bool = bool(ent.get("dangerous", false)) or rd_tier > player_tier
			_draw_rival_dart(pos, rot, radius, hp_ratio, anim_t, hit_flash, rd_danger)
			_draw_stage1_threat_badge(pos, radius, rd_tier, player_tier, rd_danger)
		"rival_venom":
			var rv_tier: int = int(ent.get("tier", 2))
			var rv_danger: bool = bool(ent.get("dangerous", false)) or rv_tier > player_tier
			_draw_rival_venom(pos, rot, radius, hp_ratio, anim_t, hit_flash, rv_danger)
			_draw_stage1_threat_badge(pos, radius, rv_tier, player_tier, rv_danger)
		"abyssal_leviathan", "ocean_boss":
			_draw_abyssal_leviathan_boss(ent, anim_t)
		"part_orb":
			_draw_part_orb(pos, radius, anim_t)
		"poison_cloud":
			_draw_poison_cloud(pos, radius, hp_ratio, anim_t)
		"thermal_vent":
			_draw_thermal_vent(pos, radius, anim_t)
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

	# Status effect rings (slow / stun / burn / blind)
	if float(ent.get("slow_timer", 0.0)) > 0.05:
		draw_arc(pos, radius + 5.0, 0.0, TAU, 20, Color(0.22, 0.90, 1.0, 0.75), 2.5, true)
	if float(ent.get("stun_timer", 0.0)) > 0.05:
		for s in range(3):
			var sa: float = anim_t * 6.0 + TAU * float(s) / 3.0
			var sp: Vector2 = pos + Vector2(cos(sa) * radius * 0.85, -radius - 6.0 + sin(sa) * 4.0)
			SupercellDraw.draw_star(self, sp, 4.5, 2.0, 4, ArtPalette.GOLD, ArtPalette.SOFT_OUTLINE_OCEAN, 1.1)
	if float(ent.get("blind_timer", 0.0)) > 0.05:
		var halo_c: Vector2 = pos + Vector2(0.0, -radius * 0.72)
		var b_pulse: float = 0.78 + 0.22 * sin(anim_t * 8.0)
		draw_arc(halo_c, radius * 0.62, 0.0, TAU, 20, Color(ArtPalette.GOLD.r, ArtPalette.GOLD.g, ArtPalette.GOLD.b, 0.48 * b_pulse), 1.8, true)
		for bs in range(3):
			var ba: float = anim_t * 4.6 + TAU * float(bs) / 3.0
			var bp: Vector2 = halo_c + Vector2(cos(ba) * radius * 0.62, sin(ba) * radius * 0.22)
			draw_circle(bp, 5.2, Color(ArtPalette.GOLD.r, ArtPalette.GOLD.g, ArtPalette.GOLD.b, 0.24 * b_pulse))
			SupercellDraw.draw_star(self, bp, 4.8, 2.1, 4, Color("#FFF4B8"), Color(0.45, 0.30, 0.06, 0.45), 0.9, ba)
	if float(ent.get("burn_timer", 0.0)) > 0.05:
		draw_circle(pos + Vector2(sin(anim_t * 18.0) * 4.0, -radius * 0.5), 4.5, Color(1.0, 0.45, 0.12, 0.85))


func _draw_gel_ellipse(
	pos: Vector2,
	rx: float,
	ry: float,
	rot: float,
	fill: Color,
	rim: Color,
	rim_w: float = 1.6,
	segs: int = 20
) -> void:
	var pts: PackedVector2Array = SupercellDraw.clean_polygon(SupercellDraw.make_ellipse_points(pos, rx, ry, segs, rot))
	if pts.size() < 3:
		return
	draw_colored_polygon(pts, fill)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, rim, rim_w, true)
	# Soft translucent top-left specular membrane glint
	var fwd := Vector2(cos(rot), sin(rot))
	var right := Vector2(-fwd.y, fwd.x)
	var spec_pos: Vector2 = pos + fwd * (rx * 0.22) - right * (ry * 0.30)
	var spec_pts: PackedVector2Array = SupercellDraw.clean_polygon(SupercellDraw.make_ellipse_points(spec_pos, rx * 0.44, ry * 0.20, 12, rot - 0.12))
	if spec_pts.size() >= 3:
		draw_colored_polygon(spec_pts, Color(1.0, 1.0, 0.98, minf(0.42, fill.a * 0.50)))


func _draw_gel_eye(pos: Vector2, radius: float, look_dir: Vector2, iris_col: Color, angry: bool = false) -> void:
	var rr: float = maxf(2.0, radius)
	var ldir: Vector2 = look_dir.normalized() if look_dir.length_squared() > 0.001 else Vector2.RIGHT
	# Soft sclera rim (no harsh thick sticker border)
	draw_circle(pos, rr * 1.08, Color(0.08, 0.18, 0.28, 0.48))
	draw_circle(pos, rr, Color(0.96, 0.99, 1.0, 0.96))
	var pupil_p: Vector2 = pos + ldir * (rr * 0.24)
	draw_circle(pupil_p, rr * 0.62, iris_col)
	draw_circle(pupil_p + ldir * (rr * 0.06), rr * 0.34, Color("#0C1222"))
	# Glossy double catchlight
	draw_circle(pos + Vector2(-rr * 0.28, -rr * 0.30), maxf(1.0, rr * 0.28), Color(1.0, 1.0, 1.0, 0.96))
	draw_circle(pos + Vector2(rr * 0.22, rr * 0.28), maxf(0.8, rr * 0.13), Color(1.0, 1.0, 1.0, 0.65))
	if angry:
		var perp := Vector2(-ldir.y, ldir.x)
		draw_line(pos - perp * (rr * 0.9) + ldir * (rr * 0.5), pos + perp * (rr * 0.8) - ldir * (rr * 0.15), Color(0.18, 0.06, 0.10, 0.68), maxf(1.4, rr * 0.28), true)


func _draw_stage1_threat_badge(
	pos: Vector2,
	r: float,
	ent_tier: int,
	player_tier: int,
	dangerous: bool,
	is_kin: bool = false
) -> void:
	var badge_col: Color
	if is_kin:
		badge_col = Color("#38BDF8")
	elif dangerous or ent_tier > player_tier:
		badge_col = Color("#FB7185") # Coral red predator
	elif ent_tier == player_tier:
		badge_col = Color("#FBBF24") # Amber rival
	else:
		badge_col = Color("#34D399") # Emerald edible

	var bp: Vector2 = pos + Vector2(r * 0.72, -r * 0.78)
	var font: Font = UITheme.get_bold_font()
	var lvl: int = maxi(1, ent_tier)
	if is_kin or r >= 16.0:
		# Compact translucent Lv.X pill
		var label: String = "Lv.%d" % lvl
		var pill_w: float = 26.0
		var pill_h: float = 12.0
		var rect := Rect2(bp - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h))
		var rpts: PackedVector2Array = SupercellDraw.make_rounded_rect_points(rect, 5.5, 2)
		if rpts.size() >= 3:
			draw_colored_polygon(rpts, Color(0.05, 0.14, 0.22, 0.64))
			var closed := PackedVector2Array(rpts)
			closed.append(rpts[0])
			draw_polyline(closed, Color(badge_col.r, badge_col.g, badge_col.b, 0.85), 1.1, true)
		draw_circle(bp + Vector2(-9.0, 0.0), 2.2, badge_col)
		SupercellDraw.draw_outlined_text(self, font, bp + Vector2(2.6, 3.0), label, 7, badge_col, Color(0.04, 0.10, 0.16, 0.78), 1)
	else:
		# Ultra-clean tiny threat dot for small critters
		draw_circle(bp, 4.4, Color(0.04, 0.14, 0.22, 0.52))
		draw_circle(bp, 3.0, badge_col)
		draw_circle(bp + Vector2(-0.8, -0.8), 1.0, Color(1.0, 1.0, 1.0, 0.75))


func _draw_feeding_beams(beams: Array, anim_t: float) -> void:
	for b_item in beams:
		if not (b_item is Dictionary):
			continue
		var bm := b_item as Dictionary
		var p_from: Vector2 = bm.get("from", Vector2.ZERO)
		var p_to: Vector2 = bm.get("to", Vector2.ZERO)
		var diff: Vector2 = p_to - p_from
		var dist: float = diff.length()
		if dist < 4.0:
			continue
		var life: float = maxf(0.0, float(bm.get("life", 0.2)))
		var max_life: float = maxf(0.05, float(bm.get("max_life", 0.35)))
		var ratio: float = clampf(life / max_life, 0.0, 1.0)
		var alpha: float = clampf(ratio * 1.35, 0.0, 1.0)
		var col: Color = bm.get("color", Color("#6EF7C8"))
		var dir: Vector2 = diff / dist
		var perp := Vector2(-dir.y, dir.x)

		# Gentle organic wave curve along the proboscis / suction tendril
		var segs: int = 8
		var pts := PackedVector2Array()
		for i in range(segs + 1):
			var t: float = float(i) / float(segs)
			var env: float = sin(t * PI)
			var wave: float = sin(t * TAU * 1.4 - anim_t * 20.0) * 5.0 * env
			pts.append(p_from.lerp(p_to, t) + perp * wave)

		# Soft glowing outer aura + crisp inner suction filament
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.28 * alpha), 9.0 * ratio + 2.0, true)
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.72 * alpha), 3.2 * ratio + 1.0, true)
		draw_polyline(pts, Color(0.96, 1.0, 0.98, 0.85 * alpha), 1.3, true)

		# Travelling nutrient droplet sucked inward along the tendril
		var dot_t: float = clampf(1.0 - ratio, 0.0, 1.0)
		var dot_env: float = sin(dot_t * PI)
		var dot_p: Vector2 = p_from.lerp(p_to, 1.0 - dot_t) + perp * (sin((1.0 - dot_t) * TAU * 1.4 - anim_t * 20.0) * 5.0 * dot_env)
		draw_circle(dot_p, 5.2 * alpha + 1.0, Color(col.r, col.g, col.b, 0.45 * alpha))
		draw_circle(dot_p, 2.8 * alpha + 0.8, Color(1.0, 1.0, 0.96, 0.95 * alpha))


func _draw_part_orb(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(10.0, r)
	var pulse: float = 1.0 + sin(anim_t * 5.2 + pos.x * 0.05) * 0.09

	# Spinning golden-aqua double beacon ring so players immediately spot dropped DNA organ orbs
	for b in range(2):
		var bp: float = fmod(anim_t * 0.90 + float(b) * 0.5, 1.0)
		var br: float = lerpf(rr * 1.15, rr * 2.55, bp)
		var ba: float = (1.0 - bp) * 0.65
		var bcol: Color = ArtPalette.GOLD if (b == 0) else ArtPalette.S1_SONAR_CYAN
		bcol.a = ba
		draw_arc(pos, br, 0.0, TAU, 28, bcol, 2.0 * (1.0 - bp * 0.35), true)

	draw_circle(pos, rr * 1.55 * pulse, Color(ArtPalette.GOLD.r, ArtPalette.GOLD.g, ArtPalette.GOLD.b, 0.22))
	draw_circle(pos, rr * 1.12 * pulse, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.24))

	# Luminous translucent DNA capsule core with orbiting double helix beads
	var rot: float = anim_t * 1.4 + pos.x * 0.02
	_draw_gel_ellipse(pos, rr * 0.95 * pulse, rr * 0.68 * pulse, rot, Color(1.0, 0.92, 0.42, 0.86), Color(1.0, 0.99, 0.84, 0.95), 1.8, 18)
	var fwd := Vector2(cos(rot), sin(rot))
	var perp := Vector2(-fwd.y, fwd.x)
	for h in range(4):
		var ht: float = lerpf(-0.62, 0.62, float(h) / 3.0)
		var hw: float = sin(anim_t * 5.0 + float(h) * 1.4) * rr * 0.34
		var p_a: Vector2 = pos + fwd * (ht * rr) + perp * hw
		var p_b: Vector2 = pos + fwd * (ht * rr) - perp * hw
		draw_line(p_a, p_b, Color(1.0, 1.0, 1.0, 0.55), 1.4, true)
		draw_circle(p_a, 2.6, Color("#67E8F9"))
		draw_circle(p_b, 2.6, Color("#FEF08A"))


func _draw_poison_cloud(pos: Vector2, r: float, hp_ratio: float, anim_t: float) -> void:
	var life: float = clampf(hp_ratio, 0.0, 1.0)
	var fade: float = clampf(life * 1.35, 0.0, 1.0)
	var rr: float = maxf(12.0, r) * (0.94 + (1.0 - life) * 0.22)
	var pc: Color = ArtPalette.POISON_GREEN

	# Soft translucent emerald-lime spore puffs (expanding & fading smoothly)
	draw_circle(pos, rr * 1.12, Color(pc.r, pc.g, pc.b, 0.14 * fade))
	for i in range(5):
		var fi: float = float(i)
		var a: float = anim_t * (0.48 + fmod(fi * 0.17, 0.35)) + TAU * fi / 5.0
		var dist: float = rr * (0.28 + 0.16 * sin(anim_t * 1.8 + fi * 1.3))
		var puff_p: Vector2 = pos + Vector2(cos(a), sin(a)) * dist
		var puff_r: float = rr * (0.46 + 0.12 * cos(anim_t * 2.1 + fi))
		var col := Color(pc.r, pc.g, pc.b, (0.22 + 0.08 * float(i % 2)) * fade)
		draw_circle(puff_p, puff_r, col)
		draw_circle(puff_p + Vector2(-puff_r * 0.2, -puff_r * 0.2), puff_r * 0.45, Color(0.84, 1.0, 0.78, 0.18 * fade))

	# Tiny drifting lime spore flecks
	for sp in range(4):
		var sa: float = anim_t * 1.4 + float(sp) * 1.6
		var sr: float = rr * (0.45 + 0.35 * fmod(anim_t * 0.35 + float(sp) * 0.27, 1.0))
		draw_circle(pos + Vector2(cos(sa), sin(sa)) * sr, 2.4, Color(0.85, 1.0, 0.75, 0.55 * fade))


# ==============================================================================
# STAGE 1: HAND-PAINTED RGBA SPRITE HELPER & FLOATING NUTRIENTS / MEAT
# ==============================================================================

func _draw_sprite(
	tex: Texture2D,
	pos: Vector2,
	rot: float,
	target_len: float,
	tint: Color = Color.WHITE,
	sx: float = 1.0,
	sy: float = 1.0,
	upright_flip: bool = true
) -> void:
	if tex == null:
		return
	var sz: Vector2 = tex.get_size()
	var max_dim: float = maxf(sz.x, sz.y)
	if max_dim < 1.0:
		return
	var scale_f: float = target_len / max_dim
	var final_sy: float = sy
	if upright_flip and cos(rot) < -0.05:
		final_sy = -final_sy
	draw_set_transform(pos, rot, Vector2(scale_f * sx, scale_f * final_sy))
	draw_texture(tex, -sz * 0.5, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_nutrient_green(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(6.5, r)
	var bob: float = sin(anim_t * 3.1 + pos.x * 0.09) * 2.0
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 4.4 + pos.x * 0.07) * 0.07
	var rot: float = anim_t * 0.55 + pos.y * 0.05
	draw_circle(p, rr * 1.18 * breathe, Color(0.42, 0.98, 0.56, 0.14))
	_draw_sprite(TEX_FOOD_PEARL, p, rot, rr * 2.65, Color.WHITE, breathe, breathe, false)


func _draw_nutrient_spiral(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(7.5, r)
	var bob: float = sin(anim_t * 2.9 + pos.y * 0.08) * 2.0
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 4.1 + pos.x * 0.06) * 0.06
	var rot: float = anim_t * 0.95 + pos.x * 0.04
	draw_circle(p, rr * 1.15 * breathe, Color(0.24, 0.94, 0.68, 0.14))
	_draw_sprite(TEX_FOOD_SPIRAL, p, rot, rr * 2.75, Color.WHITE, breathe, breathe, false)


func _draw_nutrient_star(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(7.0, r)
	var bob: float = sin(anim_t * 3.2 + pos.x * 0.05) * 1.8
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 4.8 + pos.y * 0.07) * 0.07
	var rot: float = anim_t * 0.60 + pos.x * 0.03
	draw_circle(p, rr * 1.20 * breathe, Color(0.98, 0.96, 0.64, 0.15))
	_draw_sprite(TEX_FOOD_STAR, p, rot, rr * 2.80, Color.WHITE, breathe, breathe, false)


func _draw_nutrient_gold(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(7.0, r)
	var bob: float = sin(anim_t * 3.4 + pos.y * 0.09) * 2.0
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 4.5 + pos.x * 0.08) * 0.07
	var rot: float = anim_t * 0.42 + pos.x * 0.04 + sin(anim_t * 2.2 + pos.y * 0.05) * 0.14
	draw_circle(p, rr * 1.18 * breathe, Color(1.0, 0.84, 0.30, 0.16))
	_draw_sprite(TEX_FOOD_AMBER, p, rot, rr * 2.70, Color.WHITE, breathe, breathe, false)


func _draw_nutrient_coral(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(7.5, r)
	var bob: float = sin(anim_t * 2.8 + pos.x * 0.07) * 2.1
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 3.8 + pos.y * 0.06) * 0.06
	var rot: float = sin(anim_t * 1.8 + pos.y * 0.04) * 0.22 + pos.x * 0.02
	draw_circle(p, rr * 1.16 * breathe, Color(1.0, 0.66, 0.78, 0.14))
	_draw_sprite(TEX_FOOD_CORAL, p, rot, rr * 2.85, Color.WHITE, breathe, breathe, false)


func _draw_nutrient_crystal(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(7.0, r)
	var bob: float = sin(anim_t * 3.0 + pos.y * 0.06) * 1.9
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 5.2 + pos.x * 0.05) * 0.06
	var rot: float = anim_t * 0.68 + pos.x * 0.05
	draw_circle(p, rr * 1.22 * breathe, Color(0.68, 0.56, 1.0, 0.17))
	_draw_sprite(TEX_FOOD_PRISM, p, rot, rr * 2.65, Color.WHITE, breathe, breathe, false)


func _draw_meat_chunk(pos: Vector2, rot: float, r: float, anim_t: float) -> void:
	var rr: float = maxf(8.5, r)
	var bob: float = sin(anim_t * 3.6 + pos.x * 0.06) * 2.0
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 4.2 + pos.y * 0.08) * 0.06
	var r_ang: float = rot + sin(anim_t * 1.7 + pos.y * 0.04) * 0.14
	draw_circle(p, rr * 1.18 * breathe, Color(1.0, 0.56, 0.68, 0.16))
	_draw_sprite(TEX_FOOD_MEAT, p, r_ang, rr * 2.55, Color.WHITE, breathe, breathe, false)


# ==============================================================================
# STAGE 1: HAND-PAINTED TRANSPARENT RGBA OCEAN CREATURES
# ==============================================================================

func _draw_plankton_diatom(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(6.5, r)
	var bob: float = sin(anim_t * 2.6 + pos.x * 0.05) * 1.6
	var p: Vector2 = pos + Vector2(0.0, bob)
	var breathe: float = 1.0 + sin(anim_t * 3.8 + pos.y * 0.05) * 0.06
	var rot: float = anim_t * 0.48 + pos.x * 0.03
	draw_circle(p, rr * 1.08 * breathe, Color(0.45, 0.98, 0.90, 0.12))
	_draw_sprite(TEX_FOOD_STAR, p, rot, rr * 2.60, Color(0.84, 1.0, 0.94, 0.96), breathe, breathe, false)


func _draw_microbe_small(pos: Vector2, rot: float, r: float, anim_t: float, hit_flash: float) -> void:
	var rr: float = maxf(8.0, r)
	var wiggle: float = sin(anim_t * 13.5 + pos.x * 0.09)
	var sx: float = 1.0 + wiggle * 0.07
	var sy: float = 1.0 - wiggle * 0.06
	var sway_rot: float = rot + sin(anim_t * 11.0 + pos.y * 0.07) * 0.09
	var tint: Color = Color(1.0, 1.0, 1.0, 1.0) if hit_flash > 0.02 else Color(0.82, 1.0, 0.88, 1.0)
	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, rr * 0.62), rr * 0.78, rr * 0.30, 0.15)
	_draw_sprite(TEX_ECO_KIN, pos, sway_rot, rr * 3.0, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, rr * 0.85, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.65, 0.0, 0.65)))


func _draw_sting_jelly(pos: Vector2, r: float, hp_ratio: float, anim_t: float, hit_flash: float) -> void:
	var rr: float = maxf(11.0, r)
	var pulse: float = sin(anim_t * 3.8 + pos.x * 0.05)
	var bell_pos: Vector2 = pos + Vector2(sin(anim_t * 1.9 + pos.y * 0.04) * 2.8, -pulse * 3.0)
	var sx: float = 1.0 + pulse * 0.08
	var sy: float = 1.0 - pulse * 0.07
	var sway_rot: float = sin(anim_t * 1.7 + pos.x * 0.03) * 0.12
	var tint: Color = Color(1.35, 1.35, 1.35, 1.0) if hit_flash > 0.02 else Color.WHITE

	# Soft violet bioluminescent glow halo
	draw_circle(bell_pos, rr * 1.28, Color(0.82, 0.48, 0.98, 0.14))
	_draw_sprite(TEX_ECO_JELLY, bell_pos, sway_rot, rr * 3.1, tint, sx, sy, false)
	if hit_flash > 0.02:
		draw_circle(bell_pos, rr * 0.9, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.55, 0.0, 0.55)))

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, bell_pos + Vector2(0.0, -rr * 1.35 - 8.0), rr * 1.8, 4.5, hp_ratio, ArtPalette.DANGER)


func _draw_rival_dart(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool = false) -> void:
	var rr: float = maxf(10.0, r)
	var pulse: float = sin(anim_t * 11.5 + pos.x * 0.08)
	var sx: float = 1.0 + pulse * 0.07
	var sy: float = 1.0 - pulse * 0.05
	var sway_rot: float = rot + sin(anim_t * 9.5 + pos.y * 0.05) * 0.06
	var tint: Color = Color(1.35, 1.35, 1.35, 1.0) if hit_flash > 0.02 else Color(1.06, 0.96, 0.86, 1.0)

	if dangerous:
		var warn_a: float = 0.28 + 0.22 * sin(anim_t * 7.4)
		draw_circle(pos, rr * 1.42, Color(1.0, 0.58, 0.20, 0.12 * warn_a))

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, rr * 0.62), rr * 0.92, rr * 0.34, 0.18)
	_draw_sprite(TEX_ECO_RIVAL_DART, pos, sway_rot, rr * 3.6, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, rr * 0.85, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.55, 0.0, 0.55)))

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -rr - 12.0), rr * 1.85, 4.8, hp_ratio, Color("#F97316"))


func _draw_rival_venom(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool = false) -> void:
	var rr: float = maxf(11.0, r)
	var pulse: float = sin(anim_t * 8.8 + pos.y * 0.07)
	var sx: float = 1.0 + pulse * 0.06
	var sy: float = 1.0 - pulse * 0.05
	var sway_rot: float = rot + sin(anim_t * 7.4 + pos.x * 0.05) * 0.06
	var tint: Color = Color(1.35, 1.35, 1.35, 1.0) if hit_flash > 0.02 else Color(1.02, 0.96, 1.08, 1.0)

	if dangerous:
		var warn_a: float = 0.28 + 0.22 * sin(anim_t * 7.0)
		draw_circle(pos, rr * 1.46, Color(0.76, 0.36, 1.0, 0.13 * warn_a))

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, rr * 0.65), rr * 0.98, rr * 0.36, 0.18)
	_draw_sprite(TEX_ECO_RIVAL_VENOM, pos, sway_rot, rr * 3.8, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, rr * 0.88, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.55, 0.0, 0.55)))

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -rr - 12.0), rr * 1.9, 5.0, hp_ratio, Color("#A855F7"))


func _draw_microbe_predator(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool = false) -> void:
	var rr: float = maxf(11.0, r)
	var pulse: float = sin(anim_t * 8.4 + pos.x * 0.06)
	var sx: float = 1.0 + pulse * 0.06
	var sy: float = 1.0 - pulse * 0.05
	var sway_rot: float = rot + sin(anim_t * 6.8 + pos.y * 0.05) * 0.05
	var tint: Color = Color(1.35, 1.35, 1.35, 1.0) if hit_flash > 0.02 else Color.WHITE

	if dangerous:
		var warn_a: float = 0.28 + 0.22 * sin(anim_t * 7.2)
		draw_circle(pos, rr * 1.44, Color(1.0, 0.28, 0.36, 0.11 * warn_a))

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, rr * 0.65), rr * 0.96, rr * 0.38, 0.18)
	_draw_sprite(TEX_ECO_PREDATOR, pos, sway_rot, rr * 3.8, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, rr * 0.9, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.55, 0.0, 0.55)))

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -rr - 12.0), rr * 1.9, 5.0, hp_ratio, ArtPalette.DANGER)


func _draw_reef_stalker(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool) -> void:
	var rr: float = maxf(15.0, r)
	var pulse: float = sin(anim_t * 6.8 + pos.x * 0.05)
	var sx: float = 1.0 + pulse * 0.055
	var sy: float = 1.0 - pulse * 0.045
	var sway_rot: float = rot + sin(anim_t * 5.6 + pos.y * 0.04) * 0.045
	var tint: Color = Color(1.35, 1.30, 1.25, 1.0) if hit_flash > 0.02 else Color(1.0, 0.84, 0.72, 1.0)

	if dangerous:
		var warn_a: float = 0.34 + 0.24 * sin(anim_t * 6.8)
		draw_circle(pos, rr * 1.48, Color(1.0, 0.36, 0.28, 0.12 * warn_a))

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, rr * 0.72), rr * 1.18, rr * 0.42, 0.22)
	_draw_sprite(TEX_ECO_PREDATOR, pos, sway_rot, rr * 4.1, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, rr * 0.95, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.55, 0.0, 0.55)))

	if hp_ratio < 0.99 or dangerous:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -rr - 14.0), rr * 2.0, 5.2, hp_ratio, ArtPalette.DANGER)


func _draw_ocean_kin(ent: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = ent.get("pos", Vector2.ZERO)
	var rot: float = float(ent.get("rot", -PI * 0.5))
	var r: float = maxf(13.0, float(ent.get("radius", 16.5)))
	var kin_state: String = String(ent.get("kin_state", ent.get("state", "available")))
	var k_name: String = String(ent.get("name", ""))
	var soft_out: Color = ArtPalette.SOFT_OUTLINE_OCEAN

	# Subtle single sonar halo when available so friendly kin stand out without clutter
	if kin_state == "available":
		var sp: float = fmod(anim_t * 0.62, 1.0)
		var sr: float = lerpf(r * 1.15, r * 2.15, sp)
		draw_arc(pos, sr, 0.0, TAU, 28, Color(0.36, 0.94, 1.0, (1.0 - sp) * 0.42), 1.8, true)
	draw_circle(pos, r * 1.24, Color(0.38, 0.94, 1.0, 0.14))

	var breathe: float = sin(anim_t * 5.8 + pos.x * 0.05)
	var sx: float = 1.0 + breathe * 0.055
	var sy: float = 1.0 - breathe * 0.045
	var sway_rot: float = rot + sin(anim_t * 4.6 + pos.y * 0.04) * 0.06
	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.64), r * 0.90, r * 0.34, 0.16)
	_draw_sprite(TEX_ECO_KIN, pos, sway_rot, r * 3.3, Color(0.92, 0.98, 1.0, 1.0), sx, sy, true)

	# Floating communication / quest status badge above kin
	var bob: float = sin(anim_t * 5.2 + pos.y * 0.04) * 3.0
	var badge_pos: Vector2 = pos + Vector2(0.0, -r - 17.0 + bob)
	var font: Font = UITheme.get_bold_font()
	match kin_state:
		"available":
			draw_circle(badge_pos, 12.5, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.24))
			SupercellDraw.draw_outlined_circle(self, badge_pos, 9.2, ArtPalette.S1_SONAR_GOLD, Color(0.32, 0.22, 0.04, 0.50), 1.4, true)
			SupercellDraw.draw_outlined_text(self, font, badge_pos + Vector2(0.0, 4.5), "!", 13, Color("#1E293B"), Color(1.0, 1.0, 1.0, 0.72), 1)
		"quest_given":
			var scroll_rect := Rect2(badge_pos - Vector2(9.0, 7.5), Vector2(18.0, 15.0))
			SupercellDraw.draw_beveled_rect(self, scroll_rect, ArtPalette.S1_SONAR_CYAN, 4.8, soft_out, 1.4, 1.4)
			draw_line(badge_pos + Vector2(-4.5, -2.0), badge_pos + Vector2(4.5, -2.0), soft_out, 1.5, true)
			draw_line(badge_pos + Vector2(-4.5, 2.0), badge_pos + Vector2(3.0, 2.0), soft_out, 1.5, true)
			draw_arc(badge_pos, 12.8, 0.0, TAU, 20, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.62), 1.5, true)
		"notified", "buddy":
			draw_circle(badge_pos, 11.0, Color(1.0, 0.52, 0.70, 0.24))
			var sz: float = 7.4
			draw_circle(badge_pos + Vector2(-sz * 0.32, -sz * 0.16), sz * 0.34, ArtPalette.S1_CORAL_PINK)
			draw_circle(badge_pos + Vector2(sz * 0.32, -sz * 0.16), sz * 0.34, ArtPalette.S1_CORAL_PINK)
			draw_colored_polygon(PackedVector2Array([badge_pos + Vector2(-sz * 0.62, -sz * 0.05), badge_pos + Vector2(sz * 0.62, -sz * 0.05), badge_pos + Vector2(0.0, sz * 0.72)]), ArtPalette.S1_CORAL_PINK)

	if not k_name.is_empty():
		SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, r + 15.0), k_name, 10, ArtPalette.S1_ACCENT, soft_out, 2)


func _draw_abyssal_leviathan_boss(ent: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = ent.get("pos", Vector2.ZERO)
	var rot: float = float(ent.get("rot", PI * 0.5))
	var r: float = maxf(42.0, float(ent.get("radius", 48.0)))
	var hp_ratio: float = float(ent.get("hp_ratio", 1.0))
	var hit_flash: float = float(ent.get("hit_flash", 0.0))
	var state: String = String(ent.get("state", "idle"))
	var tele_dir: Vector2 = ent.get("telegraph_dir", Vector2.RIGHT)
	var enraged: bool = bool(ent.get("enraged", ent.get("phase2", hp_ratio < 0.5)))
	var shield_ratio: float = clampf(float(ent.get("shield_ratio", 0.0)), 0.0, 1.0)
	var bname: String = String(ent.get("name", "深渊利维坦"))
	var fwd := Vector2(cos(rot), sin(rot))

	# 1. Red charge / lunge telegraph lane
	if state == "telegraph" or state == "charge_telegraph" or state == "dash_telegraph" or state == "lunge_telegraph":
		var dir: Vector2 = tele_dir.normalized() if tele_dir.length_squared() > 0.001 else fwd
		var warn_a: float = 0.50 + 0.40 * sin(anim_t * 24.0)
		draw_line(pos, pos + dir * 320.0, Color(1.0, 0.18, 0.28, warn_a * 0.36), 16.0, true)
		draw_line(pos, pos + dir * 320.0, Color(1.0, 0.34, 0.40, warn_a), 4.5, true)
		draw_arc(pos, r * 1.56, 0.0, TAU, 40, Color(1.0, 0.24, 0.32, warn_a), 3.6, true)

	# 2. Abyssal violet / enraged crimson bioluminescent aura
	var aura_col: Color = Color(1.0, 0.16, 0.28, 0.24 + 0.08 * sin(anim_t * 8.0)) if enraged else Color(0.24, 0.14, 0.58, 0.22)
	draw_circle(pos, r * (1.72 + sin(anim_t * 4.2) * 0.06), aura_col)

	# 3. Hand-painted Abyssal Leviathan Boss sprite
	var breathe: float = sin(anim_t * (5.2 if enraged else 3.4))
	var sx: float = 1.0 + breathe * 0.045
	var sy: float = 1.0 - breathe * 0.038
	var sway_rot: float = rot + sin(anim_t * (3.6 if enraged else 2.2)) * 0.035
	var tint: Color
	if hit_flash > 0.02:
		tint = Color(1.38, 1.38, 1.38, 1.0)
	elif enraged:
		tint = Color(1.12, 0.80, 0.86, 1.0)
	else:
		tint = Color.WHITE

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.78), r * 1.55, r * 0.50, 0.24)
	_draw_sprite(TEX_ECO_LEVIATHAN, pos, sway_rot, r * 4.6, tint, sx, sy, true)
	if hit_flash > 0.02:
		draw_circle(pos, r * 1.05, Color(1.0, 1.0, 1.0, clampf(hit_flash * 0.45, 0.0, 0.45)))

	# 4. Luminous cyan-purple suppression shield arc
	var font: Font = UITheme.get_bold_font()
	if shield_ratio > 0.01:
		var sh_r: float = r * 1.52
		var seg_count: int = clampi(int(ceil(shield_ratio * 4.5)), 1, 3)
		var base_a: float = anim_t * 1.05
		var span: float = TAU / float(seg_count)
		for s in range(seg_count):
			var a0: float = base_a + float(s) * span + 0.14
			var a1: float = a0 + span - 0.28
			draw_arc(pos, sh_r, a0, a1, 18, Color(0.12, 0.18, 0.42, 0.42), 8.5, true)
			draw_arc(pos, sh_r, a0, a1, 18, ArtPalette.S1_LEVIATHAN_SHIELD, 4.8, true)
			draw_arc(pos, sh_r, a0 + 0.08, a1 - 0.08, 12, Color("#67E8F9"), 2.0, true)
		var sh_txt: String = "深海护盾 %d%%" % int(round(shield_ratio * 100.0))
		SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, r + 24.0), sh_txt, 12, Color("#E9D5FF"), ArtPalette.OUTLINE, 3)

	# 5. Slim Boss HP bar + Chinese title
	var bar_col: Color = ArtPalette.S1_LEVIATHAN_CRIMSON if enraged else ArtPalette.S1_LEVIATHAN_CORE
	SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 22.0), 108.0, 9.0, hp_ratio, bar_col)
	var tag: String = "%s [狂暴]" % bname if enraged else bname
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, -r - 35.0), tag, 12, ArtPalette.GOLD if enraged else ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 3)


func _draw_thermal_vent(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(16.0, r)
	var pulse: float = 0.88 + 0.12 * sin(anim_t * 5.2)

	# Warm golden-orange hydrothermal glow aura
	draw_circle(pos, rr * 1.95 * pulse, Color(ArtPalette.S1_THERMAL_VENT.r, ArtPalette.S1_THERMAL_VENT.g, ArtPalette.S1_THERMAL_VENT.b, 0.20))
	# Seabed volcanic stone chimney ring
	var rock: PackedVector2Array = SupercellDraw.make_regular_polygon(pos, rr * 1.05, 7, 0.3)
	SupercellDraw.draw_outlined_polygon(self, rock, Color("#475569"), ArtPalette.OUTLINE, 3.0)
	# Glowing molten vent core
	SupercellDraw.draw_outlined_circle(self, pos, rr * 0.56, ArtPalette.S1_THERMAL_VENT, ArtPalette.OUTLINE, 2.4, false)
	draw_circle(pos, rr * 0.30 * pulse, Color("#FEF08A"))

	# Rising translucent hydrothermal plume rings & golden bubbles
	for p_i in range(3):
		var ph: float = fmod(anim_t * 0.85 + float(p_i) * 0.33, 1.0)
		var pr: float = lerpf(rr * 0.42, rr * 1.85, ph)
		var pa: float = sin(ph * PI) * 0.65
		draw_arc(pos + Vector2(0.0, -ph * 26.0), pr, 0.0, TAU, 28, Color(1.0, 0.78, 0.28, pa), 3.0, true)
	for b_i in range(6):
		var bf: float = fmod(anim_t * 1.15 + float(b_i) * 0.17, 1.0)
		var bx: float = sin(anim_t * 4.5 + float(b_i) * 2.1) * (rr * 0.55)
		var by: float = -bf * (rr * 2.4)
		var ba: float = (1.0 - bf) * 0.85
		draw_circle(pos + Vector2(bx, by), lerpf(5.0, 2.2, bf), Color(1.0, 0.88, 0.42, ba))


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
	var bname: String = String(ent.get("name", "虚空无畏舰"))
	var tag: String = "%s [狂暴]" % bname if phase2 else bname
	SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, -r - 33.0), tag, 11, ArtPalette.GOLD if phase2 else ArtPalette.UI_TEXT, ArtPalette.OUTLINE, 3)


# ==============================================================================
# PROJECTILES, DIRECTIONAL GUIDE ARROW & STAGE 1 VISION RADAR PINGS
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
		"dart", "bone_dart", "spine":
			var perp := Vector2(-dir.y, dir.x)
			draw_line(pos - dir * (r * 0.4), pos - dir * (r * 3.4), Color(col.r, col.g, col.b, 0.28), r * 1.15, true)
			draw_line(pos - dir * (r * 0.2), pos - dir * (r * 2.2), Color(0.95, 1.0, 0.96, 0.55), maxf(1.5, r * 0.42), true)
			var dart_pts := PackedVector2Array([
				pos + dir * (r * 2.05),
				pos - dir * (r * 0.35) + perp * (r * 0.62),
				pos - dir * (r * 1.15),
				pos - dir * (r * 0.35) - perp * (r * 0.62),
			])
			draw_colored_polygon(dart_pts, col)
			var dart_closed := PackedVector2Array(dart_pts)
			dart_closed.append(dart_pts[0])
			draw_polyline(dart_closed, Color(1.0, 0.98, 0.88, 0.92), 1.3, true)
			draw_line(pos + dir * (r * 1.95), pos - dir * (r * 0.7), Color(1.0, 1.0, 0.96, 0.95), 1.6, true)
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


func _draw_stage1_radar_pings(player_pos: Vector2, radar_pings: Array, anim_t: float) -> void:
	# Invisible modest ring radius — zero cluttered concentric circles around player
	var ring_r: float = 76.0

	for p_item in radar_pings:
		if not (p_item is Dictionary):
			continue
		var ping := p_item as Dictionary
		var dir: Vector2 = Vector2.ZERO
		if ping.has("pos") and ping["pos"] is Vector2:
			var diff: Vector2 = (ping["pos"] as Vector2) - player_pos
			if diff.length() < 92.0:
				continue
			dir = diff.normalized()
		elif ping.has("dir") and ping["dir"] is Vector2:
			var d_raw: Vector2 = ping["dir"] as Vector2
			if d_raw.length_squared() < 0.001:
				continue
			dir = d_raw.normalized()
		else:
			continue

		var p_kind: String = String(ping.get("kind", ping.get("type", "kin"))).to_lower()
		var col: Color = ArtPalette.S1_SONAR_CYAN
		var is_major: bool = false
		if ping.has("color") and ping["color"] is Color:
			col = ping["color"] as Color
		else:
			match p_kind:
				"danger", "giant", "predator", "stalker", "threat":
					col = ArtPalette.DANGER
				"kin", "ally", "buddy":
					col = ArtPalette.S1_SONAR_CYAN
				"boss", "leviathan", "shore", "landfall":
					col = ArtPalette.GOLD
					is_major = true
				"sunbeam", "sun", "vent", "event":
					col = ArtPalette.S1_SUNBEAM_GOLD
				_:
					col = ArtPalette.S1_SONAR_CYAN

		var perp := Vector2(-dir.y, dir.x)
		var pulse: float = 0.76 + 0.24 * sin(anim_t * (8.0 if p_kind == "danger" or is_major else 4.2))
		var pip_r: float = ring_r + (5.0 if is_major else 0.0)
		var base: Vector2 = player_pos + dir * pip_r
		var sz: float = 7.4 if is_major else 5.2

		# Sleek tiny edge chevron pip with soft halo (no heavy dark outline)
		var pip := PackedVector2Array([
			base + dir * sz,
			base - dir * (sz * 0.50) + perp * (sz * 0.70),
			base - dir * (sz * 0.18),
			base - dir * (sz * 0.50) - perp * (sz * 0.70),
		])
		draw_circle(base, sz * 1.10, Color(col.r, col.g, col.b, 0.20 * pulse))
		draw_colored_polygon(pip, Color(col.r, col.g, col.b, 0.90 * pulse))
		var closed := PackedVector2Array(pip)
		closed.append(pip[0])
		draw_polyline(closed, Color(1.0, 1.0, 1.0, 0.55 * pulse), 1.0, true)
