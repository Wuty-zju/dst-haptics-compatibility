# 项目导航 / Project index

先读 [STATUS](STATUS.md)。这里把当前事实、维护方法和历史证据分开，避免依赖某一次对话的记忆。

| 目的 | 入口 |
|---|---|
| 当前版本、Workshop、下一步 | [当前状态](STATUS.md) |
| Agent 最小上下文 | [AGENTS.md](../AGENTS.md) |
| 目录、命令、归档与换电脑 | [工作区使用](maintenance/WORKSPACE.md) |
| 模型分工、并行、工作树与验收 | [多智能体协作](maintenance/MULTI_AGENT.md) |
| 证据来源、日期、可信边界 | [证据索引](maintenance/EVIDENCE.md) |
| 当前开发顺序 | [路线图](ROADMAP.md) |
| 任务登记与交接 | [任务目录](tasks/README.md) · [模板](tasks/TEMPLATE.md) |
| 原版语义与兼容层设计 | [架构](ARCHITECTURE.md) |
| 1.6.4 采矿、动作确认、混音与声音钩子 | [详细审查](reports/1.6.4-review.md) · [发布凭证](reports/1.6.4-release-receipt.md) · [任务与验证](tasks/2026-12-13-release-1.6.4.md) |
| 1.6.3 维护、分支核对与稳定打包 | [详细审查](reports/1.6.3-review.md) · [发布凭证](reports/1.6.3-release-receipt.md) · [任务合同](tasks/2026-11-21-release-1.6.3.md) |
| 1.6.2 维护、全量事件与工作区交接 | [详细审查](reports/1.6.2-review.md) · [503 项对照表](audit/DST-Haptics-Event-Audit-1.6.2.csv) · [发布凭证](reports/1.6.2-release-receipt.md) · [任务合同](tasks/2026-11-18-release-1.6.2.md) |
| 1.6.1维护审查、独立修复与保留理由 | [审查报告](reports/1.6.1-review.md) · [发布凭证](reports/1.6.1-release-receipt.md) · [任务合同](tasks/2026-11-17-release-1.6.1.md) |
| 1.6新增14事件、受击/循环真实路径 | [触发审计](audit/1.6.0-trigger-paths.md) · [1.6审核](reports/1.6.0-review.md) |
| 自动验证、原版数据与实机验收 | [测试](TESTING.md) · [硬件矩阵](HARDWARE_MATRIX.md) |
| 发布与另一台电脑更新 | [Steam Workshop](STEAM_WORKSHOP.md) · [页面文案](WORKSHOP_DESCRIPTION.md) |

## 历史材料 / History

- [变更记录](../CHANGELOG.md) 与 [当前发布说明](RELEASE_NOTES.md)。历史发布标签的文件保持原样。
- [1.4.0 计划](PLAN-1.4.0.md)、[1.5.0 计划](PLAN-1.5.0.md) 和 [1.5.0 开发过程](notes/1.5.0-progress.md)：按当时日期理解，末尾状态优先于中间检查点。
- [1.5.0 审核](reports/1.5.0-review.md) 和 [发布凭证](reports/1.5.0-release-receipt.md)。凭证是历史记录，不自动成为今天的复测结果。
- [1.4.0 审计摘要](audit/DST-Haptics-Audit-Summary-1.4.0.md) 与 [逐事件 CSV](audit/DST-Haptics-Event-Audit-1.4.0.csv)：492 条定义、489 个唯一事件的旧快照。
- 更早的报告保留在 `docs/reports/`，更早的审计保留在 `docs/audit/`。临时副本和旧二进制移到本地忽略的 `archive/`，不重写历史报告。

English: read STATUS first, use the evidence index for provenance, and keep historical
reports separate from current automated and physical acceptance. Repository guidance
and task handoffs are versioned; raw game data and logs remain local.
