# Status

Last handoff: 2026-12-08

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
equivalent, unelevated. Contesta's official run (2026-12-07) is **green and
sound**: 244/244 on 7 and 5.1, PSSA 0. Her mutants are all caught,
including the Failed/RollbackFailed/Skipped exit codes that Pshelly added
after her first pass. Details in [KNOWLEDGE.md](KNOWLEDGE.md).

## Blocker

None.

## Next steps

1. **The human confirms two D21 points** (recorded as Open there): exit codes
   now apply to single-lab runs too (the consultant recommends keeping it:
   it's the OZO 0/1 rule); and the new Linux closing message ("Next, start
   'OZO Linux Lab AlmaLinux' and 'OZO Linux Lab Debian' in either order, and
   install each one from its ISO at the VM's console"), or Linny checks it.
2. **Commela** reviews the D21 help and README changes (syntax blocks,
   Example 1, "Starting the VMs", the exit-code sentence, the Linux message).
   Help edits need a test run (the help-reading tests).
3. **Optional:** the elevated Live set (`Tests\Live`; it creates and removes
   a throwaway VM; ask the human first).
4. **At release** (after OZO-Lab v2.0.0): CHANGELOG dates, `merge-release`.
   After publishing, check what `Install-Script` pulls in: OZO-Lab D13
   found that it installs a script's unversioned required modules at their
   **latest** Gallery version, and an operator who already has an
   SSL.com-signed OZOLogger will be refused a Sectigo-signed one (D20 here).

## Done but unverified

- The Linux path of a combined run creating Linux VMs (this host already had
  them).
- Behaviour on a Windows Server host (DISM `Microsoft-Hyper-V`, per Linny).

## Open questions

- The two D21 points in step 1.
