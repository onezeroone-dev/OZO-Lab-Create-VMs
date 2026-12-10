# Status

Last handoff: 2026-12-10

**2026-12-10:** the default Windows ISOs are `OZO-AD-Lab-Windows-Client.iso`
and `OZO-AD-Lab-Windows-Server.iso` (256/256 on 7 and 5.1). **Next (Pshelly):**
the linux-isos plan's step 4 for this repo (OZO-Lab-Customize-ISOs): default
`-AlmaLinuxISOPath` and `-DebianISOPath` to `OZO-Linux-Lab-AlmaLinux.iso` and
`OZO-Linux-Lab-Debian.iso` in Downloads, falling back to the stock names with
a warning, only when the parameter wasn't given. With it, the
pins in the global `PINS.md` (confirmed by the human).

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

1. **Done (the human, 2026-12-08):** D21's two points are confirmed. Exit
   codes apply to single-lab runs too, and the Linux closing message is
   approved as written.
2. **Done 2026-12-08:** Commela's docs pass (help, README syntax headings,
   "Starting the VMs" > "Linux lab", known limitations, licence wording);
   Pshelly's D21 amendment (the Linux closing message names only the Linux
   VMs created in the run; 8 tests); 252/252 on 7 and 5.1, PSSA 0.
   Contesta's gaps then filled by Pshelly (helper `Invoke-LinuxNextStepCase`,
   Failed/RollbackFailed partner cases): **Contesta 2026-12-08: green and
   sound, 256/256 on 7 and 5.1, PSSA 0.** Optional (Pshelly, minor): the
   helper (`Tests\Unit\Create.Tests.ps1:39`) picks next-step lines by
   wording, so a stray cue in other words or at another level passes;
   assert the whole log slice between the last `<VMName>: <Status>.` line
   and "Process complete." instead.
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

- None.
