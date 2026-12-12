# 当前状态 / Current status

2026-12-13 · [1.6.4 已正式发布](https://github.com/Wuty-zju/dst-haptics-compatibility/releases/tag/v1.6.4)，标签提交 `6fdf38f`。三个附件已下载复验。[复审报告](reports/1.6.4-review.md) · [发布凭证](reports/1.6.4-release-receipt.md) · [任务交接](tasks/2026-12-13-release-1.6.4.md)

| 项目 | 核对结果 |
|---|---|
| 游戏脚本 | DST 765779 / Steam build 27075228。安装包与快照逐一核对 4,112 个文件 |
| 原版事件 | 506 条定义，503 个唯一事件。404 个有静态字面引用，99 个没有。沿用 [503 行对照表](audit/DST-Haptics-Event-Audit-1.6.2.csv)，两处引用行号变化见复审报告 |
| 源码验证 | 独立 Lua 5.1.5 路径 43 PASS / 0 FAIL / 0 SKIP。27 项 Python 回归，41,492 次倍率断言 |
| 设备与日志 | 四种设备类型的代理回放通过。最新的 12 月 8 日客户端日志和本机订阅目录仍为工坊 1.5.0 |
| 工作区 | 五项独立复审和一次合入后的清单复核。主仓库的 `.worktrees/coordinator` 负责集成与交付 |
| 创意工坊 | [Steam 项目 3805091756](https://steamcommunity.com/sharedfiles/filedetails/?id=3805091756) 由上传者另行维护 |

[证据索引](maintenance/EVIDENCE.md) · [实机验收矩阵](HARDWARE_MATRIX.md) · [历史版本](INDEX.md)
