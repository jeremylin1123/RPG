# Meadow RPG Base

**開發暫停**：目前成果與未完成事項整理於 [回合制戰鬥規劃](docs/turn-based-plan.md)，待使用者恢復指示再續作。

目前玩法為回合制：探索時接近史萊姆進入戰鬥，敵人在左、旅人在右，附進場轉場與雙方行動動畫。
戰鬥用滑鼠或 1–4 選擇斬擊／防禦／藥草／撤退；點選敵人或 Tab 切換目標，勝敗後 Enter 返回。
等待指令不倒數，戰鬥期間暫停地圖與生怪。勝利後保留 HP、移除遇敵成員；撤退保留敵人並給予三秒遇敵緩衝；敗北回到地圖起點。
目前是一名旅人對最多三隻史萊姆的可玩原型，戰場沿用現有植被搭配程式繪景，尚未實作多人隊伍、職業技能、經驗與背包。每場提供兩份測試藥草。
測試：`tests/verify.gd`、`tests/verify_turn_battle.gd`；匯出包另跑 `tests/release_probe.gd`。

可執行的 Godot 4.3+ GDScript 2.5D／3/4 俯視 RPG 基底。已使用 **4.7.2.stable.official.ed1daf0bf** 標準版驗證；草地場景使用 PNG 素材，旅者與八色史萊姆使用 Blender 預渲染圖集。

## Run

目前唯一認可的實機主角是 **traveler v2**：3D 骨架預渲染成八方向 2D 圖集。
版本與貼圖指紋固定於 `data/character_version.json`，驗收會檢查實際載入的圖集。
其他 `rpg/paperdoll*` 分支是不同的舊原型，其髮型／弓箭手／持杖套裝尚未移植到 v2，
不可將該原型的影片當成本版實機。新增角色流程見 `docs/character-pipeline.md`。

Godot：`C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe`，GUI 版位於同資料夾。匯入根目錄 `project.godot`，按 F5 執行。或在專案目錄執行：

```powershell
$godot = 'C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godot --path .
# 開發編輯器：須讓 Godot 繼承此環境變數
$env:ENABLE_LEVEL_EDITOR = 'true'
& $godot --path .
```

WASD／方向鍵平滑八方向移動；空白鍵／J 揮劍；死亡後 R 或按鈕重新開始；F1 開關允許的編輯器。靠近中央草地的史萊姆會觸發撲撞，可在蓄力時側移閃避。畫面左下可直接調整玩家受擊僵直。基準 1920×1080、預設視窗 1280×720。`canvas_items` + `expand` 保持比例，長寬比改變時擴展可見世界。Camera2D 跟隨玩家，限制於地圖邊界。建議視窗至少 1280×720；極小視窗文字會變小。

## Slime Attack Prototype

八色共用八方向、六格單次攻擊：後縮 → 壓扁蓄力 → 撲出 → 命中姿勢 → 回彈 → 收回，全長 0.8 秒。前 0.34 秒鎖定方向並蓄力，第 2–3 格以 470 px/s 撲撞，結束後冷卻 1.3 秒。史萊姆會在 230 px 內注意到位於巡邏範圍內的玩家，靠近到 108 px 後攻擊；蓄力後不再追蹤玩家方向。

撲撞使用角色碰撞掃掠，碰到人物或牆壁就停止前進。命中時玩家短暫暖色閃光、預設僵直 0.18 秒並受碰撞限制擊退；0.85 秒內不重複受擊。開啟地圖編輯器會中止攻擊與受擊反應。

攻擊原圖沿用本機原創 Blender 輸出 `C:/Users/User/rpg-stage/monsters/slime/frames`，未另外下載或生成素材。可用 `python tools/build_slime_atlas.py <frames_dir>` 重建全部圖集。`tests/capture_slime_attack.gd` 以實際遊戲邏輯錄下命中與閃避兩種情況：

```powershell
& $godot --path . --fixed-fps 60 --script res://tests/capture_slime_attack.gd
python tools/build_slime_attack_preview.py C:/Users/User/rpg-stage/slime-attack-v1
```

預設輸出 `C:/Users/User/rpg-stage/slime-attack-v1/`，每種 40 張 480×300 PNG、20 fps；可用 `SLIME_CAPTURE_DIR` 環境變數指定位置。

## Hit and Death Prototype

玩家五點生命、史萊姆三點生命，每次命中扣一點。玩家揮劍沿用八方向六格 Blender 動畫（約 0.43 秒），只在第 2–3 格判定前方 100 px、左右各 65 度內的怪物；同一劍最多命中每隻一次，牆壁會阻擋。揮劍期間停止移動，受擊會中斷揮劍。

史萊姆受擊播放三格凹陷／後仰／恢復，僵直 0.25 秒並小幅擊退，同時取消正在蓄力或撲出的攻擊。致命傷直接進入死亡：八格攤平、核心熄滅（0.8 秒），停在水灘姿勢淡出 0.55 秒，包含影子一起消失。死亡立即移除碰撞與攻擊目標資格，補生倒數由此開始。死亡圖集改用較大的畫格，與待機維持相同縮放、中心與腳底原點，完整容納攤開的水灘。

旅者死亡使用另做的八方向、八格 3D 動畫：膝蓋軟下 → 前倒 → 雙腿向兩側錯開、手臂落地 → 趴姿停住。第 3 格起劍離手落在身旁。手臂以兩節骨求解，手掌／整體模型／劍均檢查地面最低點。此版手指仍沿用握拳網格；掉落的劍是死亡動畫的一部分，尚無拾取物件。人物不淡出，動畫結束後可按 R 或重新開始按鈕；重試重建怪物與血量，保留當前僵直試調值。

玩家 `hit_stun_duration` 可在 Inspector 或左下滑桿調為 0～0.60 秒，起始仍為 0.18 秒。`invulnerability_duration` 獨立為 0.85 秒；設零僵直會立即恢復操作、略過擊退，仍保留閃光與無敵時間。滑桿值只保留於本次遊戲，重開程式回到預設。數值尚未定案，未加音效、掉寶或存檔。

史萊姆受擊／死亡沿用原創來源 `C:/Users/User/rpg-stage/monsters/slime/frames`。旅者以 Blender MCP 在 safe mode 內製作，參考檔 `C:/Users/User/rpg-stage/blender3d/traveler_v2.blend` 只讀，獨立檔案與 64 張透明原圖位於 `C:/Users/User/rpg-stage/traveler-combat-v1/`；未新增外部素材或生成服務。重建腳本為 `tools/build_traveler_death.py`（依註解透過 live Blender MCP 分批執行），圖集命令如下：

```powershell
python tools/build_slime_atlas.py C:/Users/User/rpg-stage/monsters/slime/frames
python tools/build_traveler_atlas.py C:/Users/User/rpg-stage/blender3d/v2/frames C:/Users/User/rpg-stage/traveler-combat-v1/frames
& $godot --path . --fixed-fps 60 --script res://tests/capture_combat.gd
python tools/build_combat_preview.py C:/Users/User/rpg-stage/slime-combat-v2 C:/Users/User/rpg-stage/traveler-combat-v1/frames
```

新版試玩檔及實機預覽位於 `C:/Users/User/rpg-stage/slime-combat-v2/`，`RPG.exe` 與 `RPG.pck` 須同目錄。揮劍展示使用停止巡邏的怪物作為靶；玩家死亡展示由實際怪物撲撞觸發。兩者都錄製遊戲畫面與正式戰鬥邏輯。

## Development Editor

雙擊 **`map-editor.bat`** 直接開啟（首次會先匯入素材）。從遊戲開啟則需設定 `ENABLE_LEVEL_EDITOR=true` 後按 F1。規劃與後續的傳送門設計見 `docs/map-editor-plan.md`。

| 操作 | 方法 |
| --- | --- |
| 畫地形／道路 | 左鍵拖移；右鍵擦掉道路並補回周圍地形；Shift+點擊由上一點畫直線 |
| 整塊填滿 | Tab 切換「框選填滿」後拖出範圍（地形與阻擋皆可） |
| 筆刷粗細 | `[`、`]` 或側欄滑桿 |
| 阻擋 | X 全部、C 擦除；側欄另有只擋人物／只擋怪物。B 切換阻擋畫面，試玩時也有效 |
| 柵欄、崖壁 | F／K 後拖移，自動接合；右鍵拖移拆除 |
| 建築 | 選小木屋／石屋／茅屋後點一下；選取時右側面板才出現：牆面與屋頂樣式、三組顏色、寬／牆高／屋頂高、20 種門窗與裝飾。點零件可單獨搬動、縮放、染色、翻轉，Ctrl+D 複製 |
| 水果 | 點在樹、灌木或房子上會掛在它前面，並跟著搬動或一起刪除；放在其他地方就是單獨物件。V 選取後可改圖層 |
| 海水、沙灘 | O／T 後拖移，岸邊與浪花自動生成；「海水阻擋人物與怪物」可關閉 |
| 物件 | 點一下放置、拖移連續放置、右鍵刪除；V 選取搬動，Delete 刪除，E 橡皮擦 |
| 鏡頭 | 滾輪縮放；中鍵或空白鍵+左鍵拖移；WASD／方向鍵；Home 看全圖 |
| 試玩 | F1 從角色目前位置；P 從滑鼠位置 |
| 檔案 | Ctrl+S 儲存、Ctrl+Z 復原、Ctrl+Y 重做（60 步） |

道路、草皮與沙灘不會擋路。樹、石、灌木、柵欄放置時自帶腳底阻擋，可用「自帶阻擋」或選取後的核取方塊關閉。刪除物件時，底下若是空白會依周圍地形補上。地圖存於 `data/maps/`，覆寫前的版本備份至 `user://map_backups/`（Windows：`%APPDATA%/Godot/app_userdata/Meadow 2.5D RPG/map_backups`）。「設為起始地圖」寫入 `data/start_map.json`。

必須同時滿足 `(OS.has_feature("editor") OR OS.has_feature("level_editor")) AND ENABLE_LEVEL_EDITOR=true`。標準編輯器執行檔有 editor feature；自訂開發匯出需另建 preset，加 level_editor 並包含 editor_tools。正式 Windows Release 無該 tag，排除 `editor_tools/*`、測試與文件。World 僅於 gate 後動態載入；PCK 隔離測試證實工具不存在、即使 env=true，F1 仍無作用。此設計不防止使用者替換整個遊戲程式。

重新產生素材：`python tools/build_terrain_assets.py`（道路質感、柵欄）、`python tools/build_decor_assets.py`（小石頭、海邊、水果、建築）。外部素材來源與授權見 `docs/asset-credits.md`。以指令產生隨機地圖：

```powershell
& $godot --headless --path . --script res://tools/generate_meadow.gd -- <名稱> <寬> <高> <種子> [coast]
```

## Structure

```text
project.godot
export_presets.cfg
scenes/          World.tscn  Player.tscn  Monster.tscn  Prop.tscn
scripts/         world.gd  player.gd  monster.gd  spawner.gd  map_data.gd  building.gd
shaders/         terrain.gdshader  hit_flash.gdshader
assets/          meadow/  decor/  building/  slime/  traveler/
data/            start_map.json  maps/meadow.json  maps/coast.json  maps/meadow_classic.json
editor_tools/    level_editor.gd  building_panel.gd  overlay.gd  map_generator.gd  blocks.gdshader
docs/            asset-credits.md  map-schema.md  map-editor-plan.md  verification.md
tests/           verify.gd  capture.gd  release_probe.gd
tools/           verify.ps1
```

scripts/world.gd 建圖與 gate；map_data.gd 驗證並序列化；spawner.gd 維護存活怪物數量及補生；monster.gd 巡邏、攻擊、受擊及死亡；player.gd 處理玩家戰鬥，combat_hud.gd 提供血量、僵直試調與重試。`.godot/` 與匯出成品不提交，`.uid` 及 `.import` sidecar 應提交。

## Scene Trees

```text
World (Node2D)
├─ GroundLayer (TileMapLayer; 128×128 grass)
├─ TerrainLayer (Sprite2D; dirt/empty blended by shader from the painted grid)
├─ GroundDecalsLayer, CliffLayer, ShadowsLayer, FenceShadows
├─ EntitiesLayer (Node2D; y_sort_enabled=true)
│  ├─ Player (CharacterBody2D)
│  ├─ Fences (Node2D; y-sorted posts, boards and rails)
│  ├─ Prop* (StaticBody2D; runtime)
│  └─ Monster* (CharacterBody2D; runtime)
├─ Spawners (runtime controllers)
├─ Collisions (FenceBody; Block1 everyone / Block2 player / Block3 monsters)
├─ Bounds (4 generated perimeter bodies)
├─ Camera2D
├─ HUD (CanvasLayer → Title, Hint)
├─ CanvasLayer (development editor; conditional)
└─ Node2D (development overlay; conditional)

Player (CharacterBody2D; scale never flipped)
├─ CollisionShape2D (horizontal capsule; feet)
└─ Visuals (Node2D; never flipped)
   ├─ Shadow (Sprite2D; translucent ellipse)
   └─ AnimatedSprite2D (8 facings x idle / walk / attack / death; foot pivot)
```

## Verification

```powershell
powershell -ExecutionPolicy Bypass -File tools/verify.ps1
$env:ENABLE_LEVEL_EDITOR = 'true'
& $godot --path . --resolution 1920x1080 --script tests/capture.gd
& $godot --headless --path . --export-release 'Windows Release' C:/Users/User/rpg-stage/RPG.exe
```

測試涵蓋實際建圖數量、JSON round trip、錯誤資料、移動與減速、八方向動畫、怪物移除及倒數補生、重建邊界、三種阻擋對象、舊地圖升級，以及編輯器的空白地圖、框選、道路、補地、柵欄、崖壁、阻擋、選取、改大小、復原與存檔。`tests/capture_editor.gd` 以真實滑鼠鍵盤事件操作編輯器並截圖。`verify_slime_attack.gd` 另驗證八色攻擊資源、八方向命中與擊退、閃避、牆壁阻擋、無敵時間、收勢冷卻及編輯器中止。失敗退出碼 1。capture.gd 正常圖形模式啟動 World，注入 F1，等待渲染後輸出 `C:/Users/User/rpg-stage/meadow-editor.png`，不錄影。詳細紀錄與正式隔離指令見 `docs/verification.md`。

## Limits and Next Steps

- 已有血量、揮劍、雙方受擊及死亡、重試；尚無音效、掉寶、經驗值或遊戲進度存檔。
- 隨機巡邏＋物理滑動，尚無尋路，複雜障礙可能暫時卡住。圓邊界採簡單位置校正。
- 大地圖（128×128、約 3000 物件）看全圖時約 30 fps；一般縮放與遊戲中不受影響。
- 傳送門尚未實作，設計見 `docs/map-editor-plan.md`。
- 存檔時提醒出生點被擋與地面未填滿，但不檢查整條路線是否走得通。
- 房屋尚不能進入、水果尚不能採收；地圖無區塊串流；角色動作為 Blender 預渲染圖集，見 `assets/traveler/` 與 `tools/build_traveler_atlas.py`。
- UI 技能搜尋結果偏行銷頁及手機回饋，不適用本工具，採一般原則：清楚標籤、對比、48 px 按鈕與狀態回饋。
