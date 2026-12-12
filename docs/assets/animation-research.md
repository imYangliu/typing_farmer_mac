# 键盘农田的逐帧动画调研

2026-12-12 · 以下记录调研结论和应用方法。已用本机 `agy` 生成并接入动作素材，详细提示词、尺寸、裁切、验证和版本限制见[绘本动画记录](storybook-motion.md)。

**把动作拆成关键姿态与连续运动。** 用 Nano Banana 画出拉扯、脱土、叶片回弹的不同姿态。Godot 控制脱土时刻、飞行轨迹、土屑和收益文字。这样可分别检查画面和手感。[Google 的精灵表示例](https://colab.research.google.com/github/google-gemini/cookbook/blob/main/quickstarts/Get_Started_Nano_Banana.ipynb#scrollTo=4514ab10c256) · [Godot 4.7 的区域绘制](https://docs.godotengine.org/en/4.7/classes/class_canvasitem.html#class-canvasitem-method-draw-texture-rect-region)

## 别人怎么做

- Google 的示例用一张 3×3 图表现跳跃，按行切出九帧，再合成 GIF 检查顺序。I/O 的 Infinite Scaler 团队也用提示词和参考图生成精灵表，再交给 WebGL 渲染。后者展示的是场景素材制作，不能证明逐帧动作一定连贯。[Gemini Cookbook 源码](https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_Started_Nano_Banana.ipynb#sprites) · [Google I/O 制作记录](https://blog.google/innovation-and-ai/technology/ai/io-2026-google-ai/)
- 开发者 akb428 从一张角色参考图生成动作表，分动作调速，再放进游戏测试。FeelFlow 用 Antigravity 和 Nano Banana 3 试作八帧行走时，第二行几乎重复第一行。按轮廓外接框逐帧居中又引入了约 10 像素横移。检查时要看动作差异和固定部位，光数格子不够。[Sprite Studio 实作](https://note.com/akb428/n/n3f63f18fbfeb) · [FeelFlow 原图、测量与脚本](https://feelflow.net/blog/2026-12-nano-banana-3-sprite-sheet-animation)
- Google 宣布向个人账号逐步开放 Nano Banana 3。Antigravity 的生图子代理可参考工作区原图，输出透明精灵 PNG。实际使用时记录工具返回的模型标识。没有标识就写「版本未确认」。[Antigravity 官方说明](https://antigravity.google/blog/nano-banana-3/)

## 在溪谷农场里如何使用

1. **对齐第一帧。** 旧版的成熟作物中心比键帽中心高约 17 个逻辑像素。开始收获后，作物中心突然下移到键帽中心，绘制尺寸也从 90×104 切成了 78×82。新版沿用成熟姿态的根部、尺寸和摆角，弯腰后才离土。[姿态与轨迹](../../game/scripts/storybook_motion.gd)
2. **逐格检查。** 新图集用于三种成熟作物和阿麦。原来的 [crops.png](../../game/assets/storybook/crops.png) 仍供幼苗、花圃和界面使用。检查帧边缘和透明度后，分别按麦秆、根尖和前爪确定落点。[绘本农田](storybook.md) · [HUD 取图](../../game/scripts/hud.gd#L251-L252)
3. **按动作分配时间。** 这次用 `state.elapsed` 控制姿态切换。胡萝卜蓄力只停留 80 毫秒，腾空后还可以看清表情。若改用 `SpriteFrames`，单帧时长参数是相对权重。[Godot 帧时长换算](https://docs.godotengine.org/en/4.7/classes/class_spriteframes.html#class-spriteframes-method-get-frame-duration)
4. **让反馈跟随事件。** 收获立即结算。每格的弹出动作和新苗状态单独保存，快速补种仍能看完整个脱土动作。土屑复用旧图第 12 格，运行时计算抛物线。若改用单次 `GPUParticles2D`，需要立即重播时可调用 `restart()`。[收获与补种](../../game/scripts/farm_state.gd#L203-L252) · [绘制逻辑](../../game/scripts/storybook_farm.gd) · [Godot 单次粒子重播](https://docs.godotengine.org/en/4.7/classes/class_gpuparticles2d.html#class-gpuparticles2d-property-emitting)

用[隔离试玩脚本](../../game/tests/storybook_preview.gd)重复同一段操作。逐帧确认起始位置，原速检查快速敲键、全收、补种和金额文字。小窗口另查裁切、层级和命中区域。
