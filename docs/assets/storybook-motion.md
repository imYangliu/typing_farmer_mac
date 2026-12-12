# 绘本键盘农田的动作素材

2026-12-12。使用本机 Antigravity CLI 1.5.29（`agy`）内置的 `image-generator`。为每张图新建独立工作目录，仅放对应参考图，要求优先使用 Nano Banana 3 并逐字传入下面的生图提示词。三次调用各生成一张。未改写原始图片，保留生成文件的格式和来源信息。

Google 已[宣布在 Antigravity 逐步开放 Nano Banana 3](https://antigravity.google/blog/nano-banana-3/)。本次生图工具可指定参考图、画幅、文件名、提示词。它没有提供选择模型的参数，也没有返回图像模型版本。透明背景通过提示词请求，经 Godot 读取像素确认。工具返回的聊天模型名不能用于证明具体图像模型版本。

## 阿麦起身与摇尾巴

- 参考 [meadow.png](../../game/assets/storybook/meadow.png)，输出 [amai-poses.png](../../game/assets/storybook/amai-poses.png)。1248×832，RGBA，三列两行，每格 416×416。按行依次为趴睡、半醒、好奇、眯眼扬尾、甩耳落尾、睁眼吐舌。
- 每帧按前爪落点定位。六个格内锚点依次为 (130,341)、(128,342)、(131,342)、(132,340)、(127,340)、(132,340)。逻辑坐标 (1268,287)，比例 0.445。尾巴摆动会改变轮廓宽度，不要对每帧的外接矩形重新居中。
- 抚摸后 1.95 秒内先抬头，再轮换第 4、5、4、6 格，最后趴下。平时偶尔抬头，整片收获也会引起它的注意。心形在 Godot 中绘制。首版爱心从脸部起飞，第二版改到头顶左侧，增加浅色边缘。

生图提示词

> Production 2D hand-drawn animation sprite atlas for a cozy children's picture book game, landscape 3:2 canvas. Reference ONLY the orange and cream spaniel puppy resting under the bakery at upper right in the reference. SIX separate cel drawings, STRICT 3 columns by 2 rows, same puppy, fixed camera, evenly spaced, NO grid lines. He faces slightly to camera left in a three-quarter view, chestnut caramel floppy ears, cream white muzzle blaze, milk white body with an orange back patch, brown tiny nose, warm gouache paper textures, simple rounded silhouette and tiny pink tongue. No dark outlines. The puppy stays lying down with both front paws forward, exactly the same paw positions, size and angle in every cell. One coherent wake-up and tail-wag action in row-major order: 1 asleep with chin resting directly on front paws, eyes closed, tail flat. 2 eyes opening, chin a little above paws, ears hang. 3 fully lifts head with curious wide dark eyes, one ear perking slightly, tail halfway up. 4 delighted smiling closed crescent eyes, head up, tongue out, tail flicking high. 5 excited with happy face tilting left, ears flaring out and tail swinging low. 6 happy head upright, ears settling, tongue visible, tail high. Make differences intentional and readable at 120px. Full puppy fits in center of each cell with a generous clear gutter. TRUE transparent alpha background. No environment, ground, shadow, dots, props, motion lines, text, numbers, labels, stickers or checkerboard.

## 门前空地

- 参考 [meadow.png](../../game/assets/storybook/meadow.png)，输出 [meadow-plate.jpg](../../game/assets/storybook/meadow-plate.jpg)。1344×756，RGB。用于擦去画在原背景里的狗，供上面的姿态图覆盖。
- 请求了 16∶10，实得 16∶9。实测面包房按宽度等比缩放，底部草地减少。只取左上角 (1095,178)、宽高 197×106 的矩形。以原图 1586×992 的宽高比换算补片位置。背景的其他区域仍来自原图。

生图提示词

> Make one very precise eraser edit to this exact picture-book landscape. Return the full original 16:10 frame at original scale, no camera shift, same crop, opaque. Remove ONLY the resting orange-white puppy AND its cast shadow on the yellow sandy patch directly in front of the little bakery on the upper right. Reconstruct the small hidden area of yellow sand, grass and the bottom of the cream bakery wall under its window. Keep the little yellow sandy patch of ground, just leave it empty. Leave the rest of the image identical including all windows, door, flower pot, bread, chimney, trees, clouds and meadow. No other modifications. No animal, no text.

## 小麦、胡萝卜与南瓜

- 参考 [crops.png](../../game/assets/storybook/crops.png)，输出 [harvest-poses.png](../../game/assets/storybook/harvest-poses.png)。1152×864，RGBA，每格 288×288。四列为静止、蓄力、离土、展开。行顺序为小麦、胡萝卜、南瓜。原图仍用于幼苗、花圃、土屑、雾气、水滴和界面图标。
- 在收获前和收获首帧复用同一张成熟姿态。0–45 毫秒保持站姿，45–125 毫秒收拢，125–225 毫秒离土，225–605 毫秒展开和消散。新芽最早在 230 毫秒开始露出。单株金额在 910 毫秒内淡出。整片收获按横坐标错开，收益仍即时结算，顶部汇总显示金额。
- 首版金额漂到上一排，第二版改为在原键位上方短距离上移。麦秆弯曲，前两帧另向左移 15 个逻辑像素，根部贴着土孔。角度和抛物线由 [storybook_motion.gd](../../game/scripts/storybook_motion.gd) 计算。绘制顺序及事件由 [storybook_farm.gd](../../game/scripts/storybook_farm.gd) 管理。

| 作物 | 静止根部 | 蓄力根部 | 离土根部 | 展开根部 | 比例 |
| --- | --- | --- | --- | --- | --- |
| 小麦 | (83,244) | (77,245) | (128,255) | (144,242) | 0.324 |
| 胡萝卜 | (145,263) | (145,258) | (144,262) | (141,254) | 0.274 |
| 南瓜 | (144,245) | (144,248) | (144,252) | (142,241) | 0.304 |

生图提示词

> Create a single professional TRANSPARENT 2D animation sprite atlas, landscape 4:3 canvas. STRICTLY 4 equal columns and 3 equal rows, 12 distinct individually isolated drawings, NO drawn grid lines. Every row is an animation of ONE of the mature crops in the supplied game art. Match the original rounded shapes, subtle speckled gouache, gradient light, bright saturated honey and leaf colours, no contours. Readable strong shapes at 50 pixels. Top row is FOUR drawings of the same pair of golden wheat ears on two short stems, like the ripe reference. Middle row is FOUR drawings of the same smiling chubby orange carrot with three bright green leaves and a tiny dark brown face. Bottom row is FOUR drawings of the same ribbed orange pumpkin with short curling stem and a big leaf, no face. FOUR genuinely different key poses from left to right for EACH row: column 1 upright at rest matching original ripe reference. Column 2 ANTICIPATION pose bending low, wide squat silhouette, ears bending down, carrot squeezing eyes shut and leaves flopping sideways, pumpkin leaf flaring. Column 3 FAST LIFTOFF, a tall stretched silhouette with foliage swept down and carrot mouth in a small surprised O. Column 4 joyful APEX, bouncy relaxed rounded pose with leaves flying up, ears fanned apart and happy carrot eyes smiling wide. Every drawing is one whole crop, fully visible, centered inside its own square cell, with even clear margins and NO vertical translation; displacement will be handled by the game. Maintain design and volume through the poses. NO ground, shadow, letters, soil, particles, stars, extra objects, captions or text. Real alpha transparency, no white or checkerboard backdrop.

## 复现与验证

先运行 `make test`。其中 [sprite_test.gd](../../game/tests/sprite_test.gd) 检查图集尺寸和边缘、动作顺序、快速补种与收获结算。运行 `make package` 后验证签名和导出资源。

使用 [storybook_preview.gd](../../game/tests/storybook_preview.gd) 录制固定操作。脚本要求传入 `--demo`，使用独立数据，不连接桌面输入。录制时依次抚摸、敲 D / F / G、空格灌溉、连续输入、浇水、全收和补种。以下命令会写入一个新的临时目录。

```sh
movie_dir="$(mktemp -d /tmp/valley-movie.XXXXXX)"
.tools/godot/Godot.app/Contents/MacOS/Godot --path game \
  --write-movie "$movie_dir/board.avi" --fixed-fps 60 --quit-after 590 \
  --script res://tests/storybook_preview.gd -- --demo
```

本次生成的两张图集共有 18 帧。按 alpha > 96/255 检查，每格最外侧两像素没有主体。完整录屏采用 2080×1300 的实际渲染，60 FPS，582 帧。另用 960×600 分别检查了开局、扩建夜景和导出包试玩。
