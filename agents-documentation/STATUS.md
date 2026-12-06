# Status

Last handoff: 2026-12-05

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`). This repo
replaces `OZO-AD-Lab-Create-VMs` (Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`.

On 2026-12-05 Pshelly built `ozo-lab-create-vms.ps1`:
- mutually exclusive `-AD` and `-Linux` switches;
- per-lab VM definitions in `[OZOLabVM]::GetDefinitions()`;
- the `OZO Lab NAT` / `OZO AD Lab NAT` fallback, where both existing is an
  error (D13);
- DHCP and router guards on every VM but the DC (D15);
- checkpoints off for all VMs;
- `OZOLabVMResult` output;
- an AD start-order cue (start the DC first).

She deleted `ozo-linux-lab-create-vms.ps1`, adapted the 102 inherited tests
and parameterised them over both labs. The README and help prose still
describe the Linux-only script.

**Tests:** `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and
`powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`
(run unelevated). Both gave 214/214, exit 0, on 2026-12-05 (Pshelly, rerun by
the consultant). PSScriptAnalyzer: 0 findings. Contesta's last audit was of
the pre-merge suite.

## Blocker

None.

## Next steps

1. **Pshelly:** confirm the version is **1.0.0** (D17) and rerun the suite on both
   editions.
2. **Linny's answers (2026-12-05, verified on the lab DC where noted):**
   - **Guards:** keep DHCP and router guards On for the AlmaLinux VM, so no
     change. The docs note that a test needing a bridged nested DHCP server
     or router turns them off for that test.
   - **Integration services:** keep them all on, including time sync. The
     DC's time-source change goes into OZO-Lab's server build instead.
   - **Server hosts:** the Server host question was answered in the
     prerequisites script (its D10).
3. **Step 4:** Commela, then Lawra, then Contesta.
   - Commela rewrites the README, CHANGELOG ("replaces …") and help:
     - `-AD` / `-Linux`;
     - `OZOLabVMResult`;
     - the DC-first start order;
     - the guards.
   - Lawra checks `.COPYRIGHT` and `.NOTES`.
   - Contesta audits and runs the suite.
4. Run the opt-in live set once (`Tests\Live`, elevated; never run yet). The
   live-test VM uses static memory because nested virtualisation forbids
   dynamic memory.
5. Real run as part of the AD lab rebuild from scratch on `ZA-XPS-8940`.

## Done but unverified

- The AD path has never run for real. The AD values follow Contesta's
  checklist, from the old script.

## Open questions

- None for the human.
