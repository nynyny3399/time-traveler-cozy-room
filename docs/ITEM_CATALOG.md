# 物品與購物狂藉口清單（ITEM_CATALOG）

> 對應 GDD §5：**30 件現代共鳴日常物 ＋ 3 時代 × 15 件戰利品 ＝ 75 件**（落在 60～80 件上限內）。
> 標 ✅ 的 12 件已存在於 `resources/items/*.tres`，其「藉口」已同步潤飾進 `.tres`；其餘為草稿，M4 之後再批次產檔。

## 欄位約定
- `id`：snake_case，與 `.tres`／圖檔同名。
- `material`：6 大材質之一 — `paper` / `plastic` / `metal` / `glass` / `fabric` / `wood_ceramic`（與 `ItemData.material_type`、AudioManager 一致）。
- `藉口`：購物狂旅人的自我辯護，**≤ 20 字**，語氣是「理直氣壯的離譜」，帶療癒笑點；禁止說教、禁止負面自責。
- 稀有度 `⭐` ＝ `is_rare = true`（每個時代 2–3 件，作為圖鑑亮點）。
- 現代物品 `era = modern`（全時代關卡共用）；戰利品 `era ∈ ancient | retro | future`。
- 戰利品時代定義：**ancient**＝羅馬／埃及／江戶／中世紀；**retro**＝復古歐洲（蒸汽～昭和）；**future**＝未來霓虹。

> 現有 12 件中 `pocket_watch`、`quill_pen` 的 `era` 原為 `victorian` / `medieval`，已統一改為 `retro` / `ancient`（分類箱邏輯是 `era != modern`，不受影響）。

---

## 一、現代共鳴日常物（30）

材質分布：paper 7 ／ plastic 6 ／ metal 5 ／ glass 4 ／ fabric 4 ／ wood_ceramic 4

| # | id | 名稱 | material | 藉口（≤20 字） |
|---|---|---|---|---|
| 1 | `receipt` ✅ | 發票 | paper | 不是囤積，是收藏消費的足跡。 |
| 2 | `sticky_note` | 便利貼 | paper | 上面寫著「重要」，但忘了什麼。 |
| 3 | `expired_coupon` | 過期折價券 | paper | 只差一天，我還是尊重它。 |
| 4 | `ticket_stub` | 車票存根 | paper | 這趟旅程值得被好好記住。 |
| 5 | `takeout_menu` | 外送菜單 | paper | 萬一哪天想吃第 47 頁呢。 |
| 6 | `paper_bag` | 精緻紙袋 | paper | 這種質感的袋子不可能丟。 |
| 7 | `half_notebook` | 寫一半的筆記本 | paper | 新年新計畫，只寫到 1/3。 |
| 8 | `tangled_earphones` ✅ | 打結耳機 | plastic | 它自己打結的，我是無辜的。 |
| 9 | `lip_balm` ✅ | 護唇膏 | plastic | 第三條了，但這條味道不一樣。 |
| 10 | `charger_cable` | 充電線 | plastic | 家裡每個角落都需要一條。 |
| 11 | `worn_easycard` | 掉漆悠遊卡 | plastic | 圖案沒了，餘額還在。 |
| 12 | `hair_tie` | 髮圈 | plastic | 手腕那條，就是這條的備用。 |
| 13 | `mystery_remote` | 不明遙控器 | plastic | 不知道遙控什麼，所以不能丟。 |
| 14 | `thermos` ✅ | 保溫瓶 | metal | 三天前的茶，依然很有誠意。 |
| 15 | `loose_change` ✅ | 零錢 | metal | 這是我的緊急旅費基金。 |
| 16 | `mystery_keys` | 不明鑰匙 | metal | 其中一把一定能開某扇門。 |
| 17 | `bottle_opener` | 開瓶器 | metal | 我平常不開瓶，但備著安心。 |
| 18 | `tin_snack_can` | 餅乾鐵盒 | metal | 裡面當然是針線，別問。 |
| 19 | `spare_glasses` | 備用眼鏡 | glass | 度數差一點，但心意夠了。 |
| 20 | `jam_jar` | 空果醬罐 | glass | 洗乾淨了，隨時可以裝夢想。 |
| 21 | `drinking_glass` | 玻璃杯 | glass | 第 12 個杯子，仍然不夠用。 |
| 22 | `perfume_sample` | 香水小樣 | glass | 只噴過一次，但留作紀念。 |
| 23 | `single_sock` ✅ | 單隻襪子 | fabric | 另一隻只是去時空旅行了。 |
| 24 | `tote_bag` | 帆布袋 | fabric | 環保！我已經有 14 個了。 |
| 25 | `scarf` | 圍巾 | fabric | 三月買的，為了明年冬天。 |
| 26 | `hand_towel` | 小毛巾 | fabric | 飯店的，但我覺得是緣分。 |
| 27 | `cracked_mug` | 裂縫馬克杯 | wood_ceramic | 有裂痕的杯子才有故事。 |
| 28 | `wooden_chopsticks` | 免洗筷 | wood_ceramic | 免洗，但我打算洗很多次。 |
| 29 | `dead_succulent` | 枯萎多肉 | wood_ceramic | 它只是在深度冥想。 |
| 30 | `ceramic_coaster` | 陶瓷杯墊 | wood_ceramic | 杯子還沒有，杯墊先備好。 |

---

## 二、ANCIENT 古風戰利品（15）— 羅馬／埃及／江戶／中世紀

材質分布：paper 4 ／ wood_ceramic 4 ／ metal 4 ／ fabric 2 ／ glass 1 ／ 稀有 3

| # | id | 名稱 | material | 稀有 | 藉口（≤20 字） |
|---|---|---|---|---|---|
| 1 | `roman_amphora` ✅ | 羅馬陶罐 | wood_ceramic | ⭐ | 它自己跳進行李箱的。 |
| 2 | `quill_pen` ✅ | 羽毛筆 | paper |  | 寫購物清單超有氣勢。 |
| 3 | `papyrus_scroll` | 紙莎草卷 | paper |  | 上面是菜單，我猜的。 |
| 4 | `gladiator_coin` | 角鬥士銅幣 | metal |  | 找零時被硬塞的。 |
| 5 | `laurel_wreath` | 月桂冠 | fabric |  | 戴上去，就是今天的主角。 |
| 6 | `bronze_mirror` | 青銅鏡 | metal |  | 照起來顯瘦，所以買了。 |
| 7 | `edo_folding_fan` | 江戶摺扇 | paper |  | 老闆說限量，我就信了。 |
| 8 | `bamboo_sprinkler` | 竹製驚鹿 | wood_ceramic |  | 咚一聲，心也跟著靜了。 |
| 9 | `ukiyoe_print` | 浮世繪版畫 | paper |  | 海浪好美，錢包好痛。 |
| 10 | `sake_cup` | 酒盃 | wood_ceramic |  | 我不喝酒，只喝氣氛。 |
| 11 | `glass_unguentarium` | 羅馬香油瓶 | glass | ⭐ | 兩千年前的瓶子，還有香味。 |
| 12 | `kimono_scrap` | 和服碎布 | fabric |  | 只是碎布，但碎得很高級。 |
| 13 | `knights_gauntlet` | 騎士護手 | metal |  | 單隻特價，我只需要一隻。 |
| 14 | `scarab_amulet` | 聖甲蟲護符 | wood_ceramic | ⭐ | 它保佑我少買東西，失敗了。 |
| 15 | `wax_seal_stamp` | 蠟封印章 | metal |  | 寄帳單時，也要有儀式感。 |

---

## 三、RETRO 復古歐洲戰利品（15）— 蒸汽～昭和

材質分布：paper 2 ／ plastic 3 ／ metal 3 ／ glass 3 ／ fabric 2 ／ wood_ceramic 2 ／ 稀有 3

| # | id | 名稱 | material | 稀有 | 藉口（≤20 字） |
|---|---|---|---|---|---|
| 1 | `pocket_watch` ✅ | 懷錶 | metal | ⭐ | 走得很準，只是準的是別年。 |
| 2 | `vinyl_record` ✅ | 黑膠唱片 | plastic |  | 沒有唱盤，但封面太美了。 |
| 3 | `wind_chime` ✅ | 風鈴 | glass |  | 它在叮噹，是在催我整理。 |
| 4 | `telegram` | 舊電報 | paper |  | 內容只有三個字：快回來。 |
| 5 | `paris_postcard` | 巴黎明信片 | paper |  | 寄給自己，郵票還沒貼。 |
| 6 | `gaslamp_shade` | 煤氣燈罩 | glass |  | 沒有燈，但有氣氛。 |
| 7 | `perfume_atomizer` | 香水噴瓶 | glass |  | 一按，就回到 1920 年。 |
| 8 | `wool_beret` | 貝雷帽 | fabric |  | 戴上就是藝術家，沒畫過也是。 |
| 9 | `lace_doily` | 蕾絲墊布 | fabric |  | 放什麼上去都會變高級。 |
| 10 | `brass_telescope` | 黃銅望遠鏡 | metal | ⭐ | 用來看遠方的折扣。 |
| 11 | `music_box` | 音樂盒 | wood_ceramic |  | 發條轉完，我也被轉走了。 |
| 12 | `porcelain_teacup` | 骨瓷茶杯 | wood_ceramic |  | 小指翹起來，才配得上它。 |
| 13 | `bakelite_phone` | 電木電話 | plastic |  | 不能撥號，但很會接話題。 |
| 14 | `cassette_tape` | 卡帶 | plastic |  | 倒帶要用鉛筆，這是常識。 |
| 15 | `steam_whistle` | 蒸汽哨 | metal |  | 吹一聲，錢包就嚇一跳。 |

---

## 四、FUTURE 未來霓虹戰利品（15）

材質分布：glass 3 ／ plastic 2 ／ fabric 3 ／ paper 2 ／ wood_ceramic 3 ／ metal 2 ／ 稀有 3

| # | id | 名稱 | material | 稀有 | 藉口（≤20 字） |
|---|---|---|---|---|---|
| 1 | `hologram_cat` ✅ | 全息貓 | glass | ⭐ | 來自 2187 年，不用餵食。 |
| 2 | `neon_sign` | 霓虹小招牌 | glass |  | 寫著「營業中」，對象是我。 |
| 3 | `data_crystal` | 資料水晶 | glass | ⭐ | 裡面存著 3TB 的貓咪。 |
| 4 | `robo_pet` | 掃地機器寵 | plastic |  | 它說它只是路過打掃。 |
| 5 | `jelly_drone` | 果凍無人機 | plastic |  | 會飛、會 Q、不會回來。 |
| 6 | `nano_tote` | 奈米布袋 | fabric |  | 可以裝下整個星球的折扣。 |
| 7 | `aurora_scarf` | 極光圍巾 | fabric |  | 戴上去連心情都會發光。 |
| 8 | `cloud_cushion` | 雲朵抱枕 | fabric | ⭐ | 真的是雲，請勿擠壓。 |
| 9 | `epaper_postcard` | 電子紙明信片 | paper |  | 換一張圖，寄一次思念。 |
| 10 | `memory_paper` | 記憶紙 | paper |  | 寫過的字會自己悄悄害羞。 |
| 11 | `bio_bonsai` | 生物木盆栽 | wood_ceramic |  | 它會自己澆水，比我自律。 |
| 12 | `moon_vase` | 月塵花瓶 | wood_ceramic |  | 月球特產，附贈灰塵。 |
| 13 | `time_tea_set` | 時光茶具 | wood_ceramic |  | 泡的茶永遠是剛好的溫度。 |
| 14 | `chrono_wrench` | 時空扳手 | metal |  | 用途不明，但很會假裝專業。 |
| 15 | `plasma_spoon` | 電漿湯匙 | metal |  | 吃冰淇淋用的，絕對不是武器。 |

> 註：未來時代的稀有品多 1 件（`hologram_cat`、`data_crystal`、`cloud_cushion`）；`is_rare` 實際欄位以產檔時為準，總量可再微調。

---

## 五、總量與材質統計

| 材質 | 現代 | ancient | retro | future | 合計 |
|---|---|---|---|---|---|
| paper | 7 | 4 | 2 | 2 | 15 |
| plastic | 6 | 0 | 3 | 2 | 11 |
| metal | 5 | 4 | 3 | 2 | 14 |
| glass | 4 | 1 | 3 | 3 | 11 |
| fabric | 4 | 2 | 2 | 3 | 11 |
| wood_ceramic | 4 | 4 | 2 | 3 | 13 |
| **合計** | **30** | **15** | **15** | **15** | **75** |

每時代的材質音效變體需求不均（ancient 無 plastic 戰利品、future 無 wood 傳統器物），不影響 6 大材質音源庫（全時代共用）。

## 六、待你確認 / 後續
1. 清單內容是否要增刪？確認後我可批次產出其餘 63 件的佔位圖與 `.tres`（沿用 M2 的流程）。
2. 套組對照見 `SET_UNLOCKS.md`。
