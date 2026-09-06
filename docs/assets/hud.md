# HUD icon generation

Generated with the built-in `image_gen.imagegen` tool on 2026-09-06. The PNG was copied unchanged, preserving alpha, to `game/assets/pixel/hud-icons.png`. Its actual dimensions are 1254 × 1254; inspected row gutters are used by `ValleyHUD.icon_texture` so icons are not clipped by the requested equal grid.

Final prompt:

```
Use case: stylized-concept. Asset type: transparent pixel-art game HUD icon atlas for an original warm pastoral farming RPG. Create one square 1024x1024 RGBA PNG with genuine transparent background, precisely FOUR columns and FOUR equal rows, 16 separate icons centered in equal cells. Each icon must fit within the central 65% of its cell with generous transparent gutters, NO overlaps. Row 1 left to right: tied linen seed bag with wheat emblem; tied linen seed bag with carrot emblem; tied linen seed bag with pumpkin emblem; wicker harvest basket overflowing with golden wheat. Row 2: cream envelope with red wax seal; sturdy brown leather backpack; small steel hammer crossed with wooden plank; hourglass with golden sand. Row 3: single round gold coin stamped with a small leaf; cheerful golden sun disk; brass cogwheel; small ivory keyboard with muted brown keys. Row 4: red heart with small highlight; turquoise watering can; tiny green sprout with two leaves; a silver padlock. Style: consistent crisp hand-drawn 32x32 logical pixel icons enlarged using nearest-neighbour, readable bold silhouettes, warm cream/ochre/copper/moss green palette, dark brown 1-pixel outlines, restrained two-tone shading, cute polished classic farm RPG inventory art. Orthographic icon view. Absolutely no lettering, numbers, UI panels, border frames, checkerboard, photorealism, gradients, blur or shadows outside icon silhouettes. All sixteen icons exactly same visual scale. Important: equal grid rows, each object wholly within its own cell.
```

## 替换与重生成约束

当前真实尺寸：1254 × 1254，不应以提示词的请求尺寸代替输出尺寸。

使用位置：`game/scripts/hud.gd` 的 `icon_texture`，4 列、非等高行，nearest 采样。

生成替代图后保持文件名；如尺寸、透明背景或分格改变，同步调整以上裁切/着色器代码。运行 `make test`、`make package` 并检查对应场景截图。完整流程见 [资产入口](README.md)。
