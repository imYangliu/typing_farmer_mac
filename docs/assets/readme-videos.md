# README 视频

README 使用可点击的视频封面和相对 MP4 链接，不依赖登录后的外部分享地址。

| 文件 | 内容 | 格式 |
| --- | --- | --- |
| `docs/valley-trailer.mp4` | 18 秒宣传片，来自既有叙事预告 v2；包含宣传概念插画、游戏演示与片尾 | 1280×720、30 FPS、H.264 / AAC |
| `docs/valley-trailer-cover.jpg` | 宣传片第 16 秒的原始视频帧 | 1280×720 JPEG |
| `docs/valley-gameplay.mp4` | 本次为当前 2D 人物版本重新录制，方向键行走、职工采收和农场动态 | 1280×800、12 FPS、7 秒、H.264、无音轨 |

宣传片源文件是 `dist/trailer/valley-cinematic-18s-v2.mp4`。只提交 README 使用的压缩版本；原始渲染文件、逐帧图片、依赖与缓存仍被忽略。脚本、素材和完整生成提示词见 [预告片 v2](trailer-v2.md)。宣传片的镜头来自该次迭代；README 另附当前 2D 实机录像。

实机素材通过下面的命令重新采集，不连接全局输入或读取正式存档：

```sh
mkdir -p /tmp/valley-readme-frames
.tools/godot/Godot.app/Contents/MacOS/Godot --path game \
  --write-movie /tmp/valley-readme-frames/frame.png --fixed-fps 12 --quit-after 84 \
  --script res://tests/motion_preview.gd -- --demo --showcase
```

FFmpeg 来自 `trailer/package-lock.json` 固定的本机依赖；先在 `trailer/` 执行 `npm ci`。这次在 Apple Silicon 使用以下路径（其他平台用 `@ffmpeg-installer/ffmpeg` 包返回的可执行路径）：

```sh
trailer/node_modules/@ffmpeg-installer/darwin-arm64/ffmpeg -i dist/trailer/valley-cinematic-18s-v2.mp4 \
  -vf scale=1280:720 -r 30 -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p \
  -c:a aac -b:a 128k -movflags +faststart docs/valley-trailer.mp4
trailer/node_modules/@ffmpeg-installer/darwin-arm64/ffmpeg -framerate 12 \
  -i /tmp/valley-readme-frames/frame%08d.png -vf scale=1280:800 \
  -c:v libx264 -preset medium -crf 21 -pix_fmt yuv420p -movflags +faststart docs/valley-gameplay.mp4
trailer/node_modules/@ffmpeg-installer/darwin-arm64/ffmpeg -ss 16 -i docs/valley-trailer.mp4 \
  -frames:v 1 -q:v 2 docs/valley-trailer-cover.jpg
```

输出文件已存在时先选择新的输出路径，核对后替换。压缩不修改镜头、字幕或时间线，保留宣传片音轨；实机没有添加音乐。验证两份 MP4 可以完整解码、时长与音视频编码正确，检查封面及实机抽帧，并验证 README 的本地链接。
