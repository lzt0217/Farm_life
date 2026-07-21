# 免费农场像素素材筛选与授权清单

更新时间：2026-07-04

这份清单优先筛选可用于农场生活 / Top-down RPG 的免费像素素材。结论按“能否作为正式项目主美术替换”排序；免费但不可商用的包也列出，方便避免误用。

## 结论

当前执行路线已调整为：**自研生成 TileSet 为主 + Kenney 补件 + OpenGameArt 授权筛选**。原因是 Cozyland / Bloomseed 官方下载在当前环境不可用，不应让主美术路线依赖单一 itch 包。后续执行文档见：

- `assets/third_party/ATTRIBUTION.md`
- `assets/third_party/README.md`
- `docs/art_import_replacement_plan.md`
- `docs/art_route_self_made_kenney_opengameart.md`

Cozyland / Bloomseed 保留为候选，不再作为当前主路线 blocker。

最适合先试导入的是：

1. **Cozyland Exterior Tilesets - RoleyMoth**：外景、四季、海滩、建筑覆盖最完整，16x16，免费且可商用。
2. **Bloomseed - Cocophany**：角色工具动画、动物动画和基础农场件很强，16x16，免费可商用但必须署名。
3. **Tiny Farm RPG Free - Maeve**：规格贴近项目，免费版体量较小；完整版更完整但不是免费。
4. **Kenney Tiny Town / Kenney Isometric Miniature Farm**：CC0，授权最省心，适合作为图标、建筑、过渡期素材或补件。

不建议把 **Sprout Lands 免费版** 或 **Shubibubi Cozy Farm 免费版** 直接用于正式项目，因为它们页面明确写了免费版不可商用；除非只做个人学习，或购买对应完整版本。

## 候选对比

| 素材包 | 来源 | 是否免费 | 是否可商用 | 是否需要署名 | Tile 尺寸 | 四季 | 建筑/室内/NPC | 适配难度 | 推荐程度 |
|---|---|---:|---:|---:|---|---|---|---|---|
| Cozyland Exterior Tilesets | RoleyMoth / itch.io | 是，name your own price | 是 | 不强制，建议署名 | 16x16 | 有，春夏秋冬外景 | 有建筑；室内/NPC 需同系列另包 | 低 | ★★★★★ |
| Bloomseed Free Pixel Art Asset Pack | Cocophany / itch.io | 是 | 是 | 必须署名 | 16x16 | 计划中，当前无完整四季 | 有角色工具动画、鸡、牛；建筑偏少 | 低 | ★★★★☆ |
| Tiny Farm RPG Free | Maeve / itch.io | 是，免费小包 | 页面授权写 full version 可商用；免费包需下载后再核对 | 建议署名 | 16x16 / 32x32 | 页面列出季节作物，免费包体量有限 | 有角色/图标；完整内容多在付费版 | 中 | ★★★★☆ |
| Tiny Ranch Asset Pack | Gustavo Vituri / itch.io | 是 | 是 | 不强制，建议署名 | 8x8 | 无 | 有角色、动物、建筑、作物 | 中高，项目若用 16/32 需重缩放 | ★★★☆☆ |
| Kenney Tiny Town | Kenney | 是 | 是，CC0 | 不需要 | 16x16 | 无 | 有城镇/建筑/地表，NPC 不完整 | 低 | ★★★☆☆ |
| Kenney Isometric Miniature Farm | Kenney / itch.io | 是 | 是，CC0 | 不需要 | 未标明；偏等距，含 top-down tile | 无 | 有农场 tile 和角色 | 高，视角与项目不完全一致 | ★★☆☆☆ |
| Cozy Asset Pack 1.0 | IshtarPixels / OpenGameArt | 是 | 是，CC0 页面也写可商用 | 不强制，建议署名 | 16x16 | 无 | 有小角色和 tile，体量 130+ | 低 | ★★★☆☆ |
| LPC Farm | bluecarrot16 / OpenGameArt | 是 | 是，CC-BY 4.0 | 必须署名 | 多为 LPC 32x32 | 无 | 农场建筑很强，鸡舍/牛棚/风车/围栏等 | 中，风格偏 LPC 而非温暖可爱 | ★★★☆☆ |
| LPC Farming Tilesets | daneeklu / OpenGameArt | 是 | 是，但 CC-BY-SA 3.0 / GPL 3.0 需谨慎 | 必须署名，且有相同方式共享风险 | LPC 32x32 | 无 | 作物、农场、渔业、市集物件多 | 高，许可证复杂 | ★★☆☆☆ |
| Sprout Lands 免费版 | Cup Nooble / itch.io | 是 | 否，免费版不可商用 | 要求署名 | 未明确，16-bit 风格 | 无完整四季 | 基础包有限，完整版更完整 | 中 | 不建议正式项目免费使用 |
| Cozy Farm 免费版 | shubibubi / itch.io | 是 | 否，免费版不可商用 | 不强制，建议署名 | 16x16 风格 | 完整版有雪地更新，免费版有限 | 免费版含少量地表、树、房屋、鸡、作物 | 中 | 不建议正式项目免费使用 |

## 推荐替换路线

### 路线 A：稳妥正式项目路线

主素材用 **Cozyland Exterior Tilesets**，补充 **Bloomseed** 的角色/动物/工具动画，再用 **Kenney Tiny Town** 补少量通用小件。

优点：
- 都可免费用于商业项目。
- 16x16 规格统一，导入 Godot TileSet 成本低。
- 外景、海滩、四季、动物、角色动画能覆盖当前最痛的视觉短板。

风险：
- Bloomseed 需要署名。
- 不同作者色板不同，需要做一次统一调色或只取其中一个作为主风格。

### 路线 B：授权最省心路线

只用 **Kenney Tiny Town + Kenney Isometric Miniature Farm** 做第一轮替换。

优点：
- CC0，几乎没有授权维护负担。
- 适合快速替换程序化占位物。

风险：
- 农场生活感不如 Cozyland/Bloomseed。
- Isometric Miniature Farm 视角混合，可能和当前 top-down 地图不完全合拍。

### 路线 C：LPC 内容规模路线

使用 **LPC Farm + LPC Farming Tilesets** 作为 32x32 主素材。

优点：
- 农场、建筑、作物、渔业、市集素材非常丰富。

风险：
- 授权复杂，尤其 CC-BY-SA / GPL 资产要避免污染整个项目发布策略。
- 视觉更像传统开源 RPG，不如星露谷式温暖细腻。

## 当前项目适配判断

当前项目已有大量程序化 TileSet、独立 overlay、建筑多格化、野外路线奖励点和季节氛围。第一轮替换不要全量搬迁，建议先建一个 `assets/third_party/` 目录，只导入主素材包的：

- grass / dirt / path / water / beach / cliff / snow
- trees / rocks / flowers / mushrooms / shells
- farmhouse / shop / community hall / coop / barn / tackle stall
- chicken / cow / duck / sheep 基础站姿或走路帧

然后用项目现有逻辑逐步把 tile atlas 坐标映射过去。这样不需要一次重做所有地图。

## 授权记录模板

后续真正下载并导入时，建议每个素材包在 `assets/third_party/ATTRIBUTION.md` 记录：

```text
Asset: Cozyland Exterior Tilesets
Author: RoleyMoth
Source: https://roleymoth.itch.io/farm-assets-c
License: Free for commercial and non-commercial projects; no redistribution; attribution appreciated.
Imported files:
- assets/third_party/cozyland_exterior/...
Notes:
- No AI training / NFT / physical products per author page.
```

## 来源链接

- Godot Asset Library: https://godotengine.org/asset-library/
- itch.io Farming + Tileset free listing: https://itch.io/game-assets/free/tag-farming/tag-tileset
- Cozyland Exterior Tilesets: https://roleymoth.itch.io/farm-assets-c
- Bloomseed: https://cocophany.itch.io/bloomseed
- Tiny Farm RPG: https://maevedevs.itch.io/farm-rpg
- Tiny Ranch: https://gvituri.itch.io/tiny-ranch
- Kenney Tiny Town: https://kenney.nl/assets/tiny-town
- Kenney Isometric Miniature Farm: https://kenney-assets.itch.io/isometric-miniature-farm
- Cozy Asset Pack 1.0: https://opengameart.org/content/cozy-asset-pack-10
- LPC Farm: https://opengameart.org/content/lpc-farm
- LPC Farming Tilesets: https://opengameart.org/content/lpc-farming-tilesets-magic-animations-and-ui-elements
- Sprout Lands: https://cupnooble.itch.io/sprout-lands-asset-pack
- Shubibubi Cozy Farm: https://shubibubi.itch.io/cozy-farm
