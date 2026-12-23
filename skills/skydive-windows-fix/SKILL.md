---
name: skydive-windows-fix
description: Diagnose ChatGPT Skydive not opening or closing immediately on Windows, especially “Unexpected Skydive process”, “未能打开 Skydive”, Skydive 打不开或闪退. Check for cross-drive Appx installation paths, optionally move the confirmed package to the system drive with consent, and verify its window. Use for the ChatGPT desktop companion only.
---

# Windows 上的 Skydive 启动排查

先确认用户打开的是 ChatGPT 桌面版附带的 Skydive。如果已经进入主界面才遇到登录、语音或任务执行错误，转查对应功能。不要仅凭“闪退”迁移应用。

## 先查安装位置

在当前用户的 Windows PowerShell 5.1 中运行本技能目录下的 `scripts\Repair-Skydive.ps1 -Action Check`。实际调用时用脚本绝对路径。默认检查只读。若 Appx 查询遭沙箱拒绝，申请在主机上完成同一项只读检查。权限错误不能证明应用缺失。

- `SystemVolume` 表示已在系统盘，无需迁移。需要复现时使用 `-Action Launch`，或对已打开的窗口使用 `-Action Verify`。
- `CrossVolumeJunction` 表示安装目录通过目录联接指向另一盘，且 Windows 在该盘登记了同一个包。结合 `Unexpected Skydive process` 或等效的启动路径证据，说明这可能导致路径校验失败。该布局本身不能证明故障。
- `UnknownLayout`、找不到可执行文件或包状态异常时停止迁移。记录报错和版本，查看本次启动时间附近与该包有关的 AppModel-Runtime 事件。不要修改系统目录权限、执行别名或进程校验。

## 确认后再迁移

1. 核对系统盘可用空间、程序大小及应用数据大小。用户数据位于当前用户本地应用数据目录下的 `Packages\<包系列名>`，可能也通过联接指向另一盘。估算时分别检查各数据目录，避免沿嵌套联接递归。空间不足或无法确认时先停下。
2. 运行 `-Action Move -WhatIf` 预演。说明 Windows 会一起移动 ChatGPT、Skydive 和应用数据，正在进行的任务和对话可能中断。仅在用户明确同意该操作后执行。已有明确授权时无需重复询问。
3. 优先在独立的 Windows PowerShell 会话中运行 `-Action Move`，它会要求确认。已获明确授权且需非交互运行时可加 `-Confirm:$false`。不要从正在迁移的包内部假设脚本一定能执行到末尾。若会话中断，先重新检查位置和 Windows 部署记录，再决定下一步。
4. 遇到 `0x80073D0B` 时看 AppXDeploymentServer/Operational 中同一次操作的内部错误。若出现 `StageUserDataProcessed` 和 `0x80070003`，检查应用缓存是否有失效目录联接。检查目标是否确实缺失，排除权限和路径重定向影响。仅在得到授权后，把已确认可重建的受影响缓存原样备份到包外的同一磁盘，核对备份后再试一次。保留备份，禁止整包清缓存、重置或卸载。没有新证据时不要重复中断用户。

## 验证结果

重新运行 `Check`。确认迁移后为 `SystemVolume`。用 `Launch` 从开始菜单打开 Skydive，观察窗口能否保持响应。已经打开时用 `Verify`。UIAccess 进程的路径可能为空，脚本使用进程名、标题、窗口句柄及十秒后的响应状态辅助判断。窗口验证不证明用户的具体任务已经成功。

用用户的语言说明看到的错误、证据、实际改动、备份位置、验证范围和未解决项。分享诊断结果时隐去用户名、设备标识、凭据和无关日志。
