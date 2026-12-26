# OZO-Linux-Lab-Create-VMs 1.0.1: create the VMs with checkpoints turned off

Status: **Dropped** 2026-12-05. Folded into the merged `ozo-lab-create-vms` script, which turns checkpoints off (PLAN.md M9; DECISIONS D9, D10).

> **Dropped (2026-12-05), never carried out.** The human approved this plan for `ozo-linux-lab-create-vms` 1.0.1, then folded it into the merged `ozo-lab-create-vms` script (PLAN.md M9; DECISIONS D9 and D10), which turns checkpoints off for every VM it creates. No 1.0.1 was released. The file was renamed from `ozo-linux-lab-create-vms-checkpoints-plan-1.md` to match the repo. The text below is kept as written, for history: its file names, line numbers and test counts are out of date.

## Context

Version 1.0.0 of `ozo-linux-lab-create-vms.ps1` creates both Linux lab VMs with
`CheckpointType Standard` and automatic checkpoints off. The plan was to take one "clean
baseline" checkpoint per VM (D4, and the build sheet in
`~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`). On 2026-12-05 the AlmaLinux VM was found
set to `Production`, which doesn't match the script. The human decided that 1.0.1 turns
checkpoints off altogether (`CheckpointType Disabled`), as on the AD lab VMs and the RPMBuild
VMs. Recovering from destructive tests then means deleting the VM and creating and installing
it again, which is the human's preference for the AD lab too.

**Decided** by the human on 2026-12-05:
- hard-code `Disabled`, with no new parameter or switch;
- leave the two existing VMs on `ZA-XPS-8940` as they are (1.0.1 skips VMs that already exist).

**Work happens on** the existing published `development` branch. Its content matched `main`
(1.0.0) on 2026-12-05, and it's checked out and tracks `origin/development`.

**Backwards compatibility:** parameters, defaults, the output object shape and the VM names
don't change. Only the checkpoint setting of newly created VMs changes. The human asked for
that change, and it's recorded as a decision.

## Changes

### Script: `ozo-linux-lab-create-vms.ps1` (Pshelly)
- **Line 354:** change `-CheckpointType "Standard"` to `-CheckpointType "Disabled"`. Keep
  `-AutomaticCheckpointsEnabled $false`, so automatic checkpoints stay off even if someone
  turns checkpoints back on by hand later. New VMs have them on by default.
- **Line 352:** rewrite the comment. Checkpoints are off because the lab is rebuilt rather
  than rolled back.
- **`.DESCRIPTION` (line 26):** replace "standard checkpoints with automatic checkpoints off"
  with "checkpoints off".
- **`.VERSION`:** change 1.0.0 to 1.0.1.

### Tests (Pshelly)
- **`Tests/Unit/Create.Tests.ps1:92-97`:** expect `"$CheckpointType" -eq "Disabled"`, and
  update the `It` title. This test fails on the 1.0.0 code, which meets the bug-fix test rule.
- **`Tests/Unit/Script.Tests.ps1:79-80`:** expect `.VERSION 1.0.1`.
- **`Tests/Live/Live.Tests.ps1:80-87`:** expect `Disabled`, and update the title.
- `Tests/Support/OZOTestDoubles.ps1` doesn't change: the `Set-VM` stub already accepts
  `$CheckpointType`.

### User documentation (Commela)
- **`README.md`:** in the build-sheet table (lines 22-23), set "Checkpoint type" to "None
  (checkpoints off)" and drop or merge the "Automatic checkpoints" row. Rewrite the reason
  bullet on line 37: checkpoints are off, the lab is rebuilt rather than rolled back, and
  this matches the AD lab.
- **`CHANGELOG.md`:** add the row `2026-Dec-05 | 1.0.1 | Create the VMs with checkpoints
  turned off.`
- Commela also checks that the comments read correctly. Credits stay as they are; no new
  agents have worked on the project.

### Project records (consultant, at handoff)
- **`agents-documentation/DECISIONS.md`:** add D9, "Checkpoints off (2026-12-05)". It
  supersedes D4's "the lab wants one deliberate baseline checkpoint". Record the decision,
  the alternative (Standard plus a baseline checkpoint, or an opt-in switch), the reason
  (rebuild rather than roll back, matching the AD lab), and when to revisit (if rebuilds
  become too slow for destructive tests).
- **`KNOWLEDGE.md:21`** (CheckpointType Standard → Disabled) and **`STATUS.md`** (1.0.1 state
  and next steps).
- Move this plan to `agents-documentation/plans/ozo-linux-lab-create-vms-checkpoints-plan-1.md`.

### Orchestrator lab notes (consultant; committed and pushed without asking)
- **`claude/labs/ozo-linux-lab.md`:** in the build sheet, set "Checkpoints" to "Off". Replace
  the "clean baseline checkpoint" advice with "rebuild with the script and reinstall".
- **`claude/labs/ozo-lab-host.md`:** turn the "Production vs Standard, ask the human" note
  into a record that the human decided to turn checkpoints off from 1.0.1, and chose to
  leave the existing VMs unchanged for now.

## Verification

1. **Unit tests**, unelevated, on both PowerShell editions (commands from KNOWLEDGE.md):
   - `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`
   - `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`

   Expect 102/102. Pshelly first confirms that the updated `Set-VM` test fails against the
   1.0.0 line.
2. **Contesta's run and audit.** The project is mature, so her run is the official one.
   Start her only after Pshelly and Commela have finished editing.
3. **Unverified risk:** I haven't checked that `Set-VM` accepts `-CheckpointType Disabled`
   together with `-AutomaticCheckpointsEnabled $false`. If it doesn't, `Create()` fails and
   rolls the VM back. The Live set would prove it; it has never been run. It needs an
   elevated shell and the human's go-ahead, and it creates and removes a throwaway
   `OZO Linux Lab Test <hex>` VM. Offer it to the human before merging.
4. Run PSScriptAnalyzer with the repo's `PSScriptAnalyzerSettings.psd1`.
5. The human squash-merges `development` to `main` and publishes 1.0.1 to the PowerShell
   Gallery. The consultant offers to draft the squash message.
