# 绘本农田

来源为内置 imagegen，以用户选定的绘本键盘农场概念稿为共同参考。初稿有直接画在键帽上的作物与字母，生产素材分开生成，以便复用任意 v6 农田布局。原始 PNG 保存在 game/assets/storybook。实际点击、字母排布和动画由 storybook_farm.gd 管理，使用线性采样。

## meadow.png

原始尺寸 1586 × 992。整图覆盖主视图，保留右上面包房和左侧果树，中央留白给键盘。

> Wide 16:10 full bleed gouache picture book landscape background for keyboard farm game, match source image exactly in grain and shapes. No keyboard, no tiles, no crops, no text or HUD or labels. Wide empty quiet flat lime meadow across ENTIRE central 80 percent. Sky and distant layered hills at upper 16%; orchard trees at upper left edge, ONE little cream cottage bakery with red tiled roof and striped awning and a resting spaniel at UPPER RIGHT edge. Tiny daisies only at corners. Foreground meadow empty for interactive keys. Static clean game background.

## crops.png

原始尺寸 1254 × 1254，透明 PNG。四列三行，按比例划分区域。第一行是幼苗、青麦、金麦、幼胡萝卜，第二行是成熟胡萝卜、青南瓜、熟南瓜、花圃，第三行为水滴、尘雾、星光和土屑。成熟时更换轮廓。收获时保留作物图，在已结算的田块上单独播放压缩、腾空、缩小和数量反馈。

> One production sprite atlas, 4 columns x 3 rows, exactly 12 equally sized square cells in a regular grid, square canvas with margins within each cell. Transparent background. Isolated centered game sprites in the reference's cheerful matte gouache, rounded shapes, subtle speckled flat paper grain. No cell borders no letters or shadows on ground no ground no keys. Row 1 left to right: tiny two-leaf green seedling; taller green wheat tuft; ripe golden wheat ears bending; small leafy carrot top with tiny orange crown. Row 2: ripe chubby orange smiling carrot upright, long lime leaves; squat immature green pumpkin; round ripe orange pumpkin with curling stem; white daisies with coral centers and green leaves. Row 3: single tiny water droplet; soft cream dust puff; small warm yellow sparkle; small brown soil crumb. Each item fully contained with generous empty padding in its individual cell. Equal precise even grid; no other objects.

## soil.png

原始尺寸 1254 × 1254，透明 PNG。初版游戏截图中的纯色圆角几何键帽质感偏硬，第二次生成单块无字田土，整图绘入可交互矩形。孔洞、字母和花圃范围独立绘制。

> A single isolated blank square yellow-soil keycap game sprite, sampled from the visual design of the supplied reference keyboard farm. No crop, no lettering, no hole in middle, no text, no plants, no shadow beyond sprite. Straight-on nearly overhead orthographic with a small visible darker honey-orange FRONT vertical face occupying bottom 12%. Soft cornered warm buttery sandy tile with subtly undulating paper cut silhouette, delicate dry gouache grain and gently flecked sandy top. Fills canvas tight with very small transparent margins on all sides. One tile only, no board, no other objects. Square sprite.

## ui-icons.png

原始尺寸 1024 × 1024，透明 PNG（4 列 × 3 行）。当前[手账版](storybook-ui.md)从第 63、383 和 711 像素行开始取 256 × 256 方格，列起点为列号乘 256，开启 mipmap。由内置 `image-generator` 参考 `crops.png` / `soil.png` 生成后，经边缘泛洪去白底保留内部高光与孔洞透明。

- 第 1 行：信件（0）、金币（1）、麦穗收割篮（2）、农夫背包（3）
- 第 2 行：木锤建设（4）、天蓝浇水壶（5）、热力火苗叶（6）、暖阳白天（7）
- 第 3 行：绘本键帽（8）、黄铜齿轮设置（9）、面粉袋（10）、新月夜晚（11）

## canal.png

原始尺寸 1270 × 345，透明 PNG（从 1376 × 768 白底生成图泛洪去底并紧裁边，线性采样）。用于空格键全田灌溉水渠，与 `soil.png` 保持一致的圆角砂木外框与 13% 深青棕前立面。
