# 十二种溪鱼素材

使用内置 imagegen 工具生成，没有调用 CLI 或外部 API。原始输出复制为 `game/assets/pixel/fish-atlas.png`。Godot 的 canvas shader 去除品红背景；图片源文件保持原样。图集行距根据空白分隔调整，避免末行的高鱼鳍泄漏到上一行。

最终提示词：

Use case: stylized-concept. Asset type: production sprite atlas for a cozy pixel-art fishing game. Create a precise FOUR COLUMN by THREE ROW atlas, 12 different isolated fish, each centered entirely within its own equal square cell, generous empty margin on every side. Entire canvas 1536x1152. Background must be solid pure magenta #FF00FF everywhere except fish, no ground shadows, no gradients, no text, no gridlines. Every fish is side view facing LEFT, readable friendly silhouette, crisp hand-crafted pixel clusters, colorful warm indie farming RPG inventory item style, dark brown pixel outlines, no blurry smoothing. The species in exact row-major order are: row 1 (1) small warm tan creek minnow with simple tapered body, (2) silver deep-bodied crucian carp with gold fins, (3) bright golden carp with flowing golden fins, (4) pale icy-blue moonlight trout with luminous white spots. Row 2 (5) distinctive white koi with red patches, (6) teal bluegill sunfish with orange belly and tall dorsal fin, (7) silver rainbow trout with pink lateral stripe, (8) olive green largemouth bass with big open mouth. Row 3 (9) dark slate catfish with long whiskers, (10) slender mottled brown loach like a little ribbon, (11) cute round green freshwater pufferfish with small pale spikes, (12) fantasy lavender starry angelfish with long triangular fins and golden star speckles. Keep each fish at most 75% of the cell width and 68% height. All 12 full bodies including fins and whiskers stay inside their cells. Use consistent pixel scale, no magenta in any fish. No labels or decorative elements. Final artwork, not a mockup.

## 替换与重生成约束

当前真实尺寸：1448 × 1086，不应以提示词的请求尺寸代替输出尺寸。

使用位置：`game/scripts/fish_art.gd` 与 `game/shaders/fish_key.gdshader`；4 列、行边界为高的 0、1/3、0.62、1 倍。鱼种顺序与 `fishing_state.gd` 一致。

生成替代图后保持文件名；如尺寸、透明背景或分格改变，同步调整以上裁切/着色器代码。运行 `make test`、`make package` 并检查对应场景截图。完整流程见 [资产入口](README.md)。
