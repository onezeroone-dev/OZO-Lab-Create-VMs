# Session log

## 2026-12-26, sixth session (`SECURITY.md` matched to the threat model)

Agents: the consultant, Commela.
- `SECURITY.md` gained "Attacks from accounts on the same computer"; D4 and D15 got dated notes. The consultant's mistake, undone: the Orchestrator paths in THREAT-MODEL.md were taken out and put back the same day: they are there by design (`~/Git/Orchestrator/claude/reviews/2026-12-25-paulblart-threat-model-inheritance.md`).
- Documentation only: no suite run.

## 2026-12-26, fifth session (housekeeping)

Agents: the consultant. Documentation only: finished text moved from STATUS.md to HISTORY.md, word for word. No code changed, no suite run.

## 2026-12-26, fourth session (v1.0.3 released)

Agents: the consultant, Pshelly (test fixes for F1 to F3), Contesta (official run and audit).
- `merge-release` on the human's go: PR #4 squash-merged (merge `9460bbf`), release v1.0.3 (https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.3), the tag fetched and equal to the merge commit, `development` rebuilt from `main`. Pre-merge checks: repo settings on, Gallery description under 4000 characters, README credit and copyright line current. Contesta's test findings stay for Pshelly after the release (the human's decision).
- The human published v1.0.3 to the PowerShell Gallery the same day. The consultant's nupkg check passed (Windows PowerShell 5.1, unelevated, the package downloaded from `api/v2/package`): id and version; dependencies OZO `[1.11.0]`, OZOLogger `[1.2.2]`, OZOFiles `[1.4.0]`, equal to the tag's `#Requires` line; signature Valid, the Sectigo certificate, timestamped; the script before its signature block byte-identical to `git archive` of `v1.0.3`.
- **Install test from the real Gallery: passed** (the consultant; the OZO AD Lab Windows 11 client, Windows PowerShell 5.1.26100.10248, PowerShellGet 1.0.0.1, which had only OZO 1.10.0 and OZOLogger 1.2.1). `Install-Script -Name ozo-lab-create-vms -Force` installed 1.0.3 (signature Valid) and OZO 1.11.0, OZOLogger 1.2.2 and OZOFiles 1.4.0 beside the older versions; `-WhatIf` then got past `#Requires` and exited 1 on the script's own host checks (the client has no Hyper-V). With the three pinned versions deleted the script was refused by `#Requires`, exit 1; `Install-PSResource -Name ozo-lab-create-vms -Reinstall` (PSResourceGet 1.3.1 on 5.1) exited 0 and brought the modules back, and the script ran as before. So the README's PSResourceGet sentence holds on Windows PowerShell 5.1. Not run: PowerShell 7 on this pass (step 3's local-repository test covered it).
- Pshelly closed Contesta's F1 to F3 (tests only). Contesta's official run: green and sound; 430 passed, 6 skipped on 7 and 64-bit 5.1, 50 and 0 from 32-bit, PSSA 0. Mutants, each killed on 7 and 64-bit 5.1: K2 (RQ3 skip unconditional), P5 (newer OZOLogger fake at the pinned 1.2.2: fails where it skipped before), V5 (`ElseIf` to a separate `If`, script `:412`), X1 (Pshelly's: `return` under `-WhatIf` before the exit check, script `:933`; it survived the old test). A usage limit stopped her once; resumed, same tree (her diff hash).

## 2026-12-26, third session (OZOLogger pin 1.2.2; Contesta's official run)

Agents: the consultant, Pshelly (pin move), Commela (README, CHANGELOG, comments, DECISIONS wording; the error text read and kept), Contesta (official run and audit).
- Pshelly: OZOLogger pin 1.2.1 to 1.2.2 (D31); the tests' tag list, newer fake 1.2.3, older fake 1.2.1 (a version 1.0.2 accepted, so one RQ3 title changed); the CHANGELOG row's "accepted" sentence corrected. A stale tag beside the new version failed `Script.Tests.ps1:52` on her first run, as it should.
- Commela: one PSResourceGet sentence in the README (proven on PowerShell 7 with PSResourceGet 1.2.1 only); the README now says a file given as `-VHDXDir` is refused; "Superseded in part" on D29.
- The human: the runner's exit 1 on any failure is confirmed; no "start a new PowerShell window" sentence in the README.
- Contesta: green with gaps, sound. 430 passed, 6 skipped on 7 and 64-bit 5.1; 50, 0 skipped from 32-bit; PSSA 0. Killed or failing as they should: O1 (script from before D30), V1 (file check off), V2b (require a folder), V3 (message), V4 (`$Return` not set), P1 (line 2 back to 1.2.1), P2 (`.NOTES` stale), P3a (pin table back to 1.2.1), P4 (fake logger stale), P5 (newer fake stale), P8 (RQ3 `Exact` stale), M1 (the whole 1.0.2 line), K1 (skip rule `-eq` to `-ge`, the earlier survivor), R1 to R3 (runner). P3b (stale tag) fails loudly; P1r (a failing run through the runner) exits 1; B0 (baseline) exits 0. Survived: V5 (`ElseIf` to `If`, F2), K2 (skip always, F1), P6 (older fake left at 1.2.0, equivalent).

## 2026-12-26, second session (test findings; OZOLogger 1.2.2 first)

Agents: the consultant, Pshelly (`-VHDXDir` fix, low test findings).
- Pshelly: a file given as `-VHDXDir` is refused at the host checks (D30; before, `-WhatIf` reported four VMs to create and exited 0); skip-rule tests, flattening, runner exit 1, `Runner.Tests.ps1`. 427 passed, 9 skipped on 7 and 5.1; nine 5.1 refusals ran from 32-bit 5.1. Not yet Contesta's run.
- THREAT-MODEL.md reworded after PaulBlart's check (the pin limits accidents and drift).
- The human: OZOLogger 1.2.2 (GPL-3.0-only) is released first and the pin moves to it. Pin places: script `:2`, `:92`; `Tests/Support/OZOTestDoubles.ps1:9,31`; `Requires.Tests.ps1:31,32,161,263,193,194,195` and the fakes at `:37` (1.2.2 becomes 1.2.3) and `:38` (1.2.0 becomes 1.2.1); `Script.Tests.ps1:32,37,47,50,52,231`; `CHANGELOG.md:5`; `KNOWLEDGE.md:15,19,23,30`.

## 2026-12-26 (consultant: member threat model agreed)

- Agents: the consultant; PaulBlart (drafted the file and its report earlier the same day).
- The member threat model agreed with the human, choice by choice (D28): tier Published; two accepted-risk rows with agreed reopening conditions; D25's I1, I3 and F3 moved out of the table.
- The human decided exact module versions for every OZO Lab script (not built).
- Documentation only: no code changed, no suite run. The new file is ASCII; links checked.

## 2026-12-23 (tests: no exact module version pins)

Agents: the consultant, Pshelly (fix), Contesta (audit and official run).
- `#Requires` tests pinned OZO 1.10.0 and OZOFiles 1.3.0 and went red when OZO 1.11.0 and OZOFiles 1.4.0 were released (28 failures across five callers). They now read the version from each dev manifest and the minimum from the script's `#Requires` (KNOWLEDGE.md note); the base-path check is kept. Test-only; the script is unchanged.
- Results (Contesta, unelevated, pwsh 7.6.11 and 5.1.26100): 382 passed, 2 skipped, exit 0 in both editions; PSSA 0 on the changed file. Skips: the by-design 5.1 refusal cases.
- Mutants: Pshelly on OZO-Lab-Create-VMs, all killed: #Requires minimum above dev; same-version copy ahead in PSModulePath; 1.99.0 copy ahead. Contesta: MC1 (Support-Doctor, bare `OZO` in #Requires) killed; MC2 (Installer-Customizer, dev OZO 1.12.0) survived as intended, a control; MC3 (Installer-Customizer, #Requires equal to dev) RQ1 passes, >= holds.
- Open, optional: the `#Requires` minimums are still hard-coded in a few tests by design (OZOFiles STATUS step 3).

## 2026-12-19 (Orchestrator housekeeping: change log order, copyright year, line endings)

- Agents: consultant, Lawra (read-only check of the model script's copyright and licence lines, for Orchestrator's `powershell-new-script.md`).
- `CHANGELOG.md` is newest first (versions reversed, rows within a version unchanged), the house order; documentation only.
- Copyright line `2025-2026` changed to `2026` (the human: 2025 was carried over from the script this one was based on) in the script's `.COPYRIGHT` and `.NOTES`, the README and the two Script.Tests.ps1 checks. Comments only. 382 passed, 2 skipped on 7 and 5.1, exit 0, PSSA 0. The human: no release for this alone; it ships as 1.0.3 with the next functional change.
- Line endings: `.gitattributes` (`w/mixed`) and `agents-documentation/STATUS.md` (`w/lf`) re-checked out from a clean tree; all files now `i/lf w/crlf`. A `sed -i` in Git Bash had also turned three edited files to LF this session; converted back before committing.

## 2026-12-19 (Pshelly: 1.0.2, exit 1 instead of 0 when an error escapes the Main class)

- Agents: consultant, Pshelly, Contesta (the human approved the fix and version). Contesta's mutants: M1 old line killed; M2 no LASTEXITCODE survived (then killed by Pshelly's in-process test); M3 Write-Error killed; M4 empty Catch killed; M5 Write-Error + exit 0 killed; M6 throw $_ survived, equivalent. Not committed; the consultant commits.
- Bug: `[Main]::new(...)` at script level had no `Try`/`Catch`, so a .NET or method exception escaping it (for example `ShouldProcess` under `-NonInteractive -Confirm`) or a strict-mode error ended only that statement, and the script exited 0. Fix: `Try`/`Catch`; the `Catch` sets `$global:LASTEXITCODE = 1` and calls `$PSCmdlet.ThrowTerminatingError($_)`. Version 1.0.2; CHANGELOG, README "Outputs" and the help's exit codes updated.
- New test RQ4 (`Requires.Tests.ps1`, `-File` child, 5.1 and 7; Get-VM stub option returning no VMs, `-Confirm`): fails on 1.0.1 (exit 0, both editions), passes with the fix.
- 381 passed, 2 skipped (RQ3 on 5.1: OZO 1.10.0 and OZOFiles 1.3.0 are installed in Program Files), exit 0, on 7.6.11 and 5.1.26100; PSSA 0.
- Contesta's 1.0.2 audit (green with gaps, release OK); three test fixes the human approved (Pshelly): new in-process test in `Create.Tests.ps1` ("Both labs in one run": `New-OZOLogger` mocked to throw, so an exception escapes the `Main` constructor; asserts the rethrow and `$LASTEXITCODE` 1), proven by removing `$global:LASTEXITCODE = 1` (fails: "Expected 1, but got -1"), script restored, SHA256 unchanged; RQ4 also matches `Exception calling "ShouldProcess"`; `Requires.Tests.ps1` labels now say "1.0.1 and 1.0.2". 382 passed, 2 skipped, exit 0, on both editions; PSSA 0.
- Released v1.0.2 (consultant, merge-release): PR #3, merge `35bc783`, https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.2; `development` rebuilt from `main`. The human published to the Gallery; verified the same day (tool `-VerifyOnly` Verified, exit 0; nupkg: id, version, OZO 1.10.0 / OZOFiles 1.3.0 / OZOLogger 1.2.1 equal `#Requires`, signature Valid `19427FB7…` timestamped, script equal to `git -c core.autocrlf=false archive v1.0.2`).
- RQ3 on 5.1 skips on `ZA-XPS-8940`; Contesta's options to run it unskipped: (a) remove OZO from the AD lab client, install Pester 5.5+, clone the three repos, run the 5.1 suite unelevated; (b) Windows Sandbox, same setup; (c) temporarily move the host's all-users OZO and OZOFiles out of Program Files (elevated, the human's call).

## 2026-12-19 (README credit: Claude only)

Agents: the consultant, Commela (README edit), Lawra (wording review).
- Acknowledgements in the root README now credits Claude (Anthropic) and Claude Code only,
  not individual agents (the human's decision; wording rules in Orchestrator
  `claude/agents/commela.md`). Contributors below stays the internal record.
- Documentation only; no tests run. Before a release, check the credit's versions
  ("Version N was" versus "and later") still match.

## 2026-12-18 (release v1.0.1, consolidation Phase 4)

- Agents: consultant (merge-release; the human approved the draft).
- Squash-merged `development` into `main` (PR #2, merge `3e7c736`); release v1.0.1: https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.1. `development` rebuilt from `main`.
- Next: the human publishes with OZO-Publish-PowerShell 2.0.2; the consultant verifies.

Newest first. Use 3–6 lines per session.

## 2026-12-17 (Contesta: pre-publication re-run at `9dcfa28`; green)

- Agents: Contesta. Code and tests not edited.
- Official run, unelevated, the documented commands from the repo root: **381 passed on Windows PowerShell 5.1.26100.10248 and PowerShell 7.6.11** (Pester 6.2.0, Windows 11 10.0.26300), exit 0, none skipped. Covers `9dcfa28`, made after the audit.
- Refusal: with only OZO 1.9.1 and OZOFiles 1.2.0 installed, all 8 `Requires.Tests.ps1` tests ran (none skipped) and passed, the child-process refusals included.

## 2026-12-16 (Pshelly: RQ3 probe hardened, from Contesta's Prerequisites audit)

- Agents: Pshelly. Tests only; script unchanged.
- `Get-QualifyingCopy` (`Requires.Tests.ps1`) skipped RQ3 on any non-blank probe line, so a probe error skipped instead of failing. The probe now prints a marker before each folder, only marked lines count, and a nonzero probe exit fails the test. RQ3 still skips, by design, when a qualifying OZO or OZOFiles is installed where the child looks (such as from the Gallery), since the refusal can't be shown then.

## 2026-12-16 (Pshelly: comment placement)

- Comment only, no version bump: the Downloads lookup's "any other failure" comment moved from after the `If`/`ElseIf` into the `Catch` block's opening comment. Script parses; no test depends on it.

## 2026-12-16 (Contesta: official audit of 1.0.1, green and sound)

- Agents: Contesta. Scope: 4eae774, 162af6d, 8e461d3; focus on `Requires.Tests.ps1`, the five refusal tests in `Create.Tests.ps1` (:1411-1470) and the CIM fakes moved to `-ModuleName OZO`. Code and tests not edited.
- Official run, unelevated, with the sibling OZO and OZOFiles `development` repos: **381/381 on 7.6.11 and 5.1.26100** (Pester 6.2.0), exit 0, none skipped (380 plus 8e461d3's test).
- Mutants (scratch copy, on 7; RQ children ran 5.1 and 7), **14 of 14 killed**: K1 no `-split ","` on the error ID (also killed by the real-junction test, so PaulBlart's Low is **closed by 8e461d3**), K2 module refusal not kept, K3 Unchecked worded as a link, K4 any error refuses, K5 TargetObject dropped, K6 no `-ErrorAction Stop` on `Get-OZOUserDownloadsPath`, K7 `#Requires` OZO 1.9.0, K8 OZO dropped from `#Requires`, K9 OZOFiles 1.2.0, K10 never a link, K11 never marked, K12 no desktop SIDs, K13 SID for the name, T1 CIM mock without `-ModuleName OZO` (49 failures: the moved fakes are reached and still prove the behaviour).
- Hollow (minor, Pshelly): `Tests/Unit/Requires.Tests.ps1:140` `Should -Match ([Regex]::Escape($Name))` always matches "OZO" in `ozo-lab-create-vms.ps1` (case-insensitive); exit 1 and no LOG/STUB lines carry the test. Match `ScriptRequiresMissingModules|cannot be found with ModuleVersion` and the module name case-sensitively (5.1: `missing: OZO.`; 7: `module 'OZO'`).
- Note (Pshelly): the RQ child's Hyper-V stubs are `global:` functions (pitfall); fail-safe, since `OZO Child Switch` doesn't exist, but RQ1 can't tell a stub from the real `Get-VM` on this host. Optional: have `Get-VMSwitch`'s stub print a marker and assert it.

## 2026-12-16 (PaulBlart: security review of 1.0.1)

- Agents: PaulBlart. Scope: `git diff 16de1a1 4eae774`, focus on whose Downloads folder an elevated run trusts (`FindDownloads`, `GetLinkProblem`, D27). Read only.
- No critical, high or medium findings. Every path fails closed: a refusal (`OZODownloadsPathIsLink` / `OZODownloadsPathUnchecked`) is kept even if the second check passes; any other failure falls back to the running account's own Downloads, never the other account's. Verified on 5.1 and 7 that `-ErrorAction Stop` from a class method yields `<ID>,<function>` with `TargetObject` intact, which the `-split ","` handles.
- D25 race not worsened; slightly better, since 1.0.0's `Test-Path` (which follows a link) after the check is gone.
- Low: unit tests mock the refusal with a bare ID; add one test where the double emits it via `Write-Error -ErrorId` from an advanced function, so the real `<ID>,<function>` form is covered (Pshelly). Informational: unreadable `Zone.Identifier` gives no warning (unchanged from 1.0.0).

## 2026-12-16 (1.0.1: function consolidation)

- Agents: the consultant, Pshelly.
- The script uses the OZO 1.10.0 and OZOFiles 1.3.0 functions instead of its own copies (D27); version 1.0.1, README prerequisites and CHANGELOG updated.
- Tests load the development modules from the sibling repos; CIM fakes moved to `-ModuleName OZO`; new tests for the refusal mapping and a `-File` child test of `#Requires` and exit codes on 5.1 and 7 (`Requires.Tests.ps1`). 380/380 on both editions, PSSA 0; mutants (1.0.0 script, refusal fallback removed, wrong error ID) all caught.

## 2026-12-13 (merge-release 1.0.0)

- Agents: the consultant.
- Squash-merged PR #1 (b16c388); released v1.0.0 (immutable): https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/releases/tag/v1.0.0. `development` rebuilt from `main`. Next: the human signs and publishes (OZO-Publish-PowerShell).

## 2026-12-10 (D25 audited, reviewed and documented)

- Agents: the consultant, Contesta, PaulBlart, Commela.
- Contesta's audit of D25: green and sound, nothing to close. 367/367 on 7.6.10 and 5.1, PSSA 0.
- Mutants killed: CD1 existence checked before the link check, CD7 `-Path` for `-LiteralPath` in the mark check, CD8 any stream counts as the mark, CD9 mark warning not exclusive with the stock warning, CD10 refusal always names the customized ISO, CD12 another account's Downloads never noticed, CD14 a missing folder not "no link", CD16 mark logged as Information, CD17 one linked ISO spoils the others.
- Survived, none worth a test: CD2 stock names checked only without a customized ISO, CD3 Downloads not found treated as another account's, CD4 unreadable Downloads not refused at folder level, CD5 client's `ISOIsDefault` wired to the server's, CD6 AlmaLinux's always true, CD11 equivalent, CD15 a given path that is a link.
- PaulBlart: D25 is good as it is; A1 and A2 (Info and Low) accepted. `Test-Path` doesn't follow a link at the end of a path (Inferred for a symbolic link to a file); the risk is looking inside a linked folder or opening a linked file.
- Commela: README, help, script comments, and SECURITY.md (AD VMs' firewall and Remote Desktop; "isolated" corrected, because NAT reaches the LAN). 367/367 on 7 and 5.1.

## 2026-12-10 (D25: links refused, downloaded ISOs warned about; D26: risks accepted)

- Agents: the consultant, Pshelly.
- D25 built, D26 recorded. 343 to 367 tests, 367/367 on 7 and 5.1, exit 0; PSSA 0 (Information too). 17 of the new tests fail on the old script; the rest pin what mustn't change.
- 16 mutants (PL = Pshelly), on 7, all killed: PL1 other account never noticed, PL2 always, PL3 Downloads opened before its check, PL4 its check ignored, PL5 only the first ISO name checked, PL6 last link named, PL7 unreadable attributes allowed, PL8 missing file refused, PL9/PL10 download warning for a given path or a VM not created, PL11/PL12 always or never marked, PL13 one ISO left out, PL14 two-account advice, PL15 wrong attribute, PL16 "Looking for" logged for a link.
- The tests use junctions: a symbolic link to a file needs a privilege.

## 2026-12-10 (handoff)

- Agents: the consultant, Pshelly, PaulBlart, Contesta, Commela.
- The human's answers built, audited and documented (entries below). PaulBlart also checked SECURITY.md. New questions are in the global STATUS.md.

## 2026-12-10 (Commela's documentation pass on D24)

- Agents: the consultant, Commela.
- README: new section "Where the script looks for the ISOs"; the `Set-VMDvdDrive` example no longer uses the running account's profile; nested KVM is now described as working on the lab host with `tsc-deadline` off (`claude/labs/ozo-linux-lab.md`), not as untested. SECURITY.md: the Linux ISOs erase the first disk too.
- Script: comments and help only. Every name and path in the public docs and help checked against the code and the sibling repos; all public links resolve (Sonic's refuses scripted requests with 403).
- Suite run because it tests the help: 343/343 on 7 and 5.1, exit 0; PSSA 0.

## 2026-12-10 (Contesta: the filled gaps, green and sound)

- Agents: the consultant, Contesta.
- Official run: 343/343 on 7.6.10 and 5.1 (Pester 6.2.0), exit 0, none skipped, PSSA 0 (Information too).
- 23 mutants, on 7, all killed: C16-C22, C25, C30, C48, C50, C53, and C18b, C18d ReturnValue ignored, C25b, C48b, C48e no `-ErrorAction Stop` (source check only), C50b rollback uses the name only when the Id is gone, W01 no `-WhatIf:$false`, W02 no `-Confirm:$false` (source check only), Z02 no SessionId in the process filter, Z03 `GetOwner` for `GetOwnerSid`, Z04 an account counted twice. Invalid, not counted: W03, Z01.
- The changed fakes hollow no older test: every `BeforeEach` that runs the script resets `Explorers`, and the CIM fakes throw on an unknown query or method.

## 2026-12-10 (D24's test gaps filled)

- Agents: the consultant, Pshelly.
- Tests only: 323 to 343 on 7 and 5.1, PSSA 0. C16-C22, C25, C30, C48, C50 and C53 now die in a temp copy, and so does removing `-WhatIf:$false` from `Invoke-CimMethod` (by behaviour as well as the source check). Also killed: C18b stop at the unreadable owner, C25b the customized ISO may be a folder, C48b a throwing owner lookup keeps the owners found so far, C48c it isn't caught.

## 2026-12-10 (Contesta's audit of D24: green and sound, 11 gaps)

- Agents: the consultant, Contesta.
- 323/323 on 7.6.10 and 5.1 (Pester 6.2.0), exit 0, PSSA 0. No more `BeforeEach` traps (checked by AST). D23's safety holds: C33-C41 all die.
- 38 mutants, 27 killed. **Survived:** C16 explorer.exe path compared case-sensitively (the real one is `Explorer.EXE`), C17 a foreign explorer.exe makes the account unknown, C18 an unreadable owner skipped, C19 profile query failure not caught, C20 Downloads may be a file, C21 account name never translated, C22 two-account advice dropped, C25 stock ISO may be a folder, C30 "in part" with nothing removed, C50 rollback falls back from Id to name, C53 explorer.exe with no path trusted.
- Killed: C23 process query not caught, C24b no lookup under `-WhatIf`, C26 SID check unanchored, C27 two accounts ignored if the ISO exists, C28/C29 first account only, C31/C32 rollback tallies, C33 delete every VHDX path, C34 ignore OwnsVM, C35 remove by name, C36 no ClaimVM, C37b ClaimFile never refuses, C38 files deleted after Remove-VM fails, C39 both same-named VMs removed, C40 wildcard name, C41 own before claiming, C42-C44 caution missing or misplaced, C45 fallbacks in the wrong folder, C46 false "Rolled back", C49 wrong profile filter, C51 Invalid not logged as an error, C52 any explorer.exe trusted; by source checks only, C48 GetOwnerSid failure and C54 no `-WhatIf:$false` on Test-OZOPath. Invalid, not counted: C24, C37, C47.

## 2026-12-10 (D24: Downloads, stock names, erase warning, rollback message)

- Agents: the consultant, Pshelly.
- D24 built; 323/323 on 7 and 5.1, PSSA 0. Against the old script, 55 of the tests fail. Pshelly's 24 mutants all die (P = Pshelly): P1 no caution with one VM, P2-P5 rollback tallies, P6 two accounts, P7-P9 whose explorer.exe, its return value, SID format, P10 duplicate owners, P11/P12 Downloads exists, `-Path`, P13/P14 given paths, P15 problem ignored, P16/P17 fallback order, P18 same account, P19 a path not collected, P20 no files left, P21 no `-WhatIf:$false`, P22 no log, P23 wrong lab's keys, P24 folder not used. P8 and P9 survived at first, because a `BeforeEach` loop variable `$File` overwrote a `-ForEach` key, so three cases tested nothing.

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
