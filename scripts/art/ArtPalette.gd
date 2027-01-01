class_name ArtPalette
extends RefCounted

## Supercell-inspired vibrant color hierarchy for all 4 evolutionary stages,
## 3 affinity axes, UI chrome, alien worlds, and the Void Dreadnought Boss.

const FONT_PATH := "res://assets/fonts/DejaVuSans-Bold.ttf"
const _CACHED_FONT: Font = preload("res://assets/fonts/DejaVuSans-Bold.ttf")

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

# Stage 1: Tidepool Spore (luminous sunlit cyan tidepool)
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


static func get_stage_bg_colors(stage: int) -> Dictionary:
	match stage:
		1:
			return {
				"outer": S1_OUTER,
				"inner": S1_INNER,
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
				"outer": S1_OUTER,
				"inner": S1_INNER,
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
