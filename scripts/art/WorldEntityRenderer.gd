class_name WorldEntityRenderer
extends Node2D

## Renders all stage-specific world entities, projectiles, Stage 2 Civilization Obelisk,
## Stage 4 Alien Worlds, the 2-phase Void Dreadnought Boss, and navigation guide arrows.

const _TEX_PLANKTON_GOLD: Texture2D = preload("res://assets/ocean/plankton_gold.png")
const _TEX_PLANKTON_GREEN: Texture2D = preload("res://assets/ocean/plankton_green.png")
const _TEX_KIN: Texture2D = preload("res://assets/ocean/ocean_kin.png")
const _TEX_PREDATOR: Texture2D = preload("res://assets/ocean/predator_crimson.png")
const _TEX_STALKER: Texture2D = preload("res://assets/ocean/reef_stalker.png")
const _TEX_JELLY: Texture2D = preload("res://assets/ocean/sting_jelly.png")
const _TEX_LEVIATHAN: Texture2D = preload("res://assets/ocean/abyssal_leviathan.png")

var _state: Dictionary = {}


func _draw_sprite(
	tex: Texture2D,
	pos: Vector2,
	rot: float,
	target_len: float,
	tint: Color,
	sx: float = 1.0,
	sy: float = 1.0,
	upright_flip: bool = true
) -> void:
	if tex == null:
		return
	var tex_sz: Vector2 = tex.get_size()
	var longest: float = maxf(tex_sz.x, tex_sz.y)
	if longest <= 0.0:
		return
	var draw_sz: Vector2 = tex_sz * (target_len / longest)
	var final_sy: float = -sy if (upright_flip and cos(rot) < -0.05) else sy
	draw_set_transform(pos, rot, Vector2(sx, final_sy))
	draw_texture_rect(tex, Rect2(-draw_sz * 0.5, draw_sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
		"nutrient_gold":
			_draw_nutrient_gold(pos, radius, anim_t)
		"plankton_diatom":
			_draw_plankton_diatom(pos, radius, anim_t)
		"microbe_small":
			_draw_microbe_small(pos, rot, radius, anim_t, hit_flash)
		"sting_jelly":
			_draw_sting_jelly(pos, radius, hp_ratio, anim_t, hit_flash)
		"microbe_predator":
			var pred_danger: bool = bool(ent.get("dangerous", false)) or (ent.has("tier") and int(ent.get("tier", 2)) > player_tier)
			_draw_microbe_predator(pos, rot, radius, hp_ratio, anim_t, hit_flash, pred_danger)
		"reef_stalker":
			var stalk_danger: bool = bool(ent.get("dangerous", false)) or (int(ent.get("tier", 3)) > player_tier)
			_draw_reef_stalker(pos, rot, radius, hp_ratio, anim_t, hit_flash, stalk_danger)
		"ocean_kin":
			_draw_ocean_kin(ent, anim_t)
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


func _draw_part_orb(pos: Vector2, r: float, anim_t: float) -> void:
	var rr: float = maxf(10.0, r)
	var pulse: float = 1.0 + sin(anim_t * 5.2 + pos.x * 0.05) * 0.09

	# Spinning golden-aqua double beacon ring so players immediately rush to grab dropped organ orbs
	for b in range(2):
		var bp: float = fmod(anim_t * 0.90 + float(b) * 0.5, 1.0)
		var br: float = lerpf(rr * 1.12, rr * 2.55, bp)
		var ba: float = (1.0 - bp) * 0.68
		var bcol: Color = ArtPalette.GOLD if (b == 0) else ArtPalette.S1_SONAR_CYAN
		bcol.a = ba
		draw_arc(pos, br, 0.0, TAU, 28, bcol, 2.2 * (1.0 - bp * 0.35), true)

	draw_circle(pos, rr * 1.60 * pulse, Color(ArtPalette.GOLD.r, ArtPalette.GOLD.g, ArtPalette.GOLD.b, 0.20))
	draw_circle(pos, rr * 1.24 * pulse, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.22))
	_draw_sprite(_TEX_PLANKTON_GOLD, pos, anim_t * 0.9, rr * 3.0 * pulse, Color.WHITE, 1.0, 1.0, false)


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


func _draw_nutrient_green(pos: Vector2, r: float, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 4.5 + pos.x * 0.07) * 0.08
	var bob: float = sin(anim_t * 3.2 + pos.x * 0.09) * 2.0
	var p: Vector2 = pos + Vector2(0.0, bob)
	draw_circle(p, r * 1.45 * pulse, Color(0.36, 0.96, 0.62, 0.16))
	_draw_sprite(_TEX_PLANKTON_GREEN, p, sin(anim_t * 1.5 + pos.y * 0.03) * 0.18, r * 3.0 * pulse, Color.WHITE, 1.0, 1.0, false)


func _draw_nutrient_gold(pos: Vector2, r: float, anim_t: float) -> void:
	var pulse: float = 1.0 + sin(anim_t * 5.2 + pos.y * 0.06) * 0.10
	var bob: float = sin(anim_t * 3.6 + pos.y * 0.08) * 2.2
	var p: Vector2 = pos + Vector2(0.0, bob)
	draw_circle(p, r * 1.62 * pulse, Color(1.0, 0.88, 0.34, 0.22))
	_draw_sprite(_TEX_PLANKTON_GOLD, p, sin(anim_t * 1.8 + pos.x * 0.04) * 0.16, r * 3.1 * pulse, Color.WHITE, 1.0, 1.0, false)


func _draw_microbe_small(pos: Vector2, rot: float, r: float, anim_t: float, hit_flash: float) -> void:
	var sq: float = sin(anim_t * 9.0 + pos.x * 0.09)
	var tint: Color = Color(1.35, 1.35, 1.35, 1.0) if hit_flash > 0.02 else Color(0.82, 0.95, 1.0, 0.92)
	_draw_sprite(_TEX_KIN, pos, rot, r * 3.0, tint, 1.0 + sq * 0.05, 1.0 - sq * 0.04, true)


func _draw_plankton_diatom(pos: Vector2, r: float, anim_t: float) -> void:
	var rot: float = anim_t * 0.65 + pos.x * 0.03
	var pulse: float = 1.0 + sin(anim_t * 4.2 + pos.y * 0.05) * 0.08
	draw_circle(pos, r * 1.56 * pulse, Color(ArtPalette.S1_DIATOM.r, ArtPalette.S1_DIATOM.g, ArtPalette.S1_DIATOM.b, 0.16))
	_draw_sprite(_TEX_PLANKTON_GREEN, pos, rot, r * 3.2 * pulse, Color(0.85, 1.0, 0.92, 1.0), 1.0, 1.0, false)
	var sp_p: Vector2 = pos + Vector2(cos(anim_t * 3.0 + pos.y) * r * 0.55, sin(anim_t * 3.0 + pos.x) * r * 0.55)
	draw_circle(sp_p, 2.2, Color(1.0, 0.98, 0.78, 0.80))


func _draw_sting_jelly(pos: Vector2, r: float, hp_ratio: float, anim_t: float, hit_flash: float) -> void:
	var pulse: float = sin(anim_t * 4.6 + pos.x * 0.04)
	var sway_x: float = sin(anim_t * 1.8 + pos.y * 0.03) * 3.0
	var bell_pos: Vector2 = pos + Vector2(sway_x, -pulse * 3.2)
	var sx: float = 1.0 + pulse * 0.09
	var sy: float = 1.0 - pulse * 0.08

	draw_circle(bell_pos, r * 1.48, Color(ArtPalette.S1_JELLY.r, ArtPalette.S1_JELLY.g, ArtPalette.S1_JELLY.b, 0.14))
	var tint: Color = Color(1.38, 1.38, 1.38, 1.0) if hit_flash > 0.02 else Color(1.0, 1.0, 1.0, 0.98)
	_draw_sprite(_TEX_JELLY, bell_pos, sin(anim_t * 1.5 + pos.x * 0.05) * 0.10, r * 3.4, tint, sx, sy, false)

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, bell_pos + Vector2(0.0, -r * 1.35 - 8.0), r * 1.9, 5.0, hp_ratio, ArtPalette.DANGER)


func _draw_microbe_predator(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool = false) -> void:
	if dangerous:
		var warn_a: float = 0.34 + 0.24 * sin(anim_t * 7.5)
		draw_arc(pos, r * 1.52, 0.0, TAU, 28, Color(ArtPalette.DANGER.r, ArtPalette.DANGER.g, ArtPalette.DANGER.b, warn_a), 2.0, true)

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.85), r * 0.96, r * 0.36, 0.18)
	var sq: float = sin(anim_t * 7.8 + pos.x * 0.05)
	var tint: Color = Color(1.38, 1.38, 1.38, 1.0) if hit_flash > 0.02 else Color.WHITE
	_draw_sprite(_TEX_PREDATOR, pos, rot, r * 3.6, tint, 1.0 + sq * 0.05, 1.0 - sq * 0.04, true)

	if hp_ratio < 0.99:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 12.0), r * 1.9, 5.5, hp_ratio, ArtPalette.DANGER)


func _draw_reef_stalker(pos: Vector2, rot: float, r: float, hp_ratio: float, anim_t: float, hit_flash: float, dangerous: bool) -> void:
	if dangerous:
		var warn_a: float = 0.38 + 0.26 * sin(anim_t * 7.2)
		draw_circle(pos, r * 1.56, Color(ArtPalette.DANGER.r, ArtPalette.DANGER.g, ArtPalette.DANGER.b, 0.10 * warn_a))
		draw_arc(pos, r * 1.50, 0.0, TAU, 36, Color(ArtPalette.DANGER.r, ArtPalette.DANGER.g, ArtPalette.DANGER.b, warn_a), 2.2, true)

	SupercellDraw.draw_shadow_ellipse(self, pos + Vector2(0.0, r * 0.90), r * 1.18, r * 0.40, 0.20)
	var sq: float = sin(anim_t * 7.0 + pos.y * 0.04)
	var tint: Color = Color(1.38, 1.38, 1.38, 1.0) if hit_flash > 0.02 else Color.WHITE
	_draw_sprite(_TEX_STALKER, pos, rot, r * 3.8, tint, 1.0 + sq * 0.045, 1.0 - sq * 0.04, true)

	if hp_ratio < 0.99 or dangerous:
		SupercellDraw.draw_hp_bar(self, pos + Vector2(0.0, -r - 14.0), r * 2.1, 5.5, hp_ratio, ArtPalette.DANGER)


func _draw_ocean_kin(ent: Dictionary, anim_t: float) -> void:
	var pos: Vector2 = ent.get("pos", Vector2.ZERO)
	var rot: float = float(ent.get("rot", -PI * 0.5))
	var r: float = maxf(13.0, float(ent.get("radius", 16.5)))
	var kin_state: String = String(ent.get("kin_state", ent.get("state", "available")))
	var k_name: String = String(ent.get("name", ""))
	var soft_out: Color = ArtPalette.SOFT_OUTLINE_OCEAN

	# Pulsing cyan sonar halo so player spots ocean kin immediately
	for s_i in range(2):
		var sp: float = fmod(anim_t * 0.68 + float(s_i) * 0.5, 1.0)
		var sr: float = lerpf(r * 1.15, r * 2.40, sp)
		var sa: float = (1.0 - sp) * 0.50
		draw_arc(pos, sr, 0.0, TAU, 32, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, sa), 2.0, true)
	draw_circle(pos, r * 1.30, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.14))

	var sq: float = sin(anim_t * 6.8 + pos.x * 0.05)
	_draw_sprite(_TEX_KIN, pos, rot, r * 3.3, Color.WHITE, 1.0 + sq * 0.05, 1.0 - sq * 0.04, true)

	# Floating communication / quest status badge above kin
	var bob: float = sin(anim_t * 5.2 + pos.y * 0.04) * 3.5
	var badge_pos: Vector2 = pos + Vector2(0.0, -r - 18.0 + bob)
	var font: Font = UITheme.get_bold_font()
	match kin_state:
		"available":
			draw_circle(badge_pos, 13.5, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.26))
			SupercellDraw.draw_outlined_circle(self, badge_pos, 9.8, ArtPalette.S1_SONAR_GOLD, Color(0.32, 0.22, 0.04, 0.55), 1.5, true)
			SupercellDraw.draw_outlined_text(self, font, badge_pos + Vector2(0.0, 5.0), "!", 14, Color("#1E293B"), Color(1.0, 1.0, 1.0, 0.72), 1)
		"quest_given":
			var scroll_rect := Rect2(badge_pos - Vector2(9.5, 8.0), Vector2(19.0, 16.0))
			SupercellDraw.draw_beveled_rect(self, scroll_rect, ArtPalette.S1_SONAR_CYAN, 5.0, soft_out, 1.5, 1.5)
			draw_line(badge_pos + Vector2(-5.0, -2.2), badge_pos + Vector2(5.0, -2.2), soft_out, 1.6, true)
			draw_line(badge_pos + Vector2(-5.0, 2.0), badge_pos + Vector2(3.2, 2.0), soft_out, 1.6, true)
			draw_arc(badge_pos, 13.5, 0.0, TAU, 20, Color(ArtPalette.S1_SONAR_GOLD.r, ArtPalette.S1_SONAR_GOLD.g, ArtPalette.S1_SONAR_GOLD.b, 0.62), 1.6, true)
		"notified", "buddy":
			draw_circle(badge_pos, 12.0, Color(1.0, 0.52, 0.70, 0.24))
			var sz: float = 7.8
			var rim := Color(0.18, 0.30, 0.38, 0.42)
			draw_circle(badge_pos + Vector2(-sz * 0.34, -sz * 0.16), sz * 0.42, rim)
			draw_circle(badge_pos + Vector2(sz * 0.34, -sz * 0.16), sz * 0.42, rim)
			draw_colored_polygon(PackedVector2Array([badge_pos + Vector2(-sz * 0.74, -sz * 0.04), badge_pos + Vector2(sz * 0.74, -sz * 0.04), badge_pos + Vector2(0.0, sz * 0.88)]), rim)
			draw_circle(badge_pos + Vector2(-sz * 0.32, -sz * 0.16), sz * 0.34, ArtPalette.S1_CORAL_PINK)
			draw_circle(badge_pos + Vector2(sz * 0.32, -sz * 0.16), sz * 0.34, ArtPalette.S1_CORAL_PINK)
			draw_colored_polygon(PackedVector2Array([badge_pos + Vector2(-sz * 0.62, -sz * 0.05), badge_pos + Vector2(sz * 0.62, -sz * 0.05), badge_pos + Vector2(0.0, sz * 0.72)]), ArtPalette.S1_CORAL_PINK)

	if not k_name.is_empty():
		SupercellDraw.draw_outlined_text(self, font, pos + Vector2(0.0, r + 16.0), k_name, 10, ArtPalette.S1_ACCENT, soft_out, 2)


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
	var fwd: Vector2 = Vector2(cos(rot), sin(rot))

	# 1. Red charge / lunge telegraph lane
	if state == "telegraph" or state == "charge_telegraph" or state == "dash_telegraph" or state == "lunge_telegraph":
		var dir: Vector2 = tele_dir.normalized() if tele_dir.length_squared() > 0.001 else fwd
		var warn_a: float = 0.50 + 0.40 * sin(anim_t * 24.0)
		draw_line(pos, pos + dir * 320.0, Color(1.0, 0.18, 0.28, warn_a * 0.36), 16.0, true)
		draw_line(pos, pos + dir * 320.0, Color(1.0, 0.34, 0.40, warn_a), 4.5, true)
		draw_arc(pos, r * 1.56, 0.0, TAU, 40, Color(1.0, 0.24, 0.32, warn_a), 4.0, true)

	# 2. Abyssal violet / enraged crimson boss aura
	var aura_col: Color = Color(1.0, 0.16, 0.28, 0.24 + 0.08 * sin(anim_t * 8.0)) if enraged else Color(0.32, 0.14, 0.68, 0.18)
	draw_circle(pos, r * (1.62 + sin(anim_t * 4.5) * 0.06), aura_col)

	# 3. Majestic painted Abyssal Leviathan sprite
	var sq: float = sin(anim_t * (6.2 if enraged else 4.2))
	var tint: Color = Color.WHITE
	if hit_flash > 0.02:
		tint = Color(1.40, 1.40, 1.40, 1.0)
	elif enraged:
		tint = Color(1.18, 0.68, 0.72, 1.0)
	_draw_sprite(_TEX_LEVIATHAN, pos, rot, r * 4.4, tint, 1.0 + sq * 0.04, 1.0 - sq * 0.035, true)

	# 4. Luminous cyan-purple suppression shield arc
	var font: Font = UITheme.get_bold_font()
	if shield_ratio > 0.01:
		var sh_r: float = r * 1.44
		var seg_count: int = clampi(int(ceil(shield_ratio * 4.5)), 1, 3)
		var base_a: float = anim_t * 1.05
		var span: float = TAU / float(seg_count)
		for s in range(seg_count):
			var a0: float = base_a + float(s) * span + 0.14
			var a1: float = a0 + span - 0.28
			draw_arc(pos, sh_r, a0, a1, 16, Color(0.08, 0.12, 0.28, 0.55), 8.5, true)
			draw_arc(pos, sh_r, a0, a1, 16, ArtPalette.S1_LEVIATHAN_SHIELD, 5.2, true)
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
	var ring_r: float = 82.0
	# Subtle translucent compass ring around player when vision radar / boss pings are active
	draw_arc(player_pos, ring_r, 0.0, TAU, 44, Color(ArtPalette.S1_SONAR_CYAN.r, ArtPalette.S1_SONAR_CYAN.g, ArtPalette.S1_SONAR_CYAN.b, 0.18), 1.6, true)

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

		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var pulse: float = 0.78 + 0.22 * sin(anim_t * (8.5 if p_kind == "danger" or is_major else 4.5))
		var pip_r: float = ring_r + (6.0 if is_major else 0.0)
		var base: Vector2 = player_pos + dir * pip_r
		var sz: float = 8.5 if is_major else 6.2

		# Crisp directional radar chevron pip
		var pip := PackedVector2Array([
			base + dir * sz,
			base - dir * (sz * 0.55) + perp * (sz * 0.78),
			base - dir * (sz * 0.55) - perp * (sz * 0.78),
		])
		var draw_col := Color(col.r, col.g, col.b, 0.92 * pulse)
		var out_col := Color(ArtPalette.OUTLINE.r, ArtPalette.OUTLINE.g, ArtPalette.OUTLINE.b, 0.85 * pulse)
		draw_circle(base, sz * 1.15, Color(col.r, col.g, col.b, 0.22 * pulse))
		SupercellDraw.draw_outlined_polygon(self, pip, draw_col, out_col, 1.8)
