# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-10 (Contesta's audit of D23: green and sound)

- Agents: the consultant, Contesta.
- 286/286 on 7 and 5.1, PSSA 0. Killed 13 of 13: C1-C9, C12-C15.

## 2026-12-10 (Contesta's audit; rollback data-loss bug fixed)

- Agents: the consultant, Contesta, Pshelly.
- Contesta 2026-12-10, on 7: green but hollow in places at 271. Survived: E07 E08 I02 I03 I08 I11 I13 N01b N03 N04 V09 W07 W09 (fixed by this job); fine: W05 R14 I06 I07 I09 W06 P04. Killed only by call-count tripwires: V02 V03 V05 V07 R01 R02 R04 R05 R07 R13.
- Pshelly: rollback no longer removes a VM it didn't create (D23); Contesta's seven test improvements added, plus five rollback tests per lab. 286/286 on 7 and 5.1.
- Her 13 survivors now die. D23's mutants, all killed: O1 no ClaimVM, O2 ignore OwnsVM, O3 own before the check, O4 claim the file first, O5/O11 remove by name, O6 allow duplicates, O7 remove every VM, O8 `-Name`, O9/O10 own VM never removed, O12 wildcard name (survived until the New-VM-fails test gained an "Old" VM).

## 2026-12-10 (customized Linux ISOs by default; pins)

- Agents: the consultant, Pshelly.
- D22 built, and both pins raised. 271/271 on 7 and 5.1. Six mutants, all killed: M1/M2 fall back even when a path is given, M3 warn on an Invalid VM, M4 no warning, M5 wrong distro's fallback, M6 prefer stock.

## 2026-12-10 (Windows ISO names)

- Agents: the consultant.
- The default Windows ISO paths use the customized ISOs' new names. 256/256 on 7 and 5.1.

## 2026-12-08 (gaps filled; green and sound)

- Agents: consultant, Pshelly, Contesta
- Contesta's audit of the D21-amendment tests: M3b/M3c/M5b survived. Pshelly added `Invoke-LinuxNextStepCase` and Failed/RollbackFailed partner cases (256/256). Contesta's rerun: green and sound; M3b, M3c, M5b-M5e, M17, M18 killed; M3d (cue in other words) survives (optional fix in STATUS).

## 2026-12-08 (D21 confirmed and amended, docs pass)

- Agents: consultant, Commela, Pshelly, Contesta
- The human confirmed D21's two points, then amended the Linux closing message to name only the VMs created (Pshelly, 8 tests, 252/252).
- Commela's docs pass: help accuracy, README syntax headings, Linux lab subsection, known limitations. Contesta's rerun was in progress at handoff.

## 2026-12-08 (D21 both labs, real runs)

- Agents: consultant, Pshelly, Contesta
- D21: no switch or both switches build both labs; Contesta green and sound (244/244) after Pshelly added exit-code tests. Real runs: `-AD`, then no switch created the missing AD VMs and skipped the Linux ones.

## 2026-12-07 (both labs in one run)

- Agents: consultant, Pshelly
- On branch `all-labs` (worktree; not pushed): no switch or `-AD -Linux` creates both labs (D21); new `All` and `Both` parameter sets; per-lab closing messages; exit 1 on any failed VM. `.gitattributes` added (CRLF).
- 236/236 on 7 and 5.1, exit 0; PSSA 0. The new tests fail on the old code (26 failures). Found the old NonInteractive test hollow on 5.1 (null ExitCode).
- Contesta: green and sound. Follow-up (Pshelly, on `development`): exit-code tests for Failed, RollbackFailed and Skipped, proven by mutants; LASTEXITCODE reset per test. 244/244 on 7 and 5.1.
## 2026-12-05 (OZO Lab rework, phase 2 step 4: Contesta's audit)

- Agents: consultant, Contesta, Pshelly, Commela
- Contesta re-audited the merged suite and proved two tests hollow by breaking the code (the Buffer filter compared a value with itself; a missing HelpMessage passed). Pshelly fixed both; the runner now warns about skipped tests.
- Pshelly emptied `.EXTERNALMODULEDEPENDENCIES` with a test (D20). Contesta's final official run: green and sound, 215/215 on 7 and 5.1.
- The human chose a build test from the local `development` branches before any release, with `C:\ozo-lab` hand-filled from a local `git archive` of OZO-Lab (global OVERVIEW.md, "Build test before release").

## 2026-12-05 (OZO Lab rework, phase 2 step 4)

- Agents: consultant, Commela, Pshelly, Lawra, PaulBlart
- Commela rewrote the README for both labs, the CHANGELOG and comments; start order now "DC first, or both together" everywhere (D19, Pshelly changed the closing message). Sonic thanks restored (D18).
- Lawra: licence lines confirmed (2025-2026), SECURITY.md; PaulBlart reviewed it. Write-up links now use `ozo-lab-part-*`. 214/214 on both editions.
- The dropped checkpoints plan was marked and renamed to match the repo.

## 2026-12-05 (OZO Lab rework, phase 2 step 3a)

- Agents: consultant, Pshelly, Linny, PaulBlart
- Version 1.0.0 (D17). Linny answered: guards stay On for the AlmaLinux VM; integration services all on; Server hosts handled in the prerequisites script. PaulBlart closed L7. 214/214.

## 2026-12-05 (OZO Lab rework, phase 2 step 1)

- Agents: consultant, Pshelly
- Pshelly built `ozo-lab-create-vms.ps1` with `-AD`/`-Linux`, per-lab definitions, the switch fallback, L7 guards and `OZOLabVMResult`; the suite now runs both labs: 214/214 on 7.6.10 and 5.1; PSSA 0.
- The human confirmed D13-D14 and chose version 2.0.0 (D16). Open: Linny's checks on guards with nested KVM, DC time sync, and the Hyper-V feature on Server hosts.

## 2026-12-05 (repo created; phase 1 reviews)

- Agents: consultant, Pshelly, Linny, Dinny, Commela, Lawra, Contesta
- The human decided to merge the AD and Linux create-VMs scripts here (D10-D12). Repo created and seeded from OZO-Linux-Lab-Create-VMs; `main` and `development` published.
- Read-only phase 1 reviews; findings condensed in `~/Git/Orchestrator/claude/global-projects/ozo-lab/REWORK-PHASE1-REVIEW.md`.
- Contesta baseline: 102/102 on 7.6.10 and 5.1, exit 0. Linny corrected the brief: the Linux VMs run with Secure Boot off.
- Phase 2 waits on the human's answers to STATUS.md's open questions.

## 2026-12-05 (in OZO-Linux-Lab-Create-VMs, before the seed)

- Agents: consultant
- The consultant found `OZO Linux Lab AlmaLinux` set to `CheckpointType Production` (Debian: Standard), although 1.0.0 sets Standard. Who changed it is unknown.
- The human decided 1.0.1 turns checkpoints off, hard-coded, and leaves the existing VMs as they are (D9). The plan was approved and is in `plans/`. No code changed.
- Work happens on the existing published `development` branch, whose content matched `main` (1.0.0).

## 2026-12-04

- Agents: consultant, Pshelly, Commela, Lawra, Contesta
- Created the project: the human chose the switch, VM names and ISO defaults (D1-D3). Pshelly wrote the script and Pester suite; Commela wrote comments, help, README and CHANGELOG.
- Contesta's first audit was "green but hollow": test fakes could write to the real VHDX folder (it happened during her mutation run and was cleaned up), the canary was fail-safe only unelevated, the runner exited 0 on a broken test file, and the Live switch was shadowed. Pshelly fixed all 14 findings, giving 102 tests and 28 mutations caught.
- Lawra's review led to D5 (GPL-2.0-only, Andy Lievertz) and D6 (Sonic line removed), plus a Trademarks section and a GPL notice in `.NOTES`.
- Contesta's re-audit: "Green and sound", 102/102 on 5.1 and 7, 22/22 mutations caught. No VM was created or changed; the Live set has not been run.
- Later the same day: AlmaLinux default switched to the boot ISO (D7). The human confirmed the ISO names and D4, and chose a real run over the Live set (D8). The real run worked; both VMs verified; 1.0.0 being merged and published.
