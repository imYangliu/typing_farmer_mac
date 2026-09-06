# 溪谷农场 · 像素 2.5D 版

一个以 Mac 键盘农田为核心的 Godot 桌面挂机游戏：日常打字推进对应田地生长，玩家可以行走、雇佣职工、建设面包房，或到溪边钓鱼。包含十二种鱼、三处钓点、MacBook ANSI 布局的按键热力图，以及白天、夜晚、钓鱼和面包房四首独立配乐。建筑保留分层瓦片、门窗和水车细节，人物统一使用 2D 像素精灵，支持四向行走和收获反馈；见 [当前人物资产说明](docs/assets/2d-characters.md)。

## 视频预览

[![溪谷农场宣传片，点击观看](docs/valley-trailer-cover.jpg)](docs/valley-trailer.mp4)

[▶ 观看宣传片 · 18 秒 · 含配乐](docs/valley-trailer.mp4) · [▶ 观看当前 2D 版实机 · 7 秒](docs/valley-gameplay.mp4)

宣传片包含田园概念插画和游戏演示；实机录像展示当前的像素人物行走、职工收获与农场动态，使用独立试玩进度。[视频制作与复现说明](docs/assets/readme-videos.md)。

![钓鱼试玩画面](docs/valley-fishing-reeling.png)

## 运行

需要 macOS 14+、Xcode Command Line Tools 和 Godot 4.7.2。首次运行：

```bash
make setup   # 下载并校验引擎，安装 macOS 导出模板
make run     # 启动游戏与 macOS 输入桥接
```

已有本地引擎时，直接 `make run`。也可设置 `GODOT_BIN` 指向自己的 Godot 可执行文件。

| 命令 | 用途 |
| --- | --- |
| `make run` | 正常运行，读取当前进度 |
| `make demo` | 隔离试玩，不读写玩家存档或监听全局输入 |
| `make test` / `make check` | 桥接自检、规则、音乐循环、场景交互和保存恢复测试 |
| `make package` / `make build` | 导出并临时签名 `dist/ValleyFarmer.app` |
| `make snapshot` | 生成实际 GPU 场景截图；可设置 `SNAPSHOT_PATH` |

打包后可执行 `open dist/ValleyFarmer.app`。`make valley`、`make valley-demo`、`make valley-test`、`make valley-package`、`make valley-snapshot` 仍是同一 Godot 游戏的命令别名。仓库已移除原 SwiftUI 农场应用与 SwiftPM 工程。

## 操作与进度

- 点击田地播种、照料或收获，打字推进对应键位作物生长。
- 方向键行走，靠近可交互地点按 Enter；地图可以前往溪边与面包房。
- 点击水面抛竿，咬钩后按住空格或鼠标收线，张力过高时松开。
- 设置中开启 BGM、调整音乐音量，四首本地音乐随场景切换。
- 全局键位统计需玩家主动授权 macOS 输入监控；只保存物理键累计和每日汇总，不保存输入文字、按键顺序或应用名称。

当前存档为 `~/Library/Application Support/TypingFarmerValley/valley-v6.json`，只读取当前格式及 `.bak`。保留临时写入、原子替换和损坏文件隔离，不再读取或迁移历史格式。已有 v6 进度继续使用，磁盘上的旧版存档不会被代码清理操作删除。离线生长最多结算一小时，停在作物成熟，不无限生成收入。

## 开发与资产

- `game/scripts/`：种植、经济、职工、钓鱼、统计、界面与存档。
- `game/native/InputBridge.swift`：macOS 菜单栏与只读全局输入桥接，由 `swiftc` 单独编译。
- `game/assets/`：像素图片、音频、3D 道具与字体；`game/shaders/`：表面纹理和图集背景剔除。
- `game/tests/`：规则与真实音频循环测试；场景检查在 `valley.gd` 中运行。
- **[资产文档](docs/assets/README.md)**：完整生成/编辑提示词、文件索引、尺寸、裁切、来源与重生成流程。
- [钓鱼操作](docs/valley-fishing.md)；其余 `docs/valley-*` 文档保留各次历史迭代记录。

像素素材采用最近邻采样，场景使用原生窗口分辨率渲染。当前包使用本地 ad-hoc 签名；正式分发的 Developer ID 签名与公证尚未配置。字体及第三方模型许可证随资产保留，并随应用打包。
