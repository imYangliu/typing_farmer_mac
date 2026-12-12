# 溪谷农场 · 绘本键盘农场

[![溪谷农场宣传片，点击观看](docs/valley-storybook.jpg)](docs/valley-storybook.mp4)

[观看 30 秒实机宣传片《阿麦把四季寄给你》](docs/valley-storybook.mp4) · [制作与复现](docs/assets/storybook-trailer.md)

在 Mac 上打字，照料一座键盘农场。第一次打开，阿麦就捎来了两块成熟的麦田。敲 Q 或 W，或直接点手账里的麦子，就能收下第一份小麦。设置里随时可以翻看玩法说明。

![阿麦送来第一片麦田](docs/valley-welcome.jpg)

收下两块田的小麦后，打开左上角的来信。可以给集市供货攒金币，也可以帮诺拉搭起备料台、开炉卖面包、办一桌花田早餐会。

## 去溪边歇一会儿

![夜晚水车湾收线](docs/valley-reeling.jpg)

点顶部「溪边钓鱼」，阿麦会陪你去浅滩、深潭和水车湾。三处钓点各有白天和夜晚。打开「溪鱼手册」，选中一条未知鱼，按线索前往对应地点。钓到鱼会获得金币，并让全田生长 15%。[钓鱼操作](docs/valley-fishing.md) · [绘本资源及实机回放方法](docs/assets/storybook-creek.md)

## 阿麦的四季邮局

点农场左下角的信箱，选今天去哪里。照料农田、弹一段风铃、去指定水域钓一条鱼，完成任意一项就会收到阿麦的信。每项每天给 1 片金叶。当天收到第一封后，可以选明天的目的地。

![春樱坡的第六封信](docs/valley-mail.jpg)

- **照料农田**。每天敲键 80 至 160 次，或亲自收获 3 至 6 块田。具体数量每天变化。自动帮手的收成不计入。
- **风铃小径**。按亮起的字母，或直接点击 12 个音。首音开始计时，弹错后加 1 秒，可以接着弹。重弹能刷新纪录，琴键不计入农田统计。
- **溪边采风**。从邮局出发会切到当天指定的水域和游戏内昼夜。有鱼竿留在水里时会先续钓，之前的进度保留。
- **庭院装扮**。每条邮路的第 1 封送一件摆件。第 3、6 封解锁的摆件分别需要 2 片金叶和 60 金币、4 片金叶和 120 金币。制作后可免费切换。2 片金叶也能唤雨，让生长中的作物增加 35 个百分点。
- **朋友来做客**。集齐一站的 6 封信，故事里的朋友就会来水渠边。每天可招待一次，分享 1 份余粮加 1 点好感，最爱的食物加 2 点。委托和待磨粉材料会预留。每位朋友的好感达到 3、8、15 时，农田基础生长速度各增加 1%，四位合计最多 12%。

邮局按 Mac 本地日期换题。漏掉几天不跳过故事，也不扣好感。春樱坡、夏灯湾、枫糖镇和雪松岭共有 24 封不同的信，集齐后重游会给明信片加盖金色邮戳。已有 v6 农场保留原进度，从第一封信开始。[原画与隔离回放方法](docs/assets/storybook-post.md)

<details>
<summary>早期版本视频</summary>

[早期宣传片](docs/valley-trailer.mp4) · [早期散步视图](docs/valley-gameplay.mp4) · [制作与复现说明](docs/assets/readme-videos.md)

</details>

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

打包后可执行 `open dist/ValleyFarmer.app`。[从欢迎页隔离试玩](docs/assets/storybook-ui.md#在打包应用中复现)可重新体验第一次收麦，正式存档不受影响。

`make valley`、`make valley-demo`、`make valley-test`、`make valley-package`、`make valley-snapshot` 仍是同一 Godot 游戏的命令别名。仓库已移除原 SwiftUI 农场应用与 SwiftPM 工程。

## 操作与进度

- 点击田地播种、照料或收获，打字推进对应键位作物生长。
- 直接点农田旁的面包房或店前小院查看委托。修好水车后，点水车即可磨粉。仓库会计算余粮售价并保留已接委托的材料。
- 点击水面决定落点，或按空格瞄准金色鱼群。看到感叹号就按住空格或鼠标收线，张力变红时松手。
- 设置中开启 BGM、调整音乐音量，四首本地音乐随场景切换。
- 全局键位统计需玩家主动授权 macOS 输入监控；只保存物理键累计和每日汇总，不保存输入文字、按键顺序或应用名称。

当前存档为 `~/Library/Application Support/TypingFarmerValley/valley-v6.json`，只读取当前格式及 `.bak`。保留临时写入、原子替换和损坏文件隔离，不再读取或迁移历史格式。已有 v6 进度继续使用，磁盘上的旧版存档不会被代码清理操作删除。离线生长最多结算一小时，停在作物成熟，不无限生成收入。

## 开发与资产

- `game/scripts/`：种植、经济、建设、钓鱼、统计、界面与存档。
- `game/native/InputBridge.swift`：macOS 菜单栏与只读全局输入桥接，由 `swiftc` 单独编译。
- `game/assets/`：绘本原画、音频、字体及早期版本素材；`game/shaders/`：表面纹理和图集背景剔除。
- `game/tests/`：规则与真实音频循环测试；场景检查在 `valley.gd` 中运行。
- **[资产文档](docs/assets/README.md)**：完整生成/编辑提示词、文件索引、尺寸、裁切、来源与重生成流程。
- [钓鱼操作](docs/valley-fishing.md)；其余 `docs/valley-*` 文档保留各次历史迭代记录。

绘本使用线性采样，场景按窗口分辨率渲染。当前包使用本地 ad-hoc 签名；正式分发的 Developer ID 签名与公证尚未配置。字体及第三方模型许可证随资产保留，并随应用打包。
