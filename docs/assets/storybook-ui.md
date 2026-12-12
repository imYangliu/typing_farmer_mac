# 溪谷手账与木牌

首版，2026-12-12。欢迎页、四季邮局、溪鱼手册和农场共用同一套纸、木牌和小物件。所有标题、任务进度、按钮和按键由 Godot 实时排版，原图里没有可点击的文字。游戏离线载入全部素材。

## 原图和来源

| 用途 | 游戏内的原图 | 实测尺寸和通道 | SHA-256 前 12 位 |
| --- | --- | --- | --- |
| 阿麦送信 | [ui-welcome.png](../../game/assets/storybook/ui-welcome.png) | 1122×1402 RGB | `9f80a4b7c7fc` |
| 皮面手账 | [ui-journal.png](../../game/assets/storybook/ui-journal.png) | 1248×832 RGBA | `13b04c5fff73` |
| 纸签和木牌 | [ui-planks.png](../../game/assets/storybook/ui-planks.png) | 1024×1024 RGBA | `56e03b46401e` |
| 手账小物件 | [ui-trinkets.png](../../game/assets/storybook/ui-trinkets.png) | 1152×864 RGBA | `4efd6b23bfab` |

欢迎页直接用 Codex 内置 `image_gen` 生成。参考[春樱坡的六张明信片](../../game/assets/storybook/post-spring.jpg)，保留阿麦的白鼻梁、红邮包、小黄鸡和麦田。请求不透明背景。其余三张由本机 Antigravity CLI（`agy`）的内置生图工具各生成一次，参考[村庄图集](../../game/assets/storybook/village.png)。调用时请求优先使用 Nano Banana 3，实际生图模型版本未获确认。四张原图都与生成文件逐字节一致，没有二次修图或预先切片。

[手写标题字体](../../game/assets/fonts/MaShanZheng-Regular.ttf)来自 [Google Fonts 的 Ma Shan Zheng 项目](https://github.com/google/fonts/tree/main/ofl/mashanzheng)，SHA-256 前 12 位为 `6d2546bb189c`。使用未修改的 TTF，随应用分发 [SIL Open Font License 1.1](../../game/assets/fonts/LICENSES/ma-shan-zheng/OFL.txt)。标题和木牌使用手写体，正文、数量和操作提示优先使用系统的苹方。

## 导入与切片

实现见 [storybook_ui.gd](../../game/scripts/storybook_ui.gd) 和 [hud.gd](../../game/scripts/hud.gd)。坐标原点是原图左上角。矩形的四个数依次为左边、上边、宽和高。边距顺序为左、上、右、下。

- 欢迎页保留整幅竖图。用 428×535 逻辑像素的区域等比居中，开启 mipmap，胶带是独立图层。首次引导的 Q、W 复用农田中的土壤和小麦纹理。
- 手账裁取 `(26,57,1161,755)`。先以 0.68 倍缩小一次，九宫格固定边缘为 `96,141,104,75`，向外扩展 `46,15,23,47`。左上角树叶、封边和右下角书签不随正文拉伸。
- 木牌图集四行间距不等。先在原尺寸按下表截取，再用 Lanczos 缩小后缓存。手账和木牌均不读取 mipmap，九宫格只拉伸中段。

| 行 | 原图矩形 | 缩小倍数 | 九宫格每边 | 用法 |
| --- | --- | --- | --- | --- |
| 1 | `49,49,926,210` | 0.26 | 12 | 纸签、一般按钮 |
| 2 | `49,288,926,210` | 0.26 | 19 | 木吊牌 |
| 3 | `49,526,926,211` | 0.26 | 16 | 松绿色主操作、当前选项 |
| 4 | `49,764,926,212` | 0.42 | 25 | 工具盘和金币底板 |

- 小物件从上至下、每行从左往右，4 列 3 行，整格 288×288，开启 mipmap 和 `filter_clip`。第一行有雏菊、麦穗、胶带和爪印火漆。第二行是樱花、荷花、枫叶和雪松。第三行是风铃、键帽、完成标记和图钉。
- 复用 [ui-icons.png](../../game/assets/storybook/ui-icons.png) 的 1024×1024 原图。改为每列从 `列号 × 256` 开始，各行从 `63,383,711` 开始，取 256×256 正方形，避免上下留白压小工具图案。启用 mipmap。

## 实机校对与迭代

1. 首轮把按钮换成纸签、木牌和松绿色主按钮，打开手账时收起背后的农场控件。为工具数量留出一行，把收线读数移开木牌边钉。
2. 去掉重复套在明信片、鱼种和委托上的框。只有选中项保留浅色底。拆信时只让封套滑落，胶带留在照片上。渔获卡图钉放在独立容器中，固定为 60×60，避免被排版容器放大。
3. 进入游戏可以直接敲 Q 或 W，也可以点欢迎页的两块麦田。Esc 和点击页外都能跳过。再次从设置打开的是玩法说明。调整引导和委托断行，试玩设置单独标明退出后不保留进度。
4. [图集测试](../../game/tests/sprite_test.gd)检查小物件留白、欢迎页尺寸和九宫格裁切边缘。原图边缘有极淡的半透明杂点，边缘最大不透明度约 4/255，测试要求低于 3%。[场景测试](../../game/scripts/valley.gd)用实际输入事件检查鼠标只收一次、键盘收获并续种、跳过后不再显示新手麦田。

## 在打包应用中复现

在仓库根目录运行 `make package` 后，以下命令只使用隔离试玩数据。去掉 `--snapshot=…` 可以直接试玩欢迎页。截图模式的钓鱼进度和第六天来信由测试程序预设。默认窗口为 2080×1300，另用 `--resolution 960x600` 放在分隔符 `--` 之前检查小窗。

```sh
app="dist/ValleyFarmer.app/Contents/MacOS/指尖农场 · 溪谷"
"$app" -- --demo --starter --snapshot-modal=welcome --snapshot=/tmp/valley-welcome.png
"$app" -- --demo --showcase --snapshot-modal=post-open --snapshot=/tmp/valley-mail.png
"$app" -- --demo --showcase --evening --snapshot-modal=pond-reeling --snapshot=/tmp/valley-reeling.png
"$app" -- --demo --showcase --evening --snapshot-modal=pond-catch --snapshot=/tmp/valley-catch.png
```

[欢迎页](../valley-welcome.jpg)、[第六封信](../valley-mail.jpg)、[夜钓收线](../valley-reeling.jpg)和[虹鳟上岸](../valley-catch.jpg)均为上述场景的实际 GPU 截图。用 macOS `sips -Z 1440 -s format jpeg -s formatOptions 94` 等比缩至 1440×900，没有拼贴界面。

## 完整提示词

### ui-welcome.png

```text
Use case: illustration-story. A new single full-page color frontispiece illustration for the opening of our original cozy farming game's field journal. PORTRAIT 4:5. Reference image: our own game's six postcards, for puppy identity, warmth, and gouache illustration style ONLY. Draw ONE full-bleed scene, completely without type, titles, UI, paper edges, grid, collage or panels. The hero is our same small round golden brown floppy-eared spaniel puppy with white blaze snout and white chest, dark lively eyes, red leather mail satchel, very large in the foreground. Amai is eagerly trotting toward the viewer through golden wheat and wild daisies with a little cream envelope held by one corner in his mouth, closed with a red seal. His friendly eyes greet you; one paw is raised mid-step, ears bouncing outward. A fuzzy yellow chick from the reference follows him through the sunlit grass. The puppy fills the middle and lower 60 percent of the portrait page, the face and letter fully visible centered in the safe center. In the distance a rustic cottage bakery with terracotta roof and red striped awning and wooden waterwheel sits on a hill over a winding turquoise stream; rounded apple trees, fluffy ivory clouds, pale blue mountains fading in sunlight, a few wheat seeds floating in the air. Rich honey yellow wheat, fresh apple green grass, soft turquoise and warm persimmon colors. Tactile matte watercolor and gouache, dry-brushed grain on paper, soft brown pencil details, charming classic illustrated children's book, gentle golden morning rim light. Attention on puppy, keep background quieter. No words, signs, symbols, no people. One continuous image to every edge.
```

### 三次 AGY 调用的公共指令

第一行的路径按实际临时目录替换。每次先复制相同的 `village.png` 作为参考，紧接公共指令换行追加对应的图像提示词。

```text
Reference: <本次临时目录>/village.png
Use Antigravity's built-in image-generator / generate_image tool exactly once with the attached reference path (absolute path in this directory). Prefer the newest Nano Banana 3, transparent background RGBA PNG if supported. If your image tool lets you choose the version, select Nano Banana 3. If it doesn't, use the built-in image tool anyway and report model as unverified unless explicitly returned by the image tool. DO NOT use any external API, websites, terminal, scripts, or tools other than viewing this reference and delegating once to the built-in image-generator for this asset. No other file edits. Report the absolute local output image path, actual image model evidence (separate from chat model) and whether transparency option was available. Use this exact prompt verbatim for the image:
```

### ui-journal.png

```text
ONE production-ready transparent PNG 3:2 landscape game UI asset, seen flat straight on, orthographic, 0 degrees rotation, ZERO PERSPECTIVE. Paint a SINGLE large perfectly aligned horizontal rectangular blank field journal page on a thin brown leather backing, for this cozy rural picture book world. Background beyond silhouette must be true transparent alpha. Shape takes up 96% canvas width and 94% height, very narrow empty outside margin. NO scene, NO characters, no labels, writing, icons, lines, graphics, titles or boxes. This is NINE-SLICE resizable so the edges must run straight and completely parallel with canvas edges. Rounded corners. Very large unobstructed continuous PALE ivory cream paper writing area in middle, warm almost-white, fine tactile soft paper fibers, delicate watercolor edges, very clean light center. At the perimeter is a NARROW layered fore-edge of several offset sheets and a thin warm caramel saddle leather book cover with tiny gold stitching and a dark warm brown outer contour. Each edge thickness less than 3% of total width. Subtle dimensional volume on bottom edge. One tiny muted green cloth page marker ribbon peeks just below page at bottom right, near corner. One tiny sprig with two little sage leaves tucked outside upper left corner. Minimal, beautifully detailed, warm charming gouache paint brush texture, match the original game illustration. NO central spine, no decorations inside the page. Entire inside completely empty. No shadow outside.
```

### ui-planks.png

```text
Transparent RGBA game UI sprite atlas, square 1:1. Paint EXACTLY FOUR separate straight blank game UI buttons, stacked in one column, FOUR horizontal evenly spaced rows of IDENTICAL width and height. Each row contains ONE horizontal, long, wide, nearly rectangular rounded-corner shape for a 2D cozy painted farming book game. Each button takes up 88 percent of canvas width, 19 percent of canvas height, huge flat continuous unobstructed space in the center for game text later, no perspective no rotation, all perfectly straight and parallel. Equal transparent gap between buttons. Rich hand-painted gouache, charming tactile fine grain, ever so slightly imperfect edges, darker colored outline, edge highlights along top and delicately shaded dimensional lower rim. Simple tasteful restrained designs. Top button: a LIGHT vanilla warm ivory paper ticket, softly rounded corners, delicate brown watercolor cut paper edges, blank almost white center. Second button: a natural light golden HONEY MAPLE wooden signboard with subtly flowing grain and two tiny copper pinheads at far left and right, light ochre center, toasted brown edges. Third button: a DEEP DARK PINE TEAL GREEN painted wood plaque with soft curved corners, golden fine edge and soft sea-green top edge highlights, very dark forest green flat center for white text. Fourth button: a deep rich medium chestnut brown wooden plank, rich walnut grain, polished rounded beveled edge, an empty wooden board for mounting tools. No icons, text, characters, plants, numbers, leaves or extra decorations. No grid. Entire outer background genuine transparent alpha PNG, no shadows, glow or shading outside objects. Exactly four individual tactile yet simple horizontal buttons, suitable for nine-slice scaling.
```

### ui-trinkets.png

```text
One professional game asset sheet of twelve charming hand-painted FIELD NOTEBOOK and FARM accessories on REAL TRANSPARENT ALPHA background for the same illustrated farmer game. Landscape 4:3 image. Exactly FOUR columns by THREE rows of equal square cells, exactly twelve separate large assets, each centered independently in its own cell, filling 80 percent with 10 percent extra transparent padding on all sides. No shadows, no ground, no text, no labels, no grid, absolutely no background. Match reference warm natural gouache paint texture and cheerful simple storybook silhouettes. TOP ROW, left to right: 1 a forked sprig of sage and light green leaves with TWO tiny white yellow-centred daisies tilting toward the right, 2 a bouquet of three golden wheat ears tied by red ribbon, 3 a very short torn strip of translucent apricot washi paper tape with white polka dots laid horizontally, 4 a hand pressed round burgundy red wax seal embossed with a simple cream dog pawprint. SECOND ROW: 1 a horizontal tiny twig of pink cherry blossom and green leaves, 2 a white water lily flower resting on a green lily pad, 3 a beautiful red-orange maple leaf, 4 a little snowcapped evergreen pine tree. BOTTOM ROW: 1 small golden brass handbell with a red bow at the top, 2 warm brown wooden square keyboard keycap with a little ivory sprout drawing on it, 3 a large green check mark done in a single broad thick paint stroke, 4 a round bright red enamel thumbtack push pin viewed slightly from above. Each of the 12 is a separate isolated cutout. Only three rows. No scenery. Pure transparent alpha channel.
```
