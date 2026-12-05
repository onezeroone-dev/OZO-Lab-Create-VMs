# Status

Last handoff: 2026-12-05

This repo was created on 2026-12-05 to replace both `OZO-AD-Lab-Create-VMs`
(Gallery `ozo-ad-lab-create-vms` 1.1.0) and `OZO-Linux-Lab-Create-VMs`
(`ozo-linux-lab-create-vms`, not on the Gallery). Its git history (`main` and
`development`) was seeded from `OZO-Linux-Lab-Create-VMs`, so the code, tests,
README and most of these docs still describe the Linux-only script. Phase 1
(read-only reviews by Pshelly, Linny, Dinny, Commela, Lawra and Contesta) is
done; phase 2, building the merged script with mutually exclusive `-AD` and
`-Linux` switches, hasn't started.

Baseline: Contesta ran the inherited unit suite here on 2026-12-05: 102/102 on
PowerShell 7.6.10 and 5.1, exit 0 (`pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`).

## Blocker

The human's answers to the open questions below, before Pshelly starts phase 2.

## Next steps

1. Ask the human the open questions below, and record each answer in
   [DECISIONS.md](DECISIONS.md) and in
   `~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md` (Decisions).
2. Brief Pshelly for phase 2. The design is in
   `~/Git/Orchestrator/claude/global-projects/ozo-lab/REWORK-PHASE1-REVIEW.md`
   (Pshelly "DESIGN create-VMs"; Linny "FOR PSHELLY"; Contesta's test checklist).
   Key points: rename the script to `ozo-lab-create-vms.ps1` with a new GUID and
   URIs; generalize `OZOLinuxLabVM` into per-lab definitions; AD values from
   `OZO-AD-Lab-Create-VMs/ozo-ad-lab-create-vms.ps1:62-63,173-189`; Linux keeps
   Secure Boot **off**; checkpoints `Disabled` for all VMs; switch fallback.
   Don't port the old AD script's defects (listed under Contesta in the review).
3. Pshelly parameterises the suite with `-ForEach` over the two modes and adds
   the switch-fallback and parameter-set tests; runs it on both editions.
4. Commela rewrites README, CHANGELOG and help (her outline is in the review);
   Lawra confirms the copyright line (`Copyright (C) 2025-2026 Andy Lievertz`).
5. Contesta audits and runs the suite; then the human runs it for real.

## Done but unverified

- Nothing in this repo has changed since the seed.

## Open questions for the human

- Both `OZO Lab NAT` and `OZO AD Lab NAT` exist: fail with an error (Pshelly's
  recommendation) or pick the one holding 172.16.1.1 (Linny's suggestion)?
- Drop the old AD script's user-interactive check (no OZO module dependency)?
- DC memory: keep dynamic 512 MB minimum / 2 GB maximum, 1 vCPU, or Linny's
  2 vCPU / 4 GB maximum (or static 2 GB)?
- Boot from hard disk before DVD for AD VMs (needed if Customize-ISOs adopts a
  no-prompt ISO; Dinny)?
- Start the new Gallery name at 1.0.0 (recommended)?
- Archive `OZO-Linux-Lab-Create-VMs` too? It's also replaced, but wasn't in the
  three repos named for archiving.
