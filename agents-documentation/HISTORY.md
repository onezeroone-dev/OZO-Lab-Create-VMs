# OZO-Lab-Create-VMs: history

Finished work moved out of STATUS.md so that resuming reads less. Newest snapshot first; each is verbatim.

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
