# 建筑模型与环境动画

本轮建筑沿用可编辑的 Godot 几何，细化结构与材质，不依赖外部建模工具。它们没有图像生成提示词；这里记录实际建模入口和美术约束，便于直接修改。

## 模型入口

| 内容 | 代码 | 当前结构 |
| --- | --- | --- |
| 房顶 | `architecture.gd: roof` | 双坡顶、6 层错列瓦片、10 列、搭接厚度、底层遮光、屋脊与山墙梁；瓦片合入一个顶点色网格，避免每片创建节点 |
| 表面细节 | `roof_detail.gdshader` | 固定世界尺寸的轻微像素磨损，替代此前把完整小屋顶图案投射到大屋顶上的重复纹理 |
| 面包房 / 磨坊 | `architecture.gd: house / window` | 门框、门板分缝、铁件、铆钉、百叶窗板、窗台、玻璃反光、砖角、侧墙梁、烟囱口 |
| 遮阳棚 | `architecture.gd: awning` | 分段弧面、布条、垂边、支杆和斜撑，采用暖米色与灰绿条纹 |
| 水车 | `world.gd: make_wheel / animate` | 双环轮辋、双侧轮辐、16 块桨板、金属轴/螺栓、固定支架；速度渐变及固定池水滴，不反复创建粒子节点 |
| 水井 | `landscape.gd: well` | 石圈压顶、绞盘轴与摇柄、桶箍，保留原有取水入口与占地 |
| 桥 | `landscape.gd: bridge` | 木板钉头、栏柱顶盖和斜撑，保留原有可走桥面 |
| 烤炉 / 烟 | `landscape.gd: bakery_workshop / animate` | 拱形砖口、小范围火光波动、烟团独立淡入淡出，仍按面包房进度显现 |

视觉目标：清晰的结构和轮廓、统一的暖木/陶瓦/青灰色、适合近景的局部细节；键盘农田仍是画面主体。新增几何未扩张建筑碰撞范围，也不改变经营收益。

## 动作

- 玩家、职工与 NPC：当前统一使用 2D 精灵；按实际移动距离切换四向步态，见 [2D 人物](2d-characters.md)。
- 职工：保留 1.8 秒收获和 46% 时点的一次结算；精灵提供轻微俯身与恢复反馈。
- 阿麦：以实际走过的距离换帧，停下保留朝向。
- 母鸡：走动、停留、啄食、折返交替，避免持续滑行。
- 水车：从静止或慢转逐渐加速，结束加工逐渐回到空闲转速。

人物当前素材和修改入口见 [2D 人物](2d-characters.md)。

## 实机预览与验证

[历史 2D 游戏录屏](../valley-motion.mp4)使用隔离试玩状态，包含人物走动、职工收获、水车、烟和母鸡；不是概念动画，不写入玩家存档。截图同样来自实际渲染。

![建筑与动作更新](../valley-2d-characters.png)

可重新录制 PNG 帧序列：

```bash
mkdir -p /tmp/valley-motion
.tools/godot/Godot.app/Contents/MacOS/Godot --path game \
  --write-movie /tmp/valley-motion/frame.png --fixed-fps 12 --quit-after 84 \
  --script res://tests/motion_preview.gd -- --demo --showcase
```

`motion_preview.gd` 没有 `--demo` 时直接拒绝运行。仓库视频由实际 PNG 帧用系统 AVFoundation 编码为 H.264，1280×800、12 FPS、7 秒，无音轨；12 FPS 是这份预览的采样率，正常游戏不受此限制。

修改后运行 `make test`、`make package`，检查新图集不串帧、站立不滑步、建筑/桥碰撞、工人收获、水车加速、昼夜和小窗口可读性。
