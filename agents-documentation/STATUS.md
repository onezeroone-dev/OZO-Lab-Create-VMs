# Status

Last handoff: 2026-12-05

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`). This repo
holds `ozo-lab-create-vms.ps1` **1.0.0** (D17). It replaces
`OZO-AD-Lab-Create-VMs` (Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`, and
has mutually exclusive `-AD` and `-Linux` switches.

Built on 2026-12-05 by Pshelly:
- per-lab definitions in `[OZOLabVM]::GetDefinitions()`;
- the `OZO Lab NAT` / `OZO AD Lab NAT` fallback, where both existing is an
  error (D13);
- no OZO module dependency (D14);
- DHCP and router guards on every VM but the DC (D15). Linny confirmed it's
  safe for the nested-KVM AlmaLinux VM;
- checkpoints off;
- `OZOLabVMResult` output.

The README and help prose still describe the Linux-only script.

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`, and the same
with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File`, run
unelevated. Both gave 214/214, exit 0, on 2026-12-05. PSSA: 0 findings.
Contesta's last audit was of the pre-merge suite.

## Blocker

None.

## Next steps

1. **Commela:** README, CHANGELOG 1.0.0 ("replaces ozo-ad-lab-create-vms
   and ozo-linux-lab-create-vms") and help prose. Cover:
   - `-AD` / `-Linux`;
   - `OZOLabVMResult`;
   - the AD start order (start the DC first; the client waits up to 45
     minutes);
   - DHCP and router guards: off on the DC; a test that needs a bridged
     nested DHCP server or router turns them off for that test;
   - Acknowledgements.
2. **Lawra:** `.COPYRIGHT` and `.NOTES` wording, SECURITY.md.
3. **Contesta:** re-audit (the suite was rebuilt for both labs) and the
   official run.
4. Run the opt-in live set once (`Tests\Live`, elevated, never run yet).
   The live-test VM uses static memory, because nested virtualisation
   forbids dynamic memory.
5. Real run during the AD lab rebuild from scratch on `ZA-XPS-8940`.

## Done but unverified

- The AD path has never run for real. Its values follow Contesta's
  checklist from the old script.
- Behaviour on a Windows Server host (it checks DISM `Microsoft-Hyper-V`,
  which exists there according to Linny).

## Open questions

- None for the human.
