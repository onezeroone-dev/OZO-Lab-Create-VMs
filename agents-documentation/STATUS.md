# Status

Last handoff: 2026-12-26, fourth session (v1.0.3 released, on the Gallery and verified; the install test from the real Gallery passed; Contesta's F1 to F3 closed, green and sound)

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

**v1.0.3 is released on GitHub (2026-12-26, fourth session: PR #4, merge `9460bbf`, https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.3); **on the PowerShell Gallery, signed and verified** the same day (the consultant's nupkg check passed: dependencies `[1.11.0]`, `[1.2.2]`, `[1.4.0]`, signature, script equal to the tag; LOG.md). **Install test from the real Gallery passed** on the lab client (Windows PowerShell 5.1: `Install-Script`, and `Install-PSResource -Reinstall` with PSResourceGet 1.3.1; LOG.md).** It holds: exact module versions, OZO 1.11.0, OZOLogger **1.2.2** and OZOFiles 1.4.0 (DECISIONS.md, D29 and D31); a file given as `-VHDXDir` is refused (D30); GPL-3.0-only; the copyright year and the newest-first CHANGELOG queued since 2026-12-19. The README relies on `Install-Script`, has one PSResourceGet sentence (plan decision 10) and says a file given as `-VHDXDir` is refused. The human confirmed that the test runner exits 1 on any failure, not the failure count. **Contesta's official run: green with gaps, and sound** (2026-12-26): 430 passed, 6 skipped, exit 0 on 7 and 64-bit 5.1; `Requires.Tests.ps1` from 32-bit 5.1 50 passed, 0 skipped (all nine refusal cases ran); PSSA 0; mutants in LOG.md; none of her three low gaps blocks the release. Report: `~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-1.0.3-pin-1.2.2.md`. The six skips are the OZO and OZOFiles 5.1 refusal cases: those exact versions are installed for all users on `ZA-XPS-8940`. OZOLogger 1.2.2 is not installed there, so its refusal cases run; once it is, the count is 9. After her run the consultant corrected one comment in `Tests/Unit/Script.Tests.ps1` (her note N2; comment only, the file parses, no rerun).

- **Release 1.0.3** (`merge-release` on the human's go; the human publishes; the consultant verifies the package: dependencies `[1.11.0]`, `[1.2.2]`, `[1.4.0]`, also spelled `[1.11.0, 1.11.0]`; signature; script equal to the tag). Then the clean-VM install from the real Gallery (`~/Git/Orchestrator/claude/global-projects/ozo-lab/STATUS.md`, step 8).
- **Done 2026-12-26: Contesta's F1 to F3 are closed** (Pshelly's test changes, Contesta's official run: green and sound, no new finding). F1: RQ3 asserts the skip reason before it skips (`Tests/Unit/Requires.Tests.ps1:210-219`). F2: `Should -Invoke -CommandName Test-OZOPath -Times 0 -Exactly` for a file given as `-VHDXDir`. F3, confirmed real: `$global:LASTEXITCODE = -1` before the call (`Tests/Unit/Create.Tests.ps1:328-337`). Official run: 430 passed, 6 skipped, exit 0 on 7.6.11 and 64-bit 5.1; `Requires.Tests.ps1` from 32-bit 5.1 50 passed, 0 skipped; PSSA 0; the script identical to `v1.0.3`. Report, with the mutants: ~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-post-1.0.3-test-fixes.md. Her note N1 (Inferred): the reason's path check at `Requires.Tests.ps1:215` compares strings and could miss a copy under an 8.3 or junction spelling; no test asked for. Still open from her earlier report: its N1 to N3, and for Commela the comment at `Tests/Unit/Script.Tests.ps1:51`.
- **Optional (Commela's suggestions, not taken):** the file refusal in `.PARAMETER VHDXDir`; D30's "Left over" (a wildcard `-VHDXDir` that matches a file still passes, Inferred) as a README *Known issues* line.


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

None; the last ones are answered in D25 and D26.
