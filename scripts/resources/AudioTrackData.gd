class_name AudioTrackData
extends Resource

## 音軌資料 Resource，用於定義 Lo-Fi BGM 或環境白噪音軌道（可存為 .tres）。

@export var track_id: String = ""
@export var display_name: String = ""
@export_enum("bgm", "ambient") var category: String = "ambient"
@export var stream: AudioStream = null
@export_range(0.0, 1.0, 0.01) var default_volume: float = 0.7
@export var unlocked_by_default: bool = true
