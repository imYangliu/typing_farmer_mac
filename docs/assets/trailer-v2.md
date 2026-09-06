# 18 秒叙事预告 · v2

用户反馈首版只有纯游戏画面，第二版加入工作桌开场、键帽花园概念特写、打字文案、圆形揭示转场、独立品牌片尾与同步拟音。首版文件与 Composition 保留。

## 生成图片

使用内置 `image_gen`，没有调用 API/CLI，也没有新增付费视频生成服务。两张图均为新生成的宣传插画，没有输入参考图或编辑目标。原始文件完整复制到仓库，未裁切、重绘或剔除背景。

| 原图 | 实际尺寸 | 默认生成输出文件名 | 使用方式 |
| --- | --- | --- | --- |
| [`trailer/assets/desk-v2.png`](../../trailer/assets/desk-v2.png) | 1672×941 PNG | `exec-4677510d-345e-406b-8d56-e62dc81886f4.png` | 0–3.4 秒工作桌开场；左侧文案，右侧键盘；缓慢推镜 |
| [`trailer/assets/sprout-v2.png`](../../trailer/assets/sprout-v2.png) | 1672×941 PNG | `exec-f549ad5c-6d0a-4d15-99b6-383f4a6250a1.png` | 2.7–5.8 秒键帽花园特写、13.8–18 秒独立片尾 |

**完整最终提示词**保存在 [`trailer/assets/prompts.json`](../../trailer/assets/prompts.json)，按 `desk` 与 `sprout` 分别记录。提示词请求 2560×1440，但实际返回为 **1672×941**，以后以实测尺寸为准。

生成图在 Remotion 中用 `object-fit: cover` 显示到 1920×1080；近似 16:9 只产生极小纵向裁切，镜头缩放范围约 1.025–1.09。主体预留右侧，文字占左侧，不能裁掉键帽顶部麦穗。宣传画面显示“宣传概念画面”；进入录像后切为“游戏画面 · 演示进度 · 生长加速展示”。原图文件不改变。

## 时间线与文案

- 0–2.9 秒：暖色木桌、键盘、咖啡；“今天， / 也敲了很多字。”逐字出现，辅以“写代码 · 记笔记 · 写故事”。
- 2.7–5.8 秒：圆形揭示长出麦苗的键帽；“让它们， / 长出一点收获。”配缓慢推镜与独立浮尘粒子。
- 5.17–14.57 秒：复用首版 `farm.mp4` 的连续真实游戏画面，按键对应生长、四次收获，再拉开农场；不重新拍摄，不连接桌面键盘。
- 13.8–18 秒：独立宣传封面，“把敲击，种进生活 / 溪谷农场 / 让日常，长出一点收获。 / macOS · 键盘农场”。最后淡出。

图片是静态原画，推镜、文字、光点和转场由 Remotion 动画生成；不是生成式动态视频，也不声称植物在原画中发生真实形变。

## 声音

- 复用游戏 `day.mp3`，原曲第 12 秒开始取 18 秒；逐帧淡入淡出。来源见 [音乐文档](music.md)。
- 游戏片段保留真实收获与补种反馈声音。
- `prepare-cinematic.mjs` 合成原创 48 kHz 单声道拟音：短衰减噪声与 190 Hz 共振的打字声；三次低通噪声包络的轻转场声。
- 初始文案打字节拍与真实游戏输入节拍分别编排；游戏输入从视频第 352 帧开始，每 9 帧一次，共 29 拍。

## 复现

在 `trailer/` 运行：

```sh
npm ci
# 首次缺少真实游戏中间素材时执行；已有 farm.mp4 可直接复用。
npm run capture
npm run prepare:cinematic
npm run check
npm run render:cinematic
npm run verify:cinematic
```

输出 `dist/trailer/valley-cinematic-18s-v2.mp4`，验证报告为 `cinematic-verification.json`，关键帧为 `cinematic-review-*.png`。图片与完整提示词可提交；`public/`、依赖、原始录像和 `dist/` 成片维持忽略提交。供 README 展示的压缩成片单独保存在 `docs/valley-trailer.mp4` 并提交，见 [README 视频](readme-videos.md)。
