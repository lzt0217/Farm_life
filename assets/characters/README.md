# 角色资源目录

本目录放置玩家、NPC 和工具动作相关资源。统一规格见：[像素美术统一规范](../../docs/pixel_art_style_guide.md)。

## 当前占位图

- `player_placeholder.png`：`4` 行 x `3` 列，每帧 `32x48`。
- `player_sprite_frames.tres`：玩家 `AnimatedSprite2D` 使用的 SpriteFrames 资源。
- `tool_actions_placeholder.png`：`7` 种工具 x `4` 个方向 x `3` 帧，每帧 `48x48`。
- `tool_actions_sprite_frames.tres`：工具动作 `AnimatedSprite2D` 使用的 SpriteFrames 资源。

## 玩家帧顺序

行顺序：

1. 下
2. 上
3. 左
4. 右

列顺序：

1. 站立
2. 行走帧 A
3. 行走帧 B

## 工具动作命名

工具动作动画名格式为 `工具_方向`，例如：

- `hoe_down`
- `seed_left`
- `water_up`
- `harvest_right`
- `axe_down`
- `pickaxe_left`
- `scythe_right`

后续替换正式角色动画时，请保持画布尺寸、行列布局、帧尺寸和动画命名不变。
