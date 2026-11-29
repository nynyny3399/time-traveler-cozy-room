# 交接給 Antigravity（HANDOFF_ANTIGRAVITY）

> 撰寫者：Claude Code。狀態：資料與文件就緒，M4 程式端待實作。
> 規則以 `AGENTS.md` 與各 `.tres` 為準（docs 只是草稿）。開工前先確認工作區已 commit。

## 1. 現況盤點（Claude Code 已完成、勿重做）
- 資料類別：`resources/ItemData.gd`、`DecorData.gd`、`SetData.gd`（`SetData.is_complete(collected: Dictionary)` 可直接用）。
- 資料檔：`resources/items/` 12 件、`resources/decor/` 9 款（6 預設＋3 解鎖）、`resources/sets/` 3 組 MVP 套組。
- 佔位圖：`assets/placeholders/items/`、`assets/placeholders/decor/`（decor 為 2x 作畫尺寸）。
- 時代 `era` 已統一為 `modern / ancient / retro / future`。
- 環境音軌僅以 id 引用（`amb_vinyl_tick`、`amb_night_hum`、`amb_rift_drone`），`audio/ambient/` 尚無音檔 → 缺檔必須靜默 fallback ＋ `push_warning`。

## 2. M4 工作清單（建議順序）
1. **圖鑑面板**：列出已收錄物品、藉口文案、試聽按鈕（`AudioManager.play_sfx_by_material`）。
2. **收錄邏輯**：`EventBus.item_sorted` ➔ 寫入 codex ➔ 以 `SetData.is_complete` 重算套組 ➔ 發 `set_unlocked`／`decor_unlocked`／`audio_track_unlocked`（EventBus 已有對應 signal）。
3. **自宅軟裝切換**：`HomeRoomView` 目前只有 `DecorAnchorLeft/Right` 兩個佔位；擴充為 6 錨點（節點名 `Anchor_{anchor_id}`），座標見 `ROOM_ASSET_SPEC.md §5`，依 `DecorData.anchor_id` 擺放；同一錨點可切款（含切回 default）。
4. **環境音軌**：解鎖後加入混音面板（獨立開關／音量），搭配 `scripts/resources/AudioTrackData.gd`。
5. **存檔閉環**：`user://save.json`（`"version": 1`），欄位建議見 `SET_UNLOCKS.md §3`；**載入時以 codex ＋ SetData 重算 `unlocked_*`**；支援清除存檔（`save_reset`）。

## 3. ⚠️ 需要你注意的架構問題：Mini Mode 的座標系
`WindowController._apply_window_mode` 會把 `win.content_scale_size` 設為當前視窗尺寸（Mini = 420x260）。但房間美術與錨點座標是以 **1280x720** 為基準設計的。
- 建議：房間根節點（`HomeRoomView` 內的房間容器）固定使用 1280x720 座標，在 Mini 時以**縮放＋置中裁切**呈現（重要內容在中央 1163x720 安全區內），不要讓錨點座標隨視窗改變。
- 或：Mini/Full 皆維持 `content_scale_size = 1280x720`，只改實際視窗大小（`stretch/mode = canvas_items`、`aspect = expand`）。
- 兩者擇一，改動前請先評估對現有 `SortingScene` 排版的影響。

## 4. 掛機效能任務（程式端）
| 項目 | 建議 |
|---|---|
| 幀率 | `Engine.max_fps`：Mini 掛機 24～30，Full／整理 60；監聽 `EventBus.window_mode_changed` 切換 |
| 低處理器模式 | 開啟 `application/run/low_processor_mode`（畫面沒變就不重繪）；有持續 Tween 時仍會重繪，所以幀率上限更重要 |
| 暫停動畫 | 視窗最小化／失焦（`NOTIFICATION_APPLICATION_FOCUS_OUT` 等）時暫停旅人呼吸 Tween（`HomeRoomView._idle_tween`），回來再恢復 |
| 貼圖匯入 | 房間層：`filter=Linear`，Mini 縮小建議開 mipmaps；不要使用 VRAM 壓縮於平塗手繪圖（易產生色帶）；先量測再決定 |
| 資源載入 | 只載入目前 era 的皮；切換時釋放舊皮；缺圖以色塊＋文字 fallback |
| 音訊 | BGM／環境音一律 `.ogg`；未開啟的環境音軌不載入、不播放 |

## 5. 美術資源命名（程式端依此組路徑）
```
assets/room/shell/room_shell.png
assets/room/skins/{era}/{window_view|wall_back|wall_left|wall_right|floor}_{era}.png
assets/room/decor/decor_{anchor}_{style}.png     # 目前以 DecorData.icon_path 為準
```
正式美術尚未完成前，全部使用佔位／色塊 fallback。

## 6. 交接規則
- 切換工具前必 commit；不同時寫檔。
- 完成後請在 `docs/WORKLOG.md` 追加一條，並回報 Claude Code 是否需要批次產出其餘 63 件物品的佔位圖與 `.tres`。
