# 像素图块资源管线

由以下命令生成：

```powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
```

统一规格源头：

- 文档：`docs/pixel_art_style_guide.md`
- 代码：`scripts/art/pixel_art_spec.gd`

## Atlas

- `farm_tiles.png`：`8x9` atlas，每格 `32x32`，用于 `scripts/world/farm_ground.gd`。
- `outdoor_tiles.png`：`80x1` atlas，每格 `32x32`，用于 `scripts/world/outdoor_map.gd`。
- `interior_tiles.png`：`8x5` atlas，每格 `32x32`，用于 `scripts/world/interior_map.gd`。

## 替换规则

保持画布尺寸、单格尺寸和图块坐标不变。美术可以直接替换 PNG 中的单元格，地图代码会继续读取同一套坐标。

第一版覆盖重点：农场地表、耕地、水、道路、树、石头、钓点牌、森林/海滩采集物、温室、动物建筑、自然细节、地表过渡图块和室内生活化小物件。
