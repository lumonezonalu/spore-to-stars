extends SceneTree

## Spore to Stars (孢子星途：万物飞升) — Headless Automated QA Suite
## Run via:
##   ~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/spore-to-stars -s res://tests/run_tests.gd

const QA_SAVE_PATH := "user://qa_spore_stars_save.json"
const QA_MAIN_SAVE_PATH := "user://qa_main_playthrough_save.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _metrics: Dictionary = {}


func _init() -> void:
	call_deferred("_run_all_suites")


func _run_all_suites() -> void:
	print("==================================================================")
	print("  SPORE TO STARS — HEADLESS QA TEST SUITE (GODOT 4.8 ANDROID)")
	print("==================================================================")

	_suite0_static_android_compliance()
	_suite1_config_evolution_planet_boss()
	await _suite2_save_manager_and_sound_synth()
	await _suite3_full_4stage_playthrough_and_smoke()
	await _suite4_android_back_and_lifecycle()

	_cleanup_temp_save(QA_SAVE_PATH)
	_cleanup_temp_save(QA_MAIN_SAVE_PATH)

	print("------------------------------------------------------------------")
	print("  QA METRICS:")
	for k in _metrics.keys():
		print("    - %s: %s" % [k, str(_metrics[k])])
	print("------------------------------------------------------------------")
	print("  TOTAL ASSERTIONS: %d PASSED, %d FAILED" % [_passed, _failed])
	if _failed > 0:
		for msg in _failures:
			printerr("  [FAIL] ", msg)
		print("==================================================================")
		quit(1)
		return

	print("  RESULT: ALL SUITES PASSED 100% CLEANLY")
	print("==================================================================")
	quit(0)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		var full := label if detail.is_empty() else "%s (%s)" % [label, detail]
		_failures.append(full)
		printerr("  [FAIL] ", full)


func _check_near(actual: float, expected: float, eps: float, label: String) -> void:
	var ok := absf(actual - expected) <= eps
	_check(ok, label, "actual=%.4f expected=%.4f eps=%.4f" % [actual, expected, eps])


func _cleanup_temp_save(user_path: String) -> void:
	if FileAccess.file_exists(user_path):
		var abs_path := ProjectSettings.globalize_path(user_path)
		DirAccess.remove_absolute(abs_path)


func _read_text(res_path: String) -> String:
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return ""
	var txt := f.get_as_text()
	f.close()
	return txt


func _collect_files_recursive(dir_path: String, exts: Array[String], out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while not name.is_empty():
		if not name.begins_with("."):
			var full := dir_path.path_join(name)
			if d.current_is_dir():
				_collect_files_recursive(full, exts, out)
			else:
				for ext in exts:
					if name.ends_with(ext):
						out.append(full)
						break
		name = d.get_next()
	d.list_dir_end()


# ==============================================================================
# SUITE 0: Portrait Android 4.8 & Static Compliance Audit
# ==============================================================================

func _suite0_static_android_compliance() -> void:
	print("\n[SUITE 0] Portrait Android 4.8 & Static Compliance Audit")

	# 1. project.godot checks
	var proj := _read_text("res://project.godot")
	_check(not proj.is_empty(), "S0.project_godot_exists")
	_check(proj.contains("window/size/viewport_width=390"), "S0.viewport_width_390")
	_check(proj.contains("window/size/viewport_height=844"), "S0.viewport_height_844")
	_check(proj.contains("window/handheld/orientation=1"), "S0.portrait_orientation_1")
	_check(proj.contains('window/stretch/mode="canvas_items"'), "S0.stretch_mode_canvas_items")
	_check(proj.contains('window/stretch/aspect="expand"'), "S0.stretch_aspect_expand")
	_check(proj.contains("pointing/emulate_touch_from_mouse=true"), "S0.emulate_touch_from_mouse")
	_check(proj.contains('renderer/rendering_method="gl_compatibility"'), "S0.renderer_gl_compatibility_desktop")
	_check(proj.contains('renderer/rendering_method.mobile="gl_compatibility"'), "S0.renderer_gl_compatibility_mobile")
	_check(proj.contains("textures/vram_compression/import_etc2_astc=true"), "S0.import_etc2_astc_true")
	_check(proj.contains('run/main_scene="res://scenes/Main.tscn"'), "S0.main_scene_path")
	_check(not proj.contains("[autoload]"), "S0.zero_autoload_architecture")

	# 2. Zero SystemFont across scripts/ & scenes/
	var code_files: Array[String] = []
	_collect_files_recursive("res://scripts", [".gd"], code_files)
	_collect_files_recursive("res://scenes", [".tscn", ".gd"], code_files)
	var sysfont_hits: Array[String] = []
	for path in code_files:
		if _read_text(path).contains("SystemFont"):
			sysfont_hits.append(path)
	_check(code_files.size() >= 14, "S0.code_files_scanned", "count=%d" % code_files.size())
	_check(sysfont_hits.is_empty(), "S0.zero_system_font_references", str(sysfont_hits))

	# 3. Bundled font DejaVuSans-Bold.ttf exists, loads cleanly, and has required glyphs
	_check(FileAccess.file_exists("res://assets/fonts/DejaVuSans-Bold.ttf"), "S0.bundled_font_exists")
	var font: Font = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	_check(font != null, "S0.bundled_font_loads")
	_check(UITheme.get_bold_font() != null, "S0.uitheme_bold_font_valid")
	if font != null:
		for ch in ["A", "Z", "0", "9", "%", "+", "-", "•", "★"]:
			_check(font.has_char(ch.unicode_at(0)), "S0.font_has_glyph_%s" % ch)

	# 4. Shader loads cleanly
	_check(FileAccess.file_exists("res://assets/shaders/gloss_sweep.gdshader"), "S0.gloss_shader_exists")
	var sh: Shader = load("res://assets/shaders/gloss_sweep.gdshader")
	_check(sh != null, "S0.gloss_shader_loads")

	# 5. export/.gdignore & .gitignore compliance
	_check(FileAccess.file_exists("res://export/.gdignore"), "S0.export_gdignore_exists")
	var gi := _read_text("res://.gitignore")
	_check(gi.contains(".godot/"), "S0.gitignore_dot_godot")
	_check(gi.contains("export/*"), "S0.gitignore_export_star")
	_check(gi.contains("!export/.gdignore"), "S0.gitignore_preserves_gdignore")
	_check(gi.contains("*.import"), "S0.gitignore_dot_import")

	# 6. export_presets.cfg Android compliance
	var ep := _read_text("res://export_presets.cfg")
	_check(not ep.is_empty(), "S0.export_presets_exists")
	_check(ep.contains('name="Android"'), "S0.export_preset_name_android")
	_check(ep.contains('platform="Android"'), "S0.export_platform_android")
	_check(ep.contains('export_path="export/android/SporeToStars.apk"'), "S0.export_path_apk")
	_check(ep.contains('package/unique_name="com.lumonezonalu.sporetostars"'), "S0.package_unique_name_correct")
	_check(ep.contains('package/name="Spore to Stars"'), "S0.package_name_correct")
	_check(ep.contains("architectures/arm64-v8a=true"), "S0.arch_arm64_v8a_true")
	_check(ep.contains("architectures/armeabi-v7a=true"), "S0.arch_armeabi_v7a_true")
	_check(ep.contains("screen/immersive_mode=true"), "S0.screen_immersive_mode_true")
	_check(ep.contains("screen/edge_to_edge=true"), "S0.screen_edge_to_edge_true")
	_check(ep.contains("permissions/vibrate=true"), "S0.permissions_vibrate_true")
	_check(ep.contains("gradle_build/use_gradle_build=false"), "S0.use_gradle_build_false")
	_check(ep.contains('launcher_icons/main_192x192="res://assets/icons/app_icon.png"'), "S0.launcher_icon_main")

	# Android Back & lifecycle hooks present in GameManager.gd
	var gm_src := _read_text("res://scripts/core/GameManager.gd")
	_check(gm_src.contains("quit_on_go_back = false"), "S0.gm_disables_quit_on_go_back")
	_check(gm_src.contains("NOTIFICATION_WM_GO_BACK_REQUEST"), "S0.gm_handles_go_back_request")
	_check(gm_src.contains("NOTIFICATION_APPLICATION_PAUSED"), "S0.gm_handles_app_paused")
	_check(gm_src.contains("NOTIFICATION_APPLICATION_FOCUS_OUT"), "S0.gm_handles_focus_out")

	# 7. assets/icons/app_icon.png is valid 1024x1024 PNG
	_check(FileAccess.file_exists("res://assets/icons/app_icon.png"), "S0.app_icon_exists")
	var icon_f := FileAccess.open("res://assets/icons/app_icon.png", FileAccess.READ)
	if icon_f != null:
		var hdr := icon_f.get_buffer(24)
		icon_f.close()
		var sig_ok := (
			hdr.size() == 24
			and hdr[0] == 0x89 and hdr[1] == 0x50 and hdr[2] == 0x4E and hdr[3] == 0x47
			and hdr[4] == 0x0D and hdr[5] == 0x0A and hdr[6] == 0x1A and hdr[7] == 0x0A
		)
		var png_w := (hdr[16] << 24) | (hdr[17] << 16) | (hdr[18] << 8) | hdr[19]
		var png_h := (hdr[20] << 24) | (hdr[21] << 16) | (hdr[22] << 8) | hdr[23]
		_check(sig_ok, "S0.app_icon_valid_png_signature")
		_check(png_w == 1024 and png_h == 1024, "S0.app_icon_1024x1024", "%dx%d" % [png_w, png_h])

	# 8. HUDController safe-area & zero per-frame StyleBoxFlat allocation audit
	var hud_src := _read_text("res://scripts/ui/HUDController.gd")
	_check(hud_src.contains("DisplayServer.get_display_safe_area()"), "S0.hud_uses_display_safe_area")
	_check(hud_src.contains("_compute_safe_areas()"), "S0.hud_calls_compute_safe_areas")
	# Extract _process and update_hud bodies to verify zero StyleBoxFlat allocation churn
	var hud_lines := hud_src.split("\n")
	var in_hot_fn := false
	var hot_stylebox_hits: Array[String] = []
	for ln_idx in range(hud_lines.size()):
		var ln := hud_lines[ln_idx]
		if ln.begins_with("func _process(") or ln.begins_with("func update_hud(") or ln.begins_with("func _update_stage3_quick_build("):
			in_hot_fn = true
		elif ln.begins_with("func "):
			in_hot_fn = false
		if in_hot_fn:
			if ln.contains("StyleBoxFlat") or ln.contains("make_panel_style") or ln.contains("make_hud_pill_style") or ln.contains("make_mutation_card_style") or ln.contains("style_button("):
				hot_stylebox_hits.append("L%d: %s" % [ln_idx + 1, ln.strip_edges()])
	_check(hot_stylebox_hits.is_empty(), "S0.hud_zero_per_frame_stylebox_alloc", str(hot_stylebox_hits))

	print("  Suite 0 complete.")


# ==============================================================================
# SUITE 1: Config, Evolution Tree, Planet Building & Boss Shield Integrity
# ==============================================================================

func _suite1_config_evolution_planet_boss() -> void:
	print("\n[SUITE 1] Config, Evolution Tree, Planet Building & Boss Shield Integrity")

	# 1. All 5 evolution pick pools (16 choices)
	var pick_ids := GameConfig.get_all_pick_ids()
	_check(pick_ids == ["s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"], "S1.five_pick_ids")
	var expected_counts := {"s1_mid": 3, "s1_end": 3, "s2_mid": 3, "s2_end": 3, "s3_end": 4}
	var seen_ids := {}
	var total_choices := 0
	var req_keys := ["id", "slot", "name", "affinity", "affinity_pts", "tag", "desc", "accent_key"]
	for pid in pick_ids:
		var choices := GameConfig.get_evolution_choices(pid)
		_check(choices.size() == int(expected_counts[pid]), "S1.pick_pool_size_%s" % pid, "size=%d" % choices.size())
		total_choices += choices.size()
		for c in choices:
			for rk in req_keys:
				_check(c.has(rk), "S1.choice_has_key_%s_%s" % [String(c.get("id", "?")), rk])
			var cid := String(c["id"])
			_check(not seen_ids.has(cid), "S1.choice_id_unique_%s" % cid)
			seen_ids[cid] = true
			var lookup := GameConfig.get_trait_def(cid)
			_check(String(lookup.get("id", "")) == cid, "S1.get_trait_def_%s" % cid)
	_check(total_choices == 16, "S1.total_16_evolution_choices", "total=%d" % total_choices)

	# 2. All 4 Ultimate Ascension Forms
	_check(GameConfig.ULTIMATE_FORMS.size() == 4, "S1.four_ultimate_forms")
	for fid in ["star_dragon", "gaia_titan", "cyber_leviathan", "quantum_seraph"]:
		_check(GameConfig.ULTIMATE_FORMS.has(fid), "S1.ultimate_form_listed_%s" % fid)
		var fdef := GameConfig.get_form_def(fid)
		_check(not fdef.is_empty(), "S1.get_form_def_%s" % fid)
		_check(float(fdef.get("atk_dmg", 0.0)) > 0.0, "S1.form_atk_dmg_%s" % fid)
		_check(float(fdef.get("atk_cd", 0.0)) > 0.0, "S1.form_atk_cd_%s" % fid)
		_check(not String(fdef.get("nova_name", "")).is_empty(), "S1.form_nova_name_%s" % fid)

	# 3. Dominant affinity -> get_signature_form()
	_check(GameConfig.get_signature_form({"apex": 5, "titan": 1, "quantum": 0}) == "star_dragon", "S1.sig_apex_star_dragon")
	_check(GameConfig.get_signature_form({"apex": 1, "titan": 4, "quantum": 2}) == "gaia_titan", "S1.sig_titan_gaia_titan")
	_check(GameConfig.get_signature_form({"apex": 0, "titan": 2, "quantum": 5}) == "quantum_seraph", "S1.sig_quantum_seraph")
	_check(GameConfig.get_signature_form({"apex": 2, "titan": 2, "quantum": 2}) == "cyber_leviathan", "S1.sig_balanced_cyber")
	_check(GameConfig.get_signature_form({"apex": 3, "titan": 3, "quantum": 0}) == "cyber_leviathan", "S1.sig_tie_cyber")
	_check(GameConfig.get_signature_form({"apex": 0, "titan": 0, "quantum": 0}) == "cyber_leviathan", "S1.sig_zero_cyber")

	# 4. Stage 3 planet slots, building costs, arcane_spire 10% discount, 50% dismantle refund
	var angles := GameConfig.get_planet_slot_angles()
	_check(angles.size() == 6, "S1.stage3_6_slot_angles")
	for i in range(6):
		_check_near(angles[i], deg_to_rad(float(i) * 60.0), 0.0001, "S1.slot_angle_%d" % i)
		var sp := GameConfig.get_planet_slot_pos(i)
		_check_near(sp.length(), GameConfig.STAGE3_SLOT_ORBIT_RADIUS, 0.01, "S1.slot_radius_%d" % i)

	_check(GameConfig.get_building_cost("solar_gen", 1, false) == 40, "S1.cost_solar_lv1")
	_check(GameConfig.get_building_cost("solar_gen", 2, false) == 55, "S1.cost_solar_lv2")
	_check(GameConfig.get_building_cost("laser_turret", 1, false) == 45, "S1.cost_turret_lv1")
	_check(GameConfig.get_building_cost("laser_turret", 2, false) == 60, "S1.cost_turret_lv2")
	_check(GameConfig.get_building_cost("starport", 1, false) == 60, "S1.cost_starport_lv1")
	_check(GameConfig.get_building_cost("starport", 2, false) == 75, "S1.cost_starport_lv2")

	# Arcane Spire 10% floor discount
	_check(GameConfig.get_building_cost("solar_gen", 1, true) == 36, "S1.arcane_solar_lv1")
	_check(GameConfig.get_building_cost("solar_gen", 2, true) == 49, "S1.arcane_solar_lv2")
	_check(GameConfig.get_building_cost("laser_turret", 1, true) == 40, "S1.arcane_turret_lv1")
	_check(GameConfig.get_building_cost("laser_turret", 2, true) == 54, "S1.arcane_turret_lv2")
	_check(GameConfig.get_building_cost("starport", 1, true) == 54, "S1.arcane_starport_lv1")
	_check(GameConfig.get_building_cost("starport", 2, true) == 67, "S1.arcane_starport_lv2")

	# Exact 50% dismantle refund (anti-softlock)
	_check(GameConfig.get_dismantle_refund("solar_gen", 1, false) == 20, "S1.refund_solar_lv1")
	_check(GameConfig.get_dismantle_refund("solar_gen", 2, false) == 47, "S1.refund_solar_lv2")
	_check(GameConfig.get_dismantle_refund("laser_turret", 1, false) == 22, "S1.refund_turret_lv1")
	_check(GameConfig.get_dismantle_refund("starport", 1, false) == 30, "S1.refund_starport_lv1")
	_check(GameConfig.get_dismantle_refund("starport", 2, false) == 67, "S1.refund_starport_lv2")
	_check(GameConfig.get_dismantle_refund("starport", 1, true) == 27, "S1.refund_starport_lv1_arcane")
	_check(GameConfig.get_dismantle_refund("starport", 2, true) == 60, "S1.refund_starport_lv2_arcane")

	_check_near(GameConfig.get_meteor_spawn_interval(0.0), 3.4, 0.001, "S1.meteor_interval_0pct")
	_check_near(GameConfig.get_meteor_spawn_interval(100.0), 1.85, 0.001, "S1.meteor_interval_100pct")

	# 5. Stage 4 Alien Worlds, Boss Shield Ratio (40% -> 30% -> 20% -> 10% -> 0%), Victory Stars
	var worlds := GameConfig.get_alien_worlds_config()
	_check(worlds.size() == 4, "S1.four_alien_worlds")
	var expected_worlds := ["ignis_prime", "verdant_eden", "chrono_prism", "aether_forge"]
	for i in range(4):
		_check(String(worlds[i].get("id", "")) == expected_worlds[i], "S1.alien_world_id_%d" % i)
		var wp: Vector2 = worlds[i]["pos"]
		_check_near(absf(wp.x), 330.0, 0.1, "S1.alien_world_x_%d" % i)
		_check_near(absf(wp.y), 330.0, 0.1, "S1.alien_world_y_%d" % i)

	_check_near(GameConfig.get_boss_shield_ratio(0), 0.40, 0.0001, "S1.boss_shield_0_cores")
	_check_near(GameConfig.get_boss_shield_ratio(1), 0.30, 0.0001, "S1.boss_shield_1_core")
	_check_near(GameConfig.get_boss_shield_ratio(2), 0.20, 0.0001, "S1.boss_shield_2_cores")
	_check_near(GameConfig.get_boss_shield_ratio(3), 0.10, 0.0001, "S1.boss_shield_3_cores")
	_check_near(GameConfig.get_boss_shield_ratio(4), 0.00, 0.0001, "S1.boss_shield_4_cores")
	_check_near(GameConfig.get_boss_shield_ratio(6), 0.00, 0.0001, "S1.boss_shield_clamped_zero")

	# 1★–3★ thresholds
	_check(GameConfig.calculate_victory_stars(0, 0.25, 0.30, 500.0) == 1, "S1.stars_1star_base")
	_check(GameConfig.calculate_victory_stars(2, 0.20, 0.30, 500.0) == 2, "S1.stars_2star_by_cores")
	_check(GameConfig.calculate_victory_stars(0, 0.50, 0.30, 500.0) == 2, "S1.stars_2star_by_planet_hp")
	_check(GameConfig.calculate_victory_stars(3, 0.20, 0.45, 500.0) == 3, "S1.stars_3star_by_hp")
	_check(GameConfig.calculate_victory_stars(3, 0.20, 0.10, 360.0) == 3, "S1.stars_3star_by_time")
	_check(GameConfig.calculate_victory_stars(3, 0.20, 0.10, 420.0) == 2, "S1.stars_3cores_slow_lowhp_is_2star")

	# Stage metas
	for st in [1, 2, 3, 4]:
		var meta := GameConfig.get_stage_meta(st)
		_check(int(meta.get("stage", 0)) == st, "S1.stage_meta_%d" % st)
		_check(not String(meta.get("title", "")).is_empty(), "S1.stage_meta_title_%d" % st)

	print("  Suite 1 complete.")


# ==============================================================================
# SUITE 2: SaveManager Codex & SoundSynth Verification
# ==============================================================================

func _suite2_save_manager_and_sound_synth() -> void:
	print("\n[SUITE 2] SaveManager Codex & SoundSynth Verification")

	# 1. Isolated SaveManager tests
	_cleanup_temp_save(QA_SAVE_PATH)
	var def_data := SaveManager.load_save(QA_SAVE_PATH)
	_check((def_data["unlocked_forms"] as Array).is_empty(), "S2.save_default_forms_empty")
	_check((def_data["unlocked_traits"] as Array).is_empty(), "S2.save_default_traits_empty")
	_check(int(def_data["best_stars"]) == 0, "S2.save_default_best_stars_0")
	_check(int(def_data["high_score"]) == 0, "S2.save_default_high_score_0")
	_check(int(def_data["runs_completed"]) == 0, "S2.save_default_runs_0")
	_check(int(def_data["highest_stage"]) == 1, "S2.save_default_highest_stage_1")
	_check(bool(def_data["muted"]) == false, "S2.save_default_muted_false")

	# Defeat run should record traits & score & stage, but NOT unlock ultimate form or increment runs_completed
	var d1 := SaveManager.record_run_result(def_data, false, 3, 0, 1200, "star_dragon", ["whip_tail", "spike_fangs"])
	_check((d1["unlocked_forms"] as Array).is_empty(), "S2.defeat_does_not_unlock_form")
	_check(int(d1["runs_completed"]) == 0, "S2.defeat_does_not_inc_runs")
	_check(int(d1["highest_stage"]) == 3, "S2.defeat_updates_highest_stage")
	_check(int(d1["high_score"]) == 1200, "S2.defeat_updates_high_score")
	_check((d1["unlocked_traits"] as Array).size() == 2, "S2.defeat_records_picked_traits")

	# Multi-run progression unlocking all 4 forms + deduplication
	var cur := d1
	var run_specs := [
		{"form": "star_dragon", "stars": 2, "score": 3100, "traits": ["whip_tail", "spike_fangs", "claw_pack", "war_forge"]},
		{"form": "gaia_titan", "stars": 3, "score": 4500, "traits": ["gel_fin", "shell_carapace", "thorn_aura", "bio_dome"]},
		{"form": "cyber_leviathan", "stars": 2, "score": 3900, "traits": ["whip_tail", "shell_carapace", "prism_beam", "arcane_spire"]},
		{"form": "quantum_seraph", "stars": 3, "score": 5200, "traits": ["ion_cilia", "ion_flagella", "prism_beam", "arcane_spire"]},
		# Duplicate win with star_dragon to verify deduplication
		{"form": "star_dragon", "stars": 1, "score": 2500, "traits": ["whip_tail", "invalid_trait_xyz"]},
	]
	for spec in run_specs:
		cur = SaveManager.record_run_result(cur, true, 4, int(spec["stars"]), int(spec["score"]), String(spec["form"]), spec["traits"] as Array)
		var wrote := SaveManager.write_save(cur, QA_SAVE_PATH)
		_check(wrote, "S2.write_save_ok_%s" % String(spec["form"]))
		cur = SaveManager.load_save(QA_SAVE_PATH)

	_check((cur["unlocked_forms"] as Array).size() == 4, "S2.all_4_forms_unlocked_deduped", str(cur["unlocked_forms"]))
	_check((cur["unlocked_traits"] as Array).size() == 12, "S2.all_12_traits_unlocked_deduped", "count=%d" % (cur["unlocked_traits"] as Array).size())
	_check(int(cur["runs_completed"]) == 5, "S2.runs_completed_5")
	_check(int(cur["best_stars"]) == 3, "S2.best_stars_monotonic_3")
	_check(int(cur["high_score"]) == 5200, "S2.high_score_monotonic_5200")
	_check(int(cur["highest_stage"]) == 4, "S2.highest_stage_4")

	# Corrupt JSON recovery
	var cf := FileAccess.open(QA_SAVE_PATH, FileAccess.WRITE)
	_check(cf != null, "S2.open_corrupt_write")
	if cf != null:
		cf.store_string("{corrupt:::json!!![")
		cf.close()
	var recovered := SaveManager.load_save(QA_SAVE_PATH)
	_check((recovered["unlocked_forms"] as Array).is_empty(), "S2.corrupt_json_recovers_default_forms")
	_check(int(recovered["high_score"]) == 0, "S2.corrupt_json_recovers_default_score")

	_cleanup_temp_save(QA_SAVE_PATH)
	_check(not FileAccess.file_exists(QA_SAVE_PATH), "S2.temp_save_cleaned_up")

	# 2. SoundSynth 14 streams + mute + headless safety + zero-leak cleanup
	var synth := SoundSynth.new()
	root.add_child(synth)
	await process_frame

	var expected_streams := [
		"button", "error", "pickup", "dna_chime", "pulse", "hit", "meteor_smash",
		"build", "evolve", "stage_zoom", "boss_laser", "boss_hit", "victory", "defeat",
	]
	_check(synth._streams.size() == 14, "S2.soundsynth_14_streams", "count=%d" % synth._streams.size())
	for key in expected_streams:
		var st: Variant = synth._streams.get(key, null)
		_check(st is AudioStreamWAV, "S2.stream_is_wav_%s" % key)
		if st is AudioStreamWAV:
			var wav := st as AudioStreamWAV
			_check(wav.format == AudioStreamWAV.FORMAT_16_BITS, "S2.stream_16bit_%s" % key)
			_check(wav.mix_rate == 22050, "S2.stream_22050hz_%s" % key)
			_check(not wav.stereo, "S2.stream_mono_%s" % key)
			_check(wav.data.size() > 0 and (wav.data.size() % 2 == 0), "S2.stream_pcm_valid_%s" % key)

	_check(not synth.is_muted(), "S2.soundsynth_initial_unmuted")
	synth.set_muted(true)
	_check(synth.is_muted(), "S2.soundsynth_muted_true")
	synth.set_muted(false)
	_check(not synth.is_muted(), "S2.soundsynth_muted_false")

	# Call all playback methods headless-safe
	synth.play_button()
	synth.play_error()
	synth.play_pickup()
	synth.play_dna_chime()
	synth.play_pulse()
	synth.play_hit()
	synth.play_meteor_smash()
	synth.play_build()
	synth.play_evolve()
	synth.play_stage_zoom()
	synth.play_boss_laser()
	synth.play_boss_hit()
	synth.play_victory()
	synth.play_defeat()
	for key in expected_streams:
		synth.play_by_name(key)
	synth.play_by_name("unknown_fallback")

	# Verify _exit_tree() cleanup
	root.remove_child(synth)
	_check(synth._players.is_empty(), "S2.soundsynth_exit_tree_clears_players")
	_check(synth._streams.is_empty(), "S2.soundsynth_exit_tree_clears_streams")
	synth.free()

	print("  Suite 2 complete.")


# ==============================================================================
# SUITE 3: Full 4-Stage Seamless-Zoom Playthrough, Multi-Form & Smoke Test
# ==============================================================================

func _suite3_full_4stage_playthrough_and_smoke() -> void:
	print("\n[SUITE 3] Full 4-Stage Playthrough, Multi-Form & 60-Frame Smoke Run on Main.tscn")

	_cleanup_temp_save(QA_MAIN_SAVE_PATH)

	var packed: PackedScene = load("res://scenes/Main.tscn")
	_check(packed != null, "S3.load_main_tscn")
	if packed == null:
		return

	var gm := packed.instantiate() as GameManager
	_check(gm != null, "S3.instantiate_game_manager")
	if gm == null:
		return
	gm.save_path = QA_MAIN_SAVE_PATH
	root.add_child(gm)
	await process_frame

	# 1. Title Screen & Codex Modal Open/Close
	_check(gm.game_state == GameConfig.GameState.TITLE, "S3.starts_on_title")
	_check(gm.hud != null and gm.hud._title_panel.visible, "S3.title_panel_visible")
	gm.hud.show_codex(gm.save_data)
	await process_frame
	_check(gm.hud._codex_modal.visible, "S3.codex_modal_opens")
	_check(gm.hud._codex_grid.get_child_count() == 4, "S3.codex_renders_4_form_cards")
	gm.hud._codex_modal.visible = false
	_check(not gm.hud._codex_modal.visible, "S3.codex_modal_closes")

	# 2. Start Run -> STAGE 1: TIDEPOOL SPORE
	gm.start_new_run()
	_check(gm.controller.current_stage == 1 and gm.controller.phase == "playing", "S3.stage1_entered")
	_check(gm.hud._hud_layer.visible and not gm.hud._title_panel.visible, "S3.hud_visible_in_stage1")

	var dt := 1.0 / 30.0
	var s1_mid_hit := false
	var s1_end_hit := false
	var s1_steps := 0
	for _step in range(2400):
		s1_steps += 1
		var ctrl := gm.controller
		if ctrl.phase == "evolution_pick":
			if ctrl.pending_pick_id == "s1_mid":
				s1_mid_hit = true
				_check(ctrl.dna >= 50.0, "S3.s1_mid_triggered_at_50_dna", "dna=%.1f" % ctrl.dna)
				_check(gm.choose_evolution("whip_tail"), "S3.s1_mid_pick_whip_tail")
				_check(String(ctrl.player.traits["locomotion"]) == "whip_tail", "S3.whip_tail_equipped")
			elif ctrl.pending_pick_id == "s1_end":
				s1_end_hit = true
				_check(ctrl.dna >= 100.0, "S3.s1_end_triggered_at_100_dna", "dna=%.1f" % ctrl.dna)
				_check(gm.choose_evolution("spike_fangs"), "S3.s1_end_pick_spike_fangs")
				_check(ctrl.phase == "transitioning", "S3.s1_to_s2_transition_started")
				break
		else:
			# Steer toward nearest nutrient or small edible microbe, avoid predator
			var move_dir := _ai_stage1_move(ctrl)
			gm.set_move_input(move_dir)
			if ctrl.player.pulse_cd <= 0.0:
				gm.trigger_pulse()
		gm.step_simulation(dt)

	_check(s1_mid_hit, "S3.stage1_reached_s1_mid")
	_check(s1_end_hit, "S3.stage1_reached_s1_end")
	_metrics["stage1_sim_time_s"] = snappedf(float(s1_steps) * dt, 0.01)

	# Verify 1.2s Zoom Transition Stage 1 -> Stage 2
	var zoom_min_12 := _step_and_verify_zoom_transition(gm, 1, 2, dt)
	_check(zoom_min_12 < 0.70, "S3.s1_s2_camera_zoom_out_curve", "min_zoom=%.3f" % zoom_min_12)
	_check(gm.controller.current_stage == 2 and gm.controller.phase == "playing", "S3.entered_stage2")
	_check(gm.controller.followers.size() == 3, "S3.stage2_3_followers_spawned")

	# 3. STAGE 2: LAND CREATURE & TRIBE
	var s2_mid_hit := false
	var s2_end_hit := false
	var alpha_spawned := false
	var saw_carry_deposit := false
	var s2_steps := 0
	for _step in range(3600):
		s2_steps += 1
		var ctrl := gm.controller
		if ctrl.phase == "evolution_pick":
			if ctrl.pending_pick_id == "s2_mid":
				s2_mid_hit = true
				_check(ctrl.obelisk_energy >= 60.0, "S3.s2_mid_triggered_at_60_energy")
				for e in ctrl.entities:
					if e.alive and e.kind == "alpha_beast":
						alpha_spawned = true
				_check(alpha_spawned, "S3.s2_alpha_beast_spawned_at_60_energy")
				_check(gm.choose_evolution("claw_pack"), "S3.s2_mid_pick_claw_pack")
			elif ctrl.pending_pick_id == "s2_end":
				s2_end_hit = true
				_check(ctrl.obelisk_energy >= 120.0, "S3.s2_end_triggered_at_120_energy")
				_check(gm.choose_evolution("war_forge"), "S3.s2_end_pick_war_forge")
				_check(ctrl.phase == "transitioning", "S3.s2_to_s3_transition_started")
				break
		else:
			if ctrl.carried_energy > 0 and ctrl.obelisk_energy > 0.0:
				saw_carry_deposit = true
			var move_dir := _ai_stage2_move(ctrl)
			gm.set_move_input(move_dir)
			if ctrl.player.pulse_cd <= 0.0:
				gm.trigger_pulse()
		gm.step_simulation(dt)

	_check(s2_mid_hit, "S3.stage2_reached_s2_mid")
	_check(s2_end_hit, "S3.stage2_reached_s2_end")
	_check(saw_carry_deposit, "S3.stage2_obelisk_deposit_verified")
	_metrics["stage2_sim_time_s"] = snappedf(float(s2_steps) * dt, 0.01)

	# Verify 1.2s Zoom Transition Stage 2 -> Stage 3
	var zoom_min_23 := _step_and_verify_zoom_transition(gm, 2, 3, dt)
	_check(zoom_min_23 < 0.70, "S3.s2_s3_camera_zoom_out_curve", "min_zoom=%.3f" % zoom_min_23)
	_check(gm.controller.current_stage == 3 and gm.controller.phase == "playing", "S3.entered_stage3")
	_check(gm.controller.planet_slots.size() == 6, "S3.stage3_6_slots_ready")

	# 4. STAGE 3: PLANETARY CIVILIZATION (Build, Upgrade, 50% Sell Refund, Meteor Defense, Ark 100%)
	var ctrl3 := gm.controller
	# Initial energy is 75: build solar_gen (40) -> 35 left -> turret (45) must be rejected!
	gm.select_planet_slot(0)
	_check(ctrl3.selected_slot == 0, "S3.stage3_slot_selected")
	_check(gm.build_on_slot(0, "solar_gen"), "S3.stage3_build_solar_gen_slot0")
	_check(not gm.build_on_slot(1, "laser_turret"), "S3.stage3_insufficient_energy_rejected")
	_check(not gm.build_on_slot(0, "starport"), "S3.stage3_occupied_slot_rejected")

	var built_turret := false
	var built_starport := false
	var upgraded_gen := false
	var tested_sell_refund := false
	var s3_end_hit := false
	var s3_steps := 0

	for _step in range(3600):
		s3_steps += 1
		if ctrl3.phase == "evolution_pick" and ctrl3.pending_pick_id == "s3_end":
			s3_end_hit = true
			_check(ctrl3.ark_progress >= 100.0, "S3.stage3_ark_reached_100pct")
			_check(ctrl3.planet_hp > 0.0, "S3.stage3_planet_survived")
			# Total affinity: whip_tail(1)+spike_fangs(2)+claw_pack(1)+war_forge(2) = apex 6 -> star_dragon!
			var sig := ctrl3.player.get_signature_form()
			_check(sig == "star_dragon", "S3.stage3_signature_form_star_dragon", "sig=%s" % sig)
			_check(gm.choose_evolution("star_dragon"), "S3.s3_end_pick_signature_star_dragon")
			_check(ctrl3.player.signature_bonus, "S3.signature_bonus_activated")
			_check(ctrl3.phase == "transitioning", "S3.s3_to_s4_transition_started")
			break

		# Economy milestone actions during live Stage 3 play
		if not built_turret and ctrl3.planet_energy >= 45.0:
			built_turret = gm.build_on_slot(1, "laser_turret")
			_check(built_turret, "S3.stage3_build_laser_turret_slot1")
		elif built_turret and not upgraded_gen and ctrl3.planet_energy >= 55.0:
			upgraded_gen = gm.upgrade_slot(0)
			_check(upgraded_gen, "S3.stage3_upgrade_solar_gen_lv2")
			_check(int(ctrl3.planet_slots[0]["level"]) == 2, "S3.stage3_slot0_is_lv2")
		elif upgraded_gen and not tested_sell_refund:
			var e_before := ctrl3.planet_energy
			var sold := gm.dismantle_slot(0)
			_check(sold, "S3.stage3_sell_lv2_solar_gen")
			var expected_ref := GameConfig.get_dismantle_refund("solar_gen", 2, false) # 47
			_check_near(ctrl3.planet_energy - e_before, float(expected_ref), 0.01, "S3.stage3_50pct_dismantle_refund_exact")
			_check(String(ctrl3.planet_slots[0]["type"]).is_empty(), "S3.stage3_slot0_empty_after_sell")
			tested_sell_refund = true
		elif tested_sell_refund and not built_starport and ctrl3.planet_energy >= 60.0:
			built_starport = gm.build_on_slot(2, "starport")
			_check(built_starport, "S3.stage3_build_starport_slot2")
		elif built_starport:
			# Build additional starports / laser turrets as energy accumulates
			if ctrl3.planet_energy >= 60.0:
				for si in [0, 3, 4]:
					if String(ctrl3.planet_slots[si]["type"]).is_empty():
						gm.build_on_slot(si, "starport" if si != 4 else "laser_turret")
						break
			elif ctrl3.planet_energy >= 75.0 and int(ctrl3.planet_slots[2]["level"]) == 1:
				gm.upgrade_slot(2)

		# Cruise shuttle toward closest meteor or star shard and Pulse meteors!
		var move_dir3 := _ai_stage3_move(ctrl3)
		gm.set_move_input(move_dir3)
		if ctrl3.player.pulse_cd <= 0.0:
			for e in ctrl3.entities:
				if e.alive and (e.kind == "meteor_small" or e.kind == "meteor_heavy") and e.pos.distance_to(ctrl3.player.pos) <= 165.0:
					gm.trigger_pulse()
					break

		gm.step_simulation(dt)

	_check(built_turret and built_starport and upgraded_gen and tested_sell_refund, "S3.stage3_all_economy_actions_completed")
	_check(s3_end_hit, "S3.stage3_reached_s3_end")
	_metrics["stage3_sim_time_s"] = snappedf(float(s3_steps) * dt, 0.01)
	_metrics["stage3_end_planet_hp"] = snappedf(ctrl3.planet_hp, 0.1)

	# Verify 1.2s Zoom Transition Stage 3 -> Stage 4
	var zoom_min_34 := _step_and_verify_zoom_transition(gm, 3, 4, dt)
	_check(zoom_min_34 < 0.70, "S3.s3_s4_camera_zoom_out_curve", "min_zoom=%.3f" % zoom_min_34)
	_check(gm.controller.current_stage == 4 and gm.controller.phase == "playing", "S3.entered_stage4")

	# Verify Signature Ultimate Form +15% Bonus in Stage 4!
	var ctrl4 := gm.controller
	_check(ctrl4.player.signature_bonus, "S3.s4_signature_bonus_active")
	_check_near(ctrl4.player.max_hp, round(GameConfig.STAGE4_BASE_HP * 1.15), 0.1, "S3.s4_signature_15pct_max_hp")
	_check_near(ctrl4.player.get_damage_multiplier(), 1.15, 0.001, "S3.s4_signature_15pct_dmg_mult")
	_check(ctrl4.boss_entity != null and ctrl4.boss_entity.alive, "S3.s4_boss_spawned")
	_check_near(ctrl4.boss_entity.shield_ratio, 0.40, 0.001, "S3.s4_boss_initial_shield_40pct")

	# 5. STAGE 4: Harvest all 4 Alien Worlds & verify Boss Shield drops 40% -> 30% -> 20% -> 10% -> 0%
	var shield_history: Array[float] = [ctrl4.boss_entity.shield_ratio]
	var prev_cores := 0
	var s4_steps := 0
	var saw_phase2_enrage := false
	var boss_defeated := false

	for _step in range(5400):
		s4_steps += 1
		if ctrl4.phase == "victory":
			boss_defeated = true
			break
		if ctrl4.phase == "defeat":
			break

		if ctrl4.harvested_cores > prev_cores:
			prev_cores = ctrl4.harvested_cores
			if ctrl4.boss_entity != null:
				shield_history.append(ctrl4.boss_entity.shield_ratio)
				var exp_sh := GameConfig.get_boss_shield_ratio(prev_cores)
				_check_near(ctrl4.boss_entity.shield_ratio, exp_sh, 0.001, "S3.s4_boss_shield_after_%d_cores" % prev_cores)

		if ctrl4.boss_entity != null and ctrl4.boss_entity.phase2:
			saw_phase2_enrage = true

		# Phase A: visit all 4 alien worlds first; Phase B: orbit & defeat Void Dreadnought Boss
		var move_dir4 := _ai_stage4_move(ctrl4)
		gm.set_move_input(move_dir4)
		if ctrl4.harvested_cores == 4 and ctrl4.player.pulse_cd <= 0.0 and ctrl4.boss_entity != null:
			if ctrl4.player.pos.distance_to(ctrl4.boss_entity.pos) <= 215.0:
				gm.trigger_pulse()

		gm.step_simulation(dt)

	_check(ctrl4.harvested_cores == 4, "S3.s4_all_4_cores_harvested", "cores=%d" % ctrl4.harvested_cores)
	_check(shield_history.size() == 5, "S3.s4_shield_dropped_all_4_steps", str(shield_history))
	_check(int(ctrl4.player.core_buffs["drone_count"]) == 2, "S3.s4_aether_forge_2_drones")
	_check(saw_phase2_enrage, "S3.s4_boss_entered_phase2_enrage")
	_check(boss_defeated and gm.controller.phase == "victory", "S3.s4_boss_defeated_victory", "phase=%s" % gm.controller.phase)
	_check(int(gm.controller.last_summary.get("stars", 0)) >= 1, "S3.victory_stars_at_least_1")
	_check(int(gm.controller.last_summary.get("stars", 0)) == 3, "S3.victory_3_stars_with_4_cores", "stars=%d" % int(gm.controller.last_summary.get("stars", 0)))

	# Verify Codex Unlock Persisted to Disk!
	var persisted := SaveManager.load_save(QA_MAIN_SAVE_PATH)
	_check((persisted["unlocked_forms"] as Array).has("star_dragon"), "S3.codex_unlock_persisted_star_dragon")
	_check(int(persisted["runs_completed"]) == 1, "S3.persisted_runs_completed_1")
	_check(gm.hud._end_modal.visible, "S3.victory_end_modal_visible")

	_metrics["stage4_sim_time_s"] = snappedf(float(s4_steps) * dt, 0.01)
	_metrics["full_run_score"] = gm.controller.score
	_metrics["full_run_stars"] = int(gm.controller.last_summary.get("stars", 0))
	_metrics["boss_shield_progression"] = str(shield_history)

	# 6. All 4 Ultimate Forms Render & Combat Check
	for fid in GameConfig.ULTIMATE_FORMS:
		gm.controller.player.traits["ascension"] = fid
		gm.controller.player.signature_bonus = false
		gm.controller._enter_stage(GameConfig.STAGE_COSMOS)
		gm.controller.player.pos = Vector2(0.0, 140.0)
		gm.controller.player.hp = gm.controller.player.max_hp * 0.6
		gm.controller.boss_entity.pos = Vector2(0.0, 0.0)
		gm.controller.boss_entity.shield_ratio = 0.0
		var boss_hp_before := gm.controller.boss_entity.hp
		var player_hp_before := gm.controller.player.hp

		# Trigger auto-weapon + Nova Pulse and render live frame via OrganismRenderer
		gm.set_move_input(Vector2.ZERO)
		gm.trigger_pulse()
		for _f in range(18):
			gm.step_simulation(dt)
		await process_frame

		var dealt_damage := gm.controller.boss_entity.hp < boss_hp_before
		_check(dealt_damage, "S3.ultimate_form_combat_damage_%s" % fid, "hp %.1f -> %.1f" % [boss_hp_before, gm.controller.boss_entity.hp])
		if fid == "gaia_titan":
			_check(gm.controller.player.hp > player_hp_before or gm.controller.player.shield > 0.0, "S3.gaia_titan_nova_heal_shield")
		elif fid == "star_dragon":
			_check(gm.controller.boss_entity.burn_timer > 0.0, "S3.star_dragon_nova_burn")
		elif fid == "quantum_seraph":
			_check(gm.controller.boss_entity.slow_timer > 0.0, "S3.quantum_seraph_nova_slow")

	# 7. Defeat + Retry Current Stage Verification (in Stage 3 with traits intact)
	gm.controller.player.traits["locomotion"] = "whip_tail"
	gm.controller.player.traits["body"] = "spike_fangs"
	gm.controller.player.traits["offense"] = "claw_pack"
	gm.controller.player.traits["civ"] = "war_forge"
	gm.controller.player.affinity = {"apex": 6, "titan": 0, "quantum": 0}
	gm.controller._enter_stage(GameConfig.STAGE_PLANET)
	gm.controller.planet_hp = 10.0
	# Spawn a heavy meteor right at the planet rim so it destroys the planet cleanly via normal step
	gm.controller._spawn_stage3_meteor("meteor_heavy")
	var killer: StageEntity = gm.controller.entities[gm.controller.entities.size() - 1]
	killer.pos = Vector2(GameConfig.STAGE3_PLANET_RADIUS + killer.radius - 2.0, 0.0)
	gm.step_simulation(dt)
	_check(gm.controller.phase == "defeat", "S3.stage3_defeat_triggered")
	_check(gm.controller.defeat_reason == "PLANET DESTROYED", "S3.stage3_defeat_reason_correct")
	_check(gm.hud._end_modal.visible, "S3.defeat_end_modal_visible")

	# Retry Current Stage -> preserves stage 3 & traits, resets planet HP & ark progress
	gm._on_hud_retry_stage_pressed()
	_check(gm.controller.current_stage == 3 and gm.controller.phase == "playing", "S3.retry_restores_stage3_playing")
	_check_near(gm.controller.planet_hp, gm.controller.planet_max_hp, 0.01, "S3.retry_restores_full_planet_hp")
	_check_near(gm.controller.ark_progress, 0.0, 0.01, "S3.retry_resets_ark_progress")
	_check(String(gm.controller.player.traits["civ"]) == "war_forge", "S3.retry_preserves_civ_trait")
	_check(int(gm.controller.player.affinity["apex"]) == 6, "S3.retry_preserves_affinity")

	# 8. Clean Full Restart (start_new_run) Verification — ZERO stale state or leaked entities
	gm.start_new_run()
	_check(gm.controller.current_stage == 1 and gm.controller.phase == "playing", "S3.restart_stage1_playing")
	_check(gm.controller.score == 0, "S3.restart_score_0")
	_check_near(gm.controller.dna, 0.0, 0.001, "S3.restart_dna_0")
	_check_near(gm.controller.obelisk_energy, 0.0, 0.001, "S3.restart_obelisk_0")
	_check(gm.controller.carried_energy == 0, "S3.restart_carried_0")
	_check(gm.controller.followers.is_empty(), "S3.restart_followers_cleared")
	_check(gm.controller.alien_worlds.is_empty(), "S3.restart_alien_worlds_cleared")
	_check(gm.controller.harvested_cores == 0, "S3.restart_cores_0")
	_check_near(gm.controller.ark_progress, 0.0, 0.001, "S3.restart_ark_0")
	_check(gm.controller.boss_entity == null, "S3.restart_boss_null")
	_check(gm.controller.projectiles.is_empty(), "S3.restart_projectiles_empty")
	_check(String(gm.controller.player.traits["locomotion"]).is_empty(), "S3.restart_traits_cleared")
	_check(int(gm.controller.player.affinity["apex"]) == 0, "S3.restart_affinity_cleared")
	_check(not gm.controller.player.signature_bonus, "S3.restart_signature_bonus_cleared")

	# 9. 60-Frame Live Smoke Run on Main.tscn (real engine _process frames)
	for frame_i in range(60):
		var ang := float(frame_i) * 0.14
		gm.set_move_input(Vector2(cos(ang), sin(ang)))
		if frame_i == 20 or frame_i == 45:
			gm.trigger_pulse()
		await process_frame
	_check(gm.controller.phase == "playing" or gm.controller.phase == "evolution_pick", "S3.smoke_60_frames_alive")
	_metrics["smoke_frames_run"] = 60

	# Clean teardown (verify 0 ObjectDB leaks upon quit)
	gm.queue_free()
	await process_frame
	await process_frame

	print("  Suite 3 complete.")


# ==============================================================================
# SUITE 4: Android Back Button & Lifecycle Pause Verification
# ==============================================================================

func _suite4_android_back_and_lifecycle() -> void:
	print("\n[SUITE 4] Android Back Button & Lifecycle Pause Verification")

	var packed: PackedScene = load("res://scenes/Main.tscn")
	_check(packed != null, "S4.load_main_tscn")
	if packed == null:
		return

	var gm := packed.instantiate() as GameManager
	_check(gm != null, "S4.instantiate_game_manager")
	if gm == null:
		return
	gm.save_path = QA_MAIN_SAVE_PATH
	root.add_child(gm)
	await process_frame

	# 1. quit_on_go_back disabled on SceneTree
	_check(not quit_on_go_back, "S4.quit_on_go_back_is_false")

	# 2. Codex modal open -> Back closes Codex modal cleanly without quitting
	gm.hud.show_codex(gm.save_data)
	await process_frame
	_check(gm.hud.is_codex_open(), "S4.codex_opened_on_title")
	_check(gm.handle_android_back() == "closed_codex", "S4.back_closes_codex")
	_check(not gm.hud.is_codex_open(), "S4.codex_closed_after_back")
	_check(gm.game_state == GameConfig.GameState.TITLE, "S4.stays_on_title_after_closing_codex")

	# 3. TITLE (Codex closed) -> Back returns quit_requested (headless-safe)
	_check(gm.handle_android_back() == "quit_requested", "S4.back_on_title_quit_requested")

	# 4. PLAYING -> Back pauses; PAUSED -> Back resumes
	gm.start_new_run()
	_check(gm.game_state == GameConfig.GameState.PLAYING, "S4.started_playing")
	_check(gm.handle_android_back() == "paused", "S4.back_pauses_playing")
	_check(gm.game_state == GameConfig.GameState.PAUSED and gm.controller.phase == "paused", "S4.state_is_paused")
	_check(gm.hud._pause_modal.visible, "S4.pause_modal_visible")
	_check(gm.handle_android_back() == "resumed", "S4.back_resumes_paused")
	_check(gm.game_state == GameConfig.GameState.PLAYING and gm.controller.phase == "playing", "S4.state_resumed_playing")
	_check(not gm.hud._pause_modal.visible, "S4.pause_modal_hidden")

	# 5. NOTIFICATION_APPLICATION_PAUSED auto-pauses PLAYING
	gm._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(gm.game_state == GameConfig.GameState.PAUSED and gm.controller.phase == "paused", "S4.app_paused_auto_pauses")
	gm.set_paused(false)
	_check(gm.game_state == GameConfig.GameState.PLAYING, "S4.resumed_after_app_paused")

	# 6. NOTIFICATION_APPLICATION_FOCUS_OUT auto-pauses PLAYING
	gm._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(gm.game_state == GameConfig.GameState.PAUSED and gm.controller.phase == "paused", "S4.focus_out_auto_pauses")
	gm.set_paused(false)

	# 7. NOTIFICATION_WM_GO_BACK_REQUEST routes through handle_android_back()
	gm._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(gm.game_state == GameConfig.GameState.PAUSED, "S4.go_back_notification_pauses")
	gm._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_check(gm.game_state == GameConfig.GameState.PLAYING, "S4.go_back_notification_resumes")

	# 8. EVOLUTION_PICK & TRANSITIONING ignore Back safely
	gm.controller.phase = "evolution_pick"
	gm._sync_game_state_enum()
	_check(gm.handle_android_back() == "ignored_evolution", "S4.back_ignored_in_evolution_pick")
	_check(gm.game_state == GameConfig.GameState.EVOLUTION_PICK, "S4.evolution_pick_preserved")

	gm.controller.phase = "transitioning"
	gm._sync_game_state_enum()
	_check(gm.handle_android_back() == "ignored_evolution", "S4.back_ignored_in_stage_transition")
	_check(gm.game_state == GameConfig.GameState.TRANSITIONING, "S4.stage_transition_preserved")

	# 9. VICTORY -> Back returns to TITLE
	gm.controller.phase = "victory"
	gm._sync_game_state_enum()
	_check(gm.handle_android_back() == "returned_title", "S4.back_victory_returns_title")
	_check(gm.game_state == GameConfig.GameState.TITLE and gm.controller.phase == "title", "S4.victory_back_at_title")
	_check(gm.hud._title_panel.visible, "S4.title_panel_visible_after_victory_back")

	# 10. DEFEAT -> Back returns to TITLE
	gm.start_new_run()
	gm.controller.phase = "defeat"
	gm._sync_game_state_enum()
	_check(gm.handle_android_back() == "returned_title", "S4.back_defeat_returns_title")
	_check(gm.game_state == GameConfig.GameState.TITLE and gm.controller.phase == "title", "S4.defeat_back_at_title")
	_check(gm.hud._title_panel.visible, "S4.title_panel_visible_after_defeat_back")

	# Clean teardown (verify 0 ObjectDB leaks upon quit)
	gm.queue_free()
	await process_frame
	await process_frame

	print("  Suite 4 complete.")


# ==============================================================================
# Deterministic Headless AI Pilots & Zoom Transition Verifier
# ==============================================================================

func _step_and_verify_zoom_transition(gm: GameManager, from_s: int, to_s: int, dt: float) -> float:
	var min_zoom := 1.0
	var steps := 0
	while gm.controller.phase == "transitioning" and steps < 120:
		gm.step_simulation(dt)
		if gm.camera != null:
			min_zoom = minf(min_zoom, gm.camera.zoom.x)
		steps += 1
	_check(gm.controller.current_stage == to_s, "S3.zoom_%d_to_%d_completed" % [from_s, to_s])
	_check(steps >= 30 and steps <= 45, "S3.zoom_%d_to_%d_duration_1.2s" % [from_s, to_s], "steps=%d" % steps)
	return min_zoom


func _ai_stage1_move(ctrl: StageController) -> Vector2:
	# Evade very close predators
	for e in ctrl.entities:
		if e.alive and e.kind == "microbe_predator":
			var away := ctrl.player.pos - e.pos
			if away.length() < 85.0 and away.length() > 0.1:
				return away.normalized()
	# Otherwise seek nearest nutrient or edible small microbe
	var best_pos := Vector2.ZERO
	var best_d := 99999.0
	var found := false
	for e in ctrl.entities:
		if not e.alive:
			continue
		if e.kind == "nutrient_green" or e.kind == "nutrient_gold" or (e.kind == "microbe_small" and ctrl.dna >= 25.0):
			var d := ctrl.player.pos.distance_to(e.pos)
			if d < best_d:
				best_d = d
				best_pos = e.pos
				found = true
	if found:
		var diff := best_pos - ctrl.player.pos
		if diff.length() > 1.0:
			return diff.normalized()
	return Vector2.RIGHT


func _ai_stage2_move(ctrl: StageController) -> Vector2:
	# Return to Obelisk when carrying >= 20 or enough to reach next milestone
	var need_mid := (not ctrl._s2_mid_done and ctrl.obelisk_energy + float(ctrl.carried_energy) >= 60.0)
	var need_end := (ctrl.obelisk_energy + float(ctrl.carried_energy) >= 120.0)
	if ctrl.carried_energy >= 20 or need_mid or need_end or ctrl.player.get_hp_ratio() < 0.50:
		if ctrl.player.pos.length() > 40.0:
			return (-ctrl.player.pos).normalized()
		return Vector2.ZERO

	# Otherwise seek nearest energy_crystal
	var best_pos := Vector2.ZERO
	var best_d := 99999.0
	var found := false
	for e in ctrl.entities:
		if e.alive and e.kind == "energy_crystal":
			var d := ctrl.player.pos.distance_to(e.pos)
			if d < best_d:
				best_d = d
				best_pos = e.pos
				found = true
	if found:
		var diff := best_pos - ctrl.player.pos
		if diff.length() > 1.0:
			return diff.normalized()
	return Vector2.ZERO


func _ai_stage3_move(ctrl: StageController) -> Vector2:
	# Intercept closest meteor or collect star shards
	var best_pos := Vector2(0.0, -190.0)
	var best_d := 99999.0
	var found := false
	for e in ctrl.entities:
		if not e.alive:
			continue
		if e.kind == "meteor_small" or e.kind == "meteor_heavy":
			var d := e.pos.length()
			if d < best_d:
				best_d = d
				best_pos = e.pos.normalized() * 195.0
				found = true
	if not found:
		for e in ctrl.entities:
			if e.alive and e.kind == "star_shard":
				best_pos = e.pos
				found = true
				break
	var diff := best_pos - ctrl.player.pos
	if diff.length() > 6.0:
		return diff.normalized()
	return Vector2.ZERO


func _ai_stage4_move(ctrl: StageController) -> Vector2:
	# 1. Harvest all 4 unharvested Alien Worlds first
	for w in ctrl.alien_worlds:
		if not bool(w["harvested"]):
			var wpos: Vector2 = w["pos"]
			var diff := wpos - ctrl.player.pos
			if diff.length() > 24.0:
				return diff.normalized()
			return Vector2.ZERO

	# 2. Orbit Boss at safe engagement distance (~165px) while dodging boss dash
	if ctrl.boss_entity != null and ctrl.boss_entity.alive:
		var to_b := ctrl.boss_entity.pos - ctrl.player.pos
		var d := to_b.length()
		if d < 0.1:
			return Vector2.RIGHT
		var radial := to_b / d
		var tangent := Vector2(-radial.y, radial.x)
		if d > 195.0:
			return (radial * 0.8 + tangent * 0.6).normalized()
		if d < 125.0:
			return (-radial * 0.8 + tangent * 0.6).normalized()
		return tangent
	return Vector2.ZERO
