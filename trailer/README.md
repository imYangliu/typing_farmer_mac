# 溪谷农场 · 阿麦把四季寄给你

[30 秒实机宣传片](../docs/valley-storybook.mp4)使用绘本版键盘农田、水车湾和四季邮局。在仓库根目录运行 `make setup` 与 `make test`，然后在本目录执行以下命令。

```sh
npm ci
npm run render:storybook
```

导出目录为 `../dist/trailer/storybook/`。可传入已有的原始 AVI 跳过录制，例如 `npm run render:storybook -- /tmp/take.avi`。详见[镜头、音效和导出说明](../docs/assets/storybook-trailer.md)。

## 早期版本 · 10 秒预告样片

另有 **18 秒叙事版 v2**：工作桌开场、键帽长出麦苗的宣传插画、连续游戏镜头和独立标题片尾。原始 10 秒版继续保留。

```sh
npm run prepare:cinematic
npm run render:cinematic
npm run verify:cinematic
```

输出 `../dist/trailer/valley-cinematic-18s-v2.mp4`，在 Studio 中选择 `ValleyCinematic`。图片及完整提示词见 [v2 素材说明](../docs/assets/trailer-v2.md)。首次仍需下面的 `npm ci` 和 `npm run capture` 来准备依赖与真实游戏中间素材。

1920×1080 / 60 fps / H.264 + AAC。Godot 实际 GPU 场景 + Remotion 字幕与音轨合成。

```sh
cd trailer
npm ci
npm run capture
npm run check
npm run render
npm run verify
# 编辑时间轴 / 预览
npm run studio
```

输出为 `../dist/trailer/valley-teaser-10s.mp4`。中间视频、依赖和原始录像均忽略提交；锁文件、导演脚本和剪辑源码保留。优先使用本机 Google Chrome 的独立无头进程；也可设置 `REMOTION_BROWSER_EXECUTABLE`，没有浏览器时由 Remotion 下载 Chrome Headless Shell。素材捕获依赖项目固定 Godot。

`capture.gd` 位于游戏项目外。拍摄先复制当前游戏到忽略提交的 `.cache/`，只在该副本设置 16:9 分辨率与独立用户目录，以固定该次拍摄素材。启动前强制检查 `--demo`，通过现有游戏规则执行 Q/W/E/R 生长、四次收获和补种，隐藏菜单并移动镜头；不会启动桌面输入桥接。脚本核对玩家 v6 存档及备份前后 SHA-256，生成 `dist/trailer/raw/save-verification.json`。输入以每拍 7 次压缩展示，片内持续说明，不表示正常游戏的实际速度。

时间线：0–2.9 秒敲键文案，3–6.3 秒生长文案，5.4–6.15 秒收获，5.9–8.5 秒拉开镜头，7.6–10 秒游戏名。字体加载完成后才允许 Remotion 渲染，前后字幕错开淡入淡出，避免文字重叠。

素材来源、合成音效与裁切约束见 [预告片素材说明](../docs/assets/trailer.md)。
