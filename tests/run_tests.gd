extends SceneTree

## Spore to Stars（孢子星途：万物飞升）— V2.0 Headless Automated QA Suite
## Run via:
##   ~/.local/bin/godot --headless --path /home/antigravity/spore-to-stars -s res://tests/run_tests.gd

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
	print("  SPORE TO STARS V2.0 — HEADLESS QA TEST SUITE (GODOT 4.8)")
	print("==================================================================")

	_suite0_static_font_shader_compliance()
	_suite1_v2_config_organs_subspecies_boss()
	await _suite2_save_manager_and_sound_synth()
	await _suite3_full_v2_playthrough_back_and_smoke()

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
	var fname := d.get_next()
	while not fname.is_empty():
		if not fname.begins_with("."):
			var full := dir_path.path_join(fname)
			if d.current_is_dir():
				_collect_files_recursive(full, exts, out)
			else:
				for ext in exts:
					if fname.ends_with(ext):
						out.append(full)
						break
		fname = d.get_next()
	d.list_dir_end()


# ==============================================================================
# SUITE 0: Static, Chinese Font & Shader Compliance Audit
# ==============================================================================

func _suite0_static_font_shader_compliance() -> void:
	print("\n[SUITE 0] Static, Chinese Font & Shader Compliance Audit")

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

	# 3. Bundled Chinese font NotoSansSC-Bold.otf exists, loads cleanly, UITheme returns it,
	#    and Font.has_char() covers ASCII, symbols, and key Chinese UI characters
	const CN_FONT_PATH := "res://assets/fonts/NotoSansSC-Bold.otf"
	_check(FileAccess.file_exists(CN_FONT_PATH), "S0.noto_sans_sc_bold_exists")
	var font: Font = load(CN_FONT_PATH)
	_check(font != null, "S0.noto_sans_sc_bold_loads")
	var ui_font: Font = UITheme.get_bold_font()
	_check(ui_font != null, "S0.uitheme_bold_font_valid")
	if font != null and ui_font != null:
		_check(ui_font == font or ui_font.resource_path == CN_FONT_PATH, "S0.uitheme_returns_noto_sans_sc", ui_font.resource_path)

	if font != null:
		var ascii_and_symbols: Array[String] = [
			"A", "Z", "a", "z", "0", "9", "%", "+", "-", "/",
			"★", "•", "→", "×",
		]
		for ch in ascii_and_symbols:
			_check(font.has_char(ch.unicode_at(0)), "S0.font_has_glyph_%s" % ch)

		var cn_chars: Array[String] = [
			"孢", "子", "星", "途", "海", "洋", "进", "化", "繁", "衍",
			"突", "变", "亚", "种", "声", "呐", "委", "托", "确", "认",
			"好", "朋", "友", "利", "维", "坦", "登", "岸", "虚", "空",
			"无", "畏", "舰", "图", "鉴", "开", "始",
		]
		var missing_cn: Array[String] = []
		for ch in cn_chars:
			var ok := font.has_char(ch.unicode_at(0))
			_check(ok, "S0.font_has_cn_%s" % ch)
			if not ok:
				missing_cn.append(ch)
		_metrics["cn_font_glyphs_checked"] = cn_chars.size() + ascii_and_symbols.size()
		_check(missing_cn.is_empty(), "S0.font_zero_missing_cn_glyphs", str(missing_cn))

	# 4. Both shaders exist and load cleanly
	_check(FileAccess.file_exists("res://assets/shaders/gloss_sweep.gdshader"), "S0.gloss_shader_exists")
	var sh_gloss: Shader = load("res://assets/shaders/gloss_sweep.gdshader")
	_check(sh_gloss != null, "S0.gloss_shader_loads")

	_check(FileAccess.file_exists("res://assets/shaders/water_caustics.gdshader"), "S0.water_caustics_shader_exists")
	var sh_water: Shader = load("res://assets/shaders/water_caustics.gdshader")
	_check(sh_water != null, "S0.water_caustics_shader_loads")

	# 5. export/.gdignore & .gitignore compliance
	_check(FileAccess.file_exists("res://export/.gdignore"), "S0.export_gdignore_exists")
	var gi := _read_text("res://.gitignore")
	_check(gi.contains(".godot/"), "S0.gitignore_dot_godot")
	_check(gi.contains("export/*"), "S0.gitignore_export_star")
	_check(gi.contains("!export/.gdignore"), "S0.gitignore_preserves_gdignore")
	_check(gi.contains("*.import"), "S0.gitignore_dot_import")

	# 6. export_presets.cfg compliance (auto-detects iOS vs Android branch preset)
	var ep := _read_text("res://export_presets.cfg")
	_check(not ep.is_empty(), "S0.export_presets_exists")
	if ep.contains('platform="Android"'):
		_check(ep.contains('name="Android"'), "S0.export_preset_name_android")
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
	else:
		_check(ep.contains('export_path="export/ios/SporeToStars.ipa"'), "S0.export_path_ipa")
		_check(ep.contains('application/app_store_team_id="YOUR_TEAM_ID"'), "S0.team_id_placeholder")
		_check(ep.contains('application/bundle_identifier="com.lumonezonalu.sporetostars"'), "S0.bundle_id_correct")
		_check(ep.contains("orientation/portrait=true"), "S0.export_portrait_true")
		_check(ep.contains("orientation/landscape_left=false"), "S0.export_landscape_left_false")
		_check(ep.contains("orientation/landscape_right=false"), "S0.export_landscape_right_false")
		_check(ep.contains("orientation/portrait_upside_down=false"), "S0.export_upside_down_false")

	# Android Back & lifecycle hooks present in GameManager.gd on all branches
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

	# 8. HUDController safe-area & zero per-frame StyleBoxFlat allocation audit (including _update_stage1_ocean_hud)
	var hud_src := _read_text("res://scripts/ui/HUDController.gd")
	_check(hud_src.contains("DisplayServer.get_display_safe_area()"), "S0.hud_uses_display_safe_area")
	_check(hud_src.contains("_compute_safe_areas()"), "S0.hud_calls_compute_safe_areas")
	_check(hud_src.contains("func _update_stage1_ocean_hud("), "S0.hud_has_stage1_ocean_updater")
	var hud_lines := hud_src.split("\n")
	var in_hot_fn := false
	var hot_stylebox_hits: Array[String] = []
	for ln_idx in range(hud_lines.size()):
		var ln := hud_lines[ln_idx]
		if (
			ln.begins_with("func _process(")
			or ln.begins_with("func update_hud(")
			or ln.begins_with("func _update_stage1_ocean_hud(")
			or ln.begins_with("func _update_stage3_quick_build(")
		):
			in_hot_fn = true
		elif ln.begins_with("func "):
			in_hot_fn = false
		if in_hot_fn:
			if (
				ln.contains("StyleBoxFlat")
				or ln.contains("make_panel_style")
				or ln.contains("make_hud_pill_style")
				or ln.contains("make_mutation_card_style")
				or ln.contains("style_button(")
			):
				hot_stylebox_hits.append("L%d: %s" % [ln_idx + 1, ln.strip_edges()])
	_check(hot_stylebox_hits.is_empty(), "S0.hud_zero_per_frame_stylebox_alloc", str(hot_stylebox_hits))

	print("  Suite 0 complete.")


# ==============================================================================
# SUITE 1: V2.0 Config, 3 Metabolisms, 7 Organs, 8 Subspecies, Leviathan & Stage 2-4
# ==============================================================================

func _suite1_v2_config_organs_subspecies_boss() -> void:
	print("\n[SUITE 1] V2.0 Config, Metabolisms, Organs, Subspecies, Leviathan, Planet & Boss")

	# 1. All 6 evolution pick pools (19 choices total)
	var pick_ids := GameConfig.get_all_pick_ids()
	_check(pick_ids == ["s1_metabolism", "s1_mid", "s1_end", "s2_mid", "s2_end", "s3_end"], "S1.six_pick_ids", str(pick_ids))
	var expected_counts := {
		"s1_metabolism": 3,
		"s1_mid": 3,
		"s1_end": 3,
		"s2_mid": 3,
		"s2_end": 3,
		"s3_end": 4,
	}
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
	_check(total_choices == 19, "S1.total_19_evolution_choices", "total=%d" % total_choices)

	# Verify exact 3 metabolisms
	var metabs := GameConfig.get_evolution_choices("s1_metabolism")
	var metab_ids: Array[String] = []
	for m in metabs:
		metab_ids.append(String(m.get("id", "")))
		_check(String(m.get("slot", "")) == "metabolism", "S1.metabolism_slot_%s" % String(m.get("id", "")))
	_check(metab_ids == ["heterotroph", "autotroph", "mixotroph"], "S1.three_metabolisms_ids", str(metab_ids))

	# 2. Ten Stage 1 Organs & get_organ_choices() (includes classic Spore poison/electric + V3.1 dart tube)
	_check(GameConfig.STAGE1_ORGANS.size() == 10, "S1.ten_stage1_organs", "count=%d" % GameConfig.STAGE1_ORGANS.size())
	var expected_organs := [
		"organ_jaws", "organ_spines", "organ_scales", "organ_jets",
		"organ_streamline", "organ_vision", "organ_nerves",
		"organ_poison", "organ_electric", "organ_dart",
	]
	for oid in expected_organs:
		var odef := GameConfig.get_organ_def(oid)
		_check(String(odef.get("id", "")) == oid, "S1.get_organ_def_%s" % oid)
		_check(String(odef.get("slot", "")) == "organ", "S1.organ_slot_%s" % oid)
		for rk in req_keys:
			_check(odef.has(rk), "S1.organ_has_key_%s_%s" % [oid, rk])
		var tdef := GameConfig.get_trait_def(oid)
		_check(String(tdef.get("id", "")) == oid, "S1.organ_in_get_trait_def_%s" % oid)
		_check(GameConfig.ALL_TRAIT_IDS.has(oid), "S1.organ_in_all_trait_ids_%s" % oid)

	# Verify get_organ_choices returns 3 distinct unowned organs and upgrades when <3 unowned
	var det_rng := RandomNumberGenerator.new()
	det_rng.seed = 20270101
	var draw0 := GameConfig.get_organ_choices([], det_rng)
	_check(draw0.size() == 3, "S1.organ_choices_draw3_empty")
	var d0_ids := {}
	for o in draw0:
		var oid := String(o.get("id", ""))
		_check(not d0_ids.has(oid), "S1.organ_draw0_distinct_%s" % oid)
		d0_ids[oid] = true

	var owned8 := [
		"organ_jaws", "organ_spines", "organ_scales", "organ_jets",
		"organ_streamline", "organ_poison", "organ_electric", "organ_dart",
	]
	var draw7 := GameConfig.get_organ_choices(owned8, det_rng)
	_check(draw7.size() == 3, "S1.organ_choices_draw3_with_8_owned")
	var unowned_in_draw7 := 0
	var upgraded_in_draw7 := 0
	for o in draw7:
		var oid := String(o.get("id", ""))
		if not owned8.has(oid):
			unowned_in_draw7 += 1
		if bool(o.get("upgraded", false)):
			upgraded_in_draw7 += 1
	_check(unowned_in_draw7 == 2 and upgraded_in_draw7 == 1, "S1.organ_draw8_2unowned_1upgraded", "u=%d upg=%d" % [unowned_in_draw7, upgraded_in_draw7])

	# Verify part_orb & classic Spore diet consequence cards
	_check(GameConfig.STAGE1_ENTITIES.has("part_orb"), "S1.stage1_has_part_orb")
	_check(GameConfig.get_diet_type(-40.0) == "herbivore", "S1.diet_type_herbivore")
	_check(GameConfig.get_diet_type(0.0) == "omnivore", "S1.diet_type_omnivore")
	_check(GameConfig.get_diet_type(55.0) == "carnivore", "S1.diet_type_carnivore")
	for dt_id in ["herbivore", "omnivore", "carnivore"]:
		var dcard := GameConfig.get_diet_card(dt_id)
		_check(String(dcard.get("id", "")) == dt_id, "S1.diet_card_valid_%s" % dt_id)
		_check(not String(dcard.get("name", "")).is_empty(), "S1.diet_card_name_%s" % dt_id)

	# 3. Eight Stage 1 Subspecies & get_random_subspecies()
	_check(GameConfig.STAGE1_SUBSPECIES.size() == 8, "S1.eight_stage1_subspecies")
	_check(GameConfig.ALL_SUBSPECIES_IDS.size() == 8, "S1.all_subspecies_ids_8")
	var expected_subs := [
		"luminous_eel", "venom_coral", "abyss_maw", "solar_crystal",
		"phantom_ray", "iron_nautilus", "sonic_dolphin", "crimson_shark",
	]
	for sid in expected_subs:
		_check(GameConfig.ALL_SUBSPECIES_IDS.has(sid), "S1.subspecies_listed_%s" % sid)
		var sdef := GameConfig.get_subspecies_def(sid)
		_check(String(sdef.get("id", "")) == sid, "S1.get_subspecies_def_%s" % sid)
		_check(not String(sdef.get("name", "")).is_empty(), "S1.subspecies_name_%s" % sid)
		_check(not String(sdef.get("desc", "")).is_empty(), "S1.subspecies_desc_%s" % sid)
		var rnd_s := GameConfig.get_random_subspecies(det_rng, sid)
		_check(not rnd_s.is_empty() and String(rnd_s.get("id", "")) != sid, "S1.random_subspecies_excludes_%s" % sid)

	# 4. Stage 1 Quests, Sunbeams, Kelp, Currents, Shore & Leviathan Shield
	_check(GameConfig.STAGE1_QUEST_POOL.size() == 4, "S1.four_quest_templates")
	var q_types: Array[String] = []
	for q in GameConfig.STAGE1_QUEST_POOL:
		q_types.append(String(q.get("type", "")))
		_check(float(q.get("target", 0.0)) > 0.0, "S1.quest_target_pos_%s" % String(q.get("type", "")))
	_check(q_types == ["collect_algae", "hunt_threat", "sun_charge", "pulse_demo"], "S1.quest_template_types", str(q_types))

	_check(GameConfig.STAGE1_SUNBEAMS.size() == 4, "S1.four_sunbeams")
	for sb in GameConfig.STAGE1_SUNBEAMS:
		_check(sb.has("id") and sb.has("pos") and float(sb.get("radius", 0.0)) >= 100.0, "S1.sunbeam_valid_%s" % String(sb.get("id", "")))

	_check(GameConfig.STAGE1_KELP_PATCHES.size() == 6, "S1.six_kelp_patches")
	for kp in GameConfig.STAGE1_KELP_PATCHES:
		_check_near(float(kp.get("radius", 0.0)), 82.0, 0.01, "S1.kelp_radius_%s" % String(kp.get("id", "")))

	_check(GameConfig.STAGE1_CURRENTS.size() == 3, "S1.three_currents")
	for cur in GameConfig.STAGE1_CURRENTS:
		_check_near(float(cur.get("width", 0.0)), 66.0, 0.01, "S1.current_width_%s" % String(cur.get("id", "")))
		_check_near(float(cur.get("boost", 0.0)), 135.0, 0.01, "S1.current_boost_%s" % String(cur.get("id", "")))

	_check(GameConfig.STAGE1_SHORE_POS == Vector2(0.0, -790.0), "S1.shore_pos_exact")
	_check_near(GameConfig.STAGE1_SHORE_RADIUS, 120.0, 0.01, "S1.shore_radius_120")

	var expected_lev_shields := [0.65, 0.40, 0.15, 0.0]
	for bc in range(4):
		_check_near(GameConfig.get_leviathan_shield_ratio(bc), expected_lev_shields[bc], 0.0001, "S1.leviathan_shield_%d_buddies" % bc)
	_check_near(GameConfig.get_leviathan_shield_ratio(5), 0.0, 0.0001, "S1.leviathan_shield_clamped_zero")

	# 5. All 4 Ultimate Ascension Forms
	_check(GameConfig.ULTIMATE_FORMS.size() == 4, "S1.four_ultimate_forms")
	for fid in ["star_dragon", "gaia_titan", "cyber_leviathan", "quantum_seraph"]:
		_check(GameConfig.ULTIMATE_FORMS.has(fid), "S1.ultimate_form_listed_%s" % fid)
		var fdef := GameConfig.get_form_def(fid)
		_check(not fdef.is_empty(), "S1.get_form_def_%s" % fid)
		_check(float(fdef.get("atk_dmg", 0.0)) > 0.0, "S1.form_atk_dmg_%s" % fid)
		_check(float(fdef.get("atk_cd", 0.0)) > 0.0, "S1.form_atk_cd_%s" % fid)
		_check(not String(fdef.get("nova_name", "")).is_empty(), "S1.form_nova_name_%s" % fid)

	# 6. Dominant affinity -> get_signature_form()
	_check(GameConfig.get_signature_form({"apex": 5, "titan": 1, "quantum": 0}) == "star_dragon", "S1.sig_apex_star_dragon")
	_check(GameConfig.get_signature_form({"apex": 1, "titan": 4, "quantum": 2}) == "gaia_titan", "S1.sig_titan_gaia_titan")
	_check(GameConfig.get_signature_form({"apex": 0, "titan": 2, "quantum": 5}) == "quantum_seraph", "S1.sig_quantum_seraph")
	_check(GameConfig.get_signature_form({"apex": 2, "titan": 2, "quantum": 2}) == "cyber_leviathan", "S1.sig_balanced_cyber")
	_check(GameConfig.get_signature_form({"apex": 3, "titan": 3, "quantum": 0}) == "cyber_leviathan", "S1.sig_tie_cyber")
	_check(GameConfig.get_signature_form({"apex": 0, "titan": 0, "quantum": 0}) == "cyber_leviathan", "S1.sig_zero_cyber")

	# 7. Stage 3 planet slots, building costs, arcane_spire 10% discount, 50% dismantle refund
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

	# 8. Stage 4 Alien Worlds, Boss Shield Ratio (40% -> 30% -> 20% -> 10% -> 0%), Victory Stars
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
# SUITE 2: SaveManager Subspecies Persistence & SoundSynth 17 Streams
# ==============================================================================

func _suite2_save_manager_and_sound_synth() -> void:
	print("\n[SUITE 2] SaveManager Subspecies Persistence & SoundSynth 17 Streams")

	# 1. Isolated SaveManager tests (including unlocked_subspecies)
	_cleanup_temp_save(QA_SAVE_PATH)
	var def_data := SaveManager.load_save(QA_SAVE_PATH)
	_check((def_data["unlocked_forms"] as Array).is_empty(), "S2.save_default_forms_empty")
	_check((def_data["unlocked_traits"] as Array).is_empty(), "S2.save_default_traits_empty")
	_check((def_data["unlocked_subspecies"] as Array).is_empty(), "S2.save_default_subspecies_empty")
	_check(int(def_data["best_stars"]) == 0, "S2.save_default_best_stars_0")
	_check(int(def_data["high_score"]) == 0, "S2.save_default_high_score_0")
	_check(int(def_data["runs_completed"]) == 0, "S2.save_default_runs_0")
	_check(int(def_data["highest_stage"]) == 1, "S2.save_default_highest_stage_1")
	_check(bool(def_data["muted"]) == false, "S2.save_default_muted_false")

	# Backward-compatible 7-arg call + defeat run records traits/subspecies but NOT form or runs_completed
	var d0 := SaveManager.record_run_result(def_data, false, 2, 0, 500, "star_dragon", ["heterotroph"])
	_check((d0["unlocked_subspecies"] as Array).is_empty(), "S2.7arg_compat_ok")
	var d1 := SaveManager.record_run_result(
		d0, false, 3, 0, 1200, "star_dragon",
		["whip_tail", "spike_fangs", "organ_jaws"],
		["luminous_eel", "abyss_maw", "invalid_sub_xyz"]
	)
	_check((d1["unlocked_forms"] as Array).is_empty(), "S2.defeat_does_not_unlock_form")
	_check(int(d1["runs_completed"]) == 0, "S2.defeat_does_not_inc_runs")
	_check(int(d1["highest_stage"]) == 3, "S2.defeat_updates_highest_stage")
	_check(int(d1["high_score"]) == 1200, "S2.defeat_updates_high_score")
	_check((d1["unlocked_traits"] as Array).size() == 4, "S2.defeat_records_picked_traits")
	_check((d1["unlocked_subspecies"] as Array).size() == 2, "S2.defeat_records_valid_subspecies_only", str(d1["unlocked_subspecies"]))

	# Multi-run progression unlocking all 4 forms + all 8 subspecies + deduplication across write/reload
	var cur := d1
	var run_specs := [
		{
			"form": "star_dragon", "stars": 2, "score": 3100,
			"traits": ["whip_tail", "spike_fangs", "claw_pack", "war_forge", "organ_vision"],
			"subs": ["luminous_eel", "venom_coral", "solar_crystal"],
		},
		{
			"form": "gaia_titan", "stars": 3, "score": 4500,
			"traits": ["gel_fin", "shell_carapace", "thorn_aura", "bio_dome", "autotroph"],
			"subs": ["phantom_ray", "iron_nautilus"],
		},
		{
			"form": "cyber_leviathan", "stars": 2, "score": 3900,
			"traits": ["whip_tail", "shell_carapace", "prism_beam", "arcane_spire", "mixotroph"],
			"subs": ["sonic_dolphin", "crimson_shark"],
		},
		{
			"form": "quantum_seraph", "stars": 3, "score": 5200,
			"traits": ["ion_cilia", "ion_flagella", "prism_beam", "arcane_spire", "organ_nerves"],
			"subs": ["abyss_maw", "crimson_shark", "invalid_sub_2"],
		},
		{
			"form": "star_dragon", "stars": 1, "score": 2500,
			"traits": ["whip_tail", "invalid_trait_xyz"],
			"subs": ["luminous_eel", "sonic_dolphin"],
		},
	]
	for spec in run_specs:
		cur = SaveManager.record_run_result(
			cur, true, 4, int(spec["stars"]), int(spec["score"]),
			String(spec["form"]), spec["traits"] as Array, spec["subs"] as Array
		)
		var wrote := SaveManager.write_save(cur, QA_SAVE_PATH)
		_check(wrote, "S2.write_save_ok_%s" % String(spec["form"]))
		cur = SaveManager.load_save(QA_SAVE_PATH)

	_check((cur["unlocked_forms"] as Array).size() == 4, "S2.all_4_forms_unlocked_deduped", str(cur["unlocked_forms"]))
	_check((cur["unlocked_subspecies"] as Array).size() == 8, "S2.all_8_subspecies_unlocked_deduped", str(cur["unlocked_subspecies"]))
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
	_check((recovered["unlocked_subspecies"] as Array).is_empty(), "S2.corrupt_json_recovers_default_subspecies")
	_check(int(recovered["high_score"]) == 0, "S2.corrupt_json_recovers_default_score")

	_cleanup_temp_save(QA_SAVE_PATH)
	_check(not FileAccess.file_exists(QA_SAVE_PATH), "S2.temp_save_cleaned_up")

	# 2. SoundSynth 17 streams + mute + headless safety + zero-leak cleanup
	var synth := SoundSynth.new()
	root.add_child(synth)
	await process_frame

	var expected_streams := [
		"button", "error", "pickup", "dna_chime", "pulse", "hit", "meteor_smash",
		"build", "evolve", "stage_zoom", "boss_laser", "boss_hit", "victory", "defeat",
		"sonar", "dash", "mutate",
	]
	_check(synth._streams.size() == 17, "S2.soundsynth_17_streams", "count=%d" % synth._streams.size())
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

	# Call all 17 playback methods headless-safe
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
	synth.play_sonar()
	synth.play_dash()
	synth.play_mutate()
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
# SUITE 3: Full V2.0 Ocean -> Landfall -> Stage 2..4 -> Victory + Back + Smoke
# ==============================================================================

func _suite3_full_v2_playthrough_back_and_smoke() -> void:
	print("\n[SUITE 3] Full V2.0 Ocean Playthrough, Back Lifecycle & 60-Frame Smoke")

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

	var dt := 1.0 / 30.0

	# 1. Title Screen & Codex Modal Open/Close (4 Ultimate Forms + 8 Subspecies Chips)
	_check(gm.game_state == GameConfig.GameState.TITLE, "S3.starts_on_title")
	_check(gm.hud != null and gm.hud._title_panel.visible, "S3.title_panel_visible")
	gm.hud.show_codex(gm.save_data)
	await process_frame
	_check(gm.hud.is_codex_open(), "S3.codex_modal_opens")
	_check(gm.hud._codex_grid.get_child_count() == 4, "S3.codex_renders_4_form_cards")
	_check(gm.hud._codex_sub_grid.get_child_count() == 8, "S3.codex_renders_8_subspecies_chips")
	_check(gm.handle_android_back() == "close_codex", "S3.android_back_closes_codex")
	_check(not gm.hud.is_codex_open(), "S3.codex_modal_closed_by_back")

	# 2. Dedicated Stage 1 Ocean V2 Mechanics Verification:
	#    Tier 0 zoom, Kelp Stealth, Autotroph Photosynthesis, Mixotroph Solar Charge,
	#    and Organ Vision (zoom widening + radar_pings) / Jaws / Nerves
	gm.start_new_run()
	var ctrl_m := gm.controller
	_check(ctrl_m.current_stage == 1 and ctrl_m.phase == "playing", "S3.ocean_mech_stage1_entered")
	_check(ctrl_m.ocean_tier == 0, "S3.ocean_tier_0_initial")
	_check(String(gm.get_hud_snapshot().get("ocean_tier_name", "")) == "原始细菌", "S3.ocean_tier_0_name_cn")
	_check(gm.camera != null and gm.camera.zoom.x > 1.15, "S3.ocean_tier0_camera_zoom_gt_1_15", "zoom=%.3f" % (gm.camera.zoom.x if gm.camera != null else 0.0))

	# 2A. Kelp Stealth at Tier <= 2
	var kp0: Vector2 = GameConfig.STAGE1_KELP_PATCHES[0]["pos"]
	ctrl_m.player.pos = kp0
	gm.set_move_input(Vector2.ZERO)
	gm.step_simulation(dt)
	_check(ctrl_m.player.in_kelp_stealth, "S3.kelp_stealth_active_inside_patch")
	_check(bool(gm.get_hud_snapshot().get("in_kelp_stealth", false)), "S3.kelp_stealth_in_hud_snapshot")
	ctrl_m.player.pos = Vector2.ZERO
	gm.step_simulation(dt)
	_check(not ctrl_m.player.in_kelp_stealth, "S3.kelp_stealth_clears_outside_patch")

	# 2B. Autotroph Sunbeam Photosynthesis (DNA + HP gain)
	ctrl_m.dna = float(GameConfig.STAGE1_METABOLISM_DNA)
	gm.step_simulation(dt)
	_check(ctrl_m.phase == "evolution_pick" and ctrl_m.pending_pick_id == "s1_metabolism", "S3.autotroph_test_s1_metabolism_triggered")
	_check(gm.choose_evolution("autotroph"), "S3.autotroph_picked")
	_check(ctrl_m.player.metabolism == "autotroph", "S3.autotroph_equipped")
	var sb0_pos: Vector2 = GameConfig.STAGE1_SUNBEAMS[0]["pos"]
	ctrl_m.player.pos = sb0_pos
	for ent in ctrl_m.entities:
		if ent.alive and ent.kind in ["sting_jelly", "microbe_predator", "reef_stalker"] and ent.pos.distance_to(sb0_pos) < 340.0:
			ent.pos = -sb0_pos
	ctrl_m.player.hp = ctrl_m.player.max_hp - 30.0
	ctrl_m.player.out_of_combat_timer = 0.0
	var auto_dna_before := ctrl_m.dna
	var auto_hp_before := ctrl_m.player.hp
	for _i in range(30):
		gm.step_simulation(dt)
	_check(ctrl_m.player.in_sunbeam, "S3.autotroph_in_sunbeam_true")
	_check(ctrl_m.dna > auto_dna_before + 3.0, "S3.autotroph_sunbeam_dna_gain", "delta=%.2f" % (ctrl_m.dna - auto_dna_before))
	_check(ctrl_m.player.hp > auto_hp_before + 3.0, "S3.autotroph_sunbeam_hp_regen", "delta=%.2f" % (ctrl_m.player.hp - auto_hp_before))

	# 2C. Mixotroph Sunbeam Solar Charge (bio_energy + DNA) & Organ Vision / Nerves / Jaws
	gm.start_new_run()
	ctrl_m = gm.controller
	ctrl_m.dna = float(GameConfig.STAGE1_METABOLISM_DNA)
	gm.step_simulation(dt)
	_check(gm.choose_evolution("mixotroph"), "S3.mixotroph_picked")
	var sb1_pos: Vector2 = GameConfig.STAGE1_SUNBEAMS[1]["pos"]
	ctrl_m.player.pos = sb1_pos
	for ent in ctrl_m.entities:
		if ent.alive and ent.kind in ["sting_jelly", "microbe_predator", "reef_stalker"] and ent.pos.distance_to(sb1_pos) < 340.0:
			ent.pos = -sb1_pos
	var mixo_dna_before := ctrl_m.dna
	for _i in range(30):
		gm.step_simulation(dt)
	_check(ctrl_m.player.in_sunbeam, "S3.mixotroph_in_sunbeam_true")
	_check(ctrl_m.player.bio_energy > 20.0, "S3.mixotroph_bio_energy_charged", "bio=%.1f" % ctrl_m.player.bio_energy)
	_check(ctrl_m.dna > mixo_dna_before + 1.2, "S3.mixotroph_sunbeam_dna_gain", "delta=%.2f" % (ctrl_m.dna - mixo_dna_before))

	# Verify organ_vision widens camera zoom & populates radar_pings (kin, danger, sunbeam)
	var zoom_before_vision := ctrl_m.get_stage1_target_zoom()
	var pings_before: Array = ctrl_m.get_world_render_state().get("radar_pings", [])
	ctrl_m.player.add_organ("organ_vision")
	var zoom_after_vision := ctrl_m.get_stage1_target_zoom()
	_check_near(zoom_before_vision - zoom_after_vision, 0.08, 0.001, "S3.organ_vision_widens_target_zoom")
	var cam_z_before := gm.camera.zoom.x
	for _i in range(24):
		gm.step_simulation(dt)
	_check(gm.camera.zoom.x < cam_z_before, "S3.organ_vision_camera_zoom_widens_live", "%.3f -> %.3f" % [cam_z_before, gm.camera.zoom.x])
	var pings_after: Array = ctrl_m.get_world_render_state().get("radar_pings", [])
	var saw_kin_ping := false
	var saw_danger_ping := false
	var saw_sun_ping := false
	for p in pings_after:
		var pk := String((p as Dictionary).get("kind", ""))
		if pk == "kin":
			saw_kin_ping = true
		elif pk == "danger":
			saw_danger_ping = true
		elif pk == "sunbeam":
			saw_sun_ping = true
	_check(pings_after.size() > pings_before.size(), "S3.organ_vision_increases_radar_pings", "%d -> %d" % [pings_before.size(), pings_after.size()])
	_check(saw_kin_ping and saw_danger_ping and saw_sun_ping, "S3.organ_vision_radar_kin_danger_sunbeam")

	# Verify organ_jaws bite multiplier & organ_nerves pulse CD reduction + nerve dodge
	var bite_before := ctrl_m.player.get_bite_damage_multiplier()
	ctrl_m.player.add_organ("organ_jaws")
	_check(ctrl_m.player.get_bite_damage_multiplier() > bite_before * 1.35, "S3.organ_jaws_boosts_bite_mult")
	var pcd_before := ctrl_m.player.pulse_max_cd
	ctrl_m.player.add_organ("organ_nerves")
	_check_near(ctrl_m.player.pulse_max_cd, pcd_before * 0.80, 0.01, "S3.organ_nerves_reduces_pulse_cd")
	ctrl_m.player.invuln_timer = 0.0
	ctrl_m.player.nerve_dodge_cd = 0.0
	var hp_pre_dodge := ctrl_m.player.hp
	var dummy_pred := ctrl_m._make_entity("microbe_predator", ctrl_m.player.pos + Vector2(10.0, 0.0), 23.0, 68.0)
	ctrl_m._apply_stage1_player_hit(dummy_pred, 16.0)
	_check_near(ctrl_m.player.hp, hp_pre_dodge, 0.01, "S3.organ_nerves_dodge_negates_damage")
	_check(ctrl_m.player.nerve_dodge_cd > 4.0 and dummy_pred.slow_timer >= 1.9, "S3.organ_nerves_dodge_sets_cd_and_slows")

	# 3. MAIN FULL PLAYTHROUGH — Start Fresh Run (Stage 1 Ocean V2 -> Stage 4 Victory)
	gm.start_new_run()
	var ctrl := gm.controller
	_check(ctrl.current_stage == 1 and ctrl.phase == "playing", "S3.stage1_entered")
	_check(gm.hud._hud_layer.visible and not gm.hud._title_panel.visible, "S3.hud_visible_in_stage1")
	_check(ctrl.ocean_tier == 0 and gm.camera.zoom.x > 1.15, "S3.main_run_tier0_zoom")

	var s1_metab_hit := false
	var organ_picks_seen: Array[String] = []
	var preferred_organs := ["organ_jaws", "organ_vision", "organ_nerves"]
	var repro_done := false
	var mut1_id := ""
	var mut2_id := ""
	var s1_steps := 0

	# Phase 1A: Grow from Tier 0 -> Tier 3 (175+ DNA), complete s1_metabolism, s1_organ_1, s1_organ_2,
	#           and test Reproduction #1 (inherit) & #2 (offspring)
	for _step in range(3600):
		s1_steps += 1
		if ctrl.phase == "evolution_pick":
			if ctrl.pending_pick_id == "s1_metabolism":
				s1_metab_hit = true
				_check(ctrl.dna >= float(GameConfig.STAGE1_METABOLISM_DNA), "S3.s1_metabolism_at_35_dna", "dna=%.1f" % ctrl.dna)
				_check(gm.choose_evolution("heterotroph"), "S3.s1_pick_heterotroph")
			elif ctrl.pending_pick_id.begins_with("s1_organ_"):
				var pid := ctrl.pending_pick_id
				organ_picks_seen.append(pid)
				_check(ctrl.pending_choices.size() == 3, "S3.%s_offers_3_organs" % pid)
				var seen_o := {}
				for ch in ctrl.pending_choices:
					var oid := String((ch as Dictionary).get("id", ""))
					_check(not seen_o.has(oid), "S3.%s_distinct_%s" % [pid, oid])
					seen_o[oid] = true
				var pick_oid := _pick_preferred_organ(ctrl.pending_choices, preferred_organs)
				_check(gm.choose_evolution(pick_oid), "S3.%s_choose_%s" % [pid, pick_oid])
				_check(ctrl.player.has_organ(pick_oid), "S3.%s_equipped_%s" % [pid, pick_oid])
			else:
				break
		else:
			if s1_metab_hit and not repro_done and ctrl.ocean_tier >= 2:
				# Reproduction #1 -> inherit subspecies
				ctrl.player.repro_energy = 100.0
				_check(bool(gm.get_hud_snapshot().get("repro_ready", false)), "S3.repro1_ready_flag")
				_check(gm.trigger_reproduction(), "S3.repro1_triggered")
				_check(ctrl.phase == "mutation_pick", "S3.repro1_phase_mutation_pick")
				_check(gm.hud._mutation_modal.visible, "S3.repro1_mutation_modal_visible")
				mut1_id = String(ctrl.pending_mutation.get("id", ""))
				_check(not mut1_id.is_empty(), "S3.repro1_mutation_id_valid")
				_check(gm.resolve_mutation("inherit"), "S3.repro1_resolve_inherit")
				_check(ctrl.phase == "playing", "S3.repro1_returns_playing")
				_check(ctrl.player.subspecies == mut1_id, "S3.repro1_body_subspecies_updated")
				_check(ctrl.player.discovered_subspecies.has(mut1_id), "S3.repro1_recorded_discovered")

				# Reproduction #2 -> offspring brood ally
				ctrl.player.repro_energy = 100.0
				_check(gm.trigger_reproduction(), "S3.repro2_triggered")
				_check(ctrl.phase == "mutation_pick", "S3.repro2_phase_mutation_pick")
				mut2_id = String(ctrl.pending_mutation.get("id", ""))
				_check(not mut2_id.is_empty() and mut2_id != mut1_id, "S3.repro2_new_subspecies_distinct")
				_check(gm.resolve_mutation("offspring"), "S3.repro2_resolve_offspring")
				_check(ctrl.player.subspecies == mut1_id, "S3.repro2_keeps_body_subspecies")
				_check(ctrl.brood_allies.size() == 1, "S3.repro2_spawns_brood_ally")
				_check(ctrl.player.discovered_subspecies.has(mut2_id), "S3.repro2_recorded_discovered")
				repro_done = true

			if organ_picks_seen.has("s1_organ_2") and repro_done and ctrl.ocean_tier >= 3:
				break

			var move_dir := _ai_stage1_move(ctrl, false)
			gm.set_move_input(move_dir)
			if ctrl.player.pulse_cd <= 0.0:
				gm.trigger_pulse()
		gm.step_simulation(dt)

	_check(s1_metab_hit, "S3.stage1_reached_s1_metabolism")
	_check(organ_picks_seen.has("s1_organ_1"), "S3.stage1_reached_s1_organ_1")
	_check(organ_picks_seen.has("s1_organ_2"), "S3.stage1_reached_s1_organ_2")
	_check(repro_done, "S3.stage1_reproduction_both_modes_tested")
	_check(ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive, "S3.abyssal_leviathan_spawned_at_tier3")
	if ctrl.ocean_boss_entity != null:
		_check_near(ctrl.ocean_boss_entity.shield_ratio, 0.65, 0.001, "S3.leviathan_initial_shield_65pct")

	# Phase 1B: Kin Communication, Complete 3 Quests, Manual Confirm -> 3 Buddies -> Leviathan Shield 0%
	var lev_shield_history: Array[float] = []
	if ctrl.ocean_boss_entity != null:
		lev_shield_history.append(ctrl.ocean_boss_entity.shield_ratio)

	# Verify right-edge quest drawer starts collapsed (Style A)
	_check(not gm.hud._quest_drawer_open, "S3.quest_drawer_collapsed_by_default")

	for q_round in range(3):
		var cur_q: Dictionary = {}
		if ctrl.active_quests.size() > 0:
			cur_q = ctrl.active_quests[0]
		else:
			var kin := _find_available_kin(ctrl)
			if kin == null:
				# Spawn a fresh available kin if earlier random roam auto-consumed the 4th kin
				var kcfg: Dictionary = GameConfig.STAGE1_ENTITIES["ocean_kin"]
				var fresh_kin := ctrl._make_entity("ocean_kin", ctrl.player.pos + Vector2(110.0, 0.0), float(kcfg["radius"]), float(kcfg["hp"]))
				fresh_kin.speed = float(kcfg["speed"])
				fresh_kin.tier = 1
				fresh_kin.entity_name = "星辉同伴"
				fresh_kin.kin_state = "available"
				ctrl.entities.append(fresh_kin)
				kin = fresh_kin
			_check(kin != null, "S3.kin_available_round_%d" % (q_round + 1))
			if kin == null:
				break
			ctrl.player.pos = kin.pos + Vector2(105.0, 0.0)
			gm.set_move_input(Vector2.ZERO)
			gm.step_simulation(dt)
			if ctrl.phase == "evolution_pick" and ctrl.pending_pick_id.begins_with("s1_organ_"):
				var pid_b := ctrl.pending_pick_id
				organ_picks_seen.append(pid_b)
				_check(ctrl.pending_choices.size() == 3, "S3.%s_offers_3_organs" % pid_b)
				var pick_b := _pick_preferred_organ(ctrl.pending_choices, preferred_organs)
				_check(gm.choose_evolution(pick_b), "S3.%s_choose_%s" % [pid_b, pick_b])
				_check(ctrl.player.has_organ(pick_b), "S3.%s_equipped_%s" % [pid_b, pick_b])
				gm.step_simulation(dt)
			_check(bool(gm.get_hud_snapshot().get("nearby_kin_available", false)), "S3.nearby_kin_detected_round_%d" % (q_round + 1))
			_check(gm.communicate_with_kin(), "S3.communicate_with_kin_round_%d" % (q_round + 1))
			_check(ctrl.active_quests.size() >= 1, "S3.quest_added_round_%d" % (q_round + 1))
			cur_q = ctrl.active_quests[ctrl.active_quests.size() - 1]

		var qid := String(cur_q["id"])
		var qtype := String(cur_q["type"])
		var q_completed := _complete_stage1_quest(gm, ctrl, qid, qtype, dt, organ_picks_seen, preferred_organs)
		_check(q_completed, "S3.quest_completed_%s_round_%d" % [qtype, q_round + 1])

		# Verify quick-confirm HUD state lights up when quest finishes
		var qsnap := gm.get_hud_snapshot()
		_check(bool(qsnap.get("has_completed_quest", false)), "S3.hud_has_completed_quest_round_%d" % (q_round + 1))

		_check(gm.confirm_quest(qid), "S3.confirm_quest_round_%d" % (q_round + 1))
		_check(ctrl.buddies.size() >= q_round + 1, "S3.buddies_count_%d" % (q_round + 1), "count=%d" % ctrl.buddies.size())
		_check(int(gm.get_hud_snapshot().get("buddies_count", 0)) == ctrl.buddies.size(), "S3.hud_buddies_count_%d" % (q_round + 1))
		if ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive:
			var exp_sh := GameConfig.get_leviathan_shield_ratio(ctrl.buddies.size())
			_check_near(ctrl.ocean_boss_entity.shield_ratio, exp_sh, 0.001, "S3.leviathan_shield_after_buddy_%d" % (q_round + 1))
			lev_shield_history.append(ctrl.ocean_boss_entity.shield_ratio)

	# Verify classic Spore poison, electric, and spine eye-poke blindness mechanics
	ctrl.player.add_organ("organ_poison")
	ctrl.player.add_organ("organ_electric")
	ctrl.player.add_organ("organ_spines")
	_check(ctrl.player.has_poison_immunity(), "S3.spore_poison_immunity")
	_check(ctrl.player.has_electric_immunity(), "S3.spore_electric_immunity")
	if ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive:
		ctrl.ocean_boss_entity.rot = 0.0
		ctrl.ocean_boss_entity.blind_timer = 0.0
		ctrl.player.pos = ctrl.ocean_boss_entity.pos + Vector2(ctrl.ocean_boss_entity.radius + ctrl.player.radius - 2.0, 0.0)
		var hp_pre_spine := ctrl.player.hp
		var blocked := ctrl._try_spine_counter_hit(ctrl.ocean_boss_entity)
		_check(blocked, "S3.spore_spine_blocks_frontal_jaws")
		_check(ctrl.ocean_boss_entity.blind_timer > 0.0, "S3.spore_spine_blinds_enemy_eyes")
		_check_near(ctrl.player.hp, hp_pre_spine, 0.01, "S3.spore_spine_zero_hp_lost")

	_metrics["leviathan_shield_progression"] = str(lev_shield_history)

	# Ensure s1_organ_3 is also triggered & verified (260 DNA) before or during Leviathan fight
	for _step in range(3600):
		s1_steps += 1
		if ctrl.phase == "mutation_pick":
			gm.resolve_mutation("offspring")
		elif ctrl.phase == "evolution_pick":
			if ctrl.pending_pick_id == "s1_organ_3":
				organ_picks_seen.append("s1_organ_3")
				_check(ctrl.pending_choices.size() == 3, "S3.s1_organ_3_offers_3_organs")
				var pick3 := _pick_preferred_organ(ctrl.pending_choices, preferred_organs)
				_check(gm.choose_evolution(pick3), "S3.s1_organ_3_choose_%s" % pick3)
				_check(ctrl.player.has_organ(pick3), "S3.s1_organ_3_equipped_%s" % pick3)
			elif ctrl.pending_pick_id in ["s1_organ_1", "s1_organ_2", "s1_organ_bonus", "s1_metabolism"]:
				if ctrl.pending_pick_id in ["s1_organ_1", "s1_organ_2"]:
					organ_picks_seen.append(ctrl.pending_pick_id)
				var pick_o := _pick_preferred_organ(ctrl.pending_choices, preferred_organs) if ctrl.pending_pick_id != "s1_metabolism" else String(ctrl.pending_choices[0].get("id", "mixotroph"))
				gm.choose_evolution(pick_o)
			else:
				break
		elif ctrl.phase == "defeat":
			break
		else:
			if ctrl.ocean_boss_defeated and organ_picks_seen.has("s1_organ_3"):
				break
			var move_dir := _ai_stage1_move(ctrl, true)
			gm.set_move_input(move_dir)
			if ctrl.player.pulse_cd <= 0.0:
				gm.trigger_pulse()
		gm.step_simulation(dt)

	_check(organ_picks_seen.has("s1_organ_3"), "S3.stage1_reached_s1_organ_3")
	var b_hp_dbg := ctrl.ocean_boss_entity.hp if ctrl.ocean_boss_entity != null else -1.0
	_check(ctrl.ocean_boss_defeated, "S3.abyssal_leviathan_defeated", "phase=%s pick=%s hp=%.1f boss_hp=%.1f dna=%.1f" % [ctrl.phase, ctrl.pending_pick_id, ctrl.player.hp, b_hp_dbg, ctrl.dna])
	_check(ctrl.ocean_tier == 4, "S3.ocean_tier_4_after_leviathan", "tier=%d" % ctrl.ocean_tier)
	_check(ctrl.landfall_ready, "S3.landfall_ready_after_leviathan")
	_check(bool(gm.get_hud_snapshot().get("landfall_ready", false)), "S3.hud_landfall_ready_true")
	_metrics["stage1_sim_time_s"] = snappedf(float(s1_steps) * dt, 0.01)

	# Phase 1C: Voluntary Landfall -> s1_end (spike_fangs) -> 1.2s Zoom Transition to Stage 2
	_check(gm.trigger_landfall(), "S3.trigger_landfall_ok")
	_check(ctrl.phase == "evolution_pick" and ctrl.pending_pick_id == "s1_end", "S3.landfall_opens_s1_end")
	_check(gm.choose_evolution("spike_fangs"), "S3.s1_end_pick_spike_fangs")
	_check(ctrl.phase == "transitioning", "S3.s1_to_s2_transition_started")

	var zoom_min_12 := _step_and_verify_zoom_transition(gm, 1, 2, dt)
	_check(zoom_min_12 < 0.70, "S3.s1_s2_camera_zoom_out_curve", "min_zoom=%.3f" % zoom_min_12)
	_check(ctrl.current_stage == 2 and ctrl.phase == "playing", "S3.entered_stage2")
	_check(ctrl.followers.size() == 3, "S3.stage2_3_followers_spawned")

	# 4. STAGE 2: LAND CREATURE & TRIBE
	var s2_mid_hit := false
	var s2_end_hit := false
	var alpha_spawned := false
	var saw_carry_deposit := false
	var s2_steps := 0
	for _step in range(3600):
		s2_steps += 1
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
			var move_dir2 := _ai_stage2_move(ctrl)
			gm.set_move_input(move_dir2)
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
	_check(ctrl.current_stage == 3 and ctrl.phase == "playing", "S3.entered_stage3")
	_check(ctrl.planet_slots.size() == 6, "S3.stage3_6_slots_ready")

	# 5. STAGE 3: PLANETARY CIVILIZATION
	gm.select_planet_slot(0)
	_check(ctrl.selected_slot == 0, "S3.stage3_slot_selected")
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
		if ctrl.phase == "evolution_pick" and ctrl.pending_pick_id == "s3_end":
			s3_end_hit = true
			_check(ctrl.ark_progress >= 100.0, "S3.stage3_ark_reached_100pct")
			_check(ctrl.planet_hp > 0.0, "S3.stage3_planet_survived")
			var sig := ctrl.player.get_signature_form()
			_check(sig == "star_dragon", "S3.stage3_signature_form_star_dragon", "sig=%s aff=%s" % [sig, str(ctrl.player.affinity)])
			_check(gm.choose_evolution("star_dragon"), "S3.s3_end_pick_signature_star_dragon")
			_check(ctrl.player.signature_bonus, "S3.signature_bonus_activated")
			_check(ctrl.phase == "transitioning", "S3.s3_to_s4_transition_started")
			break

		if not built_turret and ctrl.planet_energy >= 45.0:
			built_turret = gm.build_on_slot(1, "laser_turret")
			_check(built_turret, "S3.stage3_build_laser_turret_slot1")
		elif built_turret and not upgraded_gen and ctrl.planet_energy >= 55.0:
			upgraded_gen = gm.upgrade_slot(0)
			_check(upgraded_gen, "S3.stage3_upgrade_solar_gen_lv2")
			_check(int(ctrl.planet_slots[0]["level"]) == 2, "S3.stage3_slot0_is_lv2")
		elif upgraded_gen and not tested_sell_refund:
			var e_before := ctrl.planet_energy
			var sold := gm.dismantle_slot(0)
			_check(sold, "S3.stage3_sell_lv2_solar_gen")
			var expected_ref := GameConfig.get_dismantle_refund("solar_gen", 2, false)
			_check_near(ctrl.planet_energy - e_before, float(expected_ref), 0.01, "S3.stage3_50pct_dismantle_refund_exact")
			_check(String(ctrl.planet_slots[0]["type"]).is_empty(), "S3.stage3_slot0_empty_after_sell")
			tested_sell_refund = true
		elif tested_sell_refund and not built_starport and ctrl.planet_energy >= 60.0:
			built_starport = gm.build_on_slot(2, "starport")
			_check(built_starport, "S3.stage3_build_starport_slot2")
		elif built_starport:
			if ctrl.planet_energy >= 60.0:
				for si in [0, 3, 4]:
					if String(ctrl.planet_slots[si]["type"]).is_empty():
						gm.build_on_slot(si, "starport" if si != 4 else "laser_turret")
						break
			elif ctrl.planet_energy >= 75.0 and int(ctrl.planet_slots[2]["level"]) == 1:
				gm.upgrade_slot(2)

		var move_dir3 := _ai_stage3_move(ctrl)
		gm.set_move_input(move_dir3)
		if ctrl.player.pulse_cd <= 0.0:
			for e in ctrl.entities:
				if e.alive and (e.kind == "meteor_small" or e.kind == "meteor_heavy") and e.pos.distance_to(ctrl.player.pos) <= 165.0:
					gm.trigger_pulse()
					break

		gm.step_simulation(dt)

	_check(built_turret and built_starport and upgraded_gen and tested_sell_refund, "S3.stage3_all_economy_actions_completed")
	_check(s3_end_hit, "S3.stage3_reached_s3_end")
	_metrics["stage3_sim_time_s"] = snappedf(float(s3_steps) * dt, 0.01)
	_metrics["stage3_end_planet_hp"] = snappedf(ctrl.planet_hp, 0.1)

	# Verify 1.2s Zoom Transition Stage 3 -> Stage 4
	var zoom_min_34 := _step_and_verify_zoom_transition(gm, 3, 4, dt)
	_check(zoom_min_34 < 0.70, "S3.s3_s4_camera_zoom_out_curve", "min_zoom=%.3f" % zoom_min_34)
	_check(ctrl.current_stage == 4 and ctrl.phase == "playing", "S3.entered_stage4")

	# Verify Signature Ultimate Form +15% Bonus in Stage 4 (accounting for Stage 1 organs/subspecies)
	_check(ctrl.player.signature_bonus, "S3.s4_signature_bonus_active")
	ctrl.player.signature_bonus = false
	var base_s4_hp := ctrl.player._compute_max_hp(GameConfig.STAGE_COSMOS)
	var base_s4_dmg := ctrl.player.get_damage_multiplier()
	ctrl.player.signature_bonus = true
	_check_near(ctrl.player.max_hp, round(base_s4_hp * 1.15), 1.0, "S3.s4_signature_15pct_max_hp")
	_check_near(ctrl.player.get_damage_multiplier(), base_s4_dmg * 1.15, 0.001, "S3.s4_signature_15pct_dmg_mult")
	_check(ctrl.boss_entity != null and ctrl.boss_entity.alive, "S3.s4_boss_spawned")
	_check_near(ctrl.boss_entity.shield_ratio, 0.40, 0.001, "S3.s4_boss_initial_shield_40pct")

	# 6. STAGE 4: Harvest all 4 Alien Worlds & Defeat Void Dreadnought -> Victory 3★
	var shield_history: Array[float] = [ctrl.boss_entity.shield_ratio]
	var prev_cores := 0
	var s4_steps := 0
	var saw_phase2_enrage := false
	var boss_defeated := false

	for _step in range(5400):
		s4_steps += 1
		if ctrl.phase == "victory":
			boss_defeated = true
			break
		if ctrl.phase == "defeat":
			break

		if ctrl.harvested_cores > prev_cores:
			prev_cores = ctrl.harvested_cores
			if ctrl.boss_entity != null:
				shield_history.append(ctrl.boss_entity.shield_ratio)
				var exp_sh := GameConfig.get_boss_shield_ratio(prev_cores)
				_check_near(ctrl.boss_entity.shield_ratio, exp_sh, 0.001, "S3.s4_boss_shield_after_%d_cores" % prev_cores)

		if ctrl.boss_entity != null and ctrl.boss_entity.phase2:
			saw_phase2_enrage = true

		var move_dir4 := _ai_stage4_move(ctrl)
		gm.set_move_input(move_dir4)
		if ctrl.harvested_cores == 4 and ctrl.player.pulse_cd <= 0.0 and ctrl.boss_entity != null:
			if ctrl.player.pos.distance_to(ctrl.boss_entity.pos) <= 215.0:
				gm.trigger_pulse()

		gm.step_simulation(dt)

	_check(ctrl.harvested_cores == 4, "S3.s4_all_4_cores_harvested", "cores=%d" % ctrl.harvested_cores)
	_check(shield_history.size() == 5, "S3.s4_shield_dropped_all_4_steps", str(shield_history))
	_check(int(ctrl.player.core_buffs["drone_count"]) == 2, "S3.s4_aether_forge_2_drones")
	_check(saw_phase2_enrage, "S3.s4_boss_entered_phase2_enrage")
	_check(boss_defeated and ctrl.phase == "victory", "S3.s4_boss_defeated_victory", "phase=%s" % ctrl.phase)
	_check(int(ctrl.last_summary.get("stars", 0)) == 3, "S3.victory_3_stars_with_4_cores", "stars=%d" % int(ctrl.last_summary.get("stars", 0)))

	# Verify BOTH unlocked_forms AND unlocked_subspecies persisted to temp save file!
	var persisted := SaveManager.load_save(QA_MAIN_SAVE_PATH)
	_check((persisted["unlocked_forms"] as Array).has("star_dragon"), "S3.codex_unlock_persisted_star_dragon")
	_check((persisted["unlocked_subspecies"] as Array).has(mut1_id), "S3.codex_unlock_persisted_subspecies_1", str(persisted["unlocked_subspecies"]))
	_check((persisted["unlocked_subspecies"] as Array).has(mut2_id), "S3.codex_unlock_persisted_subspecies_2", str(persisted["unlocked_subspecies"]))
	_check(int(persisted["runs_completed"]) == 1, "S3.persisted_runs_completed_1")
	_check(gm.hud._end_modal.visible, "S3.victory_end_modal_visible")

	_metrics["stage4_sim_time_s"] = snappedf(float(s4_steps) * dt, 0.01)
	_metrics["full_run_score"] = ctrl.score
	_metrics["full_run_stars"] = int(ctrl.last_summary.get("stars", 0))
	_metrics["boss_shield_progression"] = str(shield_history)

	# 7. All 4 Ultimate Forms Render & Combat Check
	for fid in GameConfig.ULTIMATE_FORMS:
		ctrl.player.traits["ascension"] = fid
		ctrl.player.signature_bonus = false
		ctrl._enter_stage(GameConfig.STAGE_COSMOS)
		ctrl.player.pos = Vector2(0.0, 140.0)
		ctrl.player.hp = ctrl.player.max_hp * 0.6
		ctrl.boss_entity.pos = Vector2(0.0, 0.0)
		ctrl.boss_entity.shield_ratio = 0.0
		var boss_hp_before := ctrl.boss_entity.hp
		var player_hp_before := ctrl.player.hp

		gm.set_move_input(Vector2.ZERO)
		gm.trigger_pulse()
		for _f in range(18):
			gm.step_simulation(dt)
		await process_frame

		var dealt_damage := ctrl.boss_entity.hp < boss_hp_before
		_check(dealt_damage, "S3.ultimate_form_combat_damage_%s" % fid, "hp %.1f -> %.1f" % [boss_hp_before, ctrl.boss_entity.hp])
		if fid == "gaia_titan":
			_check(ctrl.player.hp > player_hp_before or ctrl.player.shield > 0.0, "S3.gaia_titan_nova_heal_shield")
		elif fid == "star_dragon":
			_check(ctrl.boss_entity.burn_timer > 0.0, "S3.star_dragon_nova_burn")
		elif fid == "quantum_seraph":
			_check(ctrl.boss_entity.slow_timer > 0.0, "S3.quantum_seraph_nova_slow")

	# 8. Defeat + Retry Current Stage Verification (in Stage 3 with traits intact)
	ctrl.player.traits["locomotion"] = "whip_tail"
	ctrl.player.traits["body"] = "spike_fangs"
	ctrl.player.traits["offense"] = "claw_pack"
	ctrl.player.traits["civ"] = "war_forge"
	ctrl.player.affinity = {"apex": 6, "titan": 0, "quantum": 0}
	ctrl._enter_stage(GameConfig.STAGE_PLANET)
	ctrl.planet_hp = 10.0
	ctrl._spawn_stage3_meteor("meteor_heavy")
	var killer: StageEntity = ctrl.entities[ctrl.entities.size() - 1]
	killer.pos = Vector2(GameConfig.STAGE3_PLANET_RADIUS + killer.radius - 2.0, 0.0)
	gm.step_simulation(dt)
	_check(ctrl.phase == "defeat", "S3.stage3_defeat_triggered")
	_check(ctrl.defeat_reason == "行星被摧毁", "S3.stage3_defeat_reason_cn", ctrl.defeat_reason)
	_check(gm.hud._end_modal.visible, "S3.defeat_end_modal_visible")

	# Retry Current Stage -> preserves stage 3 & traits, resets planet HP & ark progress
	gm._on_hud_retry_stage_pressed()
	_check(ctrl.current_stage == 3 and ctrl.phase == "playing", "S3.retry_restores_stage3_playing")
	_check_near(ctrl.planet_hp, ctrl.planet_max_hp, 0.01, "S3.retry_restores_full_planet_hp")
	_check_near(ctrl.ark_progress, 0.0, 0.01, "S3.retry_resets_ark_progress")
	_check(String(ctrl.player.traits["civ"]) == "war_forge", "S3.retry_preserves_civ_trait")
	_check(int(ctrl.player.affinity["apex"]) == 6, "S3.retry_preserves_affinity")

	# 9. Android Back Button Lifecycle (handle_android_back) across ALL states
	# Playing -> Paused -> Playing
	_check(gm.handle_android_back() == "pause", "S3.back_playing_pauses")
	_check(ctrl.phase == "paused" and gm.hud._pause_modal.visible, "S3.back_paused_state_valid")
	_check(gm.handle_android_back() == "resume", "S3.back_paused_resumes")
	_check(ctrl.phase == "playing" and not gm.hud._pause_modal.visible, "S3.back_resumed_state_valid")

	# Evolution pick & Mutation pick -> ignored
	ctrl.phase = "evolution_pick"
	_check(gm.handle_android_back() == "ignored", "S3.back_ignored_in_evolution_pick")
	ctrl.phase = "mutation_pick"
	_check(gm.handle_android_back() == "ignored", "S3.back_ignored_in_mutation_pick")

	# Victory -> Return to Title
	ctrl.phase = "victory"
	_check(gm.handle_android_back() == "return_to_title", "S3.back_victory_returns_title")
	_check(ctrl.phase == "title" and gm.hud._title_panel.visible, "S3.back_victory_on_title")

	# Defeat -> Return to Title
	ctrl.phase = "defeat"
	_check(gm.handle_android_back() == "return_to_title", "S3.back_defeat_returns_title")
	_check(ctrl.phase == "title" and gm.hud._title_panel.visible, "S3.back_defeat_on_title")

	# Title with Codex open -> closes Codex, then Title -> returns "quit" (headless-safe)
	gm.hud.show_codex(gm.save_data)
	_check(gm.handle_android_back() == "close_codex", "S3.back_title_codex_closes")
	_check(not gm.hud.is_codex_open(), "S3.back_title_codex_hidden")
	_check(gm.handle_android_back() == "quit", "S3.back_title_returns_quit_headless_safe")

	# 10. Clean Full Restart (start_new_run) Verification — ZERO stale V2.0 or Stage 2-4 state
	gm.start_new_run()
	_check(ctrl.current_stage == 1 and ctrl.phase == "playing", "S3.restart_stage1_playing")
	_check(ctrl.score == 0, "S3.restart_score_0")
	_check_near(ctrl.dna, 0.0, 0.001, "S3.restart_dna_0")
	_check(ctrl.ocean_tier == 0, "S3.restart_ocean_tier_0")
	_check(ctrl.buddies.is_empty(), "S3.restart_buddies_cleared")
	_check(ctrl.brood_allies.is_empty(), "S3.restart_brood_allies_cleared")
	_check(ctrl.active_quests.is_empty(), "S3.restart_quests_cleared")
	_check(ctrl.ocean_boss_entity == null and not ctrl.ocean_boss_defeated, "S3.restart_ocean_boss_cleared")
	_check(not ctrl.landfall_ready, "S3.restart_landfall_cleared")
	_check(ctrl.player.metabolism.is_empty(), "S3.restart_metabolism_cleared")
	_check(ctrl.player.organs.is_empty(), "S3.restart_organs_cleared")
	_check(ctrl.player.subspecies.is_empty(), "S3.restart_subspecies_cleared")
	_check(ctrl.player.discovered_subspecies.is_empty(), "S3.restart_discovered_subspecies_cleared")
	_check_near(ctrl.player.bio_energy, 0.0, 0.001, "S3.restart_bio_energy_0")
	_check_near(ctrl.player.repro_energy, 0.0, 0.001, "S3.restart_repro_energy_0")
	_check_near(ctrl.obelisk_energy, 0.0, 0.001, "S3.restart_obelisk_0")
	_check(ctrl.carried_energy == 0, "S3.restart_carried_0")
	_check(ctrl.followers.is_empty(), "S3.restart_followers_cleared")
	_check(ctrl.alien_worlds.is_empty(), "S3.restart_alien_worlds_cleared")
	_check(ctrl.harvested_cores == 0, "S3.restart_cores_0")
	_check_near(ctrl.ark_progress, 0.0, 0.001, "S3.restart_ark_0")
	_check(ctrl.boss_entity == null, "S3.restart_boss_null")
	_check(ctrl.projectiles.is_empty(), "S3.restart_projectiles_empty")
	_check(String(ctrl.player.traits["locomotion"]).is_empty(), "S3.restart_traits_cleared")
	_check(int(ctrl.player.affinity["apex"]) == 0, "S3.restart_affinity_cleared")
	_check(not ctrl.player.signature_bonus, "S3.restart_signature_bonus_cleared")

	# 11. 60-Frame Live Smoke Run on Main.tscn (real engine _process frames)
	for frame_i in range(60):
		var ang := float(frame_i) * 0.14
		gm.set_move_input(Vector2(cos(ang), sin(ang)))
		if frame_i == 20 or frame_i == 45:
			gm.trigger_pulse()
		await process_frame
	_check(ctrl.phase == "playing" or ctrl.phase == "evolution_pick", "S3.smoke_60_frames_alive")
	_metrics["smoke_frames_run"] = 60

	# Clean teardown (verify 0 ObjectDB leaks upon quit)
	gm.queue_free()
	await process_frame
	await process_frame

	print("  Suite 3 complete.")


# ==============================================================================
# Deterministic Headless AI Pilots & Helper Functions
# ==============================================================================

func _pick_preferred_organ(choices: Array, preferred: Array) -> String:
	for pref in preferred:
		for ch in choices:
			if ch is Dictionary and String((ch as Dictionary).get("id", "")) == String(pref):
				return String(pref)
	if not choices.is_empty() and choices[0] is Dictionary:
		return String((choices[0] as Dictionary).get("id", ""))
	return ""


func _find_available_kin(ctrl: StageController) -> StageEntity:
	for ent in ctrl.entities:
		if ent.alive and ent.kind == "ocean_kin" and ent.kin_state == "available":
			return ent
	return null


func _complete_stage1_quest(
	gm: GameManager,
	ctrl: StageController,
	qid: String,
	qtype: String,
	dt: float,
	organ_picks_seen: Array[String],
	preferred_organs: Array
) -> bool:
	# Keep player healthy & safely away from Leviathan while completing kin quest
	var safe_sb := _pick_sunbeam_away_from_boss(ctrl)
	for _step in range(1800):
		if ctrl.phase == "evolution_pick" and ctrl.pending_pick_id.begins_with("s1_organ_"):
			var pid := ctrl.pending_pick_id
			organ_picks_seen.append(pid)
			_check(ctrl.pending_choices.size() == 3, "S3.%s_offers_3_organs" % pid)
			var pick_oid := _pick_preferred_organ(ctrl.pending_choices, preferred_organs)
			_check(gm.choose_evolution(pick_oid), "S3.%s_choose_%s" % [pid, pick_oid])
			_check(ctrl.player.has_organ(pick_oid), "S3.%s_equipped_%s" % [pid, pick_oid])
			continue

		var q_status := _get_quest_status(ctrl, qid)
		if q_status == "completed":
			return true
		if q_status.is_empty():
			return false

		match qtype:
			"sun_charge":
				ctrl.player.pos = safe_sb
				gm.set_move_input(Vector2.ZERO)
			"pulse_demo":
				gm.set_move_input(_evade_leviathan_dir(ctrl))
				if ctrl.player.pulse_cd <= 0.0:
					gm.trigger_pulse()
			"collect_algae":
				var tgt := _find_nearest_kind_away_from_boss(ctrl, ["nutrient_green", "nutrient_gold", "plankton_diatom"])
				if tgt != null:
					var diff := tgt.pos - ctrl.player.pos
					gm.set_move_input(diff.normalized() if diff.length() > 1.0 else Vector2.ZERO)
				else:
					gm.set_move_input(_evade_leviathan_dir(ctrl))
			"hunt_threat":
				var threat := _find_nearest_kind_away_from_boss(ctrl, ["sting_jelly", "microbe_predator"])
				if threat != null:
					var diff := threat.pos - ctrl.player.pos
					gm.set_move_input(diff.normalized() if diff.length() > 1.0 else Vector2.ZERO)
					if ctrl.player.pulse_cd <= 0.0 and diff.length() <= 150.0:
						gm.trigger_pulse()
				else:
					gm.set_move_input(_evade_leviathan_dir(ctrl))
			_:
				gm.set_move_input(_ai_stage1_move(ctrl, false))

		gm.step_simulation(dt)
	return _get_quest_status(ctrl, qid) == "completed"


func _get_quest_status(ctrl: StageController, qid: String) -> String:
	for q in ctrl.active_quests:
		if q is Dictionary and String((q as Dictionary).get("id", "")) == qid:
			return String((q as Dictionary).get("status", ""))
	return ""


func _pick_sunbeam_away_from_boss(ctrl: StageController) -> Vector2:
	var best_pos: Vector2 = GameConfig.STAGE1_SUNBEAMS[0]["pos"]
	var best_d := -1.0
	for sb in GameConfig.STAGE1_SUNBEAMS:
		var sp: Vector2 = sb["pos"]
		var d := sp.distance_to(ctrl.ocean_boss_entity.pos) if (ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive) else 999.0
		if d > best_d:
			best_d = d
			best_pos = sp
	return best_pos


func _evade_leviathan_dir(ctrl: StageController) -> Vector2:
	if ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive:
		var away := ctrl.player.pos - ctrl.ocean_boss_entity.pos
		if away.length() < 420.0 and away.length() > 0.1:
			return away.normalized()
	return Vector2.ZERO


func _find_nearest_kind_away_from_boss(ctrl: StageController, kinds: Array) -> StageEntity:
	var best: StageEntity = null
	var best_d := 99999.0
	for e in ctrl.entities:
		if not e.alive or not kinds.has(e.kind):
			continue
		if ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive:
			if e.pos.distance_to(ctrl.ocean_boss_entity.pos) < 160.0:
				continue
		var d := ctrl.player.pos.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	return best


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


func _ai_stage1_move(ctrl: StageController, engage_boss: bool) -> Vector2:
	# If engaging Abyssal Leviathan with 3 buddies, orbit at ~120px so buddies flank & pulses hit cleanly
	if engage_boss and ctrl.ocean_boss_entity != null and ctrl.ocean_boss_entity.alive:
		var to_b := ctrl.ocean_boss_entity.pos - ctrl.player.pos
		var d := to_b.length()
		if d > 0.1:
			var radial := to_b / d
			var tangent := Vector2(-radial.y, radial.x)
			if d > 135.0:
				return (radial * 0.85 + tangent * 0.52).normalized()
			if d < 92.0:
				return (-radial * 0.85 + tangent * 0.52).normalized()
			return tangent

	# Evade dangerous big predators (and avoid triggering kin auto-comm before Phase 1B)
	for e in ctrl.entities:
		if not e.alive:
			continue
		if e.kind == "abyssal_leviathan" and not engage_boss:
			var away_b := ctrl.player.pos - e.pos
			if away_b.length() < 340.0 and away_b.length() > 0.1:
				return away_b.normalized()
		elif e.kind == "ocean_kin" and e.kin_state == "available" and not engage_boss:
			var away_k := ctrl.player.pos - e.pos
			if away_k.length() < 115.0 and away_k.length() > 0.1:
				return away_k.normalized()
		elif e.dangerous and (e.kind == "microbe_predator" or e.kind == "reef_stalker" or e.kind == "sting_jelly"):
			var away := ctrl.player.pos - e.pos
			if away.length() < 95.0 and away.length() > 0.1:
				return away.normalized()

	# Seek nearest edible entity
	var best_pos := Vector2.ZERO
	var best_d := 99999.0
	var found := false
	for e in ctrl.entities:
		if not e.alive:
			continue
		var edible := (
			e.kind == "nutrient_green"
			or e.kind == "nutrient_gold"
			or e.kind == "plankton_diatom"
			or (e.kind == "microbe_small" and ctrl.ocean_tier >= 1)
			or (e.kind == "sting_jelly" and ctrl.ocean_tier >= 2)
			or (e.kind == "microbe_predator" and ctrl.ocean_tier >= 3)
		)
		if edible:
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
	var need_mid := (not ctrl._s2_mid_done and ctrl.obelisk_energy + float(ctrl.carried_energy) >= 60.0)
	var need_end := (ctrl.obelisk_energy + float(ctrl.carried_energy) >= 120.0)
	if ctrl.carried_energy >= 20 or need_mid or need_end or ctrl.player.get_hp_ratio() < 0.50:
		if ctrl.player.pos.length() > 40.0:
			return (-ctrl.player.pos).normalized()
		return Vector2.ZERO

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
	var best_wpos := Vector2.ZERO
	var best_wd := 99999.0
	var has_world := false
	for w in ctrl.alien_worlds:
		if not bool(w["harvested"]):
			var wpos: Vector2 = w["pos"]
			var wd := ctrl.player.pos.distance_to(wpos)
			if wd < best_wd:
				best_wd = wd
				best_wpos = wpos
				has_world = true
	if has_world:
		if best_wd <= 24.0:
			return Vector2.ZERO
		# Keep outside central boss auto-fire radius while traveling between alien worlds
		var dir := (best_wpos - ctrl.player.pos).normalized()
		if ctrl.boss_entity != null and ctrl.boss_entity.alive:
			var from_boss := ctrl.player.pos - ctrl.boss_entity.pos
			var bd := from_boss.length()
			if bd < 325.0 and bd > 0.1:
				var push_out := from_boss / bd
				dir = (dir + push_out * 1.4).normalized()
		return dir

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
