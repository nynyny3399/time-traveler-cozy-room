extends Node

## 全域音效與音樂管理器 (Autoload: AudioManager)
## 負責：
## 1. 1 首主 Lo-Fi BGM 循環播放、開關與音量調整。
## 2. 至少 3 條可獨立開關與調整音量的環境白噪音軌道（雨聲、懷錶滴答、黑膠底噪）。
## 3. 6 大材質 ASMR 音效播放（自動套用 0.92 ~ 1.08 隨機 Pitch）。
## 4. 缺失音檔靜音防護，確保專案在無實體音檔階段零報錯運行。

const MIN_PITCH: float = 0.92
const MAX_PITCH: float = 1.08
const MUTE_DB: float = -80.0
const SFX_POOL_SIZE: int = 6

const DEFAULT_BGM_PATH: String = "res://audio/bgm/lofi_main.ogg"

var _bgm_track: AudioTrackData = null
var _bgm_player: AudioStreamPlayer = null
var _bgm_enabled: bool = true
var _bgm_volume: float = 0.65

var _ambient_order: Array[String] = []
var _ambient_tracks: Dictionary = {} # String -> AudioTrackData
var _ambient_players: Dictionary = {} # String -> AudioStreamPlayer
var _ambient_enabled: Dictionary = {} # String -> bool
var _ambient_volumes: Dictionary = {} # String -> float

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_index: int = 0
var _material_sfx_library: Dictionary = {} # String -> Array[AudioStream]
var _warned_missing_ids: Dictionary = {} # String -> bool


func _ready() -> void:
	_setup_bgm_player()
	_setup_default_ambient_tracks()
	_setup_sfx_pool()
	_setup_material_sfx_library()


func _setup_bgm_player() -> void:
	_bgm_track = AudioTrackData.new()
	_bgm_track.track_id = "lofi_main"
	_bgm_track.display_name = "主 Lo-Fi BGM"
	_bgm_track.category = "bgm"
	_bgm_track.default_volume = _bgm_volume
	_bgm_track.unlocked_by_default = true
	_bgm_track.stream = _try_load_audio_stream(DEFAULT_BGM_PATH)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "MainBGMPlayer"
	add_child(_bgm_player)
	_bgm_player.finished.connect(_on_bgm_finished)
	_apply_bgm_state()


func _setup_default_ambient_tracks() -> void:
	var defaults: Array[Dictionary] = [
		{
			"id": "rain",
			"name": "窗外雨聲",
			"path": "res://audio/ambient/rain.ogg",
			"volume": 0.55,
			"enabled": false,
		},
		{
			"id": "pocket_watch",
			"name": "懷錶滴答",
			"path": "res://audio/ambient/pocket_watch.ogg",
			"volume": 0.45,
			"enabled": false,
		},
		{
			"id": "vinyl_crackle",
			"name": "黑膠底噪",
			"path": "res://audio/ambient/vinyl_crackle.ogg",
			"volume": 0.40,
			"enabled": false,
		},
	]

	for entry: Dictionary in defaults:
		var track: AudioTrackData = AudioTrackData.new()
		track.track_id = String(entry["id"])
		track.display_name = String(entry["name"])
		track.category = "ambient"
		track.default_volume = float(entry["volume"])
		track.unlocked_by_default = true
		track.stream = _try_load_audio_stream(String(entry["path"]))
		register_ambient_track(track, bool(entry["enabled"]))


func _setup_sfx_pool() -> void:
	for i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		add_child(player)
		_sfx_pool.append(player)


func _setup_material_sfx_library() -> void:
	var materials: Array[String] = [
		"paper",
		"plastic",
		"metal",
		"glass",
		"fabric",
		"wood_ceramic",
	]
	for mat: String in materials:
		var streams: Array[AudioStream] = []
		for variant_index: int in range(1, 5):
			var candidate_ogg: String = "res://audio/sfx/%s_%02d.ogg" % [mat, variant_index]
			var candidate_wav: String = "res://audio/sfx/%s_%02d.wav" % [mat, variant_index]
			var loaded: AudioStream = _try_load_audio_stream(candidate_ogg)
			if loaded == null:
				loaded = _try_load_audio_stream(candidate_wav)
			if loaded != null:
				streams.append(loaded)
		_material_sfx_library[mat] = streams


func _try_load_audio_stream(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	if res is AudioStream:
		return res as AudioStream
	return null


func _linear_to_safe_db(volume_linear: float) -> float:
	var clamped: float = clampf(volume_linear, 0.0, 1.0)
	if clamped <= 0.0001:
		return MUTE_DB
	return linear_to_db(clamped)


func _warn_missing_once(key: String, message: String) -> void:
	if _warned_missing_ids.has(key):
		return
	_warned_missing_ids[key] = true
	print("[AudioManager][SilentFallback] %s" % message)


func _on_bgm_finished() -> void:
	if _bgm_enabled and _bgm_player != null and _bgm_player.stream != null:
		_bgm_player.play()


func _on_ambient_finished(track_id: String) -> void:
	if not _ambient_players.has(track_id):
		return
	var enabled: bool = bool(_ambient_enabled.get(track_id, false))
	var player: AudioStreamPlayer = _ambient_players[track_id] as AudioStreamPlayer
	if enabled and player != null and player.stream != null:
		player.play()


func _apply_bgm_state() -> void:
	if _bgm_player == null or _bgm_track == null:
		return
	_bgm_player.volume_db = _linear_to_safe_db(_bgm_volume)
	if not _bgm_enabled:
		if _bgm_player.playing:
			_bgm_player.stop()
		return
	if _bgm_track.stream == null:
		_warn_missing_once(
			"bgm_missing",
			"主 BGM 尚未放入真實音檔（預期路徑：%s），目前維持靜音防護模式。" % DEFAULT_BGM_PATH
		)
		return
	if _bgm_player.stream != _bgm_track.stream:
		_bgm_player.stream = _bgm_track.stream
	if not _bgm_player.playing:
		_bgm_player.play()


func _apply_ambient_state(track_id: String) -> void:
	if not _ambient_tracks.has(track_id) or not _ambient_players.has(track_id):
		return
	var track: AudioTrackData = _ambient_tracks[track_id] as AudioTrackData
	var player: AudioStreamPlayer = _ambient_players[track_id] as AudioStreamPlayer
	var enabled: bool = bool(_ambient_enabled.get(track_id, false))
	var volume_linear: float = float(_ambient_volumes.get(track_id, track.default_volume))

	player.volume_db = _linear_to_safe_db(volume_linear)
	if not enabled:
		if player.playing:
			player.stop()
		return
	if track.stream == null:
		_warn_missing_once(
			"ambient_%s" % track_id,
			"環境音軌「%s」(%s) 尚未放入真實音檔，目前維持靜音防護模式。" % [track.display_name, track_id]
		)
		return
	if player.stream != track.stream:
		player.stream = track.stream
	if not player.playing:
		player.play()


## 註冊或更新一條環境白噪音軌道
func register_ambient_track(track: AudioTrackData, start_enabled: bool = false) -> void:
	if track == null or track.track_id.is_empty():
		return
	var track_id: String = track.track_id
	if not _ambient_order.has(track_id):
		_ambient_order.append(track_id)
	_ambient_tracks[track_id] = track
	_ambient_enabled[track_id] = start_enabled
	_ambient_volumes[track_id] = clampf(track.default_volume, 0.0, 1.0)

	if not _ambient_players.has(track_id):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "AmbientPlayer_%s" % track_id
		add_child(player)
		player.finished.connect(_on_ambient_finished.bind(track_id))
		_ambient_players[track_id] = player

	_apply_ambient_state(track_id)


func set_bgm_enabled(enabled: bool) -> void:
	_bgm_enabled = enabled
	_apply_bgm_state()
	EventBus.bgm_state_changed.emit(_bgm_enabled, _bgm_volume)


func set_bgm_volume(volume_linear: float) -> void:
	_bgm_volume = clampf(volume_linear, 0.0, 1.0)
	_apply_bgm_state()
	EventBus.bgm_state_changed.emit(_bgm_enabled, _bgm_volume)


func is_bgm_enabled() -> bool:
	return _bgm_enabled


func get_bgm_volume() -> float:
	return _bgm_volume


func set_ambient_enabled(track_id: String, enabled: bool) -> void:
	if not _ambient_tracks.has(track_id):
		push_warning("[AudioManager] 找不到環境音軌：%s" % track_id)
		return
	_ambient_enabled[track_id] = enabled
	_apply_ambient_state(track_id)
	EventBus.ambient_track_state_changed.emit(track_id, enabled, float(_ambient_volumes[track_id]))


func set_ambient_volume(track_id: String, volume_linear: float) -> void:
	if not _ambient_tracks.has(track_id):
		push_warning("[AudioManager] 找不到環境音軌：%s" % track_id)
		return
	var clamped: float = clampf(volume_linear, 0.0, 1.0)
	_ambient_volumes[track_id] = clamped
	_apply_ambient_state(track_id)
	EventBus.ambient_track_state_changed.emit(track_id, bool(_ambient_enabled[track_id]), clamped)


func get_ambient_tracks_info() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for track_id: String in _ambient_order:
		var track: AudioTrackData = _ambient_tracks[track_id] as AudioTrackData
		result.append({
			"track_id": track.track_id,
			"display_name": track.display_name,
			"enabled": bool(_ambient_enabled.get(track_id, false)),
			"volume": float(_ambient_volumes.get(track_id, track.default_volume)),
			"has_stream": track.stream != null,
		})
	return result


## 依物品材質播放 ASMR 音效，並自動套用 0.92 ~ 1.08 的隨機 pitch 變化。
func play_sfx_by_material(material_type: String) -> void:
	var key: String = material_type.strip_edges().to_lower()
	var random_pitch: float = randf_range(MIN_PITCH, MAX_PITCH)

	if not _material_sfx_library.has(key):
		push_warning("[AudioManager][SFX] 未知材質 '%s'，改以 'wood_ceramic' 作為預設 Fallback（pitch=%.2f）。" % [key, random_pitch])
		key = "wood_ceramic"

	var streams: Array[AudioStream] = _material_sfx_library[key]
	if streams.is_empty():
		print("[AudioManager][SilentFallback] 觸發材質音效 '%s'（pitch=%.2f），尚未放入音檔，已安全靜音略過。" % [key, random_pitch])
		return

	var chosen_stream: AudioStream = streams[randi() % streams.size()]
	var player: AudioStreamPlayer = _sfx_pool[_sfx_pool_index]
	_sfx_pool_index = (_sfx_pool_index + 1) % _sfx_pool.size()

	player.stream = chosen_stream
	player.pitch_scale = random_pitch
	player.volume_db = 0.0
	player.play()
