# 绘本溪边与村庄

2026-12-12。溪边以农田里的面包房、苹果树和阿麦为视觉参照。十张原图来自本机 Antigravity CLI（`agy`）内置的 `image-generator`。每次在单独的临时目录中给出一张参考图，请求工具优先使用 Nano Banana 3。接口没有提供版本选择，也没有回传实际图像模型版本。所有原图均按原始文件内容复制，保留来源信息。运行时无需联网。

## 文件和迭代

每项生成一次。先画浅滩，以浅滩为底图替换远景得到深潭、水车湾，再对三张白天图分别做夜景编辑。农场夜景沿用[去掉阿麦的空底图](storybook-motion.md)，让夜间的阿麦也能单独活动。鱼和村庄各自参考原界面图集。村庄图集作为下一轮建设小景的角色与建筑参考。

| 用途 | 参考 | 输出 | 实测像素 | SHA-256 前 12 位 |
| --- | --- | --- | --- | --- |
| 芦苇浅滩 | [meadow.png](../../game/assets/storybook/meadow.png) | [shallows.jpg](../../game/assets/storybook/shallows.jpg) | 1344×756 RGB | `c90dac59251a` |
| 桥下深潭 | [shallows.jpg](../../game/assets/storybook/shallows.jpg) | [bridge.jpg](../../game/assets/storybook/bridge.jpg) | 1344×756 RGB | `c476f847c160` |
| 水车湾 | [shallows.jpg](../../game/assets/storybook/shallows.jpg) | [bay.jpg](../../game/assets/storybook/bay.jpg) | 1344×756 RGB | `29403c771eba` |
| 浅滩夜景 | [shallows.jpg](../../game/assets/storybook/shallows.jpg) | [shallows-night.jpg](../../game/assets/storybook/shallows-night.jpg) | 1344×756 RGB | `2061aeb389fe` |
| 深潭夜景 | [bridge.jpg](../../game/assets/storybook/bridge.jpg) | [bridge-night.jpg](../../game/assets/storybook/bridge-night.jpg) | 1344×756 RGB | `c16b3091cef9` |
| 水车湾夜景 | [bay.jpg](../../game/assets/storybook/bay.jpg) | [bay-night.jpg](../../game/assets/storybook/bay-night.jpg) | 1344×756 RGB | `67b487b57ac7` |
| 农场夜景 | [meadow-plate.jpg](../../game/assets/storybook/meadow-plate.jpg) | [meadow-night.jpg](../../game/assets/storybook/meadow-night.jpg) | 1344×756 RGB | `c69ebf840086` |
| 十二种溪鱼 | [ui-icons.png](../../game/assets/storybook/ui-icons.png) | [creek-fish.png](../../game/assets/storybook/creek-fish.png) | 1152×864 RGBA | `96fd7321c2ee` |
| 村庄插图 | [ui-icons.png](../../game/assets/storybook/ui-icons.png) | [village.png](../../game/assets/storybook/village.png) | 1152×864 RGBA | `23f7278f2aac` |
| 建设场景 | [village.png](../../game/assets/storybook/village.png) | [courtyard.png](../../game/assets/storybook/courtyard.png) | 1024×1024 RGBA | `598a73dad7d9` |

## 裁切与动画

- 三处钓点都把原画整幅映射到 1440×900 逻辑画布。不要单独居中裁切夜景。六张画里农夫握竿的点都在逻辑坐标 (445,598) 附近。[fishing_view.gd](../../game/scripts/fishing_view.gd) 的 `HAND`、`WATER` 与鱼群中心必须一起校对。浅滩、深潭、水车湾的可点水面依次为 (505,390,733,333)、(505,470,740,252)、(503,432,657,286)，每组为左上角和宽高。
- 竿、线、浮漂、鱼影、溅水、亮点、咬钩计时圈与张力弧由 Godot 绘制。回摆后浮漂在 0.47 秒内飞至落点。收线中浮漂被拉向码头。成功时鱼从上一帧的水面位置跃向卡片，飞行 0.56 秒。第一轮直接截图遇到卡片先于入账显示零金币的问题。调整为收到本次奖励后再显示卡片，返程水波只播效果。
- [鱼图集](../../game/scripts/fish_art.gd)与[村庄图集](../../game/scripts/village_art.gd)均按四列三行、每格 288×288、从左到右再向下裁切。Godot 读取原图确认透明通道，按整格线性采样，用 mipmap 减少手册和按钮缩小时的闪烁。无需品红剔除。鱼的顺序与 `FishingState.FISH` 一致。
- 村庄图集依次为水车、集市、面包房、面包篮、诺拉、收成箱、种植键、阿麦、鱼竿、手册、农舍、来信。建设图集两列两行，格宽高均为 512，依次为备料台、开炉、早餐会、水车。面包房三阶段共用草地右下角的交互区域。水车出现在左侧。修好或交付后才启用对应入口。蒸汽与溪风由 [storybook_farm.gd](../../game/scripts/storybook_farm.gd) 绘制。
- 农场夜景整图绘制，直接叠加阿麦的原动画。仅在白天覆盖原画的狗。昼夜共用农田、点击区和操作栏。
- [sprite_test.gd](../../game/tests/sprite_test.gd) 读取 PNG，检查每格内容、四边留白、六张背景的尺寸与可点鱼群。重新生成后执行 `make test`、`make package`，检查默认分辨率和 960×600 小窗。

## 生成指令

传给 `agy` 的首行是 `Reference: <临时目录内参考图的绝对路径>`。第二行按下列两种格式选择，第三行是各项的完整生图提示词。生成工具未返回版本证据。下列文字是传给工具的请求记录。

### 背景指令

> Use Antigravity's built-in image-generator / generate_image tool exactly once with the attached reference path (absolute path in this directory). Prefer the newest Nano Banana 3, opaque 16:9 illustration, no alpha. If your image tool lets you choose the version, select Nano Banana 3. If it doesn't, use the built-in image tool anyway and report model as unverified unless explicitly returned by the image tool. DO NOT use any external API, websites, terminal, scripts, or tools other than viewing this reference and delegating once to the built-in image-generator for this asset. No other file edits. Report the absolute local output image path, actual image model evidence (separate from chat model) and whether transparency option was available. Use this exact prompt verbatim for the image:

### 图集指令

> Use Antigravity's built-in image-generator / generate_image tool exactly once with the attached reference path (absolute path in this directory). Prefer the newest Nano Banana 3, transparent background RGBA PNG if supported. If your image tool lets you choose the version, select Nano Banana 3. If it doesn't, use the built-in image tool anyway and report model as unverified unless explicitly returned by the image tool. DO NOT use any external API, websites, terminal, scripts, or tools other than viewing this reference and delegating once to the built-in image-generator for this asset. No other file edits. Report the absolute local output image path, actual image model evidence (separate from chat model) and whether transparency option was available. Use this exact prompt verbatim for the image:

### 芦苇浅滩

> A full bleed original painted landscape for a cozy fishing game. Widescreen 16:9. Match the supplied picture book EXACTLY in shapes, palette, and cheerful tactile gouache grain. Warm morning sunlight from top left, bright chartreuse meadows, layered jade trees with simple round shapes, powder blue sky, distant hills. No outlines. Charming hand cut organic forms, soft, deliberately simple, no realism. We are looking across an inviting bend in a creek in the same valley. Elevated three-quarter view looking down at the water from the near bank. Water is the main subject, bright and saturated turquoise with gentle ripples and caustics, pale mint by edges. Water fills the whole central and lower 70 percent of image. Crucial: leave a wide quiet uninterrupted pool clear for live game play from x=25% to 90%, y=32% to 82%. Small clusters of lily pads, white-yellow daisies and tall rushes only around edges. A short honey-colored timber pier enters diagonally from lower LEFT edge, ending at x=19%, y=68%. On the tip sits a tiny straw-hatted farmer in blue overalls, back to viewer, looking right at the water, hands together at lap on right side. The farm's little orange and cream spaniel sits to their left, same direction. The two figures together occupy at most 16 percent width. Leave out the fishing rod, line and float as we animate them in code. NO FISH in the water. No text, borders, buttons, graphics or UI. This scene is the reed shallows. Lush rushes and chestnut cattails frame the near shore. A cluster of three small sweet yellow ducklings by the reeds at far left. The far bank has a single distinctive large orchard tree full of red apples and a short white fence disappearing into the hills. In the far distance a tiny cottage with a red tiled roof. A serene summer picnic feel.

### 桥下深潭

> Edit this exact 16:9 fishing game painting into another scene in the same valley. Keep PRECISely identical little straw-hat farmer, spaniel puppy and left pier exactly in place. Same cheerful gouache paint texture shapes and palette as the reference. Retain unobstructed clear turquoise water for live gameplay from x=35% to 88%, y=44% to 83%. No fishing rod, fish, bobber, people other than farmer, line, UI or text. Change the entire landscape behind them. Remove ducks, apple tree, fence, reeds and bakery. This is the deep pool below the old stone bridge. A quaint mossy grey stone arch bridge with a few purple flowers cascading down, spanning the stream in the upper left, winding into rolling green hills. A magnificent weeping willow with yellow green leaves hangs across the right bank. Lovely cool teal water, colorful blooming purple and blue hydrangeas, a few rocks and ferns at edges. A single tiny blue kingfisher up on a branch. Blue sky with white clouds. Sunlight on a fresh morning.

### 水车湾

> Edit this exact 16:9 fishing game painting into another scene in the same valley. Keep PRECISely identical little straw-hat farmer, spaniel puppy and left pier exactly in place. Same cheerful gouache paint texture shapes and palette as the reference. Retain unobstructed clear turquoise water for live gameplay from x=35% to 88%, y=44% to 83%. No fishing rod, fish, bobber, people other than farmer, line, UI or text. Change the entire landscape behind them. Remove ducks, apple tree, fence, reeds and bakery. This is the mill pool. A rustic idyllic cream stucco WATERMILL with red tile roof, blue shutters, a huge brown wooden paddle wheel and a little stream foaming into the lake on the far right bank. The mill is a hero landmark with its wheel clearly visible. Waving fields of golden wheat beyond, warm sunny summer afternoon light. Rich jade turquoise water. Clusters of cheerful tall sunflowers at edges of foreground framing the scene, water lilies.

### 浅滩、深潭和水车湾夜景（逐张使用各自白天参考图）

> Turn this exact picture into the moonlit night version of the SAME picture-book fishing scene. Color and light edit ONLY. Keep the camera and EVERY object exactly as in the source, in particular the seated farmer's hands in the same spot, same spaniel, same pier and skyline. No printed words, NO fishing rod, fish or UI. Same hand painted chunky rounded gouache style. Luminous storybook NIGHT with a deep indigo sky, fine glittering stars, pale golden crescent moon, glowing window light if applicable, lovely cool peacock teal water with moonlit ripple accents, soft moonlight on land, a few golden fireflies, warm glow from a tiny orange lantern at the left end of the pier. Maintain good visibility. Keep the center lake quiet and clear for live game play. Full bleed 16:9.

### 农场夜景

> Make the evening color and light variation of this EXACT flat game landscape, keeping the composition fixed. The same original storybook artwork with rounded shapes and gouache grain. Identical empty field and apple trees and bakery. Absolutely NO animals or people. Nighttime like a cozy picture book. Tiny golden stars in a deep blue narrow strip of sky and a few glinting fireflies, moonlit blue-green hills and the wide grassy meadow in deep teal with rich verdant hues. The bakery window and hanging lantern glow invitingly in warm honey yellow lighting the dirt path and the front lawn. Keep the grass at center simple and empty, no speckles, objects or lights in the entire central field as it's reserved for an overlay with gameplay. Only the edges of the meadow have little flowers. No words, animals, farmer, dog, crops, letters, UI, moon or keyboard. Same 16:9 full-bleed.

### 十二种溪鱼

> Make a single production-ready transparent 4:3 sprite atlas for a cozy picture-book fishing game. Follow the same hand painted warm, textured gouache style and soft rounded shapes as the supplied reference icons, with cheerful colors, soft light from above, tiny highlights, gentle color gradients and a large very dark brown eye with a glint. NO pixel art, no thick stroke. Exactly TWELVE distinct lovable freshwater fish, side views, noses facing LEFT, ONE whole fish in each equal cell of a precise grid of 4 columns by 3 rows. Each fit to 78% of its square cell width and 76% height, never crossing into another cell, broad transparent padding between them. Each a unique silhouette with large graceful fins. Reading left to right: row one: a tiny pale amber ricefish with lemon fins, a plump SILVER crucian carp, a vivid rich GOLD koi carp with flowing orange tail, a luminous moonlight trout with lilac and pale blue speckles. Row two: a white Japanese koi with three very bold vermilion patches, a round tropical bluegill sunfish with blue gill and yellow tummy, a sleek blue-green rainbow trout with a PINK side stripe and dark spots, a bigmouthed olive green bass with bold side stripe. Row three: a dark slate-blue whiskered catfish, a long sandy tan speckled loach, a little round green pufferfish with dark green spots and a cream belly, a spectacular indigo and lavender starry angelfish with golden stars on its body and long flowing fins. Charming and collectible. True transparent alpha background. NO labels, water, scenery, bubbles, borders, letters, marks, ground, shadow, extra objects, checkers or numbers.

### 村庄插图

> Create a SINGLE transparent PNG game icon atlas. Same original picture-book farm game, kind rounded shapes, transparent true alpha. Match the reference's warm textured watercolor-gouache, visible soft speckles, cheerful honey-and-leaf palette, minimal outlines, gentle upper-left light. EXACTLY 12 hand-painted illustrations evenly arranged in 4 columns by 3 rows, landscape canvas 4:3. Each one centered, independent complete object in its square cell with 12% empty padding all around. No frames, no ground, no shadow, no words, letters or numbers, no extra dots. Rich generous clear proportions, each little vignette readable even as a 64px icon. Row 1: a cream cottage watermill with terracotta roof and big wooden paddle wheel; an inviting wooden market stall with green and white striped canopy, carrots and squash; a tiny cream bakery with a red roof, red and white awning and bread in window; a wicker basket of three freshly baked golden bread loaves. Row 2: a bust portrait of smiling young adult baker Nora with round chestnut ponytail, red headband and flour-dusted cream apron; a big honey wooden produce crate bursting with wheat, pumpkin and carrots; a miniature group of three golden square soil tiles sprouting green seedlings; a cute sitting spaniel puppy with caramel floppy ears, white blaze and little red backpack. Row 3: a curved bamboo fishing rod with a round red and white bobber; an open blue field journal with a tiny fish painting on cream pages and red bookmark; a little leafy farmhouse with red roof and a single tree; a pair of jolly bluebirds on an envelope. Every object completely separated. No backdrop or checkerboard. TRUE TRANSPARENT ALPHA.

### 建设场景

> Make ONE square game atlas, 2 columns by 2 rows (4 separate cutout objects), TRUE TRANSPARENT background RGBA. This is for the same original game as the reference. Render 4 small complete outdoor miniature storybook scenes in a consistent gently elevated front three-quarter view. Match the cheerful warm gouache paint texture in the provided reference. Minimal outlines. Very chunky rounded forms and tiny sweet faces. ONE miniature vignette per square quadrant with generous space around it (12 percent transparent padding per side), horizontal and vertical gutters. No division lines. No background scenery or sky, floor or platform. Small flecks of meadow grass, a few dainty white daisies at foot only. Each scene should read at 165px. TOP LEFT a rustic wooden preparation bench for baking with a white flour sack tied with string, a mixing bowl and wooden rolling pin, a bunch of wheat and a pot of daisy flowers. TOP RIGHT a little outdoor red brick dome bread oven with a live fire, wooden bread shelf and golden loaves. The young adult baker from the reference with chestnut hair red headband and white apron holding a baguette in front, a tiny child customer in a straw hat. BOTTOM LEFT a round breakfast table with red and ivory gingham cloth, laden with bread, tea and flowers. Two little villagers, the same baker and a friendly farmer in a straw hat sitting at the table facing each other having tea amid flowers and small bushes. BOTTOM RIGHT a standalone cream water mill with a terracotta roof, big paddle wheel on the left and a small decorative splash of blue water underneath. Exactly four complete miniatures. NO TEXT numbers lines shadow checkers or backdrop.

## 隔离复现

[creek_preview.gd](../../game/tests/creek_preview.gd) 需要同时传入 `--demo` 与 `--showcase`。脚本准备一座已开炉的展示农场，关闭帮手，开启场景音乐，把钓鱼随机种子设为 4。选择手册第十二格，按线索到夜晚的水车湾。空格抛竿，咬钩后按住，张力达到 0.77 时松开，降至 0.36 时再收线。鱼种、鱼长和赏金均由游戏规则计算。脚本核对星河神仙鱼的 100 金币首次发现收入，回家后查看磨坊与仓库并交付早餐会。

```sh
movie_dir="$(mktemp -d /tmp/valley-creek.XXXXXX)"
.tools/godot/Godot.app/Contents/MacOS/Godot --path game \
  --write-movie "$movie_dir/creek.avi" --fixed-fps 60 --quit-after 2550 \
  --script res://tests/creek_preview.gd -- --demo --showcase
```

下列两张早期界面截图来自实机回放。现版的[手账界面截图](storybook-ui.md)使用打包应用另行录制。以 60 fps 录制，自动化操作采用上述展示初始条件。旧版像素原画和录像保留在仓库，便于回溯。

[收线截图](../storybook-reeling.jpg)取自 13.08 秒，[收获截图](../storybook-catch.jpg)取自 22 秒。使用 FFmpeg 按原画面比例缩至 1440×900，Lanczos 采样，JPEG 质量参数为 2。交付预览保留完整的 2239 帧，使用 H.264、60 fps、CRF 16、AAC 双声道 160 kbps。预览音轨增加 9 dB，从第 36 秒开始淡出 1.1 秒。游戏音量不变。
