# Status

Last handoff: 2026-12-26, fifth session (housekeeping only; before it, fourth session: v1.0.3 released, on the Gallery and verified; the install test from the real Gallery passed; Contesta's F1 to F3 closed, green and sound)

**Released: v1.0.3** (2026-12-26, PR #4, merge `9460bbf`,
https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.3;
**on the PowerShell Gallery, signed and verified** the same day, and the
install test from the real Gallery passed, LOG.md): exact module versions,
OZO 1.11.0, OZOLogger 1.2.2 and OZOFiles 1.4.0 (D29, D31); a file given as
`-VHDXDir` is refused (D30); GPL-3.0-only. This script is the canonical model
for new OZO PowerShell scripts
(`~/Git/Orchestrator/claude/knowledge/powershell-new-script.md`).

**Contesta: green and sound** (2026-12-26, after the release; tests only, the
script is identical to `v1.0.3`): 430 passed, 6 skipped, exit 0 on 7.6.11 and
64-bit 5.1; `Requires.Tests.ps1` from 32-bit 5.1 50 passed, 0 skipped; PSSA 0.
The six skips are the OZO and OZOFiles 5.1 refusal cases, because those exact
versions are installed for all users on `ZA-XPS-8940`; once OZOLogger 1.2.2 is
too, the count is 9. Report:
`~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozo-lab-create-vms-post-1.0.3-test-fixes.md`.

**Earlier releases and build tests** (1.0.2, 1.0.1, the 2026-12-13 rebuild, D22 to
D25, D21, the 2026-12-07/08 build test): [HISTORY.md](HISTORY.md).

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; cross-repo
next steps: that folder's `STATUS.md`). This repo holds
`ozo-lab-create-vms.ps1` (D17), replacing `OZO-AD-Lab-Create-VMs`
(Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`.

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and the 5.1
equivalent, unelevated. Details in [KNOWLEDGE.md](KNOWLEDGE.md).

## Blocker

None.

## Next steps

- **Contesta's notes, no test asked for:** N1 of her last report (Inferred:
  the skip reason's path check at `Tests/Unit/Requires.Tests.ps1:215` compares
  strings and could miss a copy under an 8.3 or junction spelling), and N1 and
  N3 of `...-create-vms-1.0.3-pin-1.2.2.md`. For Commela: the comment at
  `Tests/Unit/Script.Tests.ps1:51`.
- **Optional (Commela's suggestions, not taken):** the file refusal in `.PARAMETER VHDXDir`; D30's "Left over" (a wildcard `-VHDXDir` that matches a file still passes, Inferred) as a README *Known issues* line.


**From the threat model session of 2026-12-26** (documentation only; these come before the numbered steps below):

- **Commela:** match `SECURITY.md` to the agreed [THREAT-MODEL.md](THREAT-MODEL.md) (agreed 2026-12-26). The points to check are in `~/Git/Orchestrator/claude/reviews/2026-12-26-paulblart-ozo-lab-create-vms-member-model.md`, "For Commela".
- **For the next security review:** restate or drop A1 (informational) and A2 (low) from the review of 2026-12-10; LOG.md records them as accepted, without their text. The report's "For the next review" list (hard links, the permission Hyper-V adds, integration services, `Test-Path` after the link check) goes in the brief.
- **Record slips to fix (documentation only):** D15's "Open: Linny to confirm" was answered (guards stay On); D4's "Revisit if" has no verdict on record.

1. **Optional:** the elevated Live set (`Tests\Live`; it creates and removes
   a throwaway VM; ask the human first).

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
