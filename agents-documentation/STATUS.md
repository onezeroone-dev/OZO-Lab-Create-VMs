# Status

Last handoff: 2026-12-05

Part of the OZO Lab rework (decisions and release order:
`~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; cross-repo
next steps: that folder's `STATUS.md`). This repo holds
`ozo-lab-create-vms.ps1` **1.0.0** (D17). It replaces `OZO-AD-Lab-Create-VMs`
(Gallery 1.1.0) and `OZO-Linux-Lab-Create-VMs`, with `-AD` and `-Linux`
switches; no switch (or both) creates both labs (D21, 2026-12-07, branch
`all-labs`, not yet merged into `development`).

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
unelevated. Contesta re-audited the merged suite. Contesta's final official run (2026-12-05) was **green and sound**:
215/215 on 7 and 5.1, exit 0; PSSA 0. Her audit proved two tests hollow by
breaking the code: the memory Buffer filter compared the value with itself,
and a missing HelpMessage passed. Pshelly fixed both. Pshelly also emptied
`.EXTERNALMODULEDEPENDENCIES` with a test (D20), and the runner warns about
each skipped test.

## Blocker

None.

## Next steps

1. **Optional, before the build test:** the opt-in Live set (`Tests\Live`,
   elevated, never run yet; command in [KNOWLEDGE.md](KNOWLEDGE.md)). The
   live-test VM uses static memory, because nested virtualisation forbids
   dynamic memory. Ask the human first: it creates and removes a throwaway
   VM.
2. **Build test from the local `development` branch** (global STATUS step 1):
   the human runs `ozo-lab-create-vms.ps1 -AD` from this working copy during
   the AD lab rebuild on `ZA-XPS-8940`.
3. **At release** (global STATUS step 3, after OZO-Lab v2.0.0): set the
   CHANGELOG date (the `2026-Dec-05` rows are placeholders), then
   `merge-release`. After publishing, check that `Install-Script` pulls in
   OZOFiles and OZOLogger (D20).

## Done but unverified

- The AD path has never run for real. Its values follow Contesta's
  checklist from the old script.
- Behaviour on a Windows Server host (it checks DISM `Microsoft-Hyper-V`,
  which exists there according to Linny).

## Open questions

- None for the human.
