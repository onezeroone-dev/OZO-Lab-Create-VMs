# Status

Last handoff: 2026-12-05

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; cross-repo
next steps: that folder's `STATUS.md`). This repo holds
`ozo-lab-create-vms.ps1` **1.0.0** (D17). It replaces `OZO-AD-Lab-Create-VMs`
(Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`, with mutually exclusive
`-AD` and `-Linux` switches.

Built on 2026-12-05 by Pshelly: per-lab definitions in
`[OZOLabVM]::GetDefinitions()`; the `OZO Lab NAT` / `OZO AD Lab NAT`
fallback (both existing is an error, D13); no OZO module dependency (D14);
DHCP and router guards on every VM but the DC (D15); checkpoints off;
`OZOLabVMResult` output.

Phase 2 step 4 is done here: Commela rewrote the README for both labs, the
CHANGELOG and comments; Lawra confirmed the licence lines and wrote
SECURITY.md, which PaulBlart reviewed. The closing message now says "DC
first, or both together" (D19), and the Sonic thanks is back (D18).

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`, and the same
with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`, run
unelevated. Both gave 214/214, exit 0, on 2026-12-05 after the step 4
changes. PSSA: 0 findings. Contesta audited the Linux-only suite on
2026-12-04 but not the merged one.

## Blocker

None.

## Next steps

1. **Contesta:** re-audit (the suite was rebuilt for both labs) and the
   official run on 7 and 5.1. Run her only when no other agent is editing
   this repo.
2. **Optional, before the real run:** the opt-in Live set (`Tests\Live`,
   elevated, never run yet; command in [KNOWLEDGE.md](KNOWLEDGE.md)). The
   live-test VM uses static memory, because nested virtualisation forbids
   dynamic memory. Ask the human first: it creates and removes a throwaway
   VM.
3. **At release:** set the CHANGELOG date (the `2026-Dec-05` row is a
   placeholder).
4. **Real run** during the AD lab rebuild from scratch on `ZA-XPS-8940`.

## Done but unverified

- The AD path has never run for real. Its values follow Contesta's
  checklist from the old script.
- Behaviour on a Windows Server host (it checks DISM `Microsoft-Hyper-V`,
  which exists there according to Linny).

## Open questions

- None for the human.
