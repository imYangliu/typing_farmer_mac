# 溪谷农场开发说明

## 项目结构

- 当前游戏是 `game/` 下的 Godot 4.7.2 项目，macOS 14+，固定斜俯视 2.5D 像素农场。
- `game/scripts/farm_state.gd` 管理规则；`valley.gd` 协调输入、场景和保存；`hud.gd` / `valley_pages.gd` 管理界面。
- `game/native/InputBridge.swift` 是唯一的 Swift 组件：macOS 菜单栏与只读全局键位统计，直接由 `swiftc` 编译。仓库没有 SwiftPM 农场应用。
- 只支持当前 v6 存档及同版本 `.bak`；不增加旧格式迁移。保留原子写入、损坏文件隔离和有效备份恢复。测试、试玩、截图不得改动真实存档。

## 命令与验证

- `make setup`：安装固定 Godot 引擎与导出模板。
- `make run` / `make demo`：正常运行 / 隔离试玩。
- `make test` 或 `make check`：原生桥接自检、状态规则、四首音乐曲尾循环和实际场景交互检查。
- `make package`：导出并签名 `dist/ValleyFarmer.app`。
- `make snapshot SNAPSHOT_PATH=/tmp/valley-farm.png`：实际 GPU 截图。
- 代码修改后运行 `make test`；涉及打包、资源或路径时还要运行 `make package`。视觉变更要检查真实截图；默认 2080×1300，同时留意小窗口布局。
- 不需要执行已删除的 SwiftPM 构建或测试命令。保留 `make valley*` 作为 Godot 命令别名。

## 资源与代码约定

- 新机制在代码中用简短注释说明原因。
- 所有素材说明、完整提示词、编辑迭代、来源、尺寸与裁切约束放在 `docs/assets/`，入口是 `docs/assets/README.md`。
- 缺少美术素材时优先使用 Image 2 / 内置 imagegen，与现有画风一致，避免次要元素压过键盘农田。
- 原始图片尽量保留；图集裁切与背景剔除由 Godot 处理。更换素材后同步记录真实尺寸并验证裁切。
- 不将构建缓存、下载的引擎、应用包、桥接二进制或玩家存档提交到仓库。
