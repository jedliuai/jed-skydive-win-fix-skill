# ChatGPT Skydive won't open on Windows

[中文说明](README.md) · [Jed Liu](https://jedliuai.com) · [Report an issue](https://github.com/jedliuai/jed-skydive-win-fix-skill/issues/new)

> **Could not open Skydive**<br>
> Unexpected Skydive process.

If ChatGPT works but Skydive disappears on launch, check where Windows installed the app. In my case the folder on C: pointed to a package on D:. Windows reported the running executable on D: while ChatGPT expected a path on C:. Moving the package back to the system drive fixed startup on that PC.

This independent **Codex Skill** checks for that specific mismatch. It also works as a standalone Windows PowerShell script. Sign-in problems, microphone issues and failed tasks after startup need separate troubleshooting.

## Check first

[Download and extract the ZIP](https://github.com/jedliuai/jed-skydive-win-fix-skill/archive/refs/heads/main.zip). Open Windows PowerShell 5.1 in the folder containing this README. Review the [script](skills/skydive-windows-fix/scripts/Repair-Skydive.ps1), then run the read-only check.

```powershell
$tool = '.\skills\skydive-windows-fix\scripts\Repair-Skydive.ps1'
& $tool -Action Check
```

| Layout | What to do |
| --- | --- |
| `CrossVolumeJunction` | If your error matches, preview a move with `& $tool -Action Move -WhatIf`. |
| `SystemVolume` | Skip the move. Try `& $tool -Action Launch`. |
| `UnknownLayout` | Stop and investigate the original error. |

## Move only if the diagnosis fits

Save your work, check free space and use an independent PowerShell window. [Windows moves the entire package and app data](https://learn.microsoft.com/powershell/module/appx/move-appxpackage), which can interrupt active ChatGPT sessions. Run `& $tool -Action Move` and review the confirmation prompt.

Afterward, run `Check` again. Use `Launch` to open Skydive or `Verify` to check an existing window. The check confirms a responsive window after ten seconds. It does not test a real task.

If Windows reports `0x80073D0B`, look for the underlying AppXDeploymentServer error. In my case `StageUserDataProcessed` and `0x80070003` led me to broken directory junctions in a disposable pnpm cache. Backing up that specific folder outside the package allowed a retry. Check your own logs before changing any files.

## Install as a Codex Skill

Ask Codex to install `skills/skydive-windows-fix` from [this repository](https://github.com/jedliuai/jed-skydive-win-fix-skill). Restart Codex and ask `$skydive-windows-fix why won't Skydive open? Run a read-only check first.`

[Skill instructions](skills/skydive-windows-fix/SKILL.md) · [Simulated tests](tests/Test-Skydive.ps1) · [jedliuai.com](https://jedliuai.com)

An independent project by Jed Liu. Unaffiliated with OpenAI.
