# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Unit tests** (must be run **unelevated**; the runner refuses elevation with exit 1), from the repo root:
  - PowerShell 7: `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`
  - Windows PowerShell 5.1: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`
  - Exit 0 only when the whole run passed; otherwise max(1, failed tests + failed containers + failed blocks). **Verified** 2026-12-04 by Contesta: 102 passed on both editions, and a broken test file gives exit 1. After the merge (2026-12-05): 214/214 on both editions, exit 0 (Pshelly, rerun by the consultant; still 214/214 after the step 4 closing-message and URL changes); Describes run once per lab with `-ForEach`. After Contesta's audit fixes (Pshelly, 2026-12-05): still 214/214 on both editions, exit 0; the memory test now really checks the 5% AD buffer and that the Linux VMs get none, and the HelpMessage test fails on a missing HelpMessage (both proven by mutants). `Tests/Unit/Script.Tests.ps1:139-167` reads the help, so rerun after help edits. The runner now writes a warning naming each skipped test and its reason; skips don't change the exit code. Still 214/214 on both editions, exit 0 (Pshelly, 2026-12-05). After `.EXTERNALMODULEDEPENDENCIES` was emptied and its test added (Pshelly, 2026-12-05): 215/215 on both editions, exit 0; PSSA 0; `Test-ScriptFileInfo` passes. After both-labs mode (D21, Pshelly, 2026-12-07): 236/236 on both editions, exit 0; PSSA 0. After Contesta's D21 audit follow-up (exit-code tests for Failed, RollbackFailed and Skipped; `$global:LASTEXITCODE = -1` in BeforeEach): 244/244 on both editions, exit 0; PSSA 0. Mutants "Invalid only" and "Skipped fails" in the exit check are each caught (5 and 3 failures). After Contesta's 2026-12-08 gaps in the Linux next-step tests were filled (Pshelly, 2026-12-08): **256/256 on both editions, exit 0; PSSA 0.** The next-step tests now count every Information message like `Next, start*` or `*install*from its ISO*` (expect only the AD cue with `-All`, nothing else), and add Debian Failed and RollbackFailed cases for `-All` and `-Linux` (+4); the four `-Linux` cases moved to "Single lab unchanged", sharing the helper `Invoke-LinuxNextStepCase` in the file's `BeforeAll`. Mutants that survived the old tests and are now caught: a generic "Next, start the Linux VMs." when none was created, "Next, start '' and install it…", and Failed or RollbackFailed counted as created (2 failures each); "Status -ne Skipped" now fails 4 next-step tests. Contesta hasn't audited them yet. The parameter-set tests run a probe (the script's CmdletBinding and Param block only) in a `-NonInteractive` child process, because a missing mandatory switch would otherwise prompt.
  - Current count: **367/367 on both editions**, exit 0, PSSA 0 (Contesta, 2026-12-10, after D25; audited, green and sound).
- **Lint:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1`: 0 findings, also at `-Severity Information`. **Verified** 2026-12-04 (PSScriptAnalyzer 1.25.0).
- **Live tests** (opt-in, **never run yet**): elevated, on a disposable Hyper-V host: `$Env:OZO_LIVE_TESTS = "1"; Invoke-Pester -Container (New-PesterContainer -Path .\Tests\Live -Data @{ ISOPath = '<real iso>' }) -Tag Live`. `HyperVSwitch` can also be passed in `-Data`. They create `OZO Lab Test <8 hex>` in a temp folder, never start it, and remove only what they made (exact `-eq` name matches).
- Tooling on `ZA-XPS-8940`: Pester 6.2.0 (5.x untested), PSScriptAnalyzer 1.25.0, OZOFiles 1.2.0, OZOLogger 1.2.1 (both checked 2026-12-10), PowerShell 7.6.10 and 5.1.26100. **Verified** 2026-12-04.
- On `ZA-XPS-8940` the human's account is in **Hyper-V Administrators**, so an unmocked Hyper-V call works **without** elevation. The test safety layers below exist for that reason. **Verified** 2026-12-04 (Contesta).
- **The real lab VMs have drifted from 1.0.0's settings:** on 2026-12-05 `OZO Linux Lab AlmaLinux` had `CheckpointType` **Production** (the script sets Standard), and `OZO Linux Lab Debian` had Standard. Neither had checkpoints. Nested virtualization was on for AlmaLinux. **Verified** 2026-12-05 with `Get-VM` and `Get-VMSnapshot`. Who changed it is unknown. The human chose to leave both as they are (D9). Lab-wide notes are in `~/Git/Orchestrator/claude/labs/ozo-lab-host.md`.
- `Set-VM` accepts `-CheckpointType Disabled` together with `-AutomaticCheckpointsEnabled $false`. **Inferred**: both AD VMs were created by the real run of 2026-12-07, and that call would have failed it.

## Architecture and key facts

- `#Requires -Version 5.1`, modules **OZOFiles 1.2.0** (for `Test-OZOPath`) and **OZOLogger 1.2.1**, and `-RunAsAdministrator`. Nothing comes from the OZO module. `[CmdletBinding(SupportsShouldProcess)]`, ConfirmImpact Medium, StrictMode. **Verified**.
- Parameter sets (D21): `All` (default: no switch), `Both` (`-AD -Linux`), `AD`, `Linux`. All and Both create both labs, AD first. Exit 1 if any VM is Invalid, Failed or RollbackFailed. **Verified** by tests.
- Parameters: `-AlmaLinuxISOPath` (`OZO-Linux-Lab-AlmaLinux.iso`, network install) and `-DebianISOPath` (`OZO-Linux-Lab-Debian.iso`), both in the desktop account's Downloads and falling back to the stock names (D22, D24; set by `Main.ResolveISOPaths`, not in `Param()`), `-HyperVSwitch` (`OZO Lab NAT`, or an existing `OZO AD Lab NAT`, D11), `-VHDXDir` (`%ProgramData%\Microsoft\Windows\Virtual Hard Disks`). All are `ValidateNotNullOrEmpty`.
- VMs: `Main` class validates the environment; the `OZOLabVM` class holds one VM each. The Linux VMs (the AD VMs' settings are in the README). AlmaLinux: 4 vCPU, 12 GB static memory, 80 GB OS disk, 4×10 GB data disks, nested virtualization and MAC spoofing on. Debian: 2 vCPU, 4 GB static, 40 GB OS disk, 2×10 GB data disks. Both: Gen 2, Secure Boot off, processor compatibility off, checkpoints and automatic checkpoints off (D9), DVD first boot, all integration services (enabled by piping `Get-VMIntegrationService`, because names are localised), start Nothing, stop ShutDown, no vTPM. Disk files are `<VMName>.vhdx` and `<VMName> Data <N>.vhdx` on SCSI.
- Output: one `OZOLabVMResult` per VM (named `OZOLinuxLabVMResult` before the 2026-12-05 merge, which also added the properties Lab, DynamicMemory and SecureBoot). The property order is pinned by a test in `Tests\Unit\Script.Tests.ps1`. Status is one of Created, Skipped, Invalid, Declined, Failed or RollbackFailed.
- Rollback safety: validation refuses to run if any target VHDX already exists, and `ClaimFile` re-checks just before each disk is created. Rollback deletes only claimed files. The VM is claimed too (D23): `ClaimVM` re-lists the VMs just before New-VM, **before** `ClaimFile` (a VM that appears may bring its own OS disk), and rollback removes only the VM with the Id that New-VM returned, or, if New-VM failed, the one VM with the name. **Verified** by tests and mutants, 2026-12-10. Left over: a VM or file of that name that appears in the moment between those checks and New-VM, when New-VM then fails. The configuration commands still use `-VMName`, so they'd also reach a duplicate that appears while the VM is being configured (**Inferred**). If `Remove-VM` fails, the files are kept and the status is RollbackFailed.
- Test seam: the main block runs only when `$MyInvocation.InvocationName -ne "."`. The unit tests run a copy of the script, with the `#Requires` lines removed, under the TestDrive.
- **Test safety layers:**
  1. `Tests/Support/OZOTestDoubles.ps1` throws when elevated.
  2. The runner refuses to run elevated.
  3. `Add-OZOTestFailClosedMock` makes every `Get-Command -Module Hyper-V` command (245 on this host) and Start-VM throw unless a test mocks it specifically.
  4. The fake New-VM and New-VHD refuse paths outside the TestDrive.
  5. The canary uses a GUID switch name and a VHDX folder that doesn't exist.

  **Verified** by mutation, Contesta, 2026-12-04.

## Pitfalls and fixes

- The general pitfalls first learned here (`-WhatIf` leaking into module functions, a comment after `#>`, Pester mock parameter types, dot-sourcing inside `& { }`, loop variables shadowed by mock parameters, `throw` ignoring `-ErrorAction`, checking line endings) are in `~/Git/Orchestrator/claude/knowledge/powershell-pitfalls.md` (moved 2026-12-05). How they apply here:
  - `Test-OZOPath` is called with `-WhatIf:$false`, so its writability probe creates and deletes a file even under -WhatIf (documented). **Verified** by Pshelly.
  - A test pins `.NOTES` ending with "for details.", so keep the blank line after `#>`. **Verified**.
  - The fail-closed mocks remove the `FirstBootDevice` and `VMIntegrationService` parameter types, and Remove-VM's `VM` type (so a test's filter reads `$PesterBoundParameters.VM.Name`; the script no longer passes `-Name`). **Verified** by Pshelly.
  - The Live `-Data HyperVSwitch` option captures values before dot-sourcing. **Verified** by Contesta.
  - The `Set-VMMemory` filter's data key is `BufferPercent`. **Verified** (Contesta's mutant, 2026-12-05).
  - Failure injections use `Write-Error`, and an AST test checks for `-ErrorAction Stop` on all 19 Hyper-V and file calls. **Verified**.
- **`Invoke-CimMethod` obeys the script's `-WhatIf` and `-Confirm`**, even for a read-only method such as `GetOwnerSid`: under `-WhatIf` it returns nothing, so the desktop account would look unknown. The call passes `-WhatIf:$false -Confirm:$false`, pinned by a test. **Verified** 2026-12-10 (Pshelly).
- The tests' fake desktop is `Explorers` and `Profiles` in the fake environment; both are empty by default, so the running account's Downloads is used. `Get-CimInstance` and `Invoke-CimMethod` are always mocked; the second returns nothing under `-WhatIf` unless the call has `-WhatIf:$false`, as the real one does.
- **`Test-Path` can't be mocked in these tests:** a pass-through mock recursed until the call stack overflowed (12 to 27 s per test). The D25 tests run a copy of the script whose `Test-Path` calls go to a recorder. **Verified** 2026-12-10 (Pshelly, Pester 6.2.0 on 7).
- **Untested:** a declined `-Confirm` prompt (it needs a custom PSHost). It shares the Decline branch with -WhatIf, which is tested. Accepted by Contesta.
- **Possibly fragile:** the UNC `-VHDXDir` test calls the real `Test-Path` on `\\ozo-unit-test.invalid\...`. It could be slow on some networks. **Hypothesis**.
- `New-VM` probably adds no vTPM by default. **Inferred**; the Live test checks it.
- Line endings: `.gitattributes` (`* text=auto eol=crlf`) since 2026-12-07; every file is `i/lf w/crlf`. **Verified** with `git ls-files --eol`.
- **Windows PowerShell 5.1:** `Start-Process -PassThru` gives a null `ExitCode` unless `.Handle` is read while the process runs; `Should -Not -Be 0` then passes on `$null`. The probe reads the handle. **Verified** 2026-12-07 (Pshelly).

## Developed expertise

- Microsoft doesn't support non-Hyper-V hypervisors nested in Hyper-V: "Virtualization applications other than Hyper-V aren't supported in Hyper-V virtual machines, and are likely to fail" and "Microsoft doesn't test this scenario". Microsoft also says MAC spoofing must be on at L1 for packets to route through two virtual switches. **Verified** 2026-12-04, nested virtualization page (SOURCES).
- Trademarks: nominative use of AlmaLinux and Debian in the VM names and README is fine. Debian (SPI) and AlmaLinux ask for an ownership line and non-affiliation, now in the README Trademarks section. **Verified** by Lawra 2026-12-04 against the policies. She isn't a lawyer.

## Out-of-scope defects found

Moved on 2026-12-05 to the repos they belong to: the missing OZOFiles `#Requires` to OZO-AD-Lab-Create-VMs' KNOWLEDGE.md, the `Test-OZOPath` findings to OZOFiles' KNOWLEDGE.md, and the family licensing wording to the global `CLAUDE.md` ("Copyright notices"), which fixes each repo when it's next touched.
