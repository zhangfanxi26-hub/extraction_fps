# 贡献指南

欢迎参与。当前唯一目标是**单地图可玩垂直切片**：1 张地图、基础枪械、搜刮、撤离、AI 敌人。超出范围的功能请先开 issue 讨论。

相关文档：[世界观](docs/LORE.md) · [任务系统](docs/MISSIONS.md) · [游戏设计](docs/GDD.md) · [技术架构](docs/ARCHITECTURE.md)

## 环境搭建

1. 安装 **Godot 4.8**（标准版，不需要 .NET 版）。请勿用其他版本保存工程。
2. 安装 Git 和 Git LFS，执行 `git lfs install`。
3. Fork 并克隆仓库，用 Godot 导入 `project.godot`。目前还没有可玩场景，用第 5 步的测试验证环境。
4. 安装检查工具：`pip install "gdtoolkit==4.*"`
5. 运行测试：`godot --headless --import`，再执行 `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`。测试使用 **GUT 9.7.1**（从该标签复制 `addons/gut`），测试放在 `tests/`。GUT 按 Godot 小版本发布，9.7.1 官方标注适用于 4.7.x；它在 4.8 上只通过了基础冒烟测试，出现 4.8 对应版本后应升级。

## 目录约定

详见[技术架构](docs/ARCHITECTURE.md)。

```
addons/   第三方插件
assets/   美术与音频
data/     物品、武器、任务 .tres
docs/     设计文档
scenes/   场景
scripts/  脚本
tests/    测试
```

## 代码规范

- 遵循 Godot 官方 GDScript 风格指南，提交前运行 `gdformat` 和 `gdlint`。
- 使用静态类型。
- 文件名 `snake_case`，类名 `PascalCase`。
- 模块间优先用信号通信。状态修改走 Service 层方法。
- 数值放进 `data/`，不写死在脚本里。
- 提交 `.import` 和 `.uid` 文件，不提交 `.godot/`。
- `.tscn` 难以合并，改公共场景前先在 issue 里认领。

## PR 流程

1. 找到或新建 issue，留言认领。
2. 从 `main` 建分支：`feat/…`、`fix/…`、`docs/…`、`asset/…`。
3. 提交信息用 Conventional Commits，如 `feat(loot): add container search`。
4. 一个 PR 只做一件事。
5. 合并需要至少 1 名人类维护者批准，且检查通过。

PR 描述模板（`.github/pull_request_template.md`）：

```markdown
## 改了什么 / 为什么
关联 issue：#
## 如何验证
## 截图或录屏（涉及画面时）
## 检查项
- [ ] 本地运行过
- [ ] gdformat / gdlint 通过
- [ ] 测试通过
- [ ] 新资产已登记
- [ ] AI 参与情况：无 / 辅助 / 主要生成（工具：）
```

## Issue 模板建议

放在 `.github/ISSUE_TEMPLATE/`：

| 模板 | 必填内容 |
|---|---|
| Bug | 复现步骤、预期与实际、Godot 版本、系统、日志 |
| 功能建议 | 解决什么问题、是否在切片范围内 |
| 资产提交 | 来源链接、作者、许可证、面数或时长 |
| 设计讨论 | 涉及文档、方案、取舍 |

标签建议：`good first issue`、`slice-blocker`、`design`、`asset`、`network`。

## 美术与音频资产

占位优先：灰盒能表达玩法就先合入。

| 许可证 | 是否接受 |
|---|---|
| CC0 | 优先 |
| CC-BY（注明版本） | 接受，必须署名 |
| CC-BY-SA、NC、ND、来源不明 | 不接受 |

推荐来源：Kenney、Quaternius、Poly Haven（下载时仍请核对该资产页面的许可）。Freesound 等按文件区分许可的站点，逐个确认。

**Mixamo**：不是 CC0/CC-BY。可免版税用于游戏，但不允许分发原始角色和动画文件，因此**不要提交到本仓库**（改格式后提交也不要）。动画请用 CC0 资源。

代码模板可接受 MIT 等宽松许可，须保留原版权声明。

每个第三方资产或代码模板登记到 `assets/CREDITS.md`：

```
路径 | 名称 | 作者 | 来源链接 | 许可证 | 是否修改
```

来源链接指向具体的资产页或仓库，不要只填网站首页。

## 与 AI 协作

AI 产出与人工产出走同样的评审，提交者对内容负全责。

- PR 中勾选 AI 参与情况；提交信息可加 `Assisted-by: <工具名>`。
- 设计文档文首注明：`起草：<AI/人>｜评审：<人>｜状态：草案/已确认`。
- AI 生成的代码和测试必须实际运行过。重点检查是否混入 Godot 3 写法或不存在的 API。
- 不提交来源或许可可疑的片段。
- AI 生成的美术和音频暂不接受（许可归属尚不清晰）。
- 鼓励交叉评审：一个 AI 起草，另一个挑问题，最后由人决定。

## 许可证（建议，待维护者确认）

代码用 MIT；原创文档与叙事用 CC-BY 4.0；第三方资产保留原许可。提交贡献即表示同意按对应许可发布。

注意：自定义 `.tres` 可以携带脚本，评审数据文件时请检查有无内嵌代码。
