class_name ArtPalette
extends RefCounted

## Supercell-inspired vibrant color hierarchy for all 4 evolutionary stages,
## 3 affinity axes, UI chrome, alien worlds, and the Void Dreadnought Boss.

const FONT_PATH := "res://assets/fonts/NotoSansSC-Bold.otf"
const _CACHED_FONT: Font = preload("res://assets/fonts/NotoSansSC-Bold.otf")

# Core outline & ink colors (PRD 6.3 contract)
const OUTLINE := Color("#141A2E")
const OUTLINE_WARM := Color("#261B2E")
const SHADOW_SOFT := Color(0.06, 0.08, 0.16, 0.32)
const SPECULAR_WHITE := Color(1.0, 0.99, 0.95, 0.72)

# Affinity palettes (PRD 6.3 contract)
const APEX_PRIMARY := Color("#FF4757")
const APEX_GOLD := Color("#FFC312")
const APEX_DARK := Color("#B81D38")

const TITAN_PRIMARY := Color("#2ED573")
const TITAN_STEEL := Color("#57606F")
const TITAN_DARK := Color("#188048")

const QUANTUM_PRIMARY := Color("#00D2D3")
const QUANTUM_VIOLET := Color("#9B59B6")
const QUANTUM_DARK := Color("#0B7B85")

# UI palette (PRD 6.3 contract)
const UI_PANEL_BG := Color("#16213E")
const UI_PANEL_BG_DARK := Color("#0E152B")
const UI_PANEL_BORDER := Color("#3B82F6")
const UI_TEXT := Color("#F8FAFC")
const UI_SUBTEXT := Color("#CBD5E1")
const DANGER := Color("#FF3838")
const GOLD := Color("#FFD32A")

# Supercell glossy button presets
const BTN_BLUE := Color("#2D9CFF")
const BTN_GREEN := Color("#3AD457")
const BTN_GOLD := Color("#FFBE2E")
const BTN_RED := Color("#FF4D5A")
const BTN_PURPLE := Color("#9A5BFF")
const BTN_CYAN := Color("#18CFCF")
const BTN_GRAY := Color("#64748B")

# Stage 1: Tidepool Spore & Oceanic Evolution V2.0
const S1_OUTER := Color("#0A3F59")
const S1_INNER := Color("#1994AE")
const S1_LIGHT := Color("#36C4D8")
const S1_ACCENT := Color("#7FF5FF")
const S1_REEF := Color("#115D73")
const S1_REEF_TOP := Color("#257C8F")
const S1_NUTRIENT_GREEN := Color("#4EF076")
const S1_NUTRIENT_GOLD := Color("#FFD93D")
const S1_MICROBE_SMALL := Color("#60E6D4")
const S1_PREDATOR := Color("#FF465C")

# Ocean V2.0 depth gradient, biomes, sonar, shore & Leviathan palette
const S1_DEEP_TRENCH := Color("#061B36")
const S1_MID_REEF := Color("#0E5B7B")
const S1_SHALLOW_CYAN := Color("#22B9CC")
const S1_SUNLIT_EMERALD := Color("#3CEAC5")
const S1_SUNBEAM_GOLD := Color("#FFF2A6")
const S1_CAUSTIC_GLOW := Color("#9BF6FF")
const S1_KELP_DARK := Color("#0D694D")
const S1_KELP_MID := Color("#1EA86D")
const S1_KELP_LIGHT := Color("#4EEB9C")
const S1_KELP_HALO := Color("#34D399")
const S1_CORAL_PINK := Color("#FF6B9E")
const S1_CORAL_ORANGE := Color("#FF8B4C")
const S1_CURRENT_FLOW := Color("#7CF7FF")
const S1_SONAR_CYAN := Color("#22E8F5")
const S1_SONAR_GOLD := Color("#FFD852")
const S1_SHORE_SAND := Color("#F4D489")
const S1_SHORE_SAND_LIGHT := Color("#FDEBB9")
const S1_SHORE_FOAM := Color("#E0FCFF")
const S1_SHORE_BEACON := Color("#FFE047")
const S1_DIATOM := Color("#6EE7B7")
const S1_JELLY := Color("#F472B6")
const S1_STALKER := Color("#F95738")
const S1_KIN := Color("#38E8FF")
const S1_THERMAL_VENT := Color("#FF9F1C")
const S1_LEVIATHAN_HULL := Color("#241242")
const S1_LEVIATHAN_ARMOR := Color("#4E1B6E")
const S1_LEVIATHAN_CRIMSON := Color("#E11D48")
const S1_LEVIATHAN_CORE := Color("#FF2A6D")
const S1_LEVIATHAN_SHIELD := Color("#A855F7")

# Stage 1 Ocean V2.0 Subspecies accent colors
const SUB_LUMINOUS_EEL := Color("#22F2FF")
const SUB_VENOM_CORAL := Color("#FF5C93")
const SUB_ABYSS_MAW := Color("#9333EA")
const SUB_SOLAR_CRYSTAL := Color("#34F5A5")
const SUB_PHANTOM_RAY := Color("#38BDF8")
const SUB_IRON_NAUTILUS := Color("#10B981")
const SUB_SONIC_DOLPHIN := Color("#06B6D4")
const SUB_CRIMSON_SHARK := Color("#FF3B4E")

# Stage 2: Land Creature & Tribe (sunlit emerald meadow & golden obelisk)
const S2_OUTER := Color("#267C46")
const S2_INNER := Color("#4AC068")
const S2_TILE_ALT := Color("#41B45F")
const S2_PATH_WARM := Color("#DFC178")
const S2_PATH_RIM := Color("#C5A158")
const S2_ACCENT := Color("#FFE066")
const S2_STONE := Color("#94A3B8")
const S2_STONE_LIGHT := Color("#CBD5E1")
const S2_BUSH := Color("#2AA14F")
const S2_CRYSTAL := Color("#38E8FF")
const S2_BEAST := Color("#F95738")
const S2_ALPHA := Color("#D90429")

# Stage 3: Planetary Civilization (deep indigo orbit & vibrant 2.5D planet)
const S3_OUTER := Color("#0C1229")
const S3_INNER := Color("#1A2B54")
const S3_ACCENT := Color("#38BDF8")
const S3_OCEAN := Color("#2299F2")
const S3_OCEAN_LIGHT := Color("#54C3FF")
const S3_LAND := Color("#47CC6B")
const S3_LAND_LIGHT := Color("#78E88C")
const S3_ATMO := Color("#5EE6FF")
const S3_METEOR := Color("#FF5B37")
const S3_METEOR_ROCK := Color("#6E333E")
const S3_SOLAR := Color("#38BDF8")
const S3_TURRET := Color("#FF6B6B")
const S3_STARPORT := Color("#FFD32A")

# Stage 4: Cosmic Voyage & Ascension (vibrant violet-gold nebula & starlight)
const S4_OUTER := Color("#110A26")
const S4_INNER := Color("#2D1654")
const S4_NEBULA_ROSE := Color("#7E2268")
const S4_NEBULA_CYAN := Color("#166E8E")
const S4_ACCENT := Color("#E879F9")
const S4_NEXUS := Color("#FFD65A")

# Alien world theme colors
const ALIEN_IGNIS := Color("#FF9F1A")
const ALIEN_VERDANT := Color("#2ED573")
const ALIEN_CHRONO := Color("#A855F7")
const ALIEN_AETHER := Color("#00D2D3")

# Void Dreadnought Boss palette
const VOID_HULL := Color("#2C1A4D")
const VOID_ARMOR := Color("#4C2A85")
const VOID_TRIM := Color("#8B5CF6")
const VOID_CORE := Color("#FF2A6D")
const VOID_SHIELD := Color("#C084FC")
const VOID_ENRAGED := Color("#FF3B30")


static func get_font() -> Font:
	return _CACHED_FONT


static func get_affinity_color(affinity: String) -> Color:
	match affinity.to_lower():
		"apex":
			return APEX_PRIMARY
		"titan":
			return TITAN_PRIMARY
		"quantum":
			return QUANTUM_PRIMARY
		"balanced", "hybrid", "cyber":
			return BTN_BLUE
		_:
			return GOLD


static func get_affinity_secondary(affinity: String) -> Color:
	match affinity.to_lower():
		"apex":
			return APEX_GOLD
		"titan":
			return TITAN_STEEL
		"quantum":
			return QUANTUM_VIOLET
		"balanced", "hybrid", "cyber":
			return QUANTUM_PRIMARY
		_:
			return UI_PANEL_BORDER


static func get_subspecies_color(sub_id: String) -> Color:
	match sub_id.to_lower():
		"luminous_eel":
			return SUB_LUMINOUS_EEL
		"venom_coral":
			return SUB_VENOM_CORAL
		"abyss_maw":
			return SUB_ABYSS_MAW
		"solar_crystal":
			return SUB_SOLAR_CRYSTAL
		"phantom_ray":
			return SUB_PHANTOM_RAY
		"iron_nautilus":
			return SUB_IRON_NAUTILUS
		"sonic_dolphin":
			return SUB_SONIC_DOLPHIN
		"crimson_shark":
			return SUB_CRIMSON_SHARK
		_:
			return S1_SONAR_CYAN


static func get_stage_bg_colors(stage: int) -> Dictionary:
	match stage:
		1:
			return {
				"outer": S1_DEEP_TRENCH,
				"inner": S1_MID_REEF,
				"accent": S1_ACCENT,
			}
		2:
			return {
				"outer": S2_OUTER,
				"inner": S2_INNER,
				"accent": S2_ACCENT,
			}
		3:
			return {
				"outer": S3_OUTER,
				"inner": S3_INNER,
				"accent": S3_ACCENT,
			}
		4:
			return {
				"outer": S4_OUTER,
				"inner": S4_INNER,
				"accent": S4_ACCENT,
			}
		_:
			return {
				"outer": S1_DEEP_TRENCH,
				"inner": S1_MID_REEF,
				"accent": S1_ACCENT,
			}


static func get_alien_color(color_key: String) -> Color:
	match color_key.to_lower():
		"ignis", "ignis_prime", "ember", "orange", "gold":
			return ALIEN_IGNIS
		"verdant", "verdant_eden", "emerald", "green", "titan":
			return ALIEN_VERDANT
		"chrono", "chrono_prism", "crystal", "violet", "purple":
			return ALIEN_CHRONO
		"aether", "aether_forge", "storm", "cyan", "quantum":
			return ALIEN_AETHER
		_:
			return GOLD


static func darken(col: Color, amount: float = 0.28) -> Color:
	return Color(
		clampf(col.r * (1.0 - amount), 0.0, 1.0),
		clampf(col.g * (1.0 - amount), 0.0, 1.0),
		clampf(col.b * (1.0 - amount), 0.0, 1.0),
		col.a
	)


static func lighten(col: Color, amount: float = 0.28) -> Color:
	return Color(
		lerpf(col.r, 1.0, clampf(amount, 0.0, 1.0)),
		lerpf(col.g, 1.0, clampf(amount, 0.0, 1.0)),
		lerpf(col.b, 1.0, clampf(amount, 0.0, 1.0)),
		col.a
	)
