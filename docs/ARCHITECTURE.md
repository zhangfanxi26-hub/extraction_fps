# 技术架构

起草：Claude（据讨论中 DeepSeek 的各版修订与现有代码整理）｜评审：待定｜状态：草案

导航：[游戏设计](GDD.md) · [世界观](LORE.md) · [任务系统](MISSIONS.md) · [贡献指南](../CONTRIBUTING.md)

## 基线

Godot 4.8 标准版，纯 GDScript，静态类型，GUT 9.7.1。单机优先，状态修改集中在 Service，便于以后改为服务器权威。

## 目录

```
addons/gut/        测试框架
assets/            美术音频与 CREDITS.md
data/missions/     任务 .tres
docs/
scripts/autoload/  单例
scripts/data/      ItemData、ItemStack、MissionData、ObjectiveData
scripts/state/     PlayerState
tests/
```

物品目前是 `ItemDatabase` 的内置默认值；`data/items/` 与场景目录尚未建立。

## Autoload（按加载顺序）

| 名称 | 职责 |
|---|---|
| `EventBus` | 事件信号 |
| `ItemDatabase` | 物品定义 |
| `InventoryService` | 仓库增删查、部署扣除 |
| `EconomyService` | 现金、出售、救济判定 |
| `MissionService` | 任务状态、进度、交付、奖励 |
| `RaidService` | 部署、撤离、阵亡、超时、救济领取的入口 |
| `GameState` | 单局计时与潮汐 |
| `SaveService` | 存档；必须最后加载 |

`PlayerState` 是场景节点，保存本局背包。

## 单局链路

- `deploy(loadout, player_state)`：校验并扣仓库 → 写盘 → 装备放入 `PlayerState` → 开始计时。
- `extract(id, player_state)`：物品回仓库 → 提交本局进度 → 停止计时、写盘。
- `die` / 超时：丢弃本局进度和背包 → 停止计时、写盘。

## 强退语义

装备在部署时已扣除并写盘，强退后拿不回来。未提交的任务进度同样丢失。`requires_extraction = false` 的击杀在发生时提交并写盘，不受影响。这是设计意图。

## 数据与任务

- `soulbound` 在 `ItemStack` 实例上，不同标记的物品不合并。
- `ItemData.base_value` 是 `price_unit` 个物品的价格。
- 任务状态：`LOCKED → AVAILABLE → ACTIVE → COMPLETED`。全部前置完成才开放。
- `retrieve` 只通过 `MissionService.deliver()` 计数。

## 存档

单个 JSON，先写临时文件再改名；损坏时备份为 `.bak`。仓库、现金、任务数据由各 Service 导出；声望和解锁暂存在 `SaveService` 内。

## 下一迭代

1. 拆出 `ProfileService` 管理声望和解锁。
2. 补初始装备、购买、背包容量。
3. 场景层：容器、撤离点、任务物品刷新、水位。
