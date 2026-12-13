# Plan

## Goal

A PowerShell Gallery script that rebuilds the OZO Linux Lab VMs reproducibly from the build sheet, like the AD lab, documented to the house standard and covered by a Pester suite that runs safely on any workstation.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Requirements and decisions.** Read the build sheet and the AD sibling; the human chose the switch, VM names and ISO defaults. Done 2026-12-04 (DECISIONS D1-D3).
- [x] **M2: Script and unit suite.** Pshelly, 2026-12-04. 102 unit tests, PSScriptAnalyzer clean on 5.1 and 7.
- [x] **M3: Comments and docs.** Commela, 2026-12-04: house-style comments, help, README, CHANGELOG.
- [x] **M4: Test audit.** Contesta, 2026-12-04: audited twice, final verdict "Green and sound" (102/102 on both editions, 22/22 mutations caught).
- [x] **M5: Licensing review.** Lawra, 2026-12-04; the human's decisions are D5 and D6.
- [-] **M6: Live verification.** Dropped 2026-12-04 by the human in favour of the real run (D8). Run the Live set only if the real run shows a problem.
- [x] **M7: Release 1.0.0.** ISO names and Pshelly's choices confirmed 2026-12-04 (D4, D7); the real run succeeded and the human is merging and publishing 1.0.0 (2026-12-04).
- [x] **M8: Create the lab VMs.** The human ran the script on `ZA-XPS-8940` on 2026-12-04; both VMs were created to the build sheet (verified with `Get-VM`). OS installs continue in the lab plan.
- [-] **M9: Release 1.0.1, checkpoints off.** Decided 2026-12-05 (D9). Plan: [plans/ozo-lab-create-vms-checkpoints-plan-1.md](plans/ozo-lab-create-vms-checkpoints-plan-1.md) (variant 1, the only one; renamed from `ozo-linux-lab-create-vms-checkpoints-plan-1.md`). Not started.
  - Dropped 2026-12-05: folded into the merged script (D10), which disables checkpoints for every VM.

## Merge into OZO Lab Create VMs (from 2026-12-05)

Goal: one Gallery script, `ozo-lab-create-vms`, with `-AD` and `-Linux` switches, replacing both earlier scripts (D10-D12; with neither or both, it creates both labs, D21). Release order: `~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`.

- [x] **M10: Seed and phase 1 reviews.** Repo seeded 2026-12-05; read-only reviews by Pshelly, Linny, Dinny, Commela, Lawra and Contesta, condensed in `~/Git/Orchestrator/claude/global-projects/ozo-lab/REWORK-PHASE1-REVIEW.md`. Baseline 102/102 (Contesta).
- [x] **M11: Human decisions.** 2026-12-05 (D13-D16 and the global OVERVIEW.md).
- [x] **M12: Merged script and suite** (Pshelly, 2026-12-05; 214/214 on 7.6.10 and 5.1, PSSA 0): rename, `-AD`/`-Linux` parameter sets, per-lab VM definitions, switch fallback, `OZOLabVMResult`, tests for both modes.
- [x] **M13: Docs and licensing** (Commela, Lawra). Done 2026-12-05: README for both labs, CHANGELOG 1.0.0, comments, SECURITY.md, licence wording; PaulBlart reviewed SECURITY.md. 214/214 on both editions.
- [~] **M14: Contesta audit**, then the human's real run. Re-audit done 2026-12-05: green and sound, 215/215 on both editions. The real run is pending.
- [ ] **M15: Release 1.0.0** (D17) to the Gallery, per the OZO Lab release order.
