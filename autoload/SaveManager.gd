extends Node

## 全域存檔與解鎖進度管理器 (Autoload: SaveManager)
## 負責：
## 1. 載入並索引所有 ItemData / DecorData / SetData (.tres)。
## 2. 讀寫 user://save.json（version = 1）。
## 3. 每次載入或收錄新物品時，皆由 codex + SetData 重新計算 unlocked_*，避免資料漂移。
## 4. 管理自宅 6 錨點軟裝裝備、時代換皮選擇、混音設定持久化與重置存檔。

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 1

const ITEMS_DIR: String = "res://resources/items"
const DECOR_DIR: String = "res://resources/decor"
const SETS_DIR: String = "res://resources/sets"

const VALID_ERA_SKINS: Array[String] = ["ancient", "retro", "future"]

var _items_by_id: Dictionary = {} # String -> ItemData
var _items_order: Array[String] = []
var _decor_by_id: Dictionary = {} # String -> DecorData
var _decor_by_anchor: Dictionary = {} # String -> Array[DecorData]
var _sets_by_id: Dictionary = {} # String -> SetData
var _sets_order: Array[String] = []

var _codex: Dictionary = {} # item_id -> true
var _unlocked_sets: Dictionary = {} # set_id -> true
var _unlocked_decor: Dictionary = {} # decor_id -> true
var _unlocked_ambient: Dictionary = {} # track_id -> true
var _equipped_decor: Dictionary = {} # anchor_id -> decor_id
var _current_era_skin: String = "retro"
var _saved_mixer: Dictionary = {} # track_id -> { "on": bool, "volume": float }
var _window_prefs: Dictionary = {} # always_on_top, expand_size, expand_pos, mini_pos
var _loop_state: Dictionary = {} # ticket_progress, travel_state, travel_destination, travel_era, travel_end_unix, zone_next_ready_unix
var _is_syncing_audio: bool = false


func _ready() -> void:
	_load_databases()
	_init_default_state()
	load_save()
	_sync_to_audio_manager()

	EventBus.item_sorted.connect(_on_item_sorted)
	EventBus.bgm_state_changed.connect(_on_bgm_state_changed)
	EventBus.ambient_track_state_changed.connect(_on_ambient_state_changed)


func _load_databases() -> void:
	_items_by_id.clear()
	_items_order.clear()
	for res: Resource in _scan_tres_dir(ITEMS_DIR):
		if res is ItemData:
			var item: ItemData = res as ItemData
			if not item.id.is_empty():
				_items_by_id[item.id] = item
				_items_order.append(item.id)
	_items_order.sort()

	_decor_by_id.clear()
	_decor_by_anchor.clear()
	for res: Resource in _scan_tres_dir(DECOR_DIR):
		if res is DecorData:
			var decor: DecorData = res as DecorData
			if not decor.id.is_empty():
				_decor_by_id[decor.id] = decor
				if not _decor_by_anchor.has(decor.anchor_id):
					_decor_by_anchor[decor.anchor_id] = []
				var list: Array = _decor_by_anchor[decor.anchor_id]
				list.append(decor)

	for anchor_id: String in _decor_by_anchor.keys():
		var list: Array = _decor_by_anchor[anchor_id]
		list.sort_custom(func(a: DecorData, b: DecorData) -> bool:
			if a.is_default != b.is_default:
				return a.is_default
			return a.id < b.id
		)

	_sets_by_id.clear()
	_sets_order.clear()
	for res: Resource in _scan_tres_dir(SETS_DIR):
		if res is SetData:
			var s: SetData = res as SetData
			if not s.id.is_empty():
				_sets_by_id[s.id] = s
				_sets_order.append(s.id)
	_sets_order.sort()


func _scan_tres_dir(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_warning("[SaveManager] 無法開啟資料夾：%s" % dir_path)
		return result
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var loaded: Resource = ResourceLoader.load("%s/%s" % [dir_path, file_name])
			if loaded != null:
				result.append(loaded)
		file_name = dir.get_next()
	dir.list_dir_end()
	return result


func _init_default_state() -> void:
	_codex.clear()
	_unlocked_sets.clear()
	_unlocked_decor.clear()
	_unlocked_ambient.clear()
	_equipped_decor.clear()
	_current_era_skin = "retro"
	_saved_mixer.clear()
	_window_prefs.clear()
	_loop_state.clear()

	# 預設軟裝一律解鎖並裝備
	for decor_id: String in _decor_by_id.keys():
		var decor: DecorData = _decor_by_id[decor_id] as DecorData
		if decor.is_default:
			_unlocked_decor[decor.id] = true
			_equipped_decor[decor.anchor_id] = decor.id


func load_save() -> void:
	_init_default_state()
	if not FileAccess.file_exists(SAVE_PATH):
		_recompute_unlocks(false)
		return

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("[SaveManager] 無法讀取存檔：%s" % SAVE_PATH)
		_recompute_unlocks(false)
		return

	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("[SaveManager] 存檔格式損毀，已安全改用預設進度。")
		_recompute_unlocks(false)
		return

	var data: Dictionary = parsed as Dictionary
	var codex_arr: Variant = data.get("codex", [])
	if codex_arr is Array:
		for raw_id: Variant in codex_arr:
			var item_id: String = String(raw_id)
			if _items_by_id.has(item_id):
				_codex[item_id] = true

	# 以 codex + SetData 重算所有解鎖，不信任舊快取以防漂移
	_recompute_unlocks(false)

	var equipped: Variant = data.get("equipped_decor", {})
	if equipped is Dictionary:
		for anchor_key: Variant in (equipped as Dictionary).keys():
			var anchor_id: String = String(anchor_key)
			var decor_id: String = String((equipped as Dictionary)[anchor_key])
			if _decor_by_id.has(decor_id) and is_decor_unlocked(decor_id):
				var decor: DecorData = _decor_by_id[decor_id] as DecorData
				if decor.anchor_id == anchor_id:
					_equipped_decor[anchor_id] = decor_id

	var era_val: String = String(data.get("current_era_skin", "retro"))
	if VALID_ERA_SKINS.has(era_val):
		_current_era_skin = era_val

	var mixer_val: Variant = data.get("mixer", {})
	if mixer_val is Dictionary:
		_saved_mixer = (mixer_val as Dictionary).duplicate(true)

	var window_val: Variant = data.get("window", {})
	if window_val is Dictionary:
		_window_prefs = (window_val as Dictionary).duplicate(true)

	var loop_val: Variant = data.get("loop", {})
	if loop_val is Dictionary:
		_loop_state = (loop_val as Dictionary).duplicate(true)


func save_to_disk() -> void:
	var codex_list: Array[String] = _sorted_dict_keys(_codex)
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"codex": codex_list,
		"unlocked_sets": _sorted_dict_keys(_unlocked_sets),
		"unlocked_decor": _sorted_dict_keys(_unlocked_decor),
		"unlocked_ambient": _sorted_dict_keys(_unlocked_ambient),
		"equipped_decor": _equipped_decor.duplicate(),
		"current_era_skin": _current_era_skin,
		"mixer": _saved_mixer.duplicate(true),
		"window": _window_prefs.duplicate(true),
		"loop": _loop_state.duplicate(true),
	}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("[SaveManager] 無法寫入存檔：%s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(payload, "  "))
	file.close()


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		if err != OK:
			push_warning("[SaveManager] 刪除存檔失敗，改為覆寫空存檔 (err=%d)" % err)
	_init_default_state()
	_recompute_unlocks(false)
	_sync_to_audio_manager()
	EventBus.era_skin_changed.emit(_current_era_skin)
	EventBus.save_reset.emit()


func _recompute_unlocks(emit_new_signals: bool) -> void:
	var prev_sets: Dictionary = _unlocked_sets.duplicate()
	var prev_decor: Dictionary = _unlocked_decor.duplicate()
	var prev_ambient: Dictionary = _unlocked_ambient.duplicate()

	_unlocked_sets.clear()
	_unlocked_decor.clear()
	_unlocked_ambient.clear()

	for decor_id: String in _decor_by_id.keys():
		var decor: DecorData = _decor_by_id[decor_id] as DecorData
		if decor.is_default:
			_unlocked_decor[decor.id] = true

	for set_id: String in _sets_order:
		var set_data: SetData = _sets_by_id[set_id] as SetData
		if set_data.is_complete(_codex):
			_unlocked_sets[set_id] = true
			for decor_id: String in set_data.unlock_decor_ids:
				if _decor_by_id.has(decor_id):
					_unlocked_decor[decor_id] = true
			for track_id: String in set_data.unlock_ambient_ids:
				if not track_id.is_empty():
					_unlocked_ambient[track_id] = true

	if emit_new_signals:
		for set_id: String in _unlocked_sets.keys():
			if not prev_sets.has(set_id):
				EventBus.set_unlocked.emit(set_id)
		for decor_id: String in _unlocked_decor.keys():
			if not prev_decor.has(decor_id):
				EventBus.decor_unlocked.emit(decor_id)
		for track_id: String in _unlocked_ambient.keys():
			if not prev_ambient.has(track_id):
				AudioManager.unlock_ambient_track(track_id)


func _sync_to_audio_manager() -> void:
	_is_syncing_audio = true
	AudioManager.reset_unlocked_ambient_tracks(_sorted_dict_keys(_unlocked_ambient))

	if _saved_mixer.has("bgm") and _saved_mixer["bgm"] is Dictionary:
		var bgm_cfg: Dictionary = _saved_mixer["bgm"] as Dictionary
		AudioManager.set_bgm_volume(float(bgm_cfg.get("volume", AudioManager.get_bgm_volume())))
		AudioManager.set_bgm_enabled(bool(bgm_cfg.get("on", AudioManager.is_bgm_enabled())))

	for track_id: String in _saved_mixer.keys():
		if track_id == "bgm":
			continue
		if _saved_mixer[track_id] is Dictionary and AudioManager.has_ambient_track(track_id):
			var cfg: Dictionary = _saved_mixer[track_id] as Dictionary
			AudioManager.set_ambient_volume(track_id, float(cfg.get("volume", 0.5)))
			AudioManager.set_ambient_enabled(track_id, bool(cfg.get("on", false)))
	_is_syncing_audio = false


func _on_item_sorted(item_id: String, _category: String) -> void:
	if item_id.is_empty() or not _items_by_id.has(item_id):
		return
	var is_new: bool = not _codex.has(item_id)
	if is_new:
		_codex[item_id] = true
		EventBus.compendium_unlocked.emit(item_id)
		_recompute_unlocks(true)
		save_to_disk()


func _on_bgm_state_changed(enabled: bool, volume_linear: float) -> void:
	if _is_syncing_audio:
		return
	_saved_mixer["bgm"] = {"on": enabled, "volume": snappedf(volume_linear, 0.01)}
	save_to_disk()


func _on_ambient_state_changed(track_id: String, enabled: bool, volume_linear: float) -> void:
	if _is_syncing_audio:
		return
	_saved_mixer[track_id] = {"on": enabled, "volume": snappedf(volume_linear, 0.01)}
	save_to_disk()


# === 公開查詢與操作介面 ===

func get_all_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item_id: String in _items_order:
		result.append(_items_by_id[item_id] as ItemData)
	return result


func get_item(item_id: String) -> ItemData:
	return _items_by_id.get(item_id, null) as ItemData


func is_item_collected(item_id: String) -> bool:
	return _codex.has(item_id)


func get_collected_count() -> int:
	return _codex.size()


func get_total_item_count() -> int:
	return _items_order.size()


func get_all_sets() -> Array[SetData]:
	var result: Array[SetData] = []
	for set_id: String in _sets_order:
		result.append(_sets_by_id[set_id] as SetData)
	return result


func get_set_data(set_id: String) -> SetData:
	return _sets_by_id.get(set_id, null) as SetData


func is_set_unlocked(set_id: String) -> bool:
	return _unlocked_sets.has(set_id)


func get_decor_data(decor_id: String) -> DecorData:
	return _decor_by_id.get(decor_id, null) as DecorData


func is_decor_unlocked(decor_id: String) -> bool:
	return _unlocked_decor.has(decor_id)


func get_unlocked_decor_for_anchor(anchor_id: String) -> Array[DecorData]:
	var result: Array[DecorData] = []
	if not _decor_by_anchor.has(anchor_id):
		return result
	for decor: DecorData in _decor_by_anchor[anchor_id]:
		if is_decor_unlocked(decor.id):
			result.append(decor)
	return result


func get_equipped_decor(anchor_id: String) -> DecorData:
	var decor_id: String = String(_equipped_decor.get(anchor_id, ""))
	if _decor_by_id.has(decor_id):
		return _decor_by_id[decor_id] as DecorData
	var unlocked: Array[DecorData] = get_unlocked_decor_for_anchor(anchor_id)
	return unlocked[0] if not unlocked.is_empty() else null


func equip_decor(anchor_id: String, decor_id: String) -> bool:
	if not _decor_by_id.has(decor_id) or not is_decor_unlocked(decor_id):
		return false
	var decor: DecorData = _decor_by_id[decor_id] as DecorData
	if decor.anchor_id != anchor_id:
		return false
	_equipped_decor[anchor_id] = decor_id
	save_to_disk()
	EventBus.decor_equipped.emit(anchor_id, decor_id)
	return true


func cycle_decor_for_anchor(anchor_id: String) -> DecorData:
	var options: Array[DecorData] = get_unlocked_decor_for_anchor(anchor_id)
	if options.size() <= 1:
		return get_equipped_decor(anchor_id)
	var current: DecorData = get_equipped_decor(anchor_id)
	var current_idx: int = 0
	for i: int in range(options.size()):
		if current != null and options[i].id == current.id:
			current_idx = i
			break
	var next_decor: DecorData = options[(current_idx + 1) % options.size()]
	equip_decor(anchor_id, next_decor.id)
	return next_decor


func get_current_era_skin() -> String:
	return _current_era_skin


func set_era_skin(era: String) -> void:
	if not VALID_ERA_SKINS.has(era) or _current_era_skin == era:
		return
	_current_era_skin = era
	save_to_disk()
	EventBus.era_skin_changed.emit(_current_era_skin)


func is_ambient_unlocked(track_id: String) -> bool:
	return _unlocked_ambient.has(track_id)


func get_window_prefs() -> Dictionary:
	return _window_prefs.duplicate(true)


func save_window_prefs(prefs: Dictionary) -> void:
	_window_prefs = prefs.duplicate(true)
	save_to_disk()


func get_loop_state() -> Dictionary:
	return _loop_state.duplicate(true)


func save_loop_state(state: Dictionary) -> void:
	_loop_state = state.duplicate(true)
	save_to_disk()


func _sorted_dict_keys(dict: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for k: Variant in dict.keys():
		keys.append(String(k))
	keys.sort()
	return keys
