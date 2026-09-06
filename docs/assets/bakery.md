# Bakery sprite atlas

Generated with the built-in image_gen tool. Final asset: `game/assets/pixel/bakery.png`. Original transparent alpha is preserved; atlas regions are selected at runtime.

## Exact prompt

Use case: stylized-concept. Asset type: one transparent sprite atlas for a cozy pixel farming game. Create a square 2 by 2 atlas with equal quadrants and wide transparent gutters, no text or borders, genuinely transparent background. Top left: a cream linen sack filled with white flour, small wheat emblem. Top right: a wicker tray of three golden baked bread loaves. Bottom left: a friendly short male village customer wearing a muted blue shirt, brown trousers and cap, carrying a small shopping basket, facing front slightly right, full body. Bottom right: the SAME male customer facing front slightly left carrying his basket with bread in it, full body. Crisp hand-placed pixel clusters, warm earthy palette, dark brown selective outlines, 16-bit JRPG farm sprite style; no blur or gradients, no ground plane, no shadow outside sprites. All four sprites must fit fully inside their own equal quadrant, centered with at least 35px empty margin on every side, aligned feet/base for each row. Intended for nearest-neighbor Godot 2.5D billboards, each sprite visually about 64px original pixel-art detail enlarged cleanly. No backgrounds, no lettering, no watermarks.

## 替换与重生成约束

当前真实尺寸：1254 × 1254，不应以提示词的请求尺寸代替输出尺寸。

使用位置：`game/scripts/pixel_art.gd` 的 `bakery_region`；2 × 2 格，底行包含客人的帽子和脚。

生成替代图后保持文件名；如尺寸、透明背景或分格改变，同步调整以上裁切/着色器代码。运行 `make test`、`make package` 并检查对应场景截图。完整流程见 [资产入口](README.md)。
