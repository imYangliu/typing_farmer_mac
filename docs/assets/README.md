# 溪谷农场资产与重生成手册

这里集中维护当前 Godot 版本使用的资源和完整提示词。图片记录包含首次生成和必要的后续编辑；音乐记录区分开发时的提示词草案与用户最终提供的音频。修改资源时先找到对应条目，保持资源文件名，并同步更新提示词和裁切参数。

## 绘本主场景

[《阿麦把四季寄给你》宣传片](storybook-trailer.md)记录实机镜头、明信片动画、音轨和两种导出规格。

[草地、种植键帽和作物图集](storybook.md)用于默认键盘农田。字母、孔洞、作物和按键反馈在运行时绘制。

[绘本动画的原图、完整提示词和切帧参数](storybook-motion.md)记录了阿麦、面包房门前的空地和三种作物的收获动作。[动画调研](animation-research.md)列出 Google 官方示例和开发者的实测经验。

[绘本溪边与村庄](storybook-creek.md)记录三处钓点的昼夜画面、十二种鱼、农场夜景、村庄和建设图集，以及手册、抛竿和收获卡的联调步骤。

[手账与木牌](storybook-ui.md)记录欢迎页插画、皮面手账、木牌、小物件、标题字体和九宫格裁切。包含打包应用的隔离试玩与截图方法。

[四季邮局](storybook-post.md)记录 24 张明信片、12 件庭院摆件、四位来客的动作、风铃音色、详细提示词和隔离回放方法。

## 早期像素图片

以下保留旧场景的生成记录。当前绘本溪边使用上面的新背景和透明鱼图集。

统一风格：温暖田园、固定斜俯视、可辨认的像素块、暖棕轮廓与橄榄绿/麦金色，最近邻采样。主体是键盘农田，水面、树木和装饰服务于主体。不要把文字、HUD、浮标或游戏反馈烘焙进背景。

以下尺寸是实际 PNG 尺寸；生成工具曾返回与请求不同的大小和不等高分格，不能只按提示词推定裁切。

| 资源文件（相对仓库根） | 用途 / 实际尺寸 | 完整提示词 | 裁切与使用代码 |
| --- | --- | --- | --- |
| [flora.png](../../game/assets/pixel/flora.png) | 树木、三种作物阶段、花与芦苇；1254×1254 | [植物提示词](plants-characters-materials.md#florapng--plants-and-crops) | `pixel_art.gd: region`，4 列、非等高行 |
| [characters.png](../../game/assets/pixel/characters.png) | 阿麦四向行走、母鸡、稻草人、篮子；1254×1254 | [角色提示词](plants-characters-materials.md#characterspng--dog-nora-and-farm-props) | `pixel_art.gd: region(character=true)` |
| [materials.png](../../game/assets/pixel/materials.png) | 草地、土壤、路面、墙、屋瓦等 16 种表面；1254×1254 | [材质提示词](plants-characters-materials.md#materialspng--tiling-surfaces) | `pixel_art.gd: surface`、`pixel_surface.gdshader` |
| [hud-icons.png](../../game/assets/pixel/hud-icons.png) | 16 个种子袋与 HUD 图标；1254×1254 | [HUD 提示词](hud.md) | `hud.gd: icon_texture` |
| [player-walk.png](../../game/assets/pixel/player-walk.png) / [worker-walk.png](../../game/assets/pixel/worker-walk.png) | 玩家、职工各 16 帧，1024×1536 | [完整提示词](walking-animation.md) | `farmer_sprite.gd`、`walker.gdshader` |
| [bakery.png](../../game/assets/pixel/bakery.png) | 面粉、面包与顾客姿态；1254×1254 | [面包房提示词](bakery.md) | `pixel_art.gd: bakery_region` |
| [creek-retreat.png](../../game/assets/pixel/creek-retreat.png) | 溪边钓鱼背景；1672×941 | [溪边提示词](creek.md) | 旧版共用钓点背景 |
| [fish-atlas.png](../../game/assets/pixel/fish-atlas.png) | 12 种溪鱼，4 列 × 3 行；1448×1086 | [鱼类提示词](fish.md) | 旧版使用 `fish_key.gdshader` 去底 |

图片由内置 imagegen 生成，源 PNG 保持原样；角色与鱼的品红背景在运行时剔除。原人物参考图先尝试透明背景，但出现了不透明棋盘格；背景编辑记录保留在 `walkers.md`，参考原图放在 `references/`，当前四向图与完整提示词见 `walking-animation.md`。重生成不能保证逐像素复现；保持同一资源契约比强求模型重复输出更可靠。

## 早期 2D 人物与动作

早期散步视图使用 2D 精灵，素材、脚底对齐、四向切帧和收获反馈见 [2D 人物](2d-characters.md)。四向图片的完整生成提示词见 [步行动画](walking-animation.md)。

## 音乐、音效与其他资源

README 内的早期宣传片、2D 实机录像与压缩参数见 [README 视频](readme-videos.md)。

预告片的实际场景录像、原创键盘拟音、剪辑文案与生成命令见 [10 秒预告样片](trailer.md)。

加入工作桌与键帽花园宣传插画的新版见 [18 秒叙事预告 v2](trailer-v2.md)，包含原图尺寸、完整提示词入口、动画与音轨说明。

| 类型 | 文件 / 来源 | 修改方式 |
| --- | --- | --- |
| 四首 BGM | `game/assets/audio/music/{day,night,pond,bakery}.mp3` | [完整音乐提示词与场景对应](music.md)，[原文件名及 SHA-256](../../game/assets/audio/music/sources.json) |
| 三个音效 | `game/assets/audio/sfx_{harvest,water,pet}.wav` | 项目现有音效，独立保留在 Godot 目录。未找到原始生成提示词或工具记录，不补造来源；替换后验证 `valley.gd: play` |
| 字体 | `game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf` | Fusion Pixel；OFL 与组件许可证在同目录及 `LICENSES/`，换字体要验证中文与小字号 |
| 3D 道具 | `game/assets/models/*.glb` | Kenney Nature Kit / Mini Characters，CC0；原许可在同目录 `LICENSE-kenney-*.txt`。属于第三方模型，无 AI 生成提示词 |
| 建筑与道具 | `architecture.gd`、`world.gd`、`landscape.gd` | [建模与动画说明](architecture.md)：瓦片、窗板、水车、井、桥与烤炉的参数入口 |
| 图标 | `game/icon.svg` | SVG 源资源，不是生成式图片 |

## 修改与重生成流程

1. 从上面的条目打开完整提示词，复制到图像或音乐生成工具。局部修改可参考当前原图；记录本次最终提示词、参考文件、输出来源和编辑步骤。
2. 图片先检查实际尺寸、透明通道/品红背景、方向、分格顺序、人物脚底和完整轮廓。渔场背景还要保留互动水面与竿尖位置。音乐先试听，检查人声、音量和首尾衔接。
3. 将选定资源放回对应 `game/assets/` 文件名。图片尺寸、分格或姿态改变时，更新表中裁切/着色器代码；鱼种重排还需调整规则、图鉴与测试。音频替换需同步场景曲名及 `sources.json` 的来源和哈希。
4. 执行 `make test`，再 `make package`，确认 Godot 导入与应用打包包含新资源。源图片、`.import` 配置、脚本 `.uid` 和许可证应保留；`.godot` 缓存和生成的应用包不提交。
5. 运行游戏查看白天、夜晚、小窗口，以及相关角色动画和钓鱼图鉴。截图可运行 `make snapshot`，或指定页面：

```bash
.tools/godot/Godot.app/Contents/MacOS/Godot --path game -- \
  --snapshot=/tmp/valley-fishing-check.png --snapshot-modal=pond-reeling
```

6. 四首音乐当前是整曲循环，尾部淡出后自然停顿，尚未做乐句级无缝剪辑。自动测试会真实越过曲尾，但仍需人工试听两轮循环与场景切换。生成提示里写“loop-friendly”不等于实际无缝。

修改完成后同步这份索引与对应提示词文档。旧版本资源与开发记录可从 Git 历史查看，索引以现用资产为主；明确标记的 `references/` 保留重生成所需的设计原图。

## 按键热力图

热力图是代码绘制的 MacBook ANSI 键盘，统一 15 单位行宽、错位字母行、Mac 修饰键标签、底部倒 T 半高方向键。`keyboard_farm.gd` 定义物理键码和宽度，`keyboard_heatmap.gd` 绘制与命中检测，不需要图像生成提示词。Touch ID 仅示意位置，没有按键统计或生物识别采集。更改外观不修改按键码与历史计数。

![Mac 键盘热力图，试玩数据](../valley-mac-heatmap.png)
