# Status

**Released: v1.0.1** (2026-12-18, PR #2, merge `3e7c736`, https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.1),
consolidation Phase 4. **On the PowerShell Gallery, signed and verified**
(2026-12-18): the human published it with OZO-Publish-PowerShell 2.0.2; the
tool's `-VerifyOnly` says Verified, and the consultant's nupkg check passed
(id, version, Valid Sectigo signature with timestamp, script equal to the tag).

Last handoff: 2026-12-26 (the member threat model agreed, [THREAT-MODEL.md](THREAT-MODEL.md); documentation only)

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

**2026-12-16, 1.0.1 on `development` (function consolidation, D27):** the
script uses the OZO 1.10.0 and OZOFiles 1.3.0 functions in place of its own
copies; nothing else changes for operators. 381/381 on 7 and 5.1, PSSA 0;
audited by Contesta 2026-12-16, green and sound, and her two test fixes are
in (Pshelly: the `#Requires` refusal is matched by its own message and the
module name case-sensitively; the Hyper-V stubs print a marker). The RQ3 module probe in `Requires.Tests.ps1` now counts only marked lines and fails, not skips, when the probe itself fails (Pshelly, 2026-12-16, from Contesta's Prerequisites audit; LOG.md). Release only after OZO 1.10.0 and
OZOFiles 1.3.0 are published; the unit tests need both repos cloned beside
this one (KNOWLEDGE.md).

**2026-12-13, full rebuild (`ZA-XPS-8940`):** the human deleted all four lab
VMs and their VHDX files, then a run with no switch, from this repo's
`development` script and freshly built customized ISOs, created all four.
**Verified** (Linny, global `FIRST-INSTALL.md` round 5): every Linux VM
setting read back from Hyper-V matched the README, and both twins installed
and passed every check; both AD VMs have a vTPM and Secure Boot, and the
client joined `contoso.com`. README "Known limitations" updated. The exit
code of that run wasn't reported.

**2026-12-10:** D22 to D25 are built, audited by Contesta (green and sound)
and documented by Commela: customized Linux ISOs by default, a safe rollback,
the desktop account's Downloads, links there refused, and a warning for
downloaded ISOs. D26 records the accepted risks. **367/367 on 7 and 5.1,
PSSA 0.** PaulBlart reviewed D24 and D25; nothing is left to fix.

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; cross-repo
next steps: that folder's `STATUS.md`). This repo holds
`ozo-lab-create-vms.ps1` **1.0.0** (D17), replacing `OZO-AD-Lab-Create-VMs`
(Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`.

**D21 (2026-12-07, the human):** no switch, or `-AD -Linux` together,
creates both labs; one switch alone works as before. Each VM is checked on
its own, so a missing ISO for one lab doesn't stop the other; the run exits
1 if any VM is Invalid, Failed or RollbackFailed, else 0. `.gitattributes`
added (CRLF).

**Build test, 2026-12-07/08 (`ZA-XPS-8940`):** **Verified**: `-AD` created
both AD VMs, and a run with no switch created the missing AD VMs and skipped
the existing Linux VMs. Both AD VMs installed and the client joined.

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and the 5.1
equivalent, unelevated. Details in [KNOWLEDGE.md](KNOWLEDGE.md).

## Blocker

None.

## Next steps

**From the threat model session of 2026-12-26** (documentation only; these come before the numbered steps below):

- **Exact module versions (the human, 2026-12-26; not built).** `#Requires` names OZO, OZOFiles and OZOLogger by minimum version; the human decided every OZO Lab script requires exact versions (DECISIONS.md, D28; [THREAT-MODEL.md](THREAT-MODEL.md), "In scope"). Open until built. Pshelly first says what else the change does and whether a narrower one exists (`security-reviews.md`, section 4). Known costs: an operator who has only a newer module version is refused at start (a break for existing callers: the human's yes on the design is needed), a script release for each module release the script should get, new README install commands, and this repo's `#Requires` tests. One design for the three scripts: the OZO Lab global `STATUS.md`, step 8.
- **Commela:** match `SECURITY.md` to the agreed [THREAT-MODEL.md](THREAT-MODEL.md) (agreed 2026-12-26). The points to check are in `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-create-vms-member-model.md`, "For Commela".
- **For the next security review:** restate or drop A1 (informational) and A2 (low) from the review of 2026-12-10; LOG.md records them as accepted, without their text. The report's "For the next review" list (hard links, the permission Hyper-V adds, integration services, `Test-Path` after the link check) goes in the brief.
- **Record slips to fix (documentation only):** D15's "Open: Linny to confirm" was answered (guards stay On); D4's "Revisit if" has no verdict on record.

1. **Done 2026-12-19:** 1.0.2 published and verified. **Gap, not
   blocking:** RQ3 on 5.1 skips on `ZA-XPS-8940` (OZO and OZOFiles installed for
   all users); run it on a clean 5.1 host some time (Contesta's options in
   LOG.md 2026-12-19). Line endings fixed 2026-12-19: `.gitattributes`
   (`w/mixed`) and this file (`w/lf`) re-checked out; every file is now
   `i/lf w/crlf`. The index was already right, so nothing to commit.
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
4. **At release (1.0.0, historical):** CHANGELOG dates done (2026-Dec-13) and the JSON lists
   `ozo-lab-create-vms.ps1` 1.0.0; next `merge-release` as 1.0.0, then the
   human publishes. After publishing, check what `Install-Script` pulls in: OZO-Lab D13
   found that it installs a script's unversioned required modules at their
   **latest** Gallery version, and an operator who already has an
   SSL.com-signed OZOLogger will be refused a Sectigo-signed one (D20 here).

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
