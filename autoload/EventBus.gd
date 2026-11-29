extends Node

## 全域事件匯流排 (Autoload: EventBus)
## 負責在 UI、視窗系統、整理玩法、圖鑑與音效系統之間解耦傳遞訊號。

signal item_sorted(item_id: String, category: String)
signal sorting_session_completed(sorted_item_ids: Array[String])
signal sorting_session_finished(zone_id: String, era: String, sorted_item_ids: Array[String])
signal compendium_unlocked(item_id: String)
signal set_unlocked(set_id: String)
signal decor_unlocked(decor_id: String)
signal decor_equipped(anchor_id: String, decor_id: String)
signal era_skin_changed(era: String)
signal audio_track_unlocked(track_id: String)
signal save_reset()

signal travel_state_changed(state: String, destination_id: String, target_era: String, remaining_sec: int)
signal travel_ticket_changed(current: int, required: int)
signal travel_postcard_received(message: String)
signal home_zone_state_changed(zone_id: String, is_ready: bool)

signal window_mode_changed(is_mini_mode: bool)
signal always_on_top_changed(enabled: bool)
signal bgm_state_changed(enabled: bool, volume_linear: float)
signal ambient_track_state_changed(track_id: String, enabled: bool, volume_linear: float)
