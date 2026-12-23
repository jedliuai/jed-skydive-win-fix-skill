# ChatGPT 的 Skydive 打不开？Windows 启动报错修复

**[English guide](README.en.md)　·　[快速检查](#快速检查)　·　[安装到 Codex](#安装到-codex)　·　[杰德 Jed 的个人网站 ↗](https://jedliuai.com)**

> [!CAUTION]
> **未能打开 Skydive**<br>
> Unexpected Skydive process.

点开 Skydive，窗口一闪就没了，ChatGPT 却用得好好的？如果你也看到了上面这句英文，先查一下 **ChatGPT 是不是装在了 D 盘或其他非系统盘**。这个检查不用卸载软件，也不用清空聊天记录。

![Skydive 启动路径示意图。ChatGPT 从 C 盘找程序，Windows 返回 D 盘的实际路径。迁回系统盘后，两条路径一致。](docs/skydive-windows-path.svg)

我在自己的 Windows 电脑上就遇到了这个问题。明明安装状态显示正常，打开 Skydive 却一直报错。后来发现，C 盘里看得到的安装目录，实际指向 D 盘。用 Windows 把整个应用迁回 C 盘后，Skydive 窗口终于能打开了。

我把这次排查做成了一个 **Codex Skill**。你可以直接告诉它哪里出了问题，它会先查安装位置，解释结果，等你同意后再动手。

## 我的情况适用吗？

| 你看到的现象 | 建议先做什么 |
| --- | --- |
| 弹出 `Unexpected Skydive process.`，或者提示「未能打开 Skydive」 | **优先检查安装路径**，尤其是曾把应用移到 D 盘的情况。 |
| 点击 Skydive 没反应，窗口刚出现就闪退 | 可以先检查。仅凭闪退还无法判断原因。 |
| ChatGPT 和 Skydive 已经装在系统盘 | 跳过迁移，记录启动时的报错，再查应用状态。 |
| 能打开窗口，但无法登录、麦克风没声音或任务执行失败 | 这些问题超出这个工具的修复范围。 |

## 快速检查

**已经在用 Codex？** 复制这段话给它就行。只想检查一次也可以，不必先安装 Skill。

```text
我的 Windows 电脑能打开 ChatGPT，但 Skydive 打不开。
请查看 https://github.com/jedliuai/jed-skydive-win-fix-skill
按仓库里的 SKILL.md 先做只读检查，用中文告诉我结果。
不要移动应用或清理缓存，等我确认后再操作。
```

**想自己检查？** [下载 ZIP](https://github.com/jedliuai/jed-skydive-win-fix-skill/archive/refs/heads/main.zip)，解压后进入能看到 README.md 的目录，打开 Windows PowerShell。先查看[脚本内容](skills/skydive-windows-fix/scripts/Repair-Skydive.ps1)，再运行下面这条命令。

```powershell
powershell.exe -NoProfile -File .\skills\skydive-windows-fix\scripts\Repair-Skydive.ps1 -Action Check
```

看输出里的 **Layout** 一行就够了。

| 检查结果 | 意思 | 下一步 |
| --- | --- | --- |
| `CrossVolumeJunction` | 安装目录指向另一个盘，Windows 也在那个盘登记了应用。 | 如果报错也吻合，可以考虑迁回系统盘。 |
| `SystemVolume` | 应用已在系统盘。 | 不用搬，直接验证启动。 |
| `UnknownLayout` | 无法确认路径关系。 | 停在这里，保留报错信息。 |

## 确认是跨盘安装，怎么修？

> [!IMPORTANT]
> ChatGPT 和 Skydive 共用一个应用包。[Windows 移动应用时也会移动应用数据](https://learn.microsoft.com/powershell/module/appx/move-appxpackage)。请先保存工作、确认系统盘空间足够，在独立的 PowerShell 窗口里执行。当前 ChatGPT 对话可能中断。

下面三步可以分开做。先预演，核对目标盘后再决定是否执行第二步。

```powershell
$tool = '.\skills\skydive-windows-fix\scripts\Repair-Skydive.ps1'

# 1. 预演，不移动任何东西
& $tool -Action Move -WhatIf

# 2. 确认要迁移时才运行。Windows PowerShell 会再次提示确认
& $tool -Action Move

# 3. 检查新位置，然后从开始菜单打开 Skydive
& $tool -Action Check
& $tool -Action Launch
```

如果窗口已经打开，用 `& $tool -Action Verify` 即可。工具会在找到窗口后等待 10 秒，再检查它是否仍有响应。之后可以试一下你原本想做的事。

<details>
<summary><strong>移动失败，提示 0x80073D0B 或 0x80070003 怎么办？</strong></summary>

先重新运行 `Check`，确认 Windows 最后把应用留在哪个盘。打开事件查看器，在「应用程序和服务日志 → Microsoft → Windows → AppXDeploymentServer → Operational」查找迁移时间附近的记录。

我第一次迁移时，记录里同时出现了 `StageUserDataProcessed` 和 `0x80070003`。后来在一个旧的 pnpm 工具缓存中发现了 71 个失效的目录链接。把受影响的小目录单独备份到包外，再次迁移才成功。

你电脑上的原因可能不同。脚本不会自动删除缓存、修改 WindowsApps 权限或重装应用。如果看不懂日志，可以让 Codex 先解释具体错误。

</details>

## 安装到 Codex

想以后直接调用，可以把这段话发给 Codex。

```text
请从 https://github.com/jedliuai/jed-skydive-win-fix-skill
安装 skills/skydive-windows-fix 这个 Skill，安装后先不要迁移应用。
```

重新打开 Codex 后，输入 `$skydive-windows-fix 帮我检查 Skydive 为什么打不开`。

<details>
<summary><strong>技术细节、测试与反馈</strong></summary>

- 适用于带有 Skydive 入口的 Windows 版 ChatGPT，使用 Windows PowerShell 5.1 和 Appx 模块。其他发行版、macOS 和网页版不在本项目的验证范围内。
- [Skill 工作流程](skills/skydive-windows-fix/SKILL.md) · [PowerShell 源码](skills/skydive-windows-fix/scripts/Repair-Skydive.ps1) · [模拟测试](tests/Test-Skydive.ps1)
- 在仓库根目录运行 `powershell.exe -NoProfile -File .\tests\Test-Skydive.ps1`。测试模拟应用包、启动和迁移操作。
- [反馈问题](https://github.com/jedliuai/jed-skydive-win-fix-skill/issues/new)时请附上 Windows 版本、报错原文和 Layout 检查结果。请遮住用户名、账号和私人路径，避免贴出完整日志。

</details>

---

**[杰德 Jed · jedliuai.com](https://jedliuai.com)**　｜　个人实测整理，独立维护，与 OpenAI 官方无隶属关系。

---

<!-- jedliuai-footer -->
由 **[杰德Jed](https://jedliuai.com/)**（Jed Liu）维护 · 用 AI 重构工作、生活与创作。<br />
[全部开源项目](https://jedliuai.com/open-source/) · [GitHub](https://github.com/jedliuai) · [YouTube](https://www.youtube.com/@jedliuai)
