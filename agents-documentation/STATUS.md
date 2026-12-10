# Status

Last handoff: 2026-12-10

**2026-12-10 (Pshelly):** `-AlmaLinuxISOPath` and `-DebianISOPath` default to
the customized ISOs in *Downloads*, falling back to the stock ones with a
warning (D22); pins raised to OZOFiles 1.2.0 and OZOLogger 1.2.1. Contesta's
audit of D22's tests (271) found them green but hollow in places, and found
that rollback could remove a VM this run didn't create. Both are fixed (D23):
**286/286 on 7 and 5.1, PSSA 0; Contesta, 2026-12-10: green and sound.**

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
2. **Pshelly, small:** the Linux closing message should say a customized ISO
   installs by itself after 60 seconds and erases the VM's disk (the
   consultant's recommendation; the human was asked and hasn't answered).
3. **Optional:** the elevated Live set (`Tests\Live`; it creates and removes
   a throwaway VM; ask the human first).
4. **At release** (after OZO-Lab v2.0.0): CHANGELOG dates, `merge-release`.
   After publishing, check what `Install-Script` pulls in: OZO-Lab D13
   found that it installs a script's unversioned required modules at their
   **latest** Gallery version, and an operator who already has an
   SSL.com-signed OZOLogger will be refused a Sectigo-signed one (D20 here).

## Done but unverified

- A run with real customized ISOs (D22).
- The Linux path of a combined run creating Linux VMs (this host already had
  them).
- Behaviour on a Windows Server host (DISM `Microsoft-Hyper-V`, per Linny).

- Two millisecond races remain in D23 (Low, Contesta): a same-named VM, or its
  VHDX, that appears between the last check and `New-VM`, can be removed if
  `New-VM` then fails.
- `Remove-VM -VM` on a real VM (mocks only).

## Open questions

For the human; nothing here has been changed.

- **Which account's Downloads?** The script looks in the elevated account's
  `$Env:UserProfile`, while OZO-Lab-Customize-ISOs saves to the desktop
  account's. Elevating with a separate admin account won't find the
  customized ISOs.
- **Stock ISO names:** OZO-Lab-Customize-ISOs has operators name the stock
  ISOs `almalinux.iso` and `debian.iso`, but D22's fallback looks for the
  original file names, so it rarely fires.
- **The Linux closing message** (step 2 above).
- **Wording:** when a run stops because a VM of that name appeared, the
  message still ends "Rolled back: removed the VM and the VHDX files this run
  created", although it removed nothing. Drop that sentence when there was
  nothing to remove?
