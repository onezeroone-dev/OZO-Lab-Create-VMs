# Status

Last handoff: 2026-12-26 (1.0.3 built on `development`: exact module versions, D29; not released)

**Released: v1.0.2** (2026-12-19, PR #3, merge `35bc783`,
https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.2).
**On the PowerShell Gallery, signed and verified** (2026-12-19): the human
published it; the tool's `-VerifyOnly` says Verified (exit 0), and the
consultant's nupkg check passed (id, version, dependencies equal to
`#Requires`, Valid Sectigo signature with timestamp, script equal to
`git archive` of the tag). The script now exits 1, not
0, when an unexpected error escapes the `Main` class (for example `-Confirm`
under `-NonInteractive`). New test RQ4 in `Requires.Tests.ps1`, proven to fail
on 1.0.1, plus an in-process exit-code test. Contesta: green with gaps,
release OK; her test fixes are in. 382 passed, 2 skipped, exit 0 on 7 and
5.1; PSSA 0. Only failure paths change (LOG.md). This script is now the
canonical model for new OZO PowerShell scripts
(`~/Git/Orchestrator/claude/knowledge/powershell-new-script.md`).

**Earlier releases and build tests** (1.0.1, the 2026-12-13 rebuild, D22 to
D25, D21, the 2026-12-07/08 build test): [HISTORY.md](HISTORY.md).

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; cross-repo
next steps: that folder's `STATUS.md`). This repo holds
`ozo-lab-create-vms.ps1` **1.0.0** (D17), replacing `OZO-AD-Lab-Create-VMs`
(Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`.

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and the 5.1
equivalent, unelevated. Details in [KNOWLEDGE.md](KNOWLEDGE.md).

## Blocker

None.

## Next steps

**Second session of 2026-12-26 (committed and pushed on `development`, not released; Contesta hasn't run this state):** Pshelly fixed `-VHDXDir` given a file (D30; the first open question below is answered) and closed Contesta's low test findings: the skip rule is tested (her mutant dies), white space is flattened before the 5.1 message is matched, the runner exits 1 on any failure, new `Tests/Unit/Runner.Tests.ps1`. Her runs: 427 passed, 9 skipped, exit 0 on 7 and 64-bit 5.1; from 32-bit 5.1 `Requires.Tests.ps1` 50 passed, 0 skipped (the nine 5.1 refusal tests ran); PSSA 0. Not covered: RQ3's own skip line (`Tests/Unit/Requires.Tests.ps1:211`).

- **For the human to confirm:** the runner's exit code is 1, not the failure count (developer tooling, not in the Gallery package; README and help updated).
- **For Commela:** the new error "The VHDX folder '<path>' is a file, not a folder." and the CHANGELOG row; whether help and README ("checks that the VHDX folder is writable") should mention the file refusal.
- **Next, in order** (plan `~/Git/Orchestrator/claude/plans/ozo-lab-exact-module-versions-plan-1.md`, decisions 8 to 10, steps 4a and 4b): OZOLogger 1.2.2 is released and published; then Pshelly moves the OZOLogger pin from 1.2.1 to **1.2.2** here (the human, 2026-12-26; every place is listed in her report in the session log below, and the tests' "newer" and "older" fakes move up with it); Commela adds one PSResourceGet troubleshooting sentence to the README (`Install-PSResource -Name <script> -Reinstall`; no `Update-Script`) and reads the new comments; a new Contesta makes the official run on 7, 64-bit 5.1 and 32-bit 5.1; then the release, on the human's go. Text below that names OZOLogger 1.2.1 as the pin, or lists these findings as open, is superseded by this block.
- **THREAT-MODEL.md** now says what the exact pin limits and doesn't (PaulBlart's wording, `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-implement-prerequisites-1.0.1-to-1.0.5.md`); Commela hasn't read it yet.

**1.0.3 is built, committed and pushed on `development` (2026-12-26), not released.** Exact module versions (DECISIONS.md, D29); the README relies on `Install-Script`. Tests: 401 passed, 9 skipped, exit 0 on 7 and 5.1; PSSA 0. **Contesta: green with gaps** (2026-12-26): the nine 5.1 refusal tests have never executed on this host; no test passes a file as `-VHDXDir`. Report: `~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-1.0.3.md`.

- **Release 1.0.3** (`merge-release`, then the human publishes; the consultant verifies the package: dependencies `[1.11.0]`, `[1.2.1]`, `[1.4.0]`, also spelled `[1.11.0, 1.11.0]`; signature; script equal to the tag). Waits for the human. Plan: `~/Git/Orchestrator/claude/plans/ozo-lab-exact-module-versions-plan-1.md`, step 7.
- **Before or after release:** Close the 5.1 gap from 32-bit 5.1 (as in Customize-ISOs), Contesta. Pshelly, low: test the skip rule (mutant `-eq` to `-ge` survived, `Tests/Unit/Requires.Tests.ps1:105-116`); flatten white space before matching the 5.1 message (`:197`, Inferred); `Tests/Invoke-UnitTests.ps1:324` uncapped exit count; `KNOWLEDGE.md:12,18,21` stale.
- **THREAT-MODEL.md** still says exact versions are "not built": reword after PaulBlart checks what the pin buys (plan step 5; it rides with his queued Implement-Prerequisites review).


**From the threat model session of 2026-12-26** (documentation only; these come before the numbered steps below):

- **Commela:** match `SECURITY.md` to the agreed [THREAT-MODEL.md](THREAT-MODEL.md) (agreed 2026-12-26). The points to check are in `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-create-vms-member-model.md`, "For Commela".
- **For the next security review:** restate or drop A1 (informational) and A2 (low) from the review of 2026-12-10; LOG.md records them as accepted, without their text. The report's "For the next review" list (hard links, the permission Hyper-V adds, integration services, `Test-Path` after the link check) goes in the brief.
- **Record slips to fix (documentation only):** D15's "Open: Linny to confirm" was answered (guards stay On); D4's "Revisit if" has no verdict on record.

1. **Done 2026-12-19:** 1.0.2 published and verified ([HISTORY.md](HISTORY.md)).
   **Gap, not blocking:** RQ3 on 5.1 skips on `ZA-XPS-8940` (OZO and OZOFiles
   installed for all users); run it on a clean 5.1 host some time
   (Contesta's options in LOG.md 2026-12-19).
2. **Done on `development`, 2026-12-19, not yet merged:** `CHANGELOG.md`
   is now newest first, the house order (OZOTaskScheduler,
   OZO-Publish-PowerShell): versions in reverse order, rows within a version
   unchanged. Documentation only; it ships with the next `merge-release`.
   **Also on `development`, 2026-12-19:** the copyright line reads
   `Copyright (C) 2026 Andy Lievertz` (was 2025-2026, carried over from
   the script this one was based on; the human: "fine to update it to
   2026"), in the script's `.COPYRIGHT` and `.NOTES`, the README and
   the two Script.Tests.ps1 checks. 382 passed, 2 skipped on 7 and 5.1,
   exit 0, PSSA 0. Comments only, no functional change. **The human's
   decision (2026-12-19):** don't release for this alone; it ships as 1.0.3
   with the next functional change, with a change-log row such as
   "Changed: the copyright line reads 2026, the year the script was first
   written."
3. **Optional:** the elevated Live set (`Tests\Live`; it creates and removes
   a throwaway VM; ask the human first).
4. **Done (1.0.0, historical):** the step's text is in [HISTORY.md](HISTORY.md).

## Done but unverified

- D25 with a real symbolic link to a file or a network share (junctions only).
- D24's desktop account lookup with a real second account (mocks only). What
  it calls on Windows (`Invoke-CimMethod` under `-WhatIf`) was checked.
- Behaviour on a Windows Server host (DISM `Microsoft-Hyper-V`, per Linny).

- Two millisecond races remain in D23 (Low, Contesta): a same-named VM, or its
  VHDX, that appears between the last check and `New-VM`, can be removed if
  `New-VM` then fails.
- `Remove-VM -VM` on a real VM (mocks only).

## Open questions

- **Medium left unfixed: for review (the human).** With OZOFiles 1.4.0, `Test-OZOPath -Writable` returns True for an existing file, so `-VHDXDir` pointing at a file passes the check at `ozo-lab-create-vms.ps1:407` and fails later (the later failure is Inferred, not run; Contesta: no test covers it). Operators already on OZOFiles 1.4.0 have this today. Recommendation: add a folder check with a test in 1.0.3, before release. Waiting on it: nothing else.
- **OZOLogger 1.2.1 is GPL-2.0-only** while this script is GPL-3.0-only (Lawra: not a blocker, the case settled 2026-12-21; the exact pin holds the mix until a GPL-3.0-only OZOLogger is released and the pins move). Recommendation: queue that OZOLogger release.
None; the last ones are answered in D25 and D26.
