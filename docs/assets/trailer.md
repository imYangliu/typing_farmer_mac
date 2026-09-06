# 10 秒 Remotion 预告样片

## 画面来源与约束

- 画面来自当前 `game/main.tscn` 的 Godot Movie Maker GPU 渲染，导演脚本为 `trailer/capture.gd`；没有新增生成式图片，也没有图片提示词。
- 场景为隔离的建成农场演示进度；Q/W/E/R 四块小麦田从幼苗开始，通过 `ValleyState.typing`、`harvest` 和 `plant` 现有规则推进。
- 每个可听到的键盘节拍代表压缩的 7 次规则输入；视频标注“演示进度 · 生长与输入加速展示”。不是正常游戏时长，也不代表一次输入就成熟。
- 目标画幅 1920×1080、60 fps。镜头从四块键位田拉开到农场；不重绘、抠图或更换游戏原始图集。关键生长和收获不能被字幕遮挡。
- 原始 AVI、事件清单、存档哈希核对写入 `dist/trailer/raw/`；浏览器可读中间视频放 `trailer/public/farm.mp4`。这些生成文件不提交。

## 音频与字体

- 音乐复用 `game/assets/audio/music/day.mp3`，从原曲第 10 秒开始取 10 秒并淡入淡出。原曲来源和提示词见 [音乐说明](music.md)。
- 收获、补种声音由游戏真实反馈音轨提供；音效来源边界沿用本目录索引。
- 键盘拟音由 `trailer/scripts/capture.mjs` 原创程序合成：48 kHz 单声道 PCM，固定种子的短噪声瞬态与 170–242 Hz 衰减共振叠加，逐帧对应输入事件。无外部采样、无语音。
- 字体复用 Fusion Pixel 中文字体；原始许可证仍在 `game/assets/fonts/`。

## 文案与第一版剪辑

“每一次敲击，” → “都在悄悄生长。” → “收获一点小小的满足。” → “溪谷农场 / 让日常，长出一点收获。”

保留 Q/W/E/R 按键提示，克制的顶部阴影帮助字幕阅读；收获后再拉远，不在核心因果镜头中切画面。样片无需旁白，末尾淡出。

## 重生成与验证

在 `trailer/` 中执行 `npm ci`、`npm run capture`、`npm run check`、`npm run render`。
检查 `events.json` 的四次收获均成功，`save-verification.json` 为 `unchanged: true`。
导出后用 ffprobe 验证 10 秒、60 fps、1920×1080、H.264/AAC；提取开头、生长、收获、片尾帧检查字体、构图与键位对应。游戏代码修改按根目录 AGENTS.md 执行测试和打包。
