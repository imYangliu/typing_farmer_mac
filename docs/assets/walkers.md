# 角色身份参考图的原始制作记录

当前游戏使用 [新版四帧动作图](walking-animation.md)。本文原图仅作为人物身份与画风参考，不再由游戏加载。

Built-in image_gen was used to create the atlas and edit its background. Final generated file is copied without pixel edits to `docs/assets/references/walkers-reference.png`. The attempts at transparent output contained opaque checkerboard pixels, so the final edit uses a magenta key that the Godot character shader discards at runtime.

## Generation prompt

Use case: stylized-concept. Asset type: one transparent 4x4 sprite atlas for a cozy 16-bit pixel farming game, exact 16 equal cells, no labels or grid lines. Each cell contains a single full body character sprite, crisp hand placed pixel clusters, chunky clean pixels, warm earthy palette and selective dark brown outlines, no blur, no gradients, no shadows outside sprite. All sprites identical scale and aligned feet, with at least 25 pixels clear transparent margin in each cell. Top two rows are the SAME playable young farmer: short chestnut hair, straw hat with a blue ribbon, BLUE overalls over cream shirt, small brown boots. Row 1 cells left to right: front walking pose A, front walking pose B, back walking pose A, back walking pose B. Row 2: left walking A, left walking B, right walking A, right walking B. Bottom two rows are the SAME hired adult farm worker, a different person: dark hair, green cap, RUST ORANGE work shirt, dark brown dungarees, carrying small harvest basket. Row 3: front walking A, front walking B, back walking A, back walking B. Row 4: left walking A, left walking B, right walking A, right walking B. Keep silhouette, clothing, and body proportions consistent across each character's 8 frames. Alternating walk poses must clearly alternate feet. Genuinely transparent background, no text, no scenery, no watermarks. Each sprite should have the detail level of a 32x48 pixel JRPG sprite enlarged using nearest neighbor, not high definition painting. This is a single game asset sheet, not a poster.

## Final background edit prompt

precise-object-edit. Preserve all 16 pixel characters exactly, same positions and 1024x1536 canvas. Replace the grey/white checkerboard background completely with one FLAT PURE MAGENTA #FF00FF chroma-key background. No gradients, no glows, no white or grey backgrounds. Pixel edges must meet pure magenta directly, no antialiasing, no magenta mixed into character outlines. This is a chroma-key sprite sheet for a game engine. Only background changes, all characters stay unchanged.

## 替换与重生成约束

当前真实尺寸：1024 × 1536，不应以提示词的请求尺寸代替输出尺寸。

使用位置：新版图集生成时的角色身份参考；游戏当前动作配置见 `walking-animation.md`。

生成替代图后保持文件名；如尺寸、透明背景或分格改变，同步调整以上裁切/着色器代码。运行 `make test`、`make package` 并检查对应场景截图。完整流程见 [资产入口](README.md)。
