# Map Schema

UTF-8 JSON，`scripts/map_data.gd` 是載入／驗證／序列化入口。未知欄位保留。version 範例為 1，目前沒有版本遷移。

## Coordinates

左上 (0,0)，X 向右、Y 向下；除 cell 外均為世界像素。128×128 方格，無等距投影。道具、玩家、怪物位置為腳底。Sprite 偏移 `(0,-0.4*height)` 等效 anchor=(0.5,0.9)。

## Fields

| 欄位 | 型別 | 規則 |
| --- | --- | --- |
| ground | object | 必填 |
| ground.width / height | integer | 1–128，格數 |
| ground.tileSize | integer | 固定 128 |
| ground.defaultTile | integer | 固定 0，ground.svg 鋪滿矩形 |
| playerSpawn | object | 必填，數值 x/y，世界像素 |
| props | array | 必填，最多 4096 項 |
| props[].id | string | 非空，與全圖所有道具、生怪點、碰撞 id 唯一 |
| props[].type | string | tree、fence、rock |
| props[].x / y | number | 腳底像素 |
| spawners | array | 必填，最多 4096 項 |
| spawners[].id | string | 全圖唯一 |
| spawners[].monsterType | string | slime |
| spawners[].x / y | number | 中心像素 |
| spawners[].maxCount | integer | 1–32，初始立即生成此數量 |
| spawners[].respawnSec | number | ≥0.1 秒，低於上限時每次倒數補一隻 |
| spawners[].patrolRadius | number | 1–4096 像素，巡邏圓半徑；初始偏移最多 48 px |
| collisions | array | 必填，最多 4096 項 |
| collisions[].id | string | 全圖唯一 |
| collisions[].type | string | cell 或 rect |
| cell.x / y | integer | 格座標，(2,5) 即 Rect2(256,640,128,128) |
| rect.x / y | number | 矩形左上像素 |
| rect.width / height | number | 正數像素尺寸 |

所有數值有限。道具另自動建立腳底矩形碰撞：tree 66×24、fence/rock 100×24；不要重複寫入 collisions。玩家及怪物使用水平膠囊腳底碰撞。自動地圖四邊界不寫入 JSON。

## Example

```json
{
  "version": 1,
  "ground": {"width": 15, "height": 9, "tileSize": 128, "defaultTile": 0},
  "playerSpawn": {"x": 720, "y": 570},
  "props": [{"id": "oak", "type": "tree", "x": 256, "y": 300}],
  "spawners": [{"id": "camp", "monsterType": "slime", "x": 1120, "y": 570, "maxCount": 3, "respawnSec": 5, "patrolRadius": 200}],
  "collisions": [
    {"id": "cell1", "type": "cell", "x": 2, "y": 5},
    {"id": "area1", "type": "rect", "x": 480, "y": 760, "width": 320, "height": 130}
  ]
}
```

## Editor Round Trip

儲存完整地圖資料，非執行期怪物或玩家狀態。載入先驗證，失敗保留目前場景；成功或編輯後重建，重設玩家／怪物與倒數。

對齊開啟時，道具及生怪點腳底取最近格線交點；碰撞筆永遠取點擊所在格。放置限制於地圖範圍。右鍵或橡皮擦刪除附近 64 px 的道具／生怪點，或包含點擊位置的碰撞。優先道具、生怪點、碰撞，各陣列內由最新項目優先。矩形可載入及刪除，畫筆僅建立 cell。
