# 溪谷农场 · 像素 2.5D 版

当前版本 **4.7**：钓鱼改为可点击水面抛竿、按住收线/松开缓压的操作玩法；十二种像素鱼、三处钓点、夜间稀有鱼、可点击图鉴和最长纪录。新增 BGM 独立开关、音量与场景淡入淡出；已接入四首用户提供的配乐，分别用于白天、夜晚、钓鱼与面包房，离线循环播放。

**直接打开 `dist/ValleyFarmer.app` 开始玩。** 顶部地图进入溪边；鱼咬钩后按住空格或鼠标收线，张力过高就松开。农田近景、热力图、挂机、职工、行走与面包房建设保留。

![可操作的钓鱼与十二种像素鱼图鉴，试玩数据](docs/valley-fishing-reeling.png)

运行：`make valley` · 试玩：`make valley-demo` · 测试：`make valley-test` · 打包：`make valley-package`

首次搭建运行 `./script/setup_valley.sh`。详见 [4.7 钓鱼与音乐](docs/valley-fishing.md)、[BGM 提示词与接入状态](docs/bgm-generation.md)；原有 [4.6 世界、挂机、热力图与验证](docs/valley-world-statistics.md)；原有 [行走与职工](docs/valley-people.md)、[经营循环说明](docs/valley-gameplay.md)。

下面保留旧 SwiftUI 版本的说明和命令；旧应用 `dist/TypingFarmerMac.app` 与旧存档仍独立可用。

---

# Typing Farmer Mac

Typing Farmer Mac 是一个 macOS 菜单栏农场陪伴游戏。它会监听键盘和鼠标输入，把日常打字行为转化为农作物的成长：每一个键位都是一块小田地，敲击对应按键会推进作物生长，成熟后可以收获金币，再用金币解锁新的作物或领养宠物。

这个项目起步于概念验证（POC），现在已经扩展为原生 macOS 单机农场：8 种作物、装饰布置、农场升级、图鉴、每日目标、成就、输入图表和独立迷你模式。最新 3.0 已围绕场景、操作和游戏反馈重做主界面，详见 [场景式游戏重做](docs/game-redesign.md)。旧版内容记录见 [2.0 说明](docs/replica-v2.md)。

![Typing Farmer Mac 游戏截图](docs/meadow-game.png)

![农场手记](docs/farm-journal.png)

## 项目动机

我最初是在 Steam 上看到一款叫《指尖农场》的游戏。它把键盘输入和种田玩法结合起来，概念很有趣，当时希望在 Mac 上获得类似体验。于是我想做一个面向 macOS 的版本：它应该足够轻量，可以常驻菜单栏；也应该足够贴近系统，可以在不打扰用户正常工作的前提下监听输入事件，让打字自然地变成游戏进度。

Typing Farmer Mac 就是在这个背景下诞生的。它试图把「工作时的键盘输入」变成一种轻量的陪伴反馈：你不需要专门打开一个复杂游戏，只要正常使用电脑，农场就会慢慢生长。

## 游戏内容

当前版本包含这些核心玩法和功能：

- 键盘形农场：每个键位对应一块田地，按下某个键会让对应田地上的作物成长。
- 作物成长与收获：作物成熟后可以点击收获，获得金币。
- 作物解锁：默认作物是小麦，后续可以用金币解锁番茄、玉米、草莓等作物。
- 宠物系统：当前包含小狗和小猫，宠物会在农场中活动，并可参与自动收获。
- 任务列表：可以记录简单待办，把游戏陪伴和日常工作流结合起来。
- 番茄钟：内置专注计时，完成专注后会记录统计并奖励金币。
- 输入统计：记录每日键盘输入、鼠标点击和专注次数。
- 本地存档：游戏状态、窗口位置和设置会保存在本机 Application Support 中。
- 菜单栏入口：应用以 macOS 状态栏图标常驻，点击即可打开或隐藏农场窗口。
- 背景音乐和像素风素材：项目内置作物、土地、金币、宠物和背景音乐资源。

## AI 驱动的开发实验

这个项目同时也是一次 AI 驱动开发实验。我想观察：一个完全没有接触过游戏行业的人，如何通过 AI 的方式去开发一款游戏，并在过程中理解游戏开发的不同层面。

### 使用的 AI 工具

这个项目尝试把不同类型的 AI 工具放进同一个游戏开发流程中：

- 编程开发：主要使用 Codex 辅助完成技术选型、代码实现、架构拆分、测试和文档整理。
- 图像素材与绘图：使用 Image 2（Codex Imagegen Skill）辅助生成或迭代游戏图片素材。
- 游戏 BGM：使用 Minimax Music 生成背景音乐方向的素材。
- 游戏 CG：计划后续尝试使用 Seedance 生成游戏 CG 或宣传视频内容，目前仍是 Todo。

### 素材生成

游戏里的视觉素材适合使用 Codex、Image 2 等生成工具辅助制作。这个方向的重点不是单张图片是否足够精美，而是探索 AI 是否可以帮助个人开发者快速建立一套风格相对统一的游戏资产，包括作物不同阶段、土地状态、宠物动作和 UI 辅助图标。

### 多模态结合

从更长期的角度看，图像、视频、音频和文本模型可以组合成一条新的创作流水线。未来类似项目可以继续生成配音、背景音乐、游戏 CG、角色动画、剧情文本甚至宣传素材。当前项目只使用了其中一部分能力，但它代表的是一个更大的愿景：游戏开发的门槛会随着多模态 AI 的成熟而不断降低。

### 最佳实践探索

本次开发主要由 AI 推荐技术方案和工程实践。针对 macOS 菜单栏游戏这个场景，AI 推荐使用 Swift 和原生 macOS 能力，因为它们更贴近系统环境，也更适合实现菜单栏托盘图标、SwiftUI/AppKit 混合界面、键盘事件监听和本地持久化。

项目当前采用 Swift Package Manager 构建，核心规则与 UI 做了模块拆分：

- `TypingFarmerCore`：游戏状态、作物、宠物、任务、统计、番茄钟等核心规则。
- `TypingFarmerMacSupport`：macOS 键盘布局、本地存档等支持能力。
- `TypingFarmerMac`：菜单栏应用、输入监听、SwiftUI/AppKit 窗口和资源加载。
- `TypingFarmerCoreSelfTest` / `TypingFarmerMacSupportSelfTest`：轻量自检入口。
- `Tests`：Swift Testing 单元测试。

## 当前状态与不足

当前版本已经完成一条稳定的核心链路：日常输入推动成长，成熟作物和宠物收获产生金币，专注也会提供奖励，金币再用于解锁作物和领养宠物。首次授权界面会明确说明隐私边界，任务、专注和设置则收纳在独立控制面板中。

当前已加入长期目标、升级经济和装饰布置。商业原作的 Steam 联机、捕鱼、完整动物内容和自由网格布置仍未实现；具体边界见增强版说明。

## 技术实现

项目要求 macOS 14+，使用 Swift Package Manager 管理构建。UI 层混合使用 SwiftUI 和 AppKit，状态栏入口由 AppKit 管理，主窗口和控制面板由 SwiftUI 渲染。

输入监听基于 CoreGraphics event tap，并使用 Accessibility 权限。监听方式是 listen-only，不会拦截、修改或消费用户真实的键盘和鼠标事件；应用只保留事件次数和硬件键位，不记录输入文字。监听器覆盖普通键与修饰键，并会在系统暂时禁用 event tap 后自动恢复。

本地数据通过 Codable JSON 持久化，保存游戏进度、窗口设置、作物状态、任务和统计信息。输入会批量提交，存档按固定频率限流写入；覆盖有效存档前会保留 last-known-good 备份，损坏文件会先隔离再恢复。

## 运行方式

构建项目：

```bash
make build
```

运行完整验证：

```bash
make check
```

单独运行测试或自检：

```bash
make test
make selftest
```

以标准 macOS `.app` 形式构建并启动：

```bash
make run
```

只生成本地 release app bundle：

```bash
make package
```

生成结果位于 `dist/TypingFarmerMac.app`。本地开发默认使用 ad-hoc 签名；正式分发仍需配置 Developer ID、notarization 和对应发布身份。

首次运行时，需要在系统设置中授予辅助功能权限，否则应用无法监听键盘和鼠标输入。

## UI 快照验证

项目支持离屏快照渲染，用于检查主要界面是否存在明显裁切或重叠：

```bash
make snapshot
make snapshot-panels
```

`make snapshot` 会生成并校验主农场窗口
`/tmp/typing-farmer-snapshot.png`，默认 `1040x680` point 渲染在 Retina
显示器上应为 `2080x1360` 像素。

`make snapshot-panels` 会分别生成农场、专注、设置三个控制面板快照：

- `/tmp/typing-farmer-farm-panel.png`
- `/tmp/typing-farmer-focus-panel.png`
- `/tmp/typing-farmer-settings-panel.png`

每张控制面板快照默认 `360x640` point，Retina 输出应为 `720x1280`
像素。两个 Make 目标都会在尺寸不符或文件为空时失败。需要直接调用底层渲染器时，仍可使用：

```bash
swift run TypingFarmerMac --snapshot /tmp/typing-farmer-snapshot.png
sips -g pixelWidth -g pixelHeight /tmp/typing-farmer-snapshot.png
```

## 展望

这个项目目前还不是一个成熟游戏，但它已经说明：AI 可以帮助个人开发者跨过很多早期门槛，从技术选型、架构拆分、原生 API 使用，到素材生成、测试和迭代，都能提供相当实际的帮助。

随着 AI 在图像、视频、音频、3D、代码和交互设计等层面继续增强，并且这些能力可以更自然地组合起来，未来会有更多普通人参与到游戏构建中。任何人都可以更快地把自己的想法变成一个可以运行、可以体验、可以继续打磨的作品。Typing Farmer Mac 正是这个方向上的一次小实验。

## 开源协议

本项目采用 [MIT License](LICENSE)。这是一个宽松的开源协议，适合当前这种概念验证、学习和实验性质的项目，方便其他人阅读、运行、修改和二次开发。

如果后续继续加入来自第三方平台或 AI 生成平台的音乐、CG、图片等素材，需要单独确认这些平台的授权条款是否允许随项目一起开源分发。
