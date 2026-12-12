# DST Haptics Compatibility 1.6.4

修复月亮积层最后一击可能用错采矿反馈、攻击因冷却取消后误报命中、停止循环声时重播过期短震的问题。静音参数不再吞掉下一次同源有效反馈。保留全部设置、事件范围和设备曲线，减少普通声音与监听器更新时的临时内存分配。

The last lunar buildup strike now keeps its mining cue. Attacks cancelled during cooldown no longer trigger a false melee estimate. Stopping a loop no longer restarts expired pulses, and a silent parameter no longer suppresses the next real sound. Sound hooks allocate less memory. Settings and controller curves are unchanged.

## 验证 / Validation

- 本机 DST 765779 / Steam build 27075228，506 条定义对应 503 个唯一事件。43 项检查通过，0 失败，0 跳过。原版调度器回放验证了循环时限。
- Both sound entry points were exercised on four simulated device types. Physical Xbox, DualShock 4 and DualSense routes and remote gameplay still require in-game verification. [Review and evidence](https://github.com/Wuty-zju/dst-haptics-compatibility/blob/v1.6.4/docs/reports/1.6.4-review.md)

手工安装请下载 `dst_haptics_compat-1.6.4.zip` 和配套的 `.sha256` 文件。避免和工坊副本同时启用。

Use the named ZIP and its checksum for manual installation. [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3805091756) updates are published separately.
