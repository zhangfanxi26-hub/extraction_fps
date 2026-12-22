# 任务系统框架

导航：[世界观](LORE.md) · [游戏设计](GDD.md) · [技术架构](ARCHITECTURE.md) · [贡献指南](../CONTRIBUTING.md)

## 任务类型

| 类型 | ID | 完成条件 | 切片是否实现 |
|---|---|---|---|
| 搜刮 | `retrieve` | 撤离后在基地交付指定物品 | 是 |
| 击杀 | `eliminate` | 击倒指定目标若干 | 是 |
| 撤离 | `extract` | 从指定撤离点离开 | 是 |
| 探索 | `explore` | 到达指定区域 | 是 |
| 交互 | `interact` | 对终端等物体持续操作 | 是 |
| 护送、限时、防守 | — | 依赖更复杂的 AI | 否 |

一个任务可包含多个目标，默认全部完成才算完成。

## 通用规则

- 状态机：`LOCKED → AVAILABLE → ACTIVE → COMPLETED`。阵亡、超时或强退不会导致任务失败。
- `requires_extraction = true` 的目标，本局未撤离则本局进度作废；`false` 的目标进度立即保留并写盘。
- `retrieve` 在交付时计数，支持分批交付。出售物品不清除已交付数量。
- 任务物品占背包格。撤离后玩家选择交付或出售；阵亡则掉落。
- 任务进行中，每次进场按“所需 − 已交付 − 仓库现有”刷新任务物品。
- 任务物品**可以出售**，不打 `soulbound`。出售价要低，避免反复刷取获利。
- 同时最多接 3 个任务。
- 声望范围 -100 到 100，初始值：互助会 0，衡远 0，拆船帮 -50。切片阶段声望只记录，不产生效果。

## 数据结构

用 Godot 自定义 `Resource`，每个任务一个 `.tres` 文件，放在 `data/missions/`。

```gdscript
# objective_data.gd
class_name ObjectiveData
extends Resource

enum Type { RETRIEVE, ELIMINATE, EXTRACT, EXPLORE, INTERACT }

@export var type: Type
@export var target_id: StringName      # 物品、敌人、区域或撤离点 ID
@export var count: int = 1
@export var requires_extraction: bool = true  # 对 RETRIEVE 无效，以交付为准
```

```gdscript
# mission_data.gd
class_name MissionData
extends Resource

@export var id: StringName
@export var faction_id: StringName
@export var title_key: String
@export var briefing_key: String
@export var completion_key: String
@export var objectives: Array[ObjectiveData] = []
@export var reward_money: int = 0
@export var reward_items: Dictionary = {}       # item_id -> 数量
@export var reward_unlocks: Array[StringName] = []  # 永久解锁，如通行码
@export var reward_reputation: Dictionary = {}  # faction_id -> 增减值
@export var prerequisite_missions: Array[StringName] = []
@export var min_reputation: Dictionary = {}     # faction_id -> 最低值
```

任务系统只监听事件（`item_delivered`、`enemy_killed`、`area_entered`、`interaction_done`、`player_extracted`、`player_died`），不直接依赖武器或背包代码。

## 首批任务

### M01 回得来才算数
- **ID**：`mutual_first_run`｜**派系**：互助会｜**前置**：无
- **目标**：`extract` 从渔市小码头撤离
- **奖励**：500 现金，绷带 ×2，互助会 +5
- **简报**：“新来的？先别惦记值钱货。进去认认路，从我们的小码头出来。账上记你一条活人。”
- **完成**：“回来了。比上一个强。”

### M02 冷库里的药
- **ID**：`mutual_cold_meds`｜**派系**：互助会｜**前置**：M01
- **目标**：`retrieve` 药箱 ×2（冷库）
- **奖励**：1200 现金，急救包 ×1，互助会 +10
- **简报**：“三号楼的老何断药四天了。冷库里有两箱，蓝色封条。别拆，拆了就没法放。”
- **完成**：“两箱，封条完好。老何欠你的，我替他记着。”

### M03 那一晚的记录
- **ID**：`hy_dispatch_log`｜**派系**：衡远｜**前置**：M01
- **目标**：`interact` 调度塔终端导出日志；`retrieve` 日志硬盘 ×1
- **奖励**：2500 现金，解锁检查站通行码，衡远 +10
- **简报**：“您好。请从调度塔终端导出指定时段的日志。内容与您无关，请勿查阅。硬盘损坏不予结算。”
- **完成**：“已签收。另外，日志缺了十一分钟。您确定没有动过它？”

### M04 清一清堆场
- **ID**：`hy_clear_yard`｜**派系**：衡远｜**前置**：M03
- **目标**：`eliminate` 拆船帮武装人员 ×4（进度保留）
- **奖励**：3000 现金，步枪弹药 ×90，衡远 +10，拆船帮 -10
- **简报**：“堆场的非授权人员影响了回收进度。公司不会要求您做任何违法的事。公司只关心进度。”
- **完成**：“进度恢复正常。本次通话不作记录。”

### M05 拿电来换
- **ID**：`breaker_cells`｜**派系**：拆船帮｜**前置**：M02
- **目标**：`explore` 干船坞配电间；`retrieve` 电池芯 ×3
- **奖励**：2000 现金，霰弹枪 ×1，拆船帮 +25，互助会 -5
- **简报**（船坞外的纸条）：“想做买卖就拿诚意来。配电间，三块芯。我的人照样会开枪，他们没看过这张纸。”
- **完成**：“有点本事。下回来，先喊一声，也许管用。”

M05 不要求拆船帮声望：它是与敌对派系建立关系的入口。

## 后续扩展

M03 的硬盘可做成分支：交给衡远拿钱，或交给蔡姨换声望和剧情。需要增加“互斥任务”字段，切片阶段不做。
