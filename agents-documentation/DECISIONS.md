# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Default switch `OZO AD Lab NAT` (2026-12-04)

- **Decision:** `-HyperVSwitch` defaults to `OZO AD Lab NAT`.
- **Alternatives:** a separate NAT switch for the Linux lab.
- **Why:** Decided by the human. The AD Lab Part III prerequisites already create it (no extra setup), Windows usually allows only one NAT network, and it makes later domain-join tests possible (Linny's preference).
- **Revisit if:** the Linux lab needs isolation from the AD lab.

## D2: Version-free VM names (2026-12-04)

- **Decision:** `OZO Linux Lab AlmaLinux` and `OZO Linux Lab Debian`.
- **Alternatives:** Linny's names with versions (`... AlmaLinux 10`, `... Debian 13`).
- **Why:** Decided by the human, so the names survive major upgrades.
- **Revisit if:** two versions of one distribution must coexist.

## D3: ISO defaults are vendor file names in Downloads (2026-12-04)

- **Decision:** `AlmaLinux-10.3-x86_64-minimal.iso` and `debian-13.8.0-amd64-netinst.iso`.
- **Alternatives:** renamed files (`OZO-Linux-Lab-*.iso`), like the AD lab.
- **Why:** Decided by the human: no renaming step. The cost is that the defaults go stale with each point release.
- **Revisit if:** customised kickstart or preseed ISOs are introduced.
- **Amended by D7** (AlmaLinux boot ISO instead of minimal).

## D4: Design choices made by Pshelly (2026-12-04)

- **Decision:**
  - require admin (`#Requires -RunAsAdministrator`) and drop the AD script's Hyper-V Administrators path and interactive-session check;
  - automatic checkpoints off;
  - MAC spoofing on for AlmaLinux only;
  - output objects per VM;
  - OZOFiles plus OZOLogger instead of the OZO module.
- **Why:**
  - `Get-WindowsOptionalFeature -Online` needs elevation anyway;
  - the lab wants one deliberate baseline checkpoint;
  - Microsoft's nested-virtualization page says MAC spoofing is needed for nested guests' routing;
  - `Test-OZOPath` lives in OZOFiles.
- **Revisit if:** PaulBlart's lab security review objects to MAC spoofing. **Noted 2026-12-26:** no verdict on MAC spoofing itself is on record. The review of 2026-12-05 names it in L7, whose fix was the guards (D15), and L7 is closed. D28 has the reopening conditions agreed since.
- **Confirmed** by the human 2026-12-04: automatic checkpoints off and MAC spoofing on AlmaLinux are sound; no need to ask Linny.

## D5: GPL-2.0-only, copyright Andy Lievertz (2026-12-04)

- **Decision:** `.COPYRIGHT Copyright (c) 2026 Andy Lievertz. Released under the GNU General Public License, version 2 only (GPL-2.0-only).`, plus a GPL notice in `.NOTES`. The README has matching License and Trademarks sections.
- **Alternatives:** GPL-2.0-or-later; One Zero One as holder.
- **Why:** Decided by the human, on Lawra's review. One Zero One isn't the holder, and a Gallery install doesn't include LICENSE, so the notice goes in the script.
- **Revisit if:** a family-wide licensing decision is made.

## D6: No Sonic Healthcare USA line in this README (2026-12-04)

- **Decision:** Remove the family's "work product" thanks.
- **Why:** The human wrote this script on their own time. Lawra flagged that the line implies employer work product and so muddies copyright ownership.
- **Revisit if:** employer time or resources are ever used on this project.

## D7: AlmaLinux boot ISO; ISO names confirmed (2026-12-04)

- **Decision:** `-AlmaLinuxISOPath` defaults to `AlmaLinux-10.3-x86_64-boot.iso`; Debian stays `debian-13.8.0-amd64-netinst.iso`. The human verified both file names.
- **Alternatives:** the minimal ISO (D3's original choice).
- **Why:** Decided by the human. The boot ISO is about 66% of the minimal ISO's size. It installs over the network, which the NAT switch provides.
- **Revisit if:** installs must work offline.

## D8: Skip the Live tests; first real run is the verification (2026-12-04)

- **Decision:** The human skips `Tests/Live` and runs the script for real on `ZA-XPS-8940` after committing. They'll report any issues ("no news is good news"). The boot-ISO edit got a single unit-runner run, not a full audit.
- **Why:** Decided by the human. The change was minor, and a real run on the lab host exercises the same Hyper-V calls.
- **Revisit if:** the real run shows a problem. Then run the Live set before the fix ships.

## D9: Checkpoints off from 1.0.1 (2026-12-05)

- **Decision:** From 1.0.1, the script creates both VMs with `-CheckpointType Disabled`, hard-coded, with no switch to restore checkpoints. `-AutomaticCheckpointsEnabled $false` stays. The two VMs already on `ZA-XPS-8940` are left as they are.
- **Alternatives:** keep Standard checkpoints and one "clean baseline" checkpoint per VM (D4 and the Linux lab build sheet); Disabled by default with an opt-in `-EnableCheckpoints` switch; changing the existing VMs with `Set-VM` now.
- **Why:** Decided by the human. The lab is rebuilt rather than rolled back, as with the AD lab VMs and the RPMBuild VMs, which all have checkpoints disabled. No switch means no extra public parameter to support. Supersedes D4's "the lab wants one deliberate baseline checkpoint" (D4's "automatic checkpoints off" still holds). Prompted by finding the AlmaLinux VM set to Production checkpoints on 2026-12-05, which doesn't match the script.
- **Revisit if:** rebuilding and reinstalling becomes too slow for destructive tests.

## D10: Merge the AD and Linux create-VMs scripts into this repo (2026-12-05)

- **Decision:** `OZO-AD-Lab-Create-VMs` and `OZO-Linux-Lab-Create-VMs` are replaced by this repo, `OZO-Lab-Create-VMs`, publishing `ozo-lab-create-vms` with two mutually exclusive switches, `-AD` and `-Linux`. History seeded from `OZO-Linux-Lab-Create-VMs` (`main` and `development`), which has the tests and the newer structure.
- **Alternatives:** keep two repos; seed from the AD repo; start without history.
- **Why:** Decided by the human: one codebase to maintain instead of two. Seeding from the Linux repo was the consultant's suggestion, approved by the human to avoid reworking his older code.
- **Revisit if:** the two labs' VM needs diverge so far that one script becomes harder to maintain than two.

## D11: Switch name "OZO Lab NAT", finding an existing "OZO AD Lab NAT" (2026-12-05)

- **Decision:** Shared lab pieces are renamed "OZO Lab"; the default switch becomes `OZO Lab NAT`, and when `-HyperVSwitch` isn't given, an existing `OZO AD Lab NAT` is found and used. AD-only names keep "AD" (VM names, `OZO-AD-Lab-*.iso`). Supersedes D1's default switch name. The exact rule when both switches exist is still open (STATUS.md).
- **Why:** Decided by the human, so the names make sense whether an operator adopts the AD lab, the Linux lab or both, and existing labs (including `ZA-XPS-8940`'s) keep working.
- **Revisit if:** the switch is migrated on every known host.

## D12: The old Gallery script is frozen, not shimmed (2026-12-05)

- **Decision:** `ozo-ad-lab-create-vms` 1.1.0 stays on the Gallery unchanged; its repo gets a deprecation notice and is archived (never deleted or renamed: its Gallery metadata links to it). No shim calls the new script.
- **Alternatives:** a final version of the old script that warns and calls `ozo-lab-create-vms -AD`.
- **Why:** Decided by the human. The old script keeps working as it is; only the old customization prerequisites script breaks at the OZO-AD-Lab rename, and that isn't this repo.
- **Revisit if:** Gallery users report trouble moving to the new name.

## D13: Both switches existing is an error (2026-12-05)

- **Decision:** When `-HyperVSwitch` isn't given and both `OZO Lab NAT` and `OZO AD Lab NAT` exist, every VM is Invalid with "Choose one with -HyperVSwitch". Supersedes Contesta's case 3 ("expect new") and completes D11.
- **Why:** Decided by the human. Both can only exist if someone made one by hand.

## D14: No OZO module dependency and no interactive check (2026-12-05)

- **Decision:** The merged script doesn't port the old AD script's OZO module dependency or its user-interactive check.
- **Why:** Pshelly's phase 1 recommendation, confirmed by the human on 2026-12-05.

## D15: VM sizes unchanged; DHCP and router guards on every VM but the DC (2026-12-05)

- **Decision:** VM sizes stay as they were (DC 1 vCPU, dynamic 512 MB-2 GB; client 2 vCPU, up to 4 GB). Every VM gets DHCP guard and router guard On except the DC, where they're Off (PaulBlart L7).
- **Why:** The human: the lab likely runs on desktop-grade hardware. L7 stops lab VMs posing as DHCP servers or routers.
- **Open:** Linny to confirm the guards are safe on `OZO Linux Lab AlmaLinux` with nested KVM and MAC spoofing; bridged nested guests running DHCP or routing would be blocked. **Answered 2026-12-05 (noted 2026-12-26):** Linny confirmed that the guards stay On for the AlmaLinux VM, and PaulBlart closed L7 (LOG.md, "2026-12-05 (OZO Lab rework, phase 2 step 3a)").

## D16: Version 2.0.0 (2026-12-05)

- **Decision:** The first release of `ozo-lab-create-vms` is 2.0.0, superseding the earlier "start at 1.0.0" decision.
- **Why:** Decided by the human: a major version signals to 1.x operators that they may need to start from the beginning.

## D17: Version 1.0.0, superseding D16 (2026-12-05)

- **Decision:** The first release of `ozo-lab-create-vms` is 1.0.0.
- **Why:** The human's final version plan (global OVERVIEW.md, "Versions, final"): only the OZO-Lab release takes v2.0.0, as the signal for the whole lab; new software starts at 1.0.0 and updated software gets a minor bump.

## D18: Sonic Healthcare USA thanks restored, superseding D6 (2026-12-05)

- **Decision:** The README's Acknowledgements thank Sonic Healthcare USA again, in the same wording as the other OZO Lab repos.
- **Why:** This merged script carries the AD code of `OZO-AD-Lab-Create-VMs`, whose README thanked Sonic. The human decided on 2026-12-05 that the lab's READMEs keep the thanks: the lab's first iteration was the human's work on Sonic's time, and the first OZO release was derived from it. The human holds Sonic's written permission to republish generalized work; Lawra reviewed it and downgraded her ownership concern to a note (global OVERVIEW.md, "Licensing, after Lawra's step 4 pass"). D6's reason, a script written wholly on the human's own time, applied to the Linux-only script.
- **Revisit if:** Sonic raises a claim, or the thanks wording needs to change.

## D19: Closing message start order (2026-12-05)

- **Decision:** After creating the AD VMs, the script says to start the domain controller and then the client, or both together, because the client waits up to 45 minutes for the domain controller. This matches the OZO-Lab README and this repo's README and help.
- **Why:** Commela found the old message ("wait until its setup finishes") disagreed with the agreed docs; Pshelly changed it. Not an operator-flow change: both orders were always safe.

## D20: `.EXTERNALMODULEDEPENDENCIES` is empty (2026-12-05)

- **Decision:** The PSScriptInfo field is empty; `#Requires` alone declares OZOFiles and OZOLogger. A PSScriptInfo test pins both.
- **Why:** Publish-Script leaves out modules listed in that field, so `Install-Script` wouldn't install them for operators. Both modules are in the PowerShell Gallery (`Find-Module`, 2026-12-05). Found by Pshelly; same fix in Implement-Prerequisites (its D18).
- **Revisit if:** the script depends on a module that isn't in the PowerShell Gallery.

## D21: No switch, or both switches, creates both labs; superseding D10's exclusivity (2026-12-07)

- **Decision:** With neither `-AD` nor `-Linux`, or with both, the script creates all four VMs. `-AD` or `-Linux` alone behaves as before. Parameter sets: `All` (default, no switch, every ISO parameter), `Both` (`-AD -Linux`, every ISO parameter), `AD`, `Linux`. In a combined run each VM is validated on its own, so a lab with a missing ISO doesn't stop the other lab; host checks still stop everything. The closing message gives the AD start order (D19) when AD VMs were created, and a Linux next step when Linux VMs were. The script exits 1 if any VM is Invalid, Failed or RollbackFailed, else 0, in every mode. Supersedes the "mutually exclusive" part of D10; the merge itself stands.
- **Why:** Decided by the human: the convenience of one run building everything. Exit codes follow the OZO convention (0 success, 1 any failure); the script had no exit code before.
- **Side effect:** `-AD -DebianISOPath x` (a Linux ISO with one switch) now binds towards the `Both` set and fails as a missing mandatory `-Linux`; in an interactive session PowerShell prompts for it rather than erroring at once.
- **Confirmed (the human, 2026-12-08):** exit 1 applies to single-lab runs too (the OZO 0/1 rule, so a caller gets the same answer however the script was run), and the Linux closing message is approved as written. Commela still reviews its wording.
- **Amended (the human, 2026-12-08, after Commela's review):** the Linux closing message names only the Linux VMs that were created in this run: both created keeps the approved wording; one created reads "Next, start '<name>' and install it from its ISO at the VM's console." Before, a run that created Debian while AlmaLinux was Skipped told the operator to install AlmaLinux too. The AD message is unchanged: with only the client created, starting the domain controller first is still right.

## D22: The Linux ISO defaults are the customized ISOs, with a fallback to stock; superseding D3's and D7's defaults (2026-12-10)

- **Decision:** `-AlmaLinuxISOPath` and `-DebianISOPath` default to `OZO-Linux-Lab-AlmaLinux.iso` and `OZO-Linux-Lab-Debian.iso` in Downloads. Only when the parameter wasn't given, a missing customized ISO falls back to the stock file name there (the old default), with a warning; with neither, the VM is Invalid and the message leads with the customized ISO.
- **Why:** Decided by the human (decision 3 of OZO-Lab-Customize-ISOs' linux-isos plan 1). Those ISOs install by themselves; a stock one doesn't.
- **How (Pshelly):** each VM decides in `Validate()`, after the check for an existing VM, and warns only if the VM passed every check. So an AD-only run, a Skipped or Invalid VM, and a run whose host checks fail never warn.

## D23: Rollback removes only the VM this run created (2026-12-10)

- **Decision:** Just before New-VM, the script lists the VMs again and stops (Failed) if one has the lab name. Rollback removes nothing unless New-VM was called; then it removes the VM with the Id that New-VM returned. If New-VM failed, there's no Id, so it removes the VM with the name, unless more than one has it (RollbackFailed, nothing removed).
- **Why:** A VM that appeared after validation (a second run, or a `-Confirm` prompt left waiting) was removed by rollback, even when this run had created nothing. Found by Contesta. Hyper-V allows duplicate names, so the Id is the only safe key.

## D24: Desktop account's Downloads, short stock ISO names, Linux erase warning, true rollback message; amending D21 and D22 (2026-12-10)

Approved by the human on 2026-12-10; details marked (Pshelly) were chosen while building.

- **Downloads:** an ISO path that isn't given is looked for in the Downloads folder of the account signed in to the desktop, found as OZO-Lab-Customize-ISOs finds it (owner of this session's `explorer.exe`, then its profile). **Why:** that's where Customize-ISOs saves the ISOs, and elevating with a separate admin account missed them. Unknown account: the running account's Downloads, silently. No such folder: the same, with a warning. Two accounts: Customize-ISOs refuses to run; here only a VM whose path wasn't given is Invalid (Pshelly), so given paths and existing VMs aren't affected. When every path is given, nothing is looked up.
- **No `Param()` defaults for the four ISO paths** (Pshelly): they depend on the desktop account, so `Main.ResolveISOPaths` sets them.
- **Stock fallback order:** customized, original pinned name, then `almalinux.iso` or `debian.iso` (the names Customize-ISOs uses).
- **Linux closing message:** ends with a caution that a customized ISO installs by itself after 60 seconds and erases the VM's first disk, and that a stock ISO erases nothing until options are entered. One text for both, because a given path could be either. Checked against OZO-Lab's `Builds`: only `sda` is erased; data disks are kept.
- **Rollback message:** "Rolled back: removed <the VM and/or the VHDX files> this run created."; "Nothing to roll back: ..." when there was nothing; "Rolled back in part: ..." when some VHDX files couldn't be deleted; and the VM-removal failure no longer lists VHDX files when there are none.

## D25: The human's answers to D24's open questions (2026-12-10)

- **Links in another account's Downloads (PaulBlart's F1, F2): refused.** Only when the Downloads folder belongs to another account and the ISO's path wasn't given. Before any `Test-Path`, `[IO.File]::GetAttributes()` checks Downloads and every name the ISO could have, stock names included; a reparse point makes the VM Invalid, with no fall-through. **Why:** the desktop account could lead an elevated run to a network share (leaking the admin's NetNTLM response) or any local file.
  - (Pshelly) A path whose attributes can't be read is refused too; a missing one isn't a link. A linked Downloads doesn't fall back to the running account's. Existing VMs are still Skipped. A link at a stock name is refused even when the customized ISO is there, because the check comes first.
  - **Left over:** the check runs once, at the start; a link swapped in later is the same kind of race as I1.
- **A downloaded ISO (F3): warn, don't ask.** An ISO found under a customized ISO's default name that carries `Zone.Identifier` logs a warning; the VM is still created. Worded like OZO-Lab-Customize-ISOs D16 (F4). Any account's Downloads; not for a given path, a stock ISO, or a VM that won't be created.
- **Accepted:** an ISO swapped before first boot (I1), and the desktop account stalling a run (I3).
- **No second place to look:** the elevated account's Downloads isn't searched when the desktop account's lacks the ISO.
- **Two accounts running File Explorer:** VMs whose ISO path wasn't given stay Invalid (D24), pinned by "reports every VM Invalid ... two accounts" and the test after it.
- **A Downloads folder moved out of the profile isn't found:** left as it is; give the paths.

## D26: Published risks accepted (2026-12-10)

- **Decision:** the human accepts the OZO Lab's published risks. The ones this script causes or takes part in:
  - **VMs reach the LAN through NAT:** this script connects them to `OZO Lab NAT` (the switch is OZO-Lab-Implement-Prerequisites').
  - **ISOs erase the first disk without asking:** this script makes one each VM's first boot device, but never starts a VM. The erasing is OZO-Lab-Customize-ISOs' and OZO-Lab's.
  - **Secure Boot off on the Linux VMs:** set here, because the distributions don't sign the OpenZFS modules.
- **Not this script's:** the AD VMs' firewall off and RDP on (accepted too) are set by OZO-Lab's builds.

## D27: Use the shared OZO and OZOFiles functions (1.0.1, 2026-12-16)

- **Decision:** the consultant's function consolidation (Phase 2; `~/Git/Orchestrator/claude/plans/orchestrator-function-consolidation-plan-1.md`, "Consultant's decisions") replaces the script's own copies with module functions: `GetDesktopSids` and `TestSidFormat` with `Get-OZODesktopUserSid`, `GetDownloadsDirectory` with `Get-OZOUserDownloadsPath`, `GetAccountName` with `Resolve-OZOAccountName` (OZO 1.10.0), `TestDownloadMark` with `Test-OZOZoneIdentifier`, and the attribute read in `GetLinkProblem` with `Get-OZOReparsePoint` (OZOFiles 1.3.0). Parameters, output, messages and exit codes are unchanged. `#Requires` now names OZO, so D20's PSScriptInfo test pins three modules.
- **How (Pshelly):** `GetLinkProblem` stays as a thin wrapper that catches `FileNotFoundException` and `DirectoryNotFoundException` as "nothing there", because a missing ISO name isn't a link. `Get-OZOUserDownloadsPath` refuses a link or an unreadable folder with the error IDs `OZODownloadsPathIsLink` and `OZODownloadsPathUnchecked`; the script catches them, keeps the folder from the error's `TargetObject`, and checks it again with `GetLinkProblem`, so the message is worded as before. Any other failure is "not found" and gives the warning, as before.
- **Behaviour differences (all edge cases):** if the module refuses the folder as unreadable but the script's second check can read it, the folder is still refused ("can't be checked for a link", without the .NET reason); 1.0.0 would have used it. Windows' folder comes from `GetFolderPath('Windows')`, not `$Env:SystemRoot`. An owner result with no `ReturnValue` is refused. Nothing is downloaded, so the consolidation's rule L4 (never download into a desktop user's Downloads) doesn't apply.

## D28: The member threat model, agreed; exact module versions decided (2026-12-26, the human)

- **Decision:** [THREAT-MODEL.md](THREAT-MODEL.md) is agreed; tier **Published**. Drafted by PaulBlart with the code open (1.0.2); the consultant checked its claims against the code; the human decided each choice.
- **Reopening conditions agreed:** D15 (the DC's guards off): the lab's DHCP service moves off the domain controller, or a script connects that VM to anything but the internal NAT switch. D4 (nested virtualization and MAC address spoofing on AlmaLinux): a security review objects, or nested guests stop being a purpose of the lab.
- **Rule for old accepted findings (all four OZO Lab repos):** one whose attacker is out of scope since 2026-12-26 stays an accepted-risk row only if the record already has its own reopening condition; otherwise it is under "Noted, no change" (here: D25's I1 and I3, and the leftover link race).
- **D25 F3 (warn, don't ask) isn't a risk row:** it is a design decision, listed with the safety mechanisms.
- **Exact module versions (the human):** every OZO Lab script requires its modules by exact version. This restores the OZO Lab overview's "Pins are exact, including dependencies" (2026-12-07/08). **Not built.** Costs named to the human: operators with only a newer module version are refused at start (a break for existing callers), a script release for each module release, new README install commands. The `#Requires` tests read their versions from the development manifests since 2026-12-23 (LOG.md), so the design must say what they compare. Pshelly's opinion comes before the design.
- **Why:** `~/Git/Orchestrator/claude/knowledge/security-reviews.md`; choices and reasons in `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-create-vms-member-model.md`.
- **Revisit if:** the shared model's scope changes.

## D29: Exact module versions, built; GPL-3.0-only (2026-12-26, the human; plan `ozo-lab-exact-module-versions-plan-1.md`)

- **Decided by the human:** the script requires OZO 1.11.0, OZOLogger 1.2.1 and OZOFiles 1.4.0 by `RequiredVersion` (the latest published on 2026-12-26). The break is accepted: without the exact versions the script is refused at start, exit 1. A pin moves later only when the script needs a newer module. Patch release (1.0.3). The README names no module version and relies on `Install-Script`, which installs the exact versions beside others (Verified on the lab client and against the real Gallery: `~/Git/Orchestrator/claude/global-projects/ozo-lab/EXACT-MODULE-VERSIONS-INSTALL-TEST.md`). Tests take the modules from the module repos' Git tags.
- **OZOLogger is listed ahead of OZOFiles** so OZOFiles' own minimum is met by the exact logger and one logger loads (Pshelly's design; mutants prove the order is tested).
- **Independent, for review:** `.NOTES` names the exact versions (the script changes with every pin anyway, and `Get-Help` is the only place a 5.1 operator can read the version the refusal leaves out; alternative: version-free like the README). The README troubleshooting entry gives `Install-Script -Name <script> -Force` only; PSResourceGet's `Install-PSResource -Reinstall` and `Update-Script` are not mentioned (alternative: add a sentence; parked in STATUS). The lead-in before the shared requirements sentences differs slightly between the three READMEs.
- **GPL-3.0-only from 1.0.3** (the human's standing default, `knowledge/copyright-and-licensing.md`); 1.0.2 and earlier keep GPL-2.0-only. This supersedes D5 from 1.0.3. LICENSE equals Customize-ISOs' and gnu.org's text by hash. Lawra: fit to release (2026-12-26). D28's "not built" is now built on `development`.
- **Superseded in part by D31:** the OZOLogger pin is 1.2.2, not 1.2.1. The rest stands.
- **Answered since (the human, plan decision 10, 2026-12-26):** the README troubleshooting entry now has one PSResourceGet sentence (`Install-PSResource -Name <script> -Reinstall`); `Update-Script` stays unmentioned.

## D30: A file given as `-VHDXDir` is refused at the host checks (1.0.3, 2026-12-26, the human)

- **Decision:** fix it in 1.0.3, before release. `ValidateEnvironment` refuses a `-VHDXDir` that is an existing file, with "The VHDX folder '<path>' is a file, not a folder.", before the writability check; every VM is Invalid, exit 1, nothing is created.
- **Why:** OZOFiles 1.4.0's `Test-OZOPath -Writable` answers True for a file that can be opened for writing, and 1.0.3 pins that version. Verified before the fix in 5.1 and 7 children with the real OZOFiles: every VM validated and reached `New-VM`, and `-WhatIf` reported four VMs to create and exited 0. What the real `New-VM` then does is Inferred, never run.
- **How (Pshelly):** `Test-Path -LiteralPath -PathType Leaf`, so only a file is refused. A folder, a junction to a folder, a UNC folder and a path that doesn't exist behave as before, the last with its old message "does not exist or is not writable". The writability check is not run for a file.
- **Left over:** a `-VHDXDir` with wildcard characters that match a file still passes (Inferred); a symbolic link to a file is refused as a file (Inferred, untested).
- **Tests:** RQ7 and the Create test "creates nothing when -VHDXDir is a file"; mutants A0 and A1 killed.
- **Also decided that day:** the OZOLogger pin moves to 1.2.2, GPL-3.0-only, released first (the plan's decision 8); the test runner exits 1 on any failure, not the failure count (the consultant's brief; the human confirmed it on 2026-12-26).

## D31: The OZOLogger pin is 1.2.2 (2026-12-26, the human; the plan's decision 8)

- **Decided by the human:** OZOLogger 1.2.2 (GPL-3.0-only) was released first, and the script requires it by `RequiredVersion` in place of 1.2.1. This replaces the OZOLogger half of D29. OZO 1.11.0 and OZOFiles 1.4.0 stay, and so does the order (OZOLogger ahead of OZOFiles). The script version stays 1.0.3, which isn't released yet.
- **Why:** the pinned logger is then GPL-3.0-only like the script, which ends the mismatch Lawra noted (a GPL-3.0-only script requiring a GPL-2.0-only logger); and 1.2.2 carries the truncation fix.
- **Cost:** one more release (OZOLogger 1.2.2) before the three script releases.
- **Not repeated:** the lab-VM install test. Only a version value changes; the clean-VM `Install-Script` from the real Gallery after release covers the new value.
- **Built (Pshelly):** the `#Requires` line and `.NOTES`; the tests take OZOLogger from Git tag `v1.2.2`, and the fakes one version above and below are 1.2.3 and 1.2.1; the CHANGELOG's unreleased 1.0.3 row. No other script logic changed.
- **Changes on this host:** OZOLogger 1.2.1 is installed for all users and 1.2.2 isn't, so the three OZOLogger refusal cases (RQ3) now run on 64-bit Windows PowerShell 5.1 here; the six OZO and OZOFiles cases still skip there (KNOWLEDGE.md).
