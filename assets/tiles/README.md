# 像素图块资源目录

本目录放置可由美术直接替换的 TileSet atlas。游戏代码会优先读取这些 PNG；缺失或尺寸不匹配时，相关地图脚本会回退到程序化图块。

统一规格见：[像素美术统一规范](../../docs/pixel_art_style_guide.md)。

## 当前 Atlas

- `farm_tiles.png`：`8x9` atlas，每格 `32x32`，用于 `scripts/world/farm_ground.gd`。包含农场地表、耕地、水塘、房屋外观、作物、牧草、鸡舍、牛棚、温室、农场装饰和地表过渡。
- `outdoor_tiles.png`：`80x1` atlas，每格 `32x32`，用于 `scripts/world/outdoor_map.gd`。包含森林/海滩地表、路径、水边、树、石头、沙滩、潮池、采集物、地标、钓点牌和半格/角落/破碎边缘方向变体。
- `interior_tiles.png`：`8x5` atlas，每格 `32x32`，用于 `scripts/world/interior_map.gd`。包含室内地板、墙、床、桌、柜台、日历、电视、储物柜、展示架、商店货物、会馆展台、动物屋草料和生活化小物件。

## 生成命令

```powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
```

正式美术替换时请保持画布尺寸、单格尺寸和 atlas 坐标不变，只替换对应格子的像素内容。
