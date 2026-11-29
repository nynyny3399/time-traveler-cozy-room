class_name LoopManager
extends Node

## 核心三層遊戲循環狀態機 (LoopManager)
## 負責：
## - 管理自宅局部整理熱區（書桌一區／床邊一區）的自然清爽冷卻與安靜提示氣泡
## - 累積時光機票進度（預設整理 2 次自宅熱區即集滿 1 張機票）
## - 管理「飛出國願望景點住所」行程（江戶戶外露天溫泉湯屋 / 冰島芬蘭極光玻璃冰屋 / 未來雲端霓虹膠囊旅宿）
## - 支援掛機自然回國＋明信片通知，也支援「一鍵立刻回來」零等待壓力

const TICKETS_REQUIRED: int = 2
const TRAVEL_DURATION_SEC: int = 600
const HOME_ZONE_COOLDOWN_SEC: int = 600
const HOME_ZONE_IDS: Array[String] = ["desk", "bedside"]

const WISHLIST_DESTINATIONS: Array[Dictionary] = [
	{
		"id": "onsen_ryokan",
		"era": "ancient",
		"name": "江戶湯屋・戶外露天溫泉",
		"subtitle": "竹林霧氣與古風老街，主要帶回古風戰利品",
		"postcard": "✉️ 旅人明信片：「泡完戶外露天溫泉順路逛老街，一不小心行李箱就快蓋不起來了…」",
	},
	{
		"id": "aurora_igloo",
		"era": "retro",
		"name": "極光玻璃冰屋・冰島／芬蘭",
		"subtitle": "雪地暖爐與歐洲復古市集，主要帶回復古戰利品",
		"postcard": "✉️ 旅人明信片：「躺在玻璃冰屋看極光太療癒，離開前在紀念品店直接失手包了一大箱！」",
	},
	{
		"id": "sky_capsule",
		"era": "future",
		"name": "雲端霓虹膠囊旅宿・空中浮島",
		"subtitle": "高空霓虹夜市與未來百貨，主要帶回未來戰利品",
		"postcard": "✉️ 旅人明信片：「未來夜市的發光小物每個都寫著我的名字，塞滿行李箱準備返航！」",
	},
]

var _ticket_progress: int = 0
var _travel_state: String = "idle" # idle | traveling | suitcase_ready
var _travel_destination: String = "aurora_igloo"
var _travel_era: String = "retro"
var _travel_end_unix: int = 0
var _postcard_sent: bool = false
var _zone_next_ready_unix: Dictionary = {} # zone_id -> int unix time
var _last_zone_ready_state: Dictionary = {} # zone_id -> bool
var _tick_timer: Timer = null


func _ready() -> void:
	_load_from_save()
	EventBus.sorting_session_finished.connect(_on_sorting_session_finished)
	EventBus.save_reset.connect(_on_save_reset)

	_tick_timer = Timer.new()
	_tick_timer.wait_time = 1.0
	_tick_timer.autostart = true
	_tick_timer.timeout.connect(_on_tick)
	add_child(_tick_timer)

	call_deferred("_broadcast_all_states")


func get_all_destinations() -> Array[Dictionary]:
	return WISHLIST_DESTINATIONS


func get_destination(destination_id: String) -> Dictionary:
	for dest: Dictionary in WISHLIST_DESTINATIONS:
		if String(dest["id"]) == destination_id:
			return dest
	return WISHLIST_DESTINATIONS[0]


func get_current_destination() -> Dictionary:
	return get_destination(_travel_destination)


func get_ticket_progress() -> int:
	return _ticket_progress


func get_tickets_required() -> int:
	return TICKETS_REQUIRED


func has_ready_ticket() -> bool:
	return _ticket_progress >= TICKETS_REQUIRED


func get_travel_state() -> String:
	return _travel_state


func get_travel_era() -> String:
	return _travel_era


func get_travel_destination_id() -> String:
	return _travel_destination


func get_travel_remaining_sec() -> int:
	if _travel_state != "traveling":
		return 0
	var now: int = int(Time.get_unix_time_from_system())
	return maxi(_travel_end_unix - now, 0)


func is_home_zone_ready(zone_id: String) -> bool:
	var now: int = int(Time.get_unix_time_from_system())
	var next_ready: int = int(_zone_next_ready_unix.get(zone_id, 0))
	return now >= next_ready


func can_dispatch_travel() -> bool:
	return _travel_state == "idle" and has_ready_ticket()


func dispatch_travel(destination_id: String) -> bool:
	if not can_dispatch_travel():
		return false
	var dest: Dictionary = get_destination(destination_id)
	_travel_destination = String(dest["id"])
	_travel_era = String(dest["era"])
	_travel_state = "traveling"
	_postcard_sent = false
	var now: int = int(Time.get_unix_time_from_system())
	_travel_end_unix = now + TRAVEL_DURATION_SEC
	_persist()
	_emit_travel_state()
	return true


func recall_traveler_now() -> void:
	if _travel_state != "traveling":
		return
	_complete_travel_arrival()


func _complete_travel_arrival() -> void:
	_travel_state = "suitcase_ready"
	_travel_end_unix = 0
	_postcard_sent = true
	_persist()
	_emit_travel_state()


func _on_tick() -> void:
	var now: int = int(Time.get_unix_time_from_system())

	if _travel_state == "traveling":
		var remaining: int = maxi(_travel_end_unix - now, 0)
		if remaining <= 0:
			_complete_travel_arrival()
		else:
			if not _postcard_sent and remaining <= int(TRAVEL_DURATION_SEC / 2.0):
				_postcard_sent = true
				var dest: Dictionary = get_current_destination()
				EventBus.travel_postcard_received.emit(String(dest.get("postcard", "")))
				_persist()
			_emit_travel_state()

	for zone_id: String in HOME_ZONE_IDS:
		var ready: bool = is_home_zone_ready(zone_id)
		var prev_ready: bool = bool(_last_zone_ready_state.get(zone_id, not ready))
		if ready != prev_ready:
			_last_zone_ready_state[zone_id] = ready
			EventBus.home_zone_state_changed.emit(zone_id, ready)


func _on_sorting_session_finished(zone_id: String, _era: String, _sorted_item_ids: Array[String]) -> void:
	var now: int = int(Time.get_unix_time_from_system())
	if HOME_ZONE_IDS.has(zone_id):
		if _ticket_progress < TICKETS_REQUIRED:
			_ticket_progress = mini(_ticket_progress + 1, TICKETS_REQUIRED)
		_zone_next_ready_unix[zone_id] = now + HOME_ZONE_COOLDOWN_SEC
		_last_zone_ready_state[zone_id] = false
		_persist()
		EventBus.travel_ticket_changed.emit(_ticket_progress, TICKETS_REQUIRED)
		EventBus.home_zone_state_changed.emit(zone_id, false)
	elif zone_id == "travel_suitcase":
		if _travel_state == "suitcase_ready":
			_travel_state = "idle"
			_travel_end_unix = 0
			_postcard_sent = false
			_ticket_progress = 0
			_persist()
			EventBus.travel_ticket_changed.emit(_ticket_progress, TICKETS_REQUIRED)
			_emit_travel_state()


func _on_save_reset() -> void:
	_load_from_save()
	_broadcast_all_states()


func _load_from_save() -> void:
	var state: Dictionary = SaveManager.get_loop_state()
	_ticket_progress = clampi(int(state.get("ticket_progress", 0)), 0, TICKETS_REQUIRED)
	_travel_state = String(state.get("travel_state", "idle"))
	if not ["idle", "traveling", "suitcase_ready"].has(_travel_state):
		_travel_state = "idle"
	_travel_destination = String(state.get("travel_destination", "aurora_igloo"))
	var dest: Dictionary = get_destination(_travel_destination)
	_travel_destination = String(dest["id"])
	_travel_era = String(state.get("travel_era", String(dest["era"])))
	_travel_end_unix = int(state.get("travel_end_unix", 0))
	_postcard_sent = bool(state.get("postcard_sent", false))

	_zone_next_ready_unix.clear()
	var saved_zones: Variant = state.get("zone_next_ready_unix", {})
	for zone_id: String in HOME_ZONE_IDS:
		var ready_at: int = 0
		if saved_zones is Dictionary:
			ready_at = int((saved_zones as Dictionary).get(zone_id, 0))
		_zone_next_ready_unix[zone_id] = ready_at

	# 若玩家離線掛機期間旅人已回國，載入時自動切換為戰利品行李箱待開箱
	if _travel_state == "traveling" and get_travel_remaining_sec() <= 0:
		_travel_state = "suitcase_ready"
		_travel_end_unix = 0
		_postcard_sent = true
		_persist()


func _persist() -> void:
	SaveManager.save_loop_state({
		"ticket_progress": _ticket_progress,
		"travel_state": _travel_state,
		"travel_destination": _travel_destination,
		"travel_era": _travel_era,
		"travel_end_unix": _travel_end_unix,
		"postcard_sent": _postcard_sent,
		"zone_next_ready_unix": _zone_next_ready_unix.duplicate(),
	})


func _broadcast_all_states() -> void:
	EventBus.travel_ticket_changed.emit(_ticket_progress, TICKETS_REQUIRED)
	_emit_travel_state()
	for zone_id: String in HOME_ZONE_IDS:
		var ready: bool = is_home_zone_ready(zone_id)
		_last_zone_ready_state[zone_id] = ready
		EventBus.home_zone_state_changed.emit(zone_id, ready)


func _emit_travel_state() -> void:
	EventBus.travel_state_changed.emit(_travel_state, _travel_destination, _travel_era, get_travel_remaining_sec())
