# Farm Life

一个使用 Godot 4 制作的俯视角像素农场生活游戏原型。项目把农场经营、矿洞探索、钓鱼、蟹笼、动物、料理加工、NPC 社交、四季节日和旧会馆修复放在同一条第一年生活循环里。

当前目标不是复刻某一款商业游戏，而是建立一个可持续扩展的农场世界：每天有可安排的路线，季节会改变内容，长期目标会改变地图，收集和关系推进会在场景中留下反馈。

## 当前状态

- **农场**：耕地、播种、浇水、作物成长、收获、牧草、资源点、出售箱、温室和房屋升级。
- **动物**：鸡、鸭、牛、山羊、绵羊；动物屋、草料、喂食、抚摸、心情、产物和室内可见动物。
- **钓鱼**：农场池塘、城镇池塘、河流、海边浅滩和矿洞地下湖；鱼类行为、追鱼条、鱼竿等级、鱼饵、浮标、图鉴和传说鱼。
- **蟹笼**：普通/强化蟹笼、水域容量、鱼饵、垃圾率、水产掉落、批量收取、维护包和水产收集奖励。
- **矿洞与野外**：矿洞楼层、宝藏层、城镇、森林、山路、海滩、旧桥、潮池、隐藏林地和洞穴回路。
- **社交**：5 位 NPC 的日程、生日、礼物偏好、好感、连续关系事件、组合事件和场景演出。
- **旧会馆**：农业、矿物、鱼类、动物产品、料理、社交 6 组修复目标，以及温室、矿洞捷径、钓具折扣和自动喂食等世界奖励。
- **节日**：四季节日场景、季节摊位、提交/评分活动，以及春芽接花、夏夜投环、秋收分拣、冬灯点灯四个小游戏。
- **加工与料理**：腌制台、奶酪压制器、织布机、熏鱼架和料理配方，接入背包、出售箱、任务和经济基准。
- **开发工具**：钓鱼调参、实测日志、调参历史、节日重试玩、节日选择器和 UI/世界截图回归。

项目仍是独立原型，部分 NPC、建筑和环境资源保留程序化兜底；最终美术还需要继续替换为手绘逐帧资产。

## 运行项目

要求：Godot `4.6.3` 或兼容的 Godot 4 版本。Windows PowerShell 仅用于运行一键回归脚本。

~~~powershell
godot --path .
~~~

项目主场景是 `res://scenes/ui/title_screen.tscn`。默认视口为 `1280x720`，渲染器使用 Godot Compatibility 模式。

## 常用操作

| 操作 | 默认按键 |
| --- | --- |
| 移动 | `WASD` / 方向键 |
| 使用当前工具、确认交互 | 空格 / 鼠标左键 |
| 播种 | `E` / 鼠标右键 |
| 浇水 | `F` / 鼠标中键 |
| 收获 | `R` |
| 切换种子 | `T` |
| 进食 / 睡觉 | `Y` / `N` |
| 放入出售箱 / 打开商店 | `B` / `G` |
| 制作 / 箱子 | `C` / `X` |
| 放置选择 / 旋转 / 取消 | `V` / `Z` / `Q` |
| 快捷栏 | `1` - `7` |
| 背包 / 任务日志 / 钓具 | `I` / `J` / `U` |
| 暂停 / 设置 | `Esc` / `K` |
| 保存 / 读取 / 切换语言 | `P` / `O` / `L` |

设置面板可以重新绑定主要操作，交互提示会读取当前按键绑定。

## 开发调试快捷键

只在 debug 构建中生效：

| 按键 | 用途 |
| --- | --- |
| `F3` | 钓鱼调参叠层：鱼名、难度、行为、捕获条、成功率和售价 |
| `F4` | 钓鱼实测/历史/配置工具页 |
| `F5` | 热重载 `data/fishing_tuning_overrides.json` |
| `F6` | 节日开发选择器，直接试玩任意季节小游戏 |

F6 启动的小游戏是无奖励重试玩，不改变正式成绩和存档。面板支持查看实测批次、导出备份和确认清空当前批次。

## 内容与数据

新增内容优先写入 `data/content/`，不要继续把大块定义塞进 `FarmScene`：

| 文件 | 内容 |
| --- | --- |
| `crops.json` | 作物、种子、成长天数、售价和季节 |
| `fish.json` | 鱼类、水域、天气、时间、稀有度和行为参数 |
| `npcs.json` | NPC 身份、生日、礼物偏好和基础信息 |
| `npc_relation_events.json` | NPC 连续关系事件 |
| `npc_group_events.json` | NPC 组合事件、站位和对白 |
| `festivals.json` | 四季节日、提交目标、小游戏和奖励 |
| `quests.json` / `board_quest_templates.json` | 普通任务和公告板模板 |
| `cooking_recipes.json` | 料理原料、成品、售价和解锁条件 |
| `artisan_stations.json` | 加工设施、配方、加工时间和解锁条件 |
| `crafting_recipes.json` | 制作台配方和材料需求 |

`scripts/systems/content_catalog.gd` 负责读取和校验内容 JSON。公告板、动物、NPC 日程、野外发现、钓鱼调参和节日试玩分别由独立服务承担；`scripts/world/farm_scene.gd` 主要负责场景编排、状态同步和交互入口。

## 美术资源管线

统一规格：

- 地图 Tile：`32x32`；玩家/NPC 帧：`32x48`；工具/动物帧：`48x48`；作物帧：`32x32`。
- 使用 nearest 采样，避免像素素材运行时模糊。
- 默认光源从左上方来，阴影偏右下，常规描边为 `1 px`。
- 玩家走路 6 fps、动物待机 4 fps、作物摆动 4 fps；动画位移使用整数像素。

主要资源：

- `assets/tiles/farm_tiles.png`、`outdoor_tiles.png`、`interior_tiles.png`：农场、野外和室内 atlas。
- `assets/characters/player_v1.png`：玩家四方向站立/行走帧。
- `assets/characters/tool_actions_sprite_frames.tres`：工具动作帧。
- `assets/animals/animals_v1.png`：鸡、鸭、牛、山羊、绵羊 atlas。
- `assets/crops/crops_v1.png`：7 种作物的成长和枯萎 atlas。

重新生成当前自研角色、动物和作物 atlas：

~~~powershell
godot --headless --path . -s res://scripts/tools/generate_character_animation_assets.gd
~~~

重新生成地图 Tile atlas：

~~~powershell
godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd
~~~

替换正式美术时保持帧尺寸、行列顺序和 atlas 坐标不变。具体映射见 `docs/pixel_art_style_guide.md`、`docs/art_atlas_mapping_farm.md`、`docs/art_atlas_mapping_outdoor.md` 和 `docs/art_import_replacement_plan.md`。

第三方资源授权记录位于 `assets/third_party/`。Kenney Tiny Town 的来源和归属见 `assets/third_party/ATTRIBUTION.md`；没有明确授权的素材包不作为项目主素材依赖。

## 节日实测与钓鱼调参

### 节日试玩

真实节日试玩记录写入：

~~~text
user://festival_minigame_playtest_log.csv
~~~

F6 面板支持无奖励重试玩、查看样本数/均分/平均耗时/最近模拟档位、导出当前批次和确认清空当前批次。备份位于 `user://festival_playtest_backups/`，清空不会删除已经导出的备份。

节日平衡基准：

~~~powershell
godot --headless --path . -s res://scripts/tools/festival_minigame_balance_benchmark.gd
~~~

输出：`reports/economy/festival_minigame_balance.md` 和 `reports/economy/festival_minigame_balance.json`。

### 钓鱼调参

覆盖配置位于 `data/fishing_tuning_overrides.json`。F5 重新读取配置，F4 查看实测分析、历史写入和当前覆盖字段。调参历史位于：

~~~text
reports/economy/fishing_tuning_history.md
reports/economy/fishing_tuning_history.json
~~~

钓鱼试玩分析：

~~~powershell
godot --headless --path . -s res://scripts/tools/fishing_playtest_analysis.gd
~~~

输出：`reports/economy/fishing_playtest_analysis.md`。

## 测试与基准

解析项目：

~~~powershell
godot --headless --path . --editor --quit
~~~

完整回归：

~~~powershell
.\scripts\tools\run_regression_suite.ps1
~~~

跳过截图，只运行逻辑和基准：

~~~powershell
.\scripts\tools\run_regression_suite.ps1 -SkipScreenshots
~~~

一键回归覆盖数据回归、UTF-8 审计、UI 冒烟、四季内容、节日平衡、森林/海滩路线与 NPC 到访、野外日常收益、钓鱼/蟹笼/加工/会馆经济、项目加载和农场场景加载。

截图回归：

~~~powershell
godot --path . -s res://scripts/tools/ui_visual_regression.gd
~~~

~~~powershell
godot --path . -s res://scripts/tools/world_visual_regression.gd
~~~

截图输出到 `reports/ui_regression/` 和 `reports/world_visual/`。世界截图包含农场、玩家动作帧、作物 atlas、动物屋、城镇、森林、海滩、洞穴和矿洞观察点。

主要基准脚本：

~~~powershell
godot --headless --path . -s res://scripts/tools/seasonal_content_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/outdoor_exploration_pacing.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/outdoor_npc_schedule_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/outdoor_daily_value_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/fishing_economy_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/crab_pot_economy_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/artisan_economy_benchmark.gd
~~~

~~~powershell
godot --headless --path . -s res://scripts/tools/community_phase_two_balance.gd
~~~

报告位于 `reports/economy/` 和 `reports/world/`。测试可能输出 `settings.cfg Unexpected EOF`，因为数据回归会主动制造损坏配置验证自动修复；只要最终返回 PASS，该日志是预期行为。

## 代码约定

- 新增作物、鱼、NPC、节日、任务、料理或配方时优先修改 `data/content/`。
- 场景脚本负责编排，规则和数据尽量放到服务或内容目录。
- 新增 UI 优先复用 `scripts/ui/ui_theme.gd`，接入字体缩放、对比度和色弱设置。
- 状态服务负责数据和规则，地图节点负责显示，UI 面板负责交互反馈。
- 注释说明原因、状态边界或存档兼容规则，避免重复描述代码本身。
- 新增资源必须明确尺寸、采样方式、授权和替换映射。
- 修改经济参数后运行对应基准；修改地图、动画或 UI 后运行对应视觉回归。

## 已知边界与后续方向

- 玩家、动物和作物已有第一版静态 atlas，但仍属于自研 v1，后续需要更细的逐帧手绘、表情和季节变体。
- NPC 世界站姿、头像、室内物件和天气/水面仍有部分程序化兜底，应继续提高逐帧资产覆盖率。
- 当前地图已经形成农场、城镇、森林、海滩、矿洞和洞穴回路，但空间规模与事件密度仍低于完整商业农场模拟游戏。
- 后续重点应放在第一年内容纵深、角色连续事件、季节差异、场景动画和路线节奏，而不是无边界增加新系统。
