# 阿麦的四季邮局

2026-12-12。四条邮路共 24 封信，每封信都有一张插画。第六封信让故事里的小动物来农场做客。六张图集都以 [village.png](../../game/assets/storybook/village.png) 为参考，在单独的临时目录里用本机 Antigravity CLI（`agy`）内置的 `image-generator` 各生成一次。调用时要求优先用 Nano Banana 3，工具没有提供版本选择或返回实际模型编号。游戏离线使用本地资源。

## 原图与迭代

| 用途 | 原图 | 实测像素 | SHA-256 前 12 位 |
| --- | --- | --- | --- |
| 春樱坡 | [post-spring.jpg](../../game/assets/storybook/post-spring.jpg) | 1024×1024 RGB | `1ecef9774f5f` |
| 夏灯湾 | [post-summer.jpg](../../game/assets/storybook/post-summer.jpg) | 1024×1024 RGB | `184385697668` |
| 枫糖镇 | [post-autumn.jpg](../../game/assets/storybook/post-autumn.jpg) | 1024×1024 RGB | `7e6046bf0b02` |
| 雪松岭 | [post-winter.jpg](../../game/assets/storybook/post-winter.jpg) | 1024×1024 RGB | `b61fd9f4f375` |
| 十二件庭院摆件 | [post-souvenirs.png](../../game/assets/storybook/post-souvenirs.png) | 864×1152 RGBA | `daf27087b405` |
| 四位朋友的动作 | [post-guests.png](../../game/assets/storybook/post-guests.png) | 864×1152 RGBA | `a58293b59e1f` |

所有文件与生成结果逐字节比对一致。六张原图没有二次编辑，Godot 导入时启用 mipmap。先根据场景写了四段旅行故事，再逐格校对画中角色、动作与来信。起初未拆信就能看到整张图，后在 Godot 中加了会落下的爪印封套。第二轮增加做客环节，单独生成朋友动作图集。所有标题、故事、来客对白和裁切函数见 [post_art.gd](../../game/scripts/post_art.gd)。

## 裁切和动作

- 明信片每张 2 列 3 行，从左到右、从上到下。列号和行号从零起算。左上角为 `(列 × 512 + 4, round(行 × 1024 / 3) + 4)`。裁切 504×333，开启 `filter_clip`。各行分别取整，避免累计偏移。相册、今日来信共用同一裁切。封套使用[纸张与爪印火漆](storybook-ui.md)，初次读信时先向上 9 像素，再滑出画面，正文随后显现。
- 庭院图集为 3 列 4 行，每格 288×288。由上到下依次为春、夏、秋、冬。每行从左至右对应第 1、3、6 封信。农田左下角显示选中的整格，花瓣、萤火、落叶和雪花在 [storybook_farm.gd](../../game/scripts/storybook_farm.gd) 中绘制。
- 做客图集同样为 3 列 4 行。四行从上到下是小黄鸡、水獭、松鼠和白兔。三列为等候、进食和欢呼。招待后进食 0.61 秒，抬头 0.11 秒，欢呼 0.92 秒。水渠右侧与邮局页面共用图集。每格最外圈必须透明，不可裁掉爪尖和耳朵。自动检查在 [sprite_test.gd](../../game/tests/sprite_test.gd)。
- [风铃小径](../../game/scripts/post_bells.gd) 复用农场的 [soil.png](../../game/assets/storybook/soil.png) 键帽和村庄来信图标。风铃由 Godot 运行时合成。单声道 22050 Hz、16 位 PCM，每音 0.7 秒，392 Hz 为基音，叠加 2.01 倍和 3 倍频，5 毫秒起音。四条 12 音旋律按日切换，键位由本地日期决定。没有外部音频生成提示词。
- 早期界面的[明信片册](../storybook-post.jpg) 取自下方演示的第 17.4 秒。原始窗口 2080×1300，等比例缩放到 1440×900，未裁切或合成界面。

## 隔离回放

```bash
make test
make package
engine=.tools/godot/Godot.app/Contents/MacOS/Godot
"$engine" --path game --fixed-fps 60 --write-movie /tmp/valley-post.avi \
    --quit-after 2200 --script res://tests/post_preview.gd -- --demo --showcase
"$engine" --path game --resolution 960x600 -- --demo --showcase \
    --snapshot-modal=guests --snapshot=/tmp/valley-visitors.png
```

[回放脚本](../../game/tests/post_preview.gd) 需要同时指定 `--demo` 和 `--showcase`。展示农场按规则模拟了前五天。脚本向游戏输入层发送按键，完成第六封信、选择次日路线、制作秋千、招待朋友，最后只推进试玩内的日期。检查 6 张明信片、2 片剩余金叶、120 金币支出、1 份小麦消耗和 2 点好感。未改 macOS 日期，未读取或写入玩家存档。演示视频以 60 fps 转为 1440×900 H.264，音轨增益 8 dB，最后 1.2 秒淡出。

截图参数支持 `post`、`post-open`、`bells`、`album`、`yard`、`guests`、`spring-home`。去掉 `--resolution` 检查默认窗口。用 `--starter` 替换 `--showcase` 检查新农场首封信。

## 完整生成指令

第一行固定为 `Reference: <本次临时目录>/village.png`。第二行按下方两种类型选用，第三行是各图的完整画面提示词。

### 四张明信片图集的工具指令

```text
Use Antigravity's built-in image-generator / generate_image tool exactly once with the attached reference path (absolute path in this directory). Prefer the newest Nano Banana 3, opaque SQUARE 1:1 illustration, no alpha. If your image tool lets you choose the version, select Nano Banana 3. If it doesn't, use the built-in image tool anyway and report model as unverified unless explicitly returned by the image tool. DO NOT use any external API, websites, terminal, scripts, or tools other than viewing this reference and delegating once to the built-in image-generator for this asset. No other file edits. Report the absolute local output image path, actual image model evidence (separate from chat model) and whether transparency option was available. Use this exact prompt verbatim for the image:
```

### 两张透明图集的工具指令

```text
Use Antigravity's built-in image-generator / generate_image tool exactly once with the attached reference path (absolute path in this directory). Prefer the newest Nano Banana 3, transparent background RGBA PNG if supported. If your image tool lets you choose the version, select Nano Banana 3. If it doesn't, use the built-in image tool anyway and report model as unverified unless explicitly returned by the image tool. DO NOT use any external API, websites, terminal, scripts, or tools other than viewing this reference and delegating once to the built-in image-generator for this asset. No other file edits. Report the absolute local output image path, actual image model evidence (separate from chat model) and whether transparency option was available. Use this exact prompt verbatim for the image:
```

### 春樱坡

```text
One SQUARE production sprite sheet of SIX completely different, full-bleed LANDSCAPE postcards for an original cozy picture book game. Strictly TWO COLUMNS by THREE ROWS, equal size. Four edges of each landscape touch neighboring landscapes exactly, with a sharp straight cut at 50% across and at 33.333% and 66.667% down. No gutters, borders, gridlines, lettering, labels, text, graphics, frames or numbers. Each cell is a complete 3:2 landscape illustration with a different composition, camera and subject, keep their focal action in the middle away from edges so the individual postcards can be cut out. Warm hand-painted watercolor and gouache, softly rounded shapes, rich tactile grain, charming storybook silhouettes. This is the same world as the reference image. In ALL SIX pictures our little courier is a small adorable spaniel puppy exactly like the reference, cream white blaze and caramel floppy ears, wearing a tiny RED mail satchel. Each card is one original illustration of a moment, no film references. These pictures tell a gentle spring story with bright young grass, warm peach and pink cherry blossoms, tiny daisies and a blue sky. Left to right. TOP LEFT the puppy notices a pink envelope peeking out of an old RED mailbox underneath a blossoming cherry tree. TOP RIGHT a breeze scatters cherry petals over the puppy, following pink petals up a green hill. MIDDLE LEFT the puppy crouches on a little stepping stone in a clear stream gazing at a floating pink paper boat. MIDDLE RIGHT a tiny chick with an umbrella and puppy shelter together under an enormous leaf in soft spring rain. BOTTOM LEFT the puppy digs a hole beside a new cherry sapling on a grassy hill, a blue watering can nearby. BOTTOM RIGHT sunset panorama of a long avenue of flowering cherry trees in pink, a ribbon on a sapling, the puppy and baby chick looking out from a gingham picnic blanket.
```

### 夏灯湾

```text
One SQUARE production sprite sheet of SIX completely different, full-bleed LANDSCAPE postcards for an original cozy picture book game. Strictly TWO COLUMNS by THREE ROWS, equal size. Four edges of each landscape touch neighboring landscapes exactly, with a sharp straight cut at 50% across and at 33.333% and 66.667% down. No gutters, borders, gridlines, lettering, labels, text, graphics, frames or numbers. Each cell is a complete 3:2 landscape illustration with a different composition, camera and subject, keep their focal action in the middle away from edges so the individual postcards can be cut out. Warm hand-painted watercolor and gouache, softly rounded shapes, rich tactile grain, charming storybook silhouettes. This is the same world as the reference image. In ALL SIX pictures our little courier is a small adorable spaniel puppy exactly like the reference, cream white blaze and caramel floppy ears, wearing a tiny RED mail satchel. Each card is one original illustration of a moment, no film references. A midsummer adventure along a turquoise creek into a luminescent firefly night. TOP LEFT puppy running along sunflower-filled bank carrying a little round yellow lantern by the handle at golden hour. TOP RIGHT puppy next to a sleepy brown otter on a wooden raft under a stone arch bridge. MIDDLE LEFT puppy on the edge of a pier watching a beautiful silver fish leaping amid droplets in sunset. MIDDLE RIGHT puppy in a rowboat floating amid huge green lily pads and pink lotus flowers at blue twilight. BOTTOM LEFT the puppy by a watermill at night with hundreds of little glowing golden fireflies, moonlight on water. BOTTOM RIGHT a midsummer lantern festival with a magnificent procession of floating golden paper lanterns on the lake, the puppy and little otter on the near bank looking across at a village with warm windows.
```

### 枫糖镇

```text
One SQUARE production sprite sheet of SIX completely different, full-bleed LANDSCAPE postcards for an original cozy picture book game. Strictly TWO COLUMNS by THREE ROWS, equal size. Four edges of each landscape touch neighboring landscapes exactly, with a sharp straight cut at 50% across and at 33.333% and 66.667% down. No gutters, borders, gridlines, lettering, labels, text, graphics, frames or numbers. Each cell is a complete 3:2 landscape illustration with a different composition, camera and subject, keep their focal action in the middle away from edges so the individual postcards can be cut out. Warm hand-painted watercolor and gouache, softly rounded shapes, rich tactile grain, charming storybook silhouettes. This is the same world as the reference image. In ALL SIX pictures our little courier is a small adorable spaniel puppy exactly like the reference, cream white blaze and caramel floppy ears, wearing a tiny RED mail satchel. Each card is one original illustration of a moment, no film references. This story is an autumn harvest baking festival in a tiny maple village. Rich amber, ochre gold, chestnut and scarlet, sky blue highlights. TOP LEFT puppy with a red maple leaf on its head on a winding road leading toward a village of small red roofed cottages. TOP RIGHT puppy under an apple tree with a friendly squirrel, apples falling into a wicker basket. MIDDLE LEFT puppy rides on a rustic cart loaded with huge orange pumpkins beside golden wheat. MIDDLE RIGHT the little puppy watches a young adult female baker with brown hair in a ponytail and cream apron drizzle a small jar of amber maple syrup in a mixing bowl in a sunlit bakery. BOTTOM LEFT side view of the puppy peeking around an open kitchen door at a golden pie cooling on a windowsill with cinnamon sticks and a breeze of red leaves outside. BOTTOM RIGHT overhead angle of the autumn friends, puppy and squirrel and baker at a village square harvest feast under gold bunting with a huge delicious apple pie in the middle of a table, dusk.
```

### 雪松岭

```text
One SQUARE production sprite sheet of SIX completely different, full-bleed LANDSCAPE postcards for an original cozy picture book game. Strictly TWO COLUMNS by THREE ROWS, equal size. Four edges of each landscape touch neighboring landscapes exactly, with a sharp straight cut at 50% across and at 33.333% and 66.667% down. No gutters, borders, gridlines, lettering, labels, text, graphics, frames or numbers. Each cell is a complete 3:2 landscape illustration with a different composition, camera and subject, keep their focal action in the middle away from edges so the individual postcards can be cut out. Warm hand-painted watercolor and gouache, softly rounded shapes, rich tactile grain, charming storybook silhouettes. This is the same world as the reference image. In ALL SIX pictures our little courier is a small adorable spaniel puppy exactly like the reference, cream white blaze and caramel floppy ears, wearing a tiny RED mail satchel. Each card is one original illustration of a moment, no film references. A quiet winter tale where our puppy brings a letter to the mountain. Clean snowy whites, powder blue sky, dark blue spruce trees and rich warm amber lights. TOP LEFT a little puppy leaping into untouched snow on a snowy forest path, paw prints behind. TOP RIGHT puppy finds a little red woolen mitten next to a frozen pond, red berries rimmed with frost. MIDDLE LEFT puppy follows a friendly small white rabbit wearing a turquoise scarf over a wooden bridge across a snow-filled pine valley at dusk. MIDDLE RIGHT puppy holding a red mitten in its mouth outside the round door of a cozy log cabin with warm glowing windows, smoke and little icicles, in snowfall. BOTTOM LEFT indoors puppy and white rabbit in turquoise scarf in front of a glowing hearth, two matching red mittens hanging to dry and a cup of cocoa. BOTTOM RIGHT wide nighttime panorama of a spectacular turquoise and lilac aurora above the snowy valley and tiny warm village lights, the puppy and white rabbit watching together from behind on the foreground hill.
```

### 十二件庭院摆件

```text
Create ONE transparent RGBA portrait 3:4 sprite sheet of exactly TWELVE individual miniature landscape ornaments for this cozy storybook farm. EXACTLY THREE columns and FOUR rows, grid of equal square cells. Each item centered independently in its square, 12 percent blank padding on all sides, no touching or overlapping. Nothing on the background, no floor, shadows, lettering, labels, borders, grid lines or numbers. True transparent alpha background. Same original game, match reference's warm gouache painted textures and cheerful palette. Rich inviting colors, generous readable rounded shapes. Each looks like a small place you could visit, shown from slightly above in three-quarter FRONT view with just a few tufts of grass, pebbles or flowers at the base. FIRST ROW spring: red arched country mailbox with a letter among daisies, pale mint flower cart full of pink blooms, magnificent spreading cherry tree in pink blossoms with a tiny wooden swing. SECOND ROW summer: a glowing yellow camping lantern on a stump, a small wooden rowboat planter with white water lilies and lush plants, a Japanese style timber footbridge with two lamps over a tiny koi pond with lotus blossoms. THIRD ROW autumn: a bushel of bright red apples, a small wooden cart full of orange pumpkins and bright sunflowers, a charming small bakery stall with a red and white striped awning displaying pies under red maple leaves. FOURTH ROW winter: a jolly snowman in a red scarf, a snowy little spruce tree with warm lights, a tiny snow-capped log cabin with golden windows and a chimney. No grid lines. Exactly 12 transparent icons.
```

### 四位朋友的动作

```text
Create a professional game animation asset with true transparent alpha background. ONE portrait 3:4 RGBA sprite sheet of TWELVE separated individual small animals, 3 columns and 4 rows equal SQUARE cells. Nothing except the animals. No text, labels, ground, shadows, borders, props, grid lines or numbers. Match the reference's cozy hand-painted gouache, softly rounded storybook shapes, charming clear eyes and warm outlines. All facing LEFT in three-quarter front view. In each row show the SAME animal in THREE natural expressive full body animation poses from left to right. Body sizes stable, feet at the same baseline 83% of the way down EACH cell, each animal centered neatly within its cell leaving at least 14% transparent blank margin on all sides, nothing touching adjacent cells. LEFT COLUMN eyes open neutral looking up curiously. CENTER COLUMN leaning head down to nibble with closed eyes and paws close to mouth, same body. RIGHT COLUMN cheering happily with eyes closed, open mouth smile, and both arms or wings lifted to the sky in delight, ears or tail raised, adorable! Top ROW a tiny round fluffy buttery yellow chick with orange feet. Second ROW a sweet brown river otter cub standing upright, cream muzzle and pale belly. Third ROW a little russet red squirrel with cream tummy and curly bushy tail. Bottom ROW a round white snow bunny with long ears and a BLUE SCARF around its neck. No other characters. Exactly twelve cutouts on invisible background, no clipping.
```
