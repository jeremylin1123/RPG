# Map Schema

UTF-8 JSON，`scripts/map_data.gd` 是載入／驗證／序列化入口。未知欄位保留。`version` 範例為 1；新增欄位（`ground.tiles`、`decals`、`cliffs`）皆為選填，完整向下相容舊版地圖。

## Layer Stack & Coordinates

左上 `(0, 0)`，X 向右、Y 向下；除 `cell`、`ground.tiles`、`cliffs` 外均為世界像素。128×128 方格，無等距投影。

`World.tscn` 圖層由下而上：

1. `GroundLayer`（`TileMapLayer`，`z_index = -10`）：128×128 無縫草地磚（`assets/meadow/grass_0.png`–`grass_3.png`）。
2. `GroundDecalsLayer`（`Node2D`，`z_index = -8`）：柔邊 Alpha 泥土空地與泥土小徑貼花（位於草地與角色之間，呈現自然手繪過渡）。
3. `CliffLayer`（`TileMapLayer`，`z_index = -6`）：128×128 崖壁／土坡模組磚（`cliff_left` / `cliff_mid` / `cliff_right`），於 TileSet 物理層內建崖面碰撞。
4. `ShadowsLayer`（`Node2D`，`z_index = -2`）：獨立柔邊陰影層（不參與 Y-sort），玩家與怪物的陰影亦設定 `z_as_relative = false, z_index = -2`，確保陰影永遠位於地面之上、角色腳底之下。
5. `EntitiesLayer`（`Node2D`，`y_sort_enabled = true`，`z_index = 0`）：玩家、怪物與全部場景道具（含花叢、蘑菇等裝飾物），位置皆為腳底接地點，依各素材調整 `anchor_y ≈ 0.85–0.89`（等效 `(0.5, anchor_y)`）。

## Fields

| 欄位 | 型別 | 規則 |
| --- | --- | --- |
| ground | object | 必填 |
| ground.width / height | integer | 1–128，格數 |
| ground.tileSize | integer | 固定 128 |
| ground.defaultTile | integer | 固定 0；未指定 `ground.tiles` 的格子以確定性雜湊分佈 `grass_0`–`grass_3` |
| ground.tiles | array | 選填，最多 16384 項，覆寫指定格 `{x, y, tile}`（`tile` 為 0–3） |
| playerSpawn | object | 必填，數值 x/y，世界像素 |
| decals | array | 選填（預設 `[]`），最多 4096 項，地面柔邊泥土貼花 |
| decals[].id | string | 非空，全圖唯一 |
| decals[].type | string | `dirt_patch_large`、`dirt_patch_small`、`dirt_path_straight`、`dirt_path_curve` |
| decals[].x / y | number | 中心像素 |
| decals[].rotation | number | 選填，旋轉角度（度），預設 0 |
| decals[].scale | number | 選填，正數縮放比例，預設 1.0 |
| cliffs | array | 選填（預設 `[]`），最多 4096 項，崖壁磚 |
| cliffs[].id | string | 非空，全圖唯一 |
| cliffs[].type | string | `cliff_left`、`cliff_mid`、`cliff_right` |
| cliffs[].x / y | integer | 格座標（0 至 width-1 / height-1） |
| props | array | 必填，最多 4096 項 |
| props[].id | string | 非空，與全圖所有道具、貼花、崖壁、生怪點、碰撞 id 唯一 |
| props[].type | string | `tree`、`tree_b`、`fence`、`fence_end`、`rock`、`rock_b`、`bush`、`flower`、`mushroom` |
| props[].x / y | number | 腳底像素 |
| spawners | array | 必填，最多 4096 項 |
| spawners[].id | string | 全圖唯一 |
| spawners[].monsterType | string | `slime` |
| spawners[].x / y | number | 中心像素 |
| spawners[].maxCount | integer | 1–32，初始立即生成此數量 |
| spawners[].respawnSec | number | ≥0.1 秒，低於上限時每次倒數補一隻 |
| spawners[].patrolRadius | number | 1–4096 像素，巡邏圓半徑；初始偏移最多 48 px |
| collisions | array | 必填，最多 4096 項 |
| collisions[].id | string | 全圖唯一 |
| collisions[].type | string | `cell` 或 `rect` |
| cell.x / y | integer | 格座標，(2,5) 即 Rect2(256,640,128,128) |
| rect.x / y | number | 矩形左上像素 |
| rect.width / height | number | 正數像素尺寸 |

所有數值有限。道具僅建立腳底接觸面碰撞（非整張圖高），不要重複寫入 `collisions`：

- `tree` / `tree_b`：水平膠囊 `72×36` px（樹幹根部交界）
- `fence` / `fence_end`：矩形 `128×24` px（與 128 px 模組段銜接）
- `rock`：`104×42` px 水平膠囊；`rock_b`：`92×36` px 水平膠囊
- `bush`：`116×42` px 水平膠囊
- `flower` / `mushroom`：純裝飾無碰撞（停用 `CollisionShape2D`、`collision_layer = 0`），仍保留於 `EntitiesLayer` 參與 Y-sort

玩家及怪物使用水平膠囊腳底碰撞。自動地圖四邊界不寫入 JSON。

## Example

```json
{
  "version": 1,
  "ground": {
    "width": 15,
    "height": 9,
    "tileSize": 128,
    "defaultTile": 0
  },
  "playerSpawn": {"x": 760, "y": 530},
  "decals": [
    {"id": "clearing_1", "type": "dirt_patch_large", "x": 560, "y": 395, "rotation": -4, "scale": 1.05}
  ],
  "cliffs": [
    {"id": "cliff_u0", "type": "cliff_left", "x": 7, "y": 1},
    {"id": "cliff_u1", "type": "cliff_mid", "x": 8, "y": 1},
    {"id": "cliff_u2", "type": "cliff_right", "x": 9, "y": 1}
  ],
  "props": [
    {"id": "oak", "type": "tree", "x": 240, "y": 350},
    {"id": "flowers", "type": "flower", "x": 310, "y": 325}
  ],
  "spawners": [
    {"id": "camp", "monsterType": "slime", "x": 1120, "y": 540, "maxCount": 3, "respawnSec": 5, "patrolRadius": 180}
  ],
  "collisions": []
}
```

## Editor Round Trip

儲存完整地圖資料，非執行期怪物或玩家狀態。載入先驗證，失敗保留目前場景；成功或編輯後重建，重設玩家／怪物與倒數。

對齊開啟時，道具、貼花及生怪點取最近 128×128 格線交點；碰撞筆與崖壁筆永遠取點擊所在格（同格崖壁覆寫）。貼花可由面板設定旋轉角度。右鍵或橡皮擦依序優先刪除：道具（64 px）→ 生怪點（64 px）→ 碰撞（含點）→ 崖壁格（含點）→ 貼花（96 px），各陣列由最新項目優先。
