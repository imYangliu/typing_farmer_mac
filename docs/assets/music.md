# 溪谷 BGM 制作与接入

## 当前实际状态

四首用户于 2026-09-06 提供的 MP3 已接入游戏，均为 44.1 kHz、立体声、192 kbps。文件原样复制，未转码、裁切或改动音量；来源文件名和 SHA-256 记录在 `game/assets/audio/music/sources.json`。用户未提供实际生成工具或模型名称，因此这里不推定生成来源。

| 场景 | 游戏曲名 | 原始文件 | 时长 | 游戏文件 |
| --- | --- | --- | --- | --- |
| 白天农田 | 溪谷的呼吸 | Where_the_Valley_Breathes.mp3 | 110.73 秒 | day.mp3 |
| 夜晚农田 | 窗畔谷风 | Window_Panes_and_Valley_Air.mp3 | 110.32 秒 | night.mp3 |
| 面包房来信 / 磨坊 | 麦田上的阳光 | Sunlight_Over_the_Wheat.mp3 | 98.27 秒 | bakery.mp3 |
| 钓鱼 | 粼粼日光 | Sunlight_on_the_Ripples.mp3 | 98.04 秒 | pond.mp3 |

4.7 已有独立 BGM 开关、音量、循环播放和 1.5 秒双音轨淡入淡出。保留用户原有开关及音量设置；若原先关闭，在游戏设置中开启即可。游戏不需要在线 MCP 或 API 密钥。无法识别的场景复用当前日间曲 `day.mp3`。

四首完整解码成功，全曲 PCM RMS 均约 -14.3 dBFS，暂不额外归一化。原曲尾部已有淡出，整曲循环保留自然停顿；尚未做节拍或乐句级的无缝循环剪辑。自动验证四首资源分别加载、循环越过曲尾、场景淡入淡出和关闭停止播放；这些检查不能替代人工试听旋律、意外人声或审美匹配。

以下保留最初的制作规格与提示词，便于后续扩充曲库。这些是开发时提供的四组原始草案，未收到用户实际生成时提交的提示词或模型返回记录；不能把它们当作已确认的音频生成溯源。最终文件与场景对应以上表为准，尤其面包房使用 Sunlight Over the Wheat，夜晚使用 Window Panes and Valley Air。

## Gemini MCP 是否可用

可以，但需要 MCP 实际封装音乐生成与音频导出。仅提供 Gemini 对话、图片理解或 TTS 的 MCP 不能因此被当作音乐生成器。

截至本轮查询，Google 官方 [Lyria 音乐生成文档](https://ai.google.dev/gemini-api/docs/music-generation) 提供 Gemini API 的 Lyria 模型、纯器乐提示和音频输出；另有 [Lyria RealTime](https://ai.google.dev/gemini-api/docs/realtime-music-generation) 用于实时音乐流。这个单机游戏更适合开发阶段生成曲目，保存到项目里，游玩时离线播放。

接入后需要确认：能列出可用的 Lyria 模型，能提交音乐提示词，能取得生成后的音频文件；如果是异步生成，还需要任务状态读取。真实可用模型以该 MCP 和关联账号返回为准。凭据应保留在 MCP 服务端配置，不进入游戏源码。

## 原始四组制作提示词

共同要求：原创纯器乐，不参考具体已有游戏旋律；柔和动态、无演唱和旁白、无突兀打击、适合长时间工作陪伴。先生成每场景 1 个约 90–120 秒版本，试听通过后再扩充曲库。让四首曲子共享自然木质音色，场景之间变化节奏和配器。

### 日光麦田 → `day.ogg` / `day.mp3` / `day.wav`

> Compose an original 100-second instrumental soundtrack for a cozy pixel-art keyboard farming game. A sunny small valley, wheat moving in a light breeze, unhurried daily work. Around 78 BPM, warm acoustic guitar fingerpicking, gentle wooden marimba, a restrained flute countermelody, soft upright bass. Bright D major with occasional gentle sixth chords. Small repeated motifs with subtle variations, plenty of space between notes. Quiet even dynamics, no vocals, no spoken words, no sharp percussion, no dramatic build or final crash. A stable harmonic ending that can be edited into a clean loop. Entirely original melody.

### 萤火晚风 → `night.ogg` / `night.mp3` / `night.wav`

> Compose an original 110-second instrumental night theme for the same cozy pixel-art farming valley. Fireflies, warm windows, plants quietly growing while someone works. Around 62 BPM, soft felt piano, very sparse music-box notes, warm sustained strings, a barely audible brushed texture. Use gentle D major and B minor colors with a peaceful resolving mood. Intimate and spacious, quieter and less melodic than the day theme. No vocals, no speech, no sudden swells, no sharp high-frequency sounds or dramatic ending. Consistent dynamics suitable for unobtrusive looping background music. Entirely original melody.

### 溪边慢时光 → `pond.ogg` / `pond.mp3` / `pond.wav`

> Compose an original 100-second instrumental fishing theme for a peaceful pixel-art creek. A small wooden dock, reeds and slow ripples, taking a pleasant break from work. Around 70 BPM, gentle nylon guitar, airy flute phrases, mellow vibraphone and sparse soft bass. Relaxed flowing rhythm, warm G major colors that blend naturally with a D major farm theme. Leave space for game sounds such as splashes and a fishing reel. No recorded water or bird effects baked into the music, no vocals, no speech, no dramatic chase music. Quiet consistent dynamics and a loop-friendly harmonic ending. Entirely original melody.

### 面包出炉了 → `bakery.ogg` / `bakery.mp3` / `bakery.wav`

> Compose an original 90-second instrumental theme for a cozy village bakery in a pixel-art farming game. Warm bread, a small breakfast courtyard, neighbors stopping by. Around 86 BPM, lightly plucked acoustic guitar, soft clarinet, understated accordion chords and round upright bass. Cheerful but restrained, a gentle walking rhythm with a short memorable original motif. Warm major-key harmony compatible with the same pastoral soundtrack. No vocals, no speech, no loud drums, no sudden changes or climactic ending. Even background dynamics and a phrase ending suitable for a seamless loop edit.

## 落地流程

1. 用实际可调用的音乐工具生成音频，保留提示词、返回的模型名、生成来源和原始文件。
2. 试听旋律、动态、是否有意外人声，确认与对应场景合适；检查可听文件确实存在，不能把提示词或任务 ID 当成完成。
3. 对需要的曲目裁切循环点、处理首尾衔接，统一音量。生成提示里写“循环”不等于实际音频已无缝。
4. 将通过试听的音频放入 `game/assets/audio/music/`，使用上面的场景名。每场景只保留一个选定格式，重新导入并打包。
5. 验证昼夜、钓鱼、面包房切换与音量持久化，实际听两轮循环。替换文件时保持场景名，并同步核对曲名。

代码优先查找 `.ogg`、`.mp3`、`.wav`。未知场景复用 `day.mp3`，切换到相同音轨不会重新从头播放。支持日间/夜间农田、钓鱼页面、面包房来信和磨坊页面的自动选曲。游戏不需要在线生成，也不会携带音乐模型密钥。
