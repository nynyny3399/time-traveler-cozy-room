class_name SortingScene
extends Control

## 整理模式場景控制器 (SortingScene.tscn)
## 負責：
## - 自動載入 res://resources/items/ 下所有 ItemData (.tres)
## - 將物品重疊散落生成於行李箱整理區（最上層優先抓取）
## - 支援拖曳進分類箱與單擊自動拋物線飛入（省力雙操作）
## - 零失敗壓力：錯放輕彈回原位並播木頭輕敲音；全部清空顯示完成回饋

signal return_home_requested()

const ITEMS_DIR: String = "res://resources/items"

const ZONE_CONFIGS: Dictionary = {
	"desk": {
		"title": "自宅・書桌一區",
		"intro": "Zoom-in 書桌特寫！拖曳散落物品進箱子，或單擊物品自動歸位。",
	},
	"bedside": {
		"title": "自宅・床邊一區",
		"intro": "Zoom-in 床邊特寫！把床頭堆滿的小物與戰利品收整齊吧。",
	},
	"travel_suitcase": {
		"title": "飛出國・戰利品行李箱",
		"intro": "旅人的行李箱爆滿了！拖曳進對應箱子，或單擊物品自動歸位。",
	},
}

@onready var _progress_label: Label = %ProgressLabel
@onready var _progress_bar: ProgressBar = %ProgressBar
@onready var _respawn_button: Button = %RespawnButton
@onready var _back_home_button: Button = %BackHomeButton
@onready var _clutter_area: Control = %ClutterArea
@onready var _modern_bin: SortingBin = %ModernBin
@onready var _artifact_bin: SortingBin = %ArtifactBin
@onready var _toast_label: Label = %ToastLabel
@onready var _completion_overlay: ColorRect = %CompletionOverlay
@onready var _completion_card: PanelContainer = %CompletionCard
@onready var _completion_summary_label: Label = %CompletionSummaryLabel
@onready var _again_button: Button = %AgainButton
@onready var _finish_home_button: Button = %FinishHomeButton

var _all_items: Array[ItemData] = []
var _bins: Array[SortingBin] = []
var _sorted_ids: Array[String] = []
var _total_count: int = 0
var _session_active: bool = false
var _current_zone_id: String = "travel_suitcase"
var _current_era: String = ""
var _custom_zone_title: String = ""
var _zoom_tween: Tween = null


func _ready() -> void:
	_setup_bins()
	_load_all_item_resources()

	_respawn_button.pressed.connect(start_new_session)
	_back_home_button.pressed.connect(_on_return_home_pressed)
	_again_button.pressed.connect(start_new_session)
	_finish_home_button.pressed.connect(_on_return_home_pressed)

	_completion_overlay.visible = false
	_toast_label.text = "提示：拖曳物品進下方箱子，或直接「單擊」物品自動拋物線飛入！"


func _setup_bins() -> void:
	_modern_bin.configure(
		"modern",
		"日常收納箱",
		"現代生活小物 (era = modern)",
		Color(0.24, 0.42, 0.46, 0.96),
		Color(0.32, 0.54, 0.58, 1.0),
		Color(0.75, 0.89, 0.90, 0.92)
	)
	_artifact_bin.configure(
		"artifact",
		"時空收藏箱",
		"跨時代購物戰利品 (古代 / 復古 / 未來)",
		Color(0.47, 0.34, 0.25, 0.96),
		Color(0.60, 0.44, 0.31, 1.0),
		Color(0.95, 0.83, 0.56, 0.92)
	)
	_bins = [_modern_bin, _artifact_bin]


func _load_all_item_resources() -> void:
	_all_items.clear()
	var dir: DirAccess = DirAccess.open(ITEMS_DIR)
	if dir == null:
		push_warning("[SortingScene] 無法開啟物品資料夾：%s" % ITEMS_DIR)
		return

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var full_path: String = "%s/%s" % [ITEMS_DIR, file_name]
			var res: Resource = ResourceLoader.load(full_path)
			if res is ItemData:
				_all_items.append(res as ItemData)
		file_name = dir.get_next()
	dir.list_dir_end()


func open_zone(zone_id: String, target_era: String = "", zone_display_title: String = "") -> void:
	var normalized_id: String = zone_id if ZONE_CONFIGS.has(zone_id) else "travel_suitcase"
	var switched_zone: bool = (
		normalized_id != _current_zone_id
		or target_era != _current_era
		or zone_display_title != _custom_zone_title
	)
	_current_zone_id = normalized_id
	_current_era = target_era
	_custom_zone_title = zone_display_title
	if switched_zone or not _session_active or _sorted_ids.size() >= _total_count:
		start_new_session()
	else:
		_update_progress_ui()
	_play_zoom_in_transition()


func ensure_session_started() -> void:
	open_zone(_current_zone_id, _current_era, _custom_zone_title)


func _play_zoom_in_transition() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.92, 0.92)
	modulate.a = 0.0
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.set_parallel(true)
	_zoom_tween.set_ease(Tween.EASE_OUT)
	_zoom_tween.set_trans(Tween.TRANS_CUBIC)
	_zoom_tween.tween_property(self, "scale", Vector2.ONE, 0.22)
	_zoom_tween.tween_property(self, "modulate:a", 1.0, 0.18)


func start_new_session() -> void:
	if _all_items.is_empty():
		_load_all_item_resources()

	if _clutter_area.size.x < 100.0 or _clutter_area.size.y < 100.0:
		call_deferred("start_new_session")
		return

	_clear_clutter_nodes()
	_completion_overlay.visible = false
	_sorted_ids.clear()
	_session_active = true

	var spawn_list: Array[ItemData] = _build_session_item_pool(_current_zone_id, _current_era)
	spawn_list.shuffle()
	_total_count = spawn_list.size()

	var modern_total: int = 0
	var artifact_total: int = 0
	for item: ItemData in spawn_list:
		if _modern_bin.accepts_item(item):
			modern_total += 1
		else:
			artifact_total += 1

	_modern_bin.reset_count(modern_total)
	_artifact_bin.reset_count(artifact_total)
	_update_progress_ui()

	# 刻意在中央區域形成適度重疊堆疊，保留四周安全邊距
	var area_size: Vector2 = _clutter_area.size
	var item_size: Vector2 = DraggableItem.ITEM_SIZE
	var center: Vector2 = (area_size - item_size) * 0.5
	var spread_x: float = maxf((area_size.x - item_size.x) * 0.34, 40.0)
	var spread_y: float = maxf((area_size.y - item_size.y) * 0.32, 30.0)

	for i: int in range(spawn_list.size()):
		var data: ItemData = spawn_list[i]
		var angle: float = (TAU / maxf(float(spawn_list.size()), 1.0)) * float(i) + randf_range(-0.35, 0.35)
		var radius_ratio: float = randf_range(0.18, 0.95)
		var raw_pos: Vector2 = center + Vector2(cos(angle) * spread_x, sin(angle) * spread_y) * radius_ratio
		var clamped_pos: Vector2 = _clamp_pos_to_clutter(raw_pos)
		var rot_deg: float = randf_range(-20.0, 20.0)

		var node: DraggableItem = DraggableItem.new()
		node.name = "Item_%s" % data.id
		_clutter_area.add_child(node)
		node.setup(data, clamped_pos, rot_deg)
		node.drag_started.connect(_on_item_drag_started)
		node.drag_moved.connect(_on_item_drag_moved)
		node.drag_released.connect(_on_item_drag_released)
		node.quick_clicked.connect(_on_item_quick_clicked)

		# 柔和彈出進場
		node.scale = Vector2(0.7, 0.7)
		var pop_tween: Tween = create_tween()
		pop_tween.set_ease(Tween.EASE_OUT)
		pop_tween.set_trans(Tween.TRANS_BACK)
		pop_tween.tween_property(node, "scale", Vector2.ONE, 0.18 + float(i) * 0.015)

	var zone_cfg: Dictionary = ZONE_CONFIGS.get(_current_zone_id, ZONE_CONFIGS["travel_suitcase"]) as Dictionary
	_toast_label.text = String(zone_cfg.get("intro", "拖曳物品進對應箱子，或單擊物品自動歸位。"))


func _build_session_item_pool(zone_id: String, target_era: String) -> Array[ItemData]:
	var modern_pool: Array[ItemData] = []
	var target_era_pool: Array[ItemData] = []
	var other_artifact_pool: Array[ItemData] = []

	for item: ItemData in _all_items:
		if item.era == "modern":
			modern_pool.append(item)
		elif not target_era.is_empty() and item.era == target_era:
			target_era_pool.append(item)
		else:
			other_artifact_pool.append(item)

	modern_pool.shuffle()
	_prioritize_uncollected(target_era_pool)
	_prioritize_uncollected(other_artifact_pool)

	var result: Array[ItemData] = []
	if zone_id == "desk" or zone_id == "bedside":
		# 自宅局部整理：約 70% modern 日常物 + 30% 零星跨時代小物（目標 8 件，快節奏 1~2 分鐘）
		var target_total: int = mini(8, _all_items.size())
		var modern_quota: int = mini(int(round(float(target_total) * 0.70)), modern_pool.size())
		for i: int in range(modern_quota):
			result.append(modern_pool[i])
		var artifacts: Array[ItemData] = []
		artifacts.append_array(target_era_pool)
		artifacts.append_array(other_artifact_pool)
		artifacts.shuffle()
		for item: ItemData in artifacts:
			if result.size() >= target_total:
				break
			result.append(item)
	else:
		# 飛出國戰利品行李箱：優先抽出指定時代戰利品 + 其餘戰利品（約 65%）+ modern（約 35%）
		var target_total: int = mini(12, _all_items.size())
		var artifact_quota: int = int(round(float(target_total) * 0.65))
		var combined_artifacts: Array[ItemData] = []
		combined_artifacts.append_array(target_era_pool)
		combined_artifacts.append_array(other_artifact_pool)
		for item: ItemData in combined_artifacts:
			if result.size() >= artifact_quota:
				break
			result.append(item)
		for item: ItemData in modern_pool:
			if result.size() >= target_total:
				break
			result.append(item)

	# 若因現有 .tres 數量不均導致未滿，安全補齊
	if result.is_empty():
		return _all_items.duplicate()
	return result


func _prioritize_uncollected(pool: Array[ItemData]) -> void:
	pool.shuffle()
	pool.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		var a_collected: bool = SaveManager.is_item_collected(a.id)
		var b_collected: bool = SaveManager.is_item_collected(b.id)
		if a_collected != b_collected:
			return not a_collected
		return false
	)


func _clear_clutter_nodes() -> void:
	for child: Node in _clutter_area.get_children():
		child.queue_free()


func _clamp_pos_to_clutter(pos: Vector2) -> Vector2:
	var pad: float = 16.0
	var max_x: float = maxf(_clutter_area.size.x - DraggableItem.ITEM_SIZE.x - pad, pad)
	var max_y: float = maxf(_clutter_area.size.y - DraggableItem.ITEM_SIZE.y - pad, pad)
	return Vector2(clampf(pos.x, pad, max_x), clampf(pos.y, pad, max_y))


func _find_hovered_bin(pointer_global: Vector2, item_center_global: Vector2) -> SortingBin:
	for bin: SortingBin in _bins:
		if bin.contains_global_point(pointer_global) or bin.contains_global_point(item_center_global):
			return bin
	return null


func _find_correct_bin_for_item(item: ItemData) -> SortingBin:
	for bin: SortingBin in _bins:
		if bin.accepts_item(item):
			return bin
	return _modern_bin


func _clear_all_bin_highlights() -> void:
	for bin: SortingBin in _bins:
		bin.set_highlighted(false)


func _on_item_drag_started(item_node: DraggableItem) -> void:
	if item_node.item_data != null:
		AudioManager.play_sfx_by_material(item_node.item_data.material_type)


func _on_item_drag_moved(item_node: DraggableItem, pointer_global_pos: Vector2) -> void:
	var hovered: SortingBin = _find_hovered_bin(pointer_global_pos, item_node.get_visual_global_center())
	for bin: SortingBin in _bins:
		bin.set_highlighted(bin == hovered)


func _on_item_drag_released(item_node: DraggableItem, pointer_global_pos: Vector2) -> void:
	_clear_all_bin_highlights()
	var target_bin: SortingBin = _find_hovered_bin(pointer_global_pos, item_node.get_visual_global_center())

	if target_bin == null:
		var clamped_pos: Vector2 = _clamp_pos_to_clutter(item_node.position)
		item_node.settle_at_position(clamped_pos)
		if item_node.item_data != null:
			AudioManager.play_sfx_by_material(item_node.item_data.material_type)
		return

	if target_bin.accepts_item(item_node.item_data):
		_commit_item_to_bin(item_node, target_bin)
	else:
		# 零失敗壓力：輕輕彈回原位並播放木頭輕敲音
		AudioManager.play_sfx_by_material("wood_ceramic")
		target_bin.play_reject_feedback()
		item_node.bounce_back_home()
		var item_name: String = item_node.item_data.display_name if item_node.item_data != null else "這個物品"
		_toast_label.text = "「%s」放不進這個箱子，試試看旁邊那一個吧！" % item_name


func _on_item_quick_clicked(item_node: DraggableItem) -> void:
	if item_node.item_data == null:
		return
	var correct_bin: SortingBin = _find_correct_bin_for_item(item_node.item_data)
	_commit_item_to_bin(item_node, correct_bin)


func _commit_item_to_bin(item_node: DraggableItem, target_bin: SortingBin) -> void:
	var data: ItemData = item_node.item_data
	if data == null:
		return
	var target_center: Vector2 = target_bin.get_drop_global_center()
	item_node.fly_to_bin(target_center, func() -> void:
		target_bin.record_accepted_item()
		AudioManager.play_sfx_by_material(data.material_type)
		_sorted_ids.append(data.id)
		_update_progress_ui()

		var excuse: String = data.excuse_text.strip_edges()
		if excuse.is_empty():
			_toast_label.text = "已收納「%s」！" % data.display_name
		else:
			_toast_label.text = "已收納「%s」— 旅人藉口：「%s」" % [data.display_name, excuse]

		EventBus.item_sorted.emit(data.id, target_bin.bin_id)

		if _sorted_ids.size() >= _total_count:
			_on_all_items_sorted()
	)


func _update_progress_ui() -> void:
	var done_count: int = _sorted_ids.size()
	var zone_cfg: Dictionary = ZONE_CONFIGS.get(_current_zone_id, ZONE_CONFIGS["travel_suitcase"]) as Dictionary
	var zone_title: String = _custom_zone_title if not _custom_zone_title.is_empty() else String(zone_cfg.get("title", "整理區"))
	_progress_label.text = "%s｜整理進度：%d / %d" % [zone_title, done_count, _total_count]
	_progress_bar.max_value = maxf(float(_total_count), 1.0)
	_progress_bar.value = float(done_count)


func _on_all_items_sorted() -> void:
	_session_active = false
	EventBus.sorting_session_completed.emit(_sorted_ids.duplicate())
	EventBus.sorting_session_finished.emit(_current_zone_id, _current_era, _sorted_ids.duplicate())

	var rare_count: int = 0
	for item: ItemData in _all_items:
		if item.is_rare and _sorted_ids.has(item.id):
			rare_count += 1

	_completion_summary_label.text = (
		"你已經清空所有 %d 件物品（包含 %d 件稀有跨時代戰利品）！\n"
		+ "房間又恢復整齊療癒的樣子了。"
	) % [_sorted_ids.size(), rare_count]

	_completion_overlay.visible = true
	_completion_overlay.modulate.a = 0.0
	_completion_card.pivot_offset = _completion_card.size * 0.5
	_completion_card.scale = Vector2(0.86, 0.86)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_completion_overlay, "modulate:a", 1.0, 0.22)
	tween.tween_property(_completion_card, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _on_return_home_pressed() -> void:
	return_home_requested.emit()
