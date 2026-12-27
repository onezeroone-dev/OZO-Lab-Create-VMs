# OZO-Lab-Create-VMs: history

Finished work moved out of STATUS.md so that resuming reads less. Newest snapshot first; each is verbatim.

## 2026-12-26, fifth session: finished text moved out of STATUS.md

The release, the install test and Contesta's follow-up run are done; this is the text STATUS.md held before, verbatim.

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

**v1.0.3 is released on GitHub (2026-12-26, fourth session: PR #4, merge `9460bbf`, https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.3); **on the PowerShell Gallery, signed and verified** the same day (the consultant's nupkg check passed: dependencies `[1.11.0]`, `[1.2.2]`, `[1.4.0]`, signature, script equal to the tag; LOG.md). **Install test from the real Gallery passed** on the lab client (Windows PowerShell 5.1: `Install-Script`, and `Install-PSResource -Reinstall` with PSResourceGet 1.3.1; LOG.md).** It holds: exact module versions, OZO 1.11.0, OZOLogger **1.2.2** and OZOFiles 1.4.0 (DECISIONS.md, D29 and D31); a file given as `-VHDXDir` is refused (D30); GPL-3.0-only; the copyright year and the newest-first CHANGELOG queued since 2026-12-19. The README relies on `Install-Script`, has one PSResourceGet sentence (plan decision 10) and says a file given as `-VHDXDir` is refused. The human confirmed that the test runner exits 1 on any failure, not the failure count. **Contesta's official run: green with gaps, and sound** (2026-12-26): 430 passed, 6 skipped, exit 0 on 7 and 64-bit 5.1; `Requires.Tests.ps1` from 32-bit 5.1 50 passed, 0 skipped (all nine refusal cases ran); PSSA 0; mutants in LOG.md; none of her three low gaps blocks the release. Report: `~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-1.0.3-pin-1.2.2.md`. The six skips are the OZO and OZOFiles 5.1 refusal cases: those exact versions are installed for all users on `ZA-XPS-8940`. OZOLogger 1.2.2 is not installed there, so its refusal cases run; once it is, the count is 9. After her run the consultant corrected one comment in `Tests/Unit/Script.Tests.ps1` (her note N2; comment only, the file parses, no rerun).

- **Release 1.0.3** (`merge-release` on the human's go; the human publishes; the consultant verifies the package: dependencies `[1.11.0]`, `[1.2.2]`, `[1.4.0]`, also spelled `[1.11.0, 1.11.0]`; signature; script equal to the tag). Then the clean-VM install from the real Gallery (`~/Git/Orchestrator/claude/global-projects/ozo-lab/STATUS.md`, step 8).
- **Done 2026-12-26: Contesta's F1 to F3 are closed** (Pshelly's test changes, Contesta's official run: green and sound, no new finding). F1: RQ3 asserts the skip reason before it skips (`Tests/Unit/Requires.Tests.ps1:210-219`). F2: `Should -Invoke -CommandName Test-OZOPath -Times 0 -Exactly` for a file given as `-VHDXDir`. F3, confirmed real: `$global:LASTEXITCODE = -1` before the call (`Tests/Unit/Create.Tests.ps1:328-337`). Official run: 430 passed, 6 skipped, exit 0 on 7.6.11 and 64-bit 5.1; `Requires.Tests.ps1` from 32-bit 5.1 50 passed, 0 skipped; PSSA 0; the script identical to `v1.0.3`. Report, with the mutants: ~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-post-1.0.3-test-fixes.md. Her note N1 (Inferred): the reason's path check at `Requires.Tests.ps1:215` compares strings and could miss a copy under an 8.3 or junction spelling; no test asked for. Still open from her earlier report: its N1 to N3, and for Commela the comment at `Tests/Unit/Script.Tests.ps1:51`.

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

4. **Done (1.0.0, historical):** the step's text is in [HISTORY.md](HISTORY.md).

## 2026-12-26, third session: finished text moved out of STATUS.md

The pin moved to OZOLogger 1.2.2, the findings below were closed, and Contesta made the official run; this is the text STATUS.md held before, verbatim.

**Second session of 2026-12-26 (committed and pushed on `development`, not released; Contesta hasn't run this state):** Pshelly fixed `-VHDXDir` given a file (D30; the first open question below is answered) and closed Contesta's low test findings: the skip rule is tested (her mutant dies), white space is flattened before the 5.1 message is matched, the runner exits 1 on any failure, new `Tests/Unit/Runner.Tests.ps1`. Her runs: 427 passed, 9 skipped, exit 0 on 7 and 64-bit 5.1; from 32-bit 5.1 `Requires.Tests.ps1` 50 passed, 0 skipped (the nine 5.1 refusal tests ran); PSSA 0. Not covered: RQ3's own skip line (`Tests/Unit/Requires.Tests.ps1:211`).

- **For the human to confirm:** the runner's exit code is 1, not the failure count (developer tooling, not in the Gallery package; README and help updated).
- **For Commela:** the new error "The VHDX folder '<path>' is a file, not a folder." and the CHANGELOG row; whether help and README ("checks that the VHDX folder is writable") should mention the file refusal.
- **Next, in order** (plan `~/Git/Orchestrator/claude/plans/ozo-lab-exact-module-versions-plan-1.md`, decisions 8 to 10, steps 4a and 4b): OZOLogger 1.2.2 is released and published; then Pshelly moves the OZOLogger pin from 1.2.1 to **1.2.2** here (the human, 2026-12-26; every place is listed in her report in the session log below, and the tests' "newer" and "older" fakes move up with it); Commela adds one PSResourceGet troubleshooting sentence to the README (`Install-PSResource -Name <script> -Reinstall`; no `Update-Script`) and reads the new comments; a new Contesta makes the official run on 7, 64-bit 5.1 and 32-bit 5.1; then the release, on the human's go. Text below that names OZOLogger 1.2.1 as the pin, or lists these findings as open, is superseded by this block.
- **THREAT-MODEL.md** now says what the exact pin limits and doesn't (PaulBlart's wording, `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-implement-prerequisites-1.0.1-to-1.0.5.md`); Commela hasn't read it yet.

**1.0.3 is built, committed and pushed on `development` (2026-12-26), not released.** Exact module versions (DECISIONS.md, D29); the README relies on `Install-Script`. Tests: 401 passed, 9 skipped, exit 0 on 7 and 5.1; PSSA 0. **Contesta: green with gaps** (2026-12-26): the nine 5.1 refusal tests have never executed on this host; no test passes a file as `-VHDXDir`. Report: `~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-1.0.3.md`.

- **Release 1.0.3** (`merge-release`, then the human publishes; the consultant verifies the package: dependencies `[1.11.0]`, `[1.2.1]`, `[1.4.0]`, also spelled `[1.11.0, 1.11.0]`; signature; script equal to the tag). Waits for the human. Plan: `~/Git/Orchestrator/claude/plans/ozo-lab-exact-module-versions-plan-1.md`, step 7.
- **Before or after release:** Close the 5.1 gap from 32-bit 5.1 (as in Customize-ISOs), Contesta. Pshelly, low: test the skip rule (mutant `-eq` to `-ge` survived, `Tests/Unit/Requires.Tests.ps1:105-116`); flatten white space before matching the 5.1 message (`:197`, Inferred); `Tests/Invoke-UnitTests.ps1:324` uncapped exit count; `KNOWLEDGE.md:12,18,21` stale.
- **THREAT-MODEL.md** still says exact versions are "not built": reword after PaulBlart checks what the pin buys (plan step 5; it rides with his queued Implement-Prerequisites review).

- **Medium left unfixed: for review (the human).** With OZOFiles 1.4.0, `Test-OZOPath -Writable` returns True for an existing file, so `-VHDXDir` pointing at a file passes the check at `ozo-lab-create-vms.ps1:407` and fails later (the later failure is Inferred, not run; Contesta: no test covers it). Operators already on OZOFiles 1.4.0 have this today. Recommendation: add a folder check with a test in 1.0.3, before release. Waiting on it: nothing else.

- **OZOLogger 1.2.1 is GPL-2.0-only** while this script is GPL-3.0-only (Lawra: not a blocker, the case settled 2026-12-21; the exact pin holds the mix until a GPL-3.0-only OZOLogger is released and the pins move). Recommendation: queue that OZOLogger release.

## 2026-12-26: finished text moved out of STATUS.md (housekeeping)

### The v1.0.1 release

**Released: v1.0.1** (2026-12-18, PR #2, merge `3e7c736`, https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.1),
consolidation Phase 4. **On the PowerShell Gallery, signed and verified**
(2026-12-18): the human published it with OZO-Publish-PowerShell 2.0.2; the
tool's `-VerifyOnly` says Verified, and the consultant's nupkg check passed
(id, version, Valid Sectigo signature with timestamp, script equal to the tag).

### 1.0.1 on development, the 2026-12-13 rebuild, and D22 to D25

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

### D21 and the 2026-12-07/08 build test

**D21 (2026-12-07, the human):** no switch, or `-AD -Linux` together,
creates both labs; one switch alone works as before. Each VM is checked on
its own, so a missing ISO for one lab doesn't stop the other; the run exits
1 if any VM is Invalid, Failed or RollbackFailed, else 0. `.gitattributes`
added (CRLF).

**Build test, 2026-12-07/08 (`ZA-XPS-8940`):** **Verified**: `-AD` created
both AD VMs, and a run with no switch created the missing AD VMs and skipped
the existing Linux VMs. Both AD VMs installed and the client joined.

### Step 1, 1.0.2 published

1. **Done 2026-12-19:** 1.0.2 published and verified. **Gap, not
   blocking:** RQ3 on 5.1 skips on `ZA-XPS-8940` (OZO and OZOFiles installed for
   all users); run it on a clean 5.1 host some time (Contesta's options in
   LOG.md 2026-12-19). Line endings fixed 2026-12-19: `.gitattributes`
   (`w/mixed`) and this file (`w/lf`) re-checked out; every file is now
   `i/lf w/crlf`. The index was already right, so nothing to commit.

### Step 4, at release (1.0.0)

4. **At release (1.0.0, historical):** CHANGELOG dates done (2026-Dec-13) and the JSON lists
   `ozo-lab-create-vms.ps1` 1.0.0; next `merge-release` as 1.0.0, then the
   human publishes. After publishing, check what `Install-Script` pulls in: OZO-Lab D13
   found that it installs a script's unversioned required modules at their
   **latest** Gallery version, and an operator who already has an
   SSL.com-signed OZOLogger will be refused a Sectigo-signed one (D20 here).
