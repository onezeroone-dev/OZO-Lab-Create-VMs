# Status

Last handoff: 2026-12-10

**2026-12-10 (Pshelly):** `-AlmaLinuxISOPath` and `-DebianISOPath` default to
the customized ISOs in *Downloads*, falling back to the stock ones with a
warning (D22); pins raised to OZOFiles 1.2.0 and OZOLogger 1.2.1. Contesta's
audit of D22's tests (271) found them green but hollow in places, and found
that rollback could remove a VM this run didn't create. Both are fixed (D23):
286/286 on 7 and 5.1; Contesta, 2026-12-10: green and sound.

**2026-12-10, later (Pshelly):** D24 built: the desktop account's Downloads,
the short stock ISO names, the Linux erase warning and a truthful rollback
message. **343/343 on 7 and 5.1, PSSA 0.** Contesta's official run on 2026-12-10:
green and sound, with every gap she listed closed (LOG.md). Commela's documentation pass on 2026-12-10: done
(README, help, comments, SECURITY.md, names and paths). The Live test's VM definition had lacked a property since D22, so
it would have failed under strict mode; fixed, and checked without a VM.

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

1. **The human** answers the open questions below; Pshelly builds the answers.
2. **Optional:** the elevated Live set (`Tests\Live`; it creates and removes
   a throwaway VM; ask the human first).
3. **At release** (after OZO-Lab v2.0.0): CHANGELOG dates, `merge-release`.
   After publishing, check what `Install-Script` pulls in: OZO-Lab D13
   found that it installs a script's unversioned required modules at their
   **latest** Gallery version, and an operator who already has an
   SSL.com-signed OZOLogger will be refused a Sectigo-signed one (D20 here).

## Done but unverified

- A run with real customized ISOs (D22).
- D24's desktop account lookup with a real second account (mocks only). What
  it calls on Windows (`Invoke-CimMethod` under `-WhatIf`) was checked.
- The Linux path of a combined run creating Linux VMs (this host already had
  them).
- Behaviour on a Windows Server host (DISM `Microsoft-Hyper-V`, per Linny).

- Two millisecond races remain in D23 (Low, Contesta): a same-named VM, or its
  VHDX, that appears between the last check and `New-VM`, can be removed if
  `New-VM` then fails.
- `Remove-VM -VM` on a real VM (mocks only).

## Open questions

For the human; nothing here has been changed.

- **ISOs in the elevated account's Downloads:** when another account is signed
  in to the desktop, they're no longer found (the paths must be given). Also
  look there when the desktop account's folder doesn't have the ISO?
- **Two accounts running File Explorer:** VMs whose ISO path wasn't given are
  Invalid, as Customize-ISOs refuses. Or use the elevated account's Downloads,
  as before D24?

From PaulBlart's review of D24 (2026-12-10; nothing above Low, and none of it
blocks the release):

- **Links in another account's Downloads (F1, F2):** the desktop account could
  make an ISO's name a symbolic link to a network share (leaking the admin's
  NetNTLM response; needs the symlink privilege) or point it at any local
  file. Refuse links, only when the desktop account differs from the elevated
  one and no path was given (recommended: `[IO.File]::GetAttributes()` on
  Downloads and on each candidate ISO before any `Test-Path`; a reparse point
  makes that VM Invalid, with no fall-through to a stock ISO), or accept?
- **An ISO downloaded by a web page (F3)** under a customized ISO's default name
  is used silently. Warn when it carries `Zone.Identifier` (recommended), or
  accept?
- **The ISO can be swapped before first boot (I1), and the desktop account can
  stall a run (I3).** Recommended: accept.
