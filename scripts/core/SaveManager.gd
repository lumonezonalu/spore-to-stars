class_name SaveManager
extends RefCounted

## Spore to Stars 本地 JSON 持久化与图鉴进度管理器
## 严格对齐 docs/PRD.md 第 6.2 节契约，支持测试路径注入与坏档容错。

const DEFAULT_SAVE_PATH := "user://spore_to_stars_save.json"


## 返回全新默认存档结构
static func get_default_data() -> Dictionary:
	var forms: Array[String] = []
	var traits: Array[String] = []
	return {
		"unlocked_forms": forms,
		"unlocked_traits": traits,
		"best_stars": 0,
		"high_score": 0,
		"runs_completed": 0,
		"highest_stage": GameConfig.STAGE_TIDEPOOL,
		"muted": false,
	}


## 从本地 JSON 文件加载存档；文件缺失、空内容或 JSON 损坏时安全回退默认值
static func load_save(path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return get_default_data()

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return get_default_data()

	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return get_default_data()

	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		return get_default_data()

	return _sanitize_data(json.data)


## 将存档字典序列化为格式良好的 JSON 写入磁盘
static func write_save(data: Dictionary, path: String = DEFAULT_SAVE_PATH) -> bool:
	if path.is_empty():
		return false

	var clean := _sanitize_data(data)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(JSON.stringify(clean, "\t"))
	file.close()
	return true


## 合并单局结算结果（不修改入参原字典，返回规范化的新字典）
static func record_run_result(
	data: Dictionary,
	victory: bool,
	stage_reached: int,
	stars: int,
	score: int,
	form_id: String,
	picked_traits: Array
) -> Dictionary:
	var updated := _sanitize_data(data)
	var unlocked_forms: Array[String] = updated["unlocked_forms"]
	var unlocked_traits: Array[String] = updated["unlocked_traits"]

	updated["highest_stage"] = clampi(
		maxi(int(updated["highest_stage"]), stage_reached),
		GameConfig.STAGE_TIDEPOOL,
		GameConfig.STAGE_COSMOS
	)
	updated["high_score"] = maxi(int(updated["high_score"]), maxi(0, score))

	for raw_trait in picked_traits:
		if raw_trait is String:
			var tid := (raw_trait as String).strip_edges()
			if not tid.is_empty() and GameConfig.ALL_TRAIT_IDS.has(tid) and not unlocked_traits.has(tid):
				unlocked_traits.append(tid)

	if victory:
		updated["runs_completed"] = int(updated["runs_completed"]) + 1
		updated["best_stars"] = clampi(maxi(int(updated["best_stars"]), stars), 0, 3)
		var clean_form := form_id.strip_edges()
		if not clean_form.is_empty() and GameConfig.ULTIMATE_FORMS.has(clean_form) and not unlocked_forms.has(clean_form):
			unlocked_forms.append(clean_form)

	updated["unlocked_forms"] = unlocked_forms
	updated["unlocked_traits"] = unlocked_traits
	return updated


## 内部数据校验与字段补全，确保返回结构永远安全一致
static func _sanitize_data(raw: Variant) -> Dictionary:
	var clean := get_default_data()
	if not (raw is Dictionary):
		return clean

	var src: Dictionary = raw
	var forms: Array[String] = []
	var raw_forms: Variant = src.get("unlocked_forms", [])
	if raw_forms is Array:
		for item in (raw_forms as Array):
			if item is String:
				var fid := (item as String).strip_edges()
				if not fid.is_empty() and not forms.has(fid):
					forms.append(fid)

	var traits: Array[String] = []
	var raw_traits: Variant = src.get("unlocked_traits", [])
	if raw_traits is Array:
		for item in (raw_traits as Array):
			if item is String:
				var tid := (item as String).strip_edges()
				if not tid.is_empty() and not traits.has(tid):
					traits.append(tid)

	clean["unlocked_forms"] = forms
	clean["unlocked_traits"] = traits
	clean["best_stars"] = clampi(int(src.get("best_stars", 0)), 0, 3)
	clean["high_score"] = maxi(0, int(src.get("high_score", 0)))
	clean["runs_completed"] = maxi(0, int(src.get("runs_completed", 0)))
	clean["highest_stage"] = clampi(
		int(src.get("highest_stage", GameConfig.STAGE_TIDEPOOL)),
		GameConfig.STAGE_TIDEPOOL,
		GameConfig.STAGE_COSMOS
	)
	clean["muted"] = bool(src.get("muted", false))
	return clean
