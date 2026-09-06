# 溪边小憩素材

使用内置 imagegen 工具生成；未调用 API / CLI。生成结果原样复制为 `game/assets/pixel/creek-retreat.png`，Godot 使用 nearest 过滤。浮标、计时、收竿区间和鱼类图鉴由游戏实时绘制，不在背景图中烘焙。

最终提示词：

Use case: stylized-concept. Asset type: finished wide 16:9 pixel-art fishing scene backdrop for a cozy desktop farming game. Primary request: an original tranquil creek-side fishing spot belonging to a small pastoral valley. High-quality crisp hand-placed-looking pixel clusters, warm muted olive greens and teal water, earthy amber wooden dock, detailed wildflowers and reeds. Fixed elevated oblique RPG view. Composition: little wooden fishing dock enters from lower left toward center-left, a tiny blue-overalls brown-haired farmer sits on dock with rod pointing toward center of water; water fills central 55 percent, soft irregular banks and green meadow with willow trees frame edges; upper-right distant small watermill connects this location to the farm world. Main fishing water around 58 percent horizontal / 52 percent vertical must be calm and free of baked bobbers for animated game overlay. Sunny peaceful late afternoon, atmospheric depth while all pixels are sharp, no blur, no depth of field. No text, no UI, no frame, no watermark. Landscape 1536x864 or closest wide aspect. This is background artwork only, game controls will be overlaid outside scene.

## 替换与重生成约束

当前真实尺寸：1672 × 941，不应以提示词的请求尺寸代替输出尺寸。

使用位置：`game/scripts/fishing_view.gd`；抛竿水面、钓竿顶点、浮标和鱼线位置都依赖背景构图，替换后需联调点击区。

生成替代图后保持文件名；如尺寸、透明背景或分格改变，同步调整以上裁切/着色器代码。运行 `make test`、`make package` 并检查对应场景截图。完整流程见 [资产入口](README.md)。
