# 玩家与职工四帧步行动画

> 当前重新使用这两张 2D 图集。源图保存在 `game/assets/pixel/`，裁切与动作实现见 [2D 人物](2d-characters.md)。下文保留完整生成提示词。

工具：内置 imagegen，identity-preserve 编辑模式；2026-09-06。输入参考为 [原角色图](references/walkers-reference.png)，只用来保持人物身份与画风，不保留原来重复的迈步姿态。

最终图原样复制到 `game/assets/pixel/player-walk.png`、`game/assets/pixel/worker-walk.png`，两张都是 1024×1536、4 列 × 4 行。每行是正面、背面、左向、右向；每列是接触、并脚、另一脚接触、另一并脚姿态。角色对应 16 帧。原始像素没有裁改，品红背景由 `walker.gdshader` 去除。

生成时先尝试把两人做在 8×4 合图里，但工具只返回 28 个角色，且部分姿态重复，因此该结果没有入库或接入。之后分别生成，检查过四向帧数、并脚姿态与轮廓。

## 玩家最终提示词

```text
Use case: identity-preserve. The attached image is an identity reference only, NOT a pose reference. Create a NEW 4 columns by 4 rows animation sheet, exactly SIXTEEN full-body sprites. Portrait canvas 1024x1536. Every equal cell 256x384, identical scale and feet baseline local y=340, character top y=55. Flat pure #FF00FF magenta background, no grid or text. Crisp cozy RPG pixel art, warm palette. One complete FOUR-FRAME WALK CYCLE per row: row 1 facing FRONT, row 2 facing BACK, row 3 facing LEFT, row 4 facing RIGHT. Columns must have different leg poses: 1 left foot extended forward/right back; 2 feet passing together under hips; 3 right foot extended forward/left back; 4 feet passing together with opposite arm position. Alternating arms opposite legs. The middle passing frames MUST have boots close together, clearly different from the extended contact frames. Do not repeat the same running pose. Head, hat, body and basket stay at a stable center across all frames; no sliding. Full silhouette entirely within each cell with wide gutters. No shadows or objects outside character. Only ONE character identity across ALL sixteen frames: young farmer with short chestnut hair, straw hat with blue ribbon, BLUE overalls over cream shirt, brown boots. No basket, no worker, no orange shirt.
```

## 职工最终提示词

```text
Use case: identity-preserve. The attached image is an identity reference only, NOT a pose reference. Create a NEW 4 columns by 4 rows animation sheet, exactly SIXTEEN full-body sprites. Portrait canvas 1024x1536. Every equal cell 256x384, identical scale and feet baseline local y=340, character top y=55. Flat pure #FF00FF magenta background, no grid or text. Crisp cozy RPG pixel art, warm palette. One complete FOUR-FRAME WALK CYCLE per row: row 1 facing FRONT, row 2 facing BACK, row 3 facing LEFT, row 4 facing RIGHT. Columns must have different leg poses: 1 left foot extended forward/right back; 2 feet passing together under hips; 3 right foot extended forward/left back; 4 feet passing together with opposite arm position. Alternating arms opposite legs. The middle passing frames MUST have boots close together, clearly different from the extended contact frames. Do not repeat the same running pose. Head, hat, body and basket stay at a stable center across all frames; no sliding. Full silhouette entirely within each cell with wide gutters. No shadows or objects outside character. Only ONE character identity across ALL sixteen frames: adult male farm worker with green cap, short dark hair, RUST ORANGE work shirt, brown dungarees, brown boots, carrying the same small wicker harvest basket. No straw hat, no blue overalls.
```

## 对齐与动作

`game/scripts/farmer_sprite.gd` 保存每帧实际裁切窗口，以帽子/头部中心和鞋底基线对齐。裁切窗口保留原始 PNG，在运行时通过 UV 选择帧；不能直接按等高网格切，否则走动时头顶或脚底会跳动。

`farmer_sprite.gd` 根据实际移动距离推进步态，停下使用并脚帧，保留朝向；待机有轻微呼吸，收获时用脚底固定的俯身变形，阴影固定在地面。`farm_people.gd` 传入碰撞后的实际位移与收获进度，不按玩家输入意图假装移动。俯身是精灵变形反馈，尚未制作独立收割骨骼或动作图集。

## 重生成检查

四向帧数必须正确，四帧应包含明显的并脚与换脚；检查帽子、鞋和篮子完整。测量新图每帧头部中心、鞋底和行高，更新 `farmer_sprite.gd`。通过 `make test` 后，执行 `motion_preview.gd` 的隔离试玩录制，检查动作连续性与静止表现。原图的首次生成与背景修改记录见 [参考图制作记录](walkers.md)。
