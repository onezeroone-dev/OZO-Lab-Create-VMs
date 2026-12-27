# Tests of the script's #Requires module prerequisites and exit codes, in a -File child of each edition, with OZO, OZOLogger and OZOFiles taken from their release tags and, where the log lines are checked, a fake OZOLogger (1.0.1 to 1.0.3)
BeforeAll {
    # Load the test doubles, which import the pinned OZO, OZOLogger and OZOFiles modules from their release tags and refuse an elevated session
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    $script:ScriptPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\ozo-lab-create-vms.ps1")).ProviderPath
    $script:Lines = [System.IO.File]::ReadAllLines($script:ScriptPath)
    $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:ScriptPath, [ref]$null, [ref]$null)
    $script:Root = Join-Path -Path $TestDrive -ChildPath "Child"
    $null = New-Item -ItemType Directory -Path $script:Root -Force
    # Write each pinned module, from its release tag, to a module folder of its own, so a test can leave one out; ExactBase is the folder a child must load the module from
    $script:ExactFolder = @{}
    $script:ExactBase = @{}
    ForEach ($ModuleName in $script:OZOPinnedModule.Keys) {
        $script:ExactFolder[$ModuleName] = Join-Path -Path $script:Root -ChildPath ("Exact" + $ModuleName)
        $script:ExactBase[$ModuleName] = Export-OZOTestTaggedModule -Name $ModuleName -Destination $script:ExactFolder[$ModuleName]
    }

    # Write a fake module under Root\<Folder>\<Name>\<Version>; nothing runs while a fake loads (powershell-pitfalls.md: exit code 0 under #Requires)
    Function New-FakeModule {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Test helper; it writes files under the Pester TestDrive only.')]
        [CmdletBinding()]
        Param ([String]$Folder, [String]$Name, [String]$Version, [String]$Guid, [String]$Body)
        $Base = Join-Path -Path $script:Root -ChildPath ($Folder + "\" + $Name + "\" + $Version)
        $null = New-Item -ItemType Directory -Path $Base -Force
        [System.IO.File]::WriteAllText((Join-Path -Path $Base -ChildPath ($Name + ".psm1")), $Body, [System.Text.Encoding]::ASCII)
        [System.IO.File]::WriteAllText((Join-Path -Path $Base -ChildPath ($Name + ".psd1")), ("@{ RootModule = '" + $Name + ".psm1'; ModuleVersion = '" + $Version + "'; GUID = '" + $Guid + "'; FunctionsToExport = '*' }"), [System.Text.Encoding]::ASCII)
        return (Join-Path -Path $script:Root -ChildPath $Folder)
    }
    # The fake OZOLogger's New-OZOLogger prints each message as "LOG <level>: <message>", so the tests can read the script's log; it has the pinned version, so #Requires accepts it in place of the real one
    $LoggerBody = 'Function New-OZOLogger { $Logger = [PSCustomObject]@{}; $Logger | Add-Member -MemberType ScriptMethod -Name Write -Value { Param ([String]$Message, [String]$Level) [Console]::WriteLine("LOG " + $Level + ": " + $Message) }; $Logger }'
    $script:LoggerFolder = New-FakeModule -Folder "Logger" -Name "OZOLogger" -Version "1.2.2" -Guid "bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3" -Body $LoggerBody
    $script:LoggerBase = Join-Path -Path $script:LoggerFolder -ChildPath "OZOLogger\1.2.2"
    # Create fakes just above and just below each pinned version, with the modules' real GUIDs; the 1.0.2 script accepted all of them (the older ones were its minimums), so RQ3 and RQ5 fail on it
    $script:OtherFolder = @{
        "OZO Newer"       = New-FakeModule -Folder "NewerOZO" -Name "OZO" -Version "1.11.1" -Guid "c3ef00b7-bd75-482f-bbe1-9291799943b9" -Body 'Function Get-OZOFakeNewer { "newer" }'
        "OZO Older"       = New-FakeModule -Folder "OlderOZO" -Name "OZO" -Version "1.10.0" -Guid "c3ef00b7-bd75-482f-bbe1-9291799943b9" -Body 'Function Get-OZOFakeOlder { "older" }'
        "OZOLogger Newer" = New-FakeModule -Folder "NewerOZOLogger" -Name "OZOLogger" -Version "1.2.3" -Guid "bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3" -Body $LoggerBody
        "OZOLogger Older" = New-FakeModule -Folder "OlderOZOLogger" -Name "OZOLogger" -Version "1.2.1" -Guid "bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3" -Body $LoggerBody
        "OZOFiles Newer"  = New-FakeModule -Folder "NewerOZOFiles" -Name "OZOFiles" -Version "1.4.1" -Guid "dbf0be63-db6e-44cd-bed5-57460b52b64f" -Body 'Function Test-OZOPath { $true }'
        "OZOFiles Older"  = New-FakeModule -Folder "OlderOZOFiles" -Name "OZOFiles" -Version "1.3.0" -Guid "dbf0be63-db6e-44cd-bed5-57460b52b64f" -Body 'Function Test-OZOPath { $true }'
    }
    # Create a module that nothing real has, at one version and just above and below it, each in a folder of its own, for the tests of the skip rule
    $script:SkipProbeFolder = @{
        "Exact" = New-FakeModule -Folder "SkipProbeExact" -Name "OZO.Test.SkipProbe" -Version "1.0.0" -Guid "0f0e0d0c-0b0a-4009-8807-060504030201" -Body 'Function Get-OZOTestSkipProbe { "exact" }'
        "Newer" = New-FakeModule -Folder "SkipProbeNewer" -Name "OZO.Test.SkipProbe" -Version "1.0.1" -Guid "0f0e0d0c-0b0a-4009-8807-060504030201" -Body 'Function Get-OZOTestSkipProbe { "newer" }'
        "Older" = New-FakeModule -Folder "SkipProbeOlder" -Name "OZO.Test.SkipProbe" -Version "0.9.9" -Guid "0f0e0d0c-0b0a-4009-8807-060504030201" -Body 'Function Get-OZOTestSkipProbe { "older" }'
    }
    $script:SystemModules = Join-Path -Path ([Environment]::SystemDirectory) -ChildPath "WindowsPowerShell\v1.0\Modules"

    # Write the child copy: the script without its elevation line, so it runs unelevated, with stubs for every Hyper-V and Dism command it calls, defined after Set-StrictMode
    $script:Lines[2] | Should -BeExactly "#Requires -RunAsAdministrator"
    $script:Lines[1] | Should -Match '^#Requires -Modules '
    $HyperVNames = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ -match '^[A-Za-z]+-(VM|VHD)' -or $_ -eq "Get-WindowsOptionalFeature" } | Sort-Object -Unique)
    $HyperVNames | Should -Contain "New-VM"
    $Stub = [System.Collections.Generic.List[String]]::new()
    $Stub.Add('# --- TEST STUBS: every Hyper-V and Dism command the script calls throws unless overridden below ---')
    ForEach ($Name in $HyperVNames) { $Stub.Add('Function global:' + $Name + ' { [CmdletBinding()] Param ([Parameter(ValueFromRemainingArguments = $true)] $Rest) throw "STUB: unexpected ' + $Name + '" }') }
    $Stub.Add('Function global:Get-WindowsOptionalFeature { [CmdletBinding()] Param ([Switch]$Online, [String]$FeatureName) [PSCustomObject]@{ FeatureName = $FeatureName; State = $env:OZO_CVM_FEATURE } }')
    $Stub.Add('Function global:Get-VMSwitch { [CmdletBinding()] Param () [Console]::WriteLine("STUB CALLED Get-VMSwitch"); [PSCustomObject]@{ Name = "OZO Child Switch" } }')
    $Stub.Add('Function global:Get-VM { [CmdletBinding()] Param () [Console]::WriteLine("STUB CALLED Get-VM"); If ($env:OZO_CVM_VMS -eq "None") { return }; ForEach ($N in @("OZO AD Lab Windows AD Domain Controller", "OZO AD Lab Windows Client", "OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian")) { [PSCustomObject]@{ Name = $N; Id = [Guid]::NewGuid() } } }')
    # The real OZOLogger (RQ6) writes each message to the Windows Event Log with New-WinEvent; this stub takes its place, so no test writes an event, and prints the message instead
    $Stub.Add('Function global:New-WinEvent { [CmdletBinding()] Param ([String]$ProviderName, [Int32]$Id, [Object[]]$Payload) [Console]::WriteLine("STUB EVENT " + $Id + ": " + [String]$Payload[-1]) }')
    $Stub.Add('ForEach ($StubModule in @(Get-Module -Name OZO, OZOFiles, OZOLogger)) { [Console]::WriteLine("STUB MODULE " + $StubModule.Name + " " + $StubModule.Version + " " + $StubModule.ModuleBase) }')
    $Stub.Add('# --- END TEST STUBS ---')
    $Copy = [System.Collections.Generic.List[String]]::new()
    For ($Index = 0; $Index -lt $script:Lines.Count; $Index++) {
        If ($Index -eq 2) { continue }
        $Copy.Add($script:Lines[$Index])
        If ($script:Lines[$Index] -ceq "Set-StrictMode -Version Latest") { $Copy.AddRange($Stub) }
    }
    $Copy | Should -Contain "# --- END TEST STUBS ---"
    $script:Child = Join-Path -Path $script:Root -ChildPath "ozo-lab-create-vms.ps1"
    [System.IO.File]::WriteAllText($script:Child, (($Copy -join "`r`n") + "`r`n"), [System.Text.Encoding]::ASCII)

    # The child's ISOs and VHDX folder, all on the TestDrive; every path is given, so the child never looks for a Downloads folder
    $script:Arguments = @("-HyperVSwitch", "OZO Child Switch", "-VHDXDir", (Join-Path -Path $script:Root -ChildPath "VHDX"))
    $null = New-Item -ItemType Directory -Path $script:Arguments[3] -Force
    ForEach ($Key in @("Client", "Server", "AlmaLinux", "Debian")) {
        $ISO = Join-Path -Path $script:Root -ChildPath ($Key + ".iso")
        [System.IO.File]::WriteAllText($ISO, "iso")
        $script:Arguments += @(("-" + $Key + "ISOPath"), $ISO)
    }
    # The same arguments with -VHDXDir naming an ordinary file, or a path where nothing is
    $script:NotAFolder = Join-Path -Path $script:Root -ChildPath "OZO.Test.NotAFolder.txt"
    [System.IO.File]::WriteAllText($script:NotAFolder, "keep me")
    $script:NoSuchFolder = Join-Path -Path $script:Root -ChildPath "OZO.Test.NoSuchFolder"

    # The hosts to run the child in: Windows PowerShell 5.1 always, and PowerShell 7 when it is installed
    $script:PowerShell51 = Join-Path -Path ([Environment]::SystemDirectory) -ChildPath "WindowsPowerShell\v1.0\powershell.exe"
    $script:PowerShell7 = @(Get-Command -Name pwsh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object { $_.Source })

    # Run a PowerShell child with the given module folders, Hyper-V feature state, existing VMs ("All" four, or "None"), extra arguments and, if they must differ, the script's own arguments; return its output lines and exit code
    Function Invoke-Child {
        Param ([String]$Exe, [String[]]$ModuleFolders, [String]$Feature = "Enabled", [String[]]$Command = @(), [String]$VMs = "All", [String[]]$Extra = @(), [String[]]$Arguments = $script:Arguments)
        $Variables = @{ PSModulePath = (($ModuleFolders + @($script:SystemModules)) -join ";"); OZO_CVM_FEATURE = $Feature; OZO_CVM_VMS = $VMs }
        $Saved = @{}
        ForEach ($Key in $Variables.Keys) { $Saved[$Key] = [Environment]::GetEnvironmentVariable($Key, "Process") }
        $global:LASTEXITCODE = -999
        Try {
            ForEach ($Key in $Variables.Keys) { [Environment]::SetEnvironmentVariable($Key, $Variables[$Key], "Process") }
            # Standard error is merged so a failure shows in the output; a 5.1 child's stderr can become an ErrorRecord, so keep the preference at Continue
            $ErrorActionPreference = "Continue"
            If ($Command.Count -gt 0) {
                $Lines = @(& $Exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command $Command 2>&1 | ForEach-Object { [String]$_ })
            } Else {
                $Lines = @(& $Exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $script:Child @Arguments @Extra 2>&1 | ForEach-Object { [String]$_ })
            }
            $Code = $LASTEXITCODE
        } Finally {
            ForEach ($Key in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Key, $Saved[$Key], "Process") }
        }
        return [PSCustomObject]@{ Out = ($Lines -join "`n"); Lines = $Lines; Code = $Code }
    }
    # Return the folders, among those the child really searches, that hold the module at exactly the given version, which would let the child pass #Requires where a test means it to be refused (powershell-pitfalls.md: ask the child for its PSModulePath)
    Function Get-ExactCopy {
        Param ([String]$Exe, [String[]]$ModuleFolders, [String]$Name, [String]$Version)
        # Ask the child; each copy's folder follows a marker, so a warning or other output can't pass for a copy, and a failure stops the probe with a nonzero exit code
        $Probe = Invoke-Child -Exe $Exe -ModuleFolders $ModuleFolders -Command @(("`$ErrorActionPreference = 'Stop'; Get-Module -ListAvailable -Name " + $Name + " | Where-Object { `$_.Version -eq [Version]'" + $Version + "' } | ForEach-Object { 'EXACT-COPY ' + `$_.ModuleBase }"))
        # Determine if the probe failed; a failed probe must fail the test, never skip it
        If ($Probe.Code -ne 0) {
            # Probe failed; throw with its output
            throw ("The module probe in the child exited with " + $Probe.Code + ": " + $Probe.Out)
        }
        # Return the folders from the marked lines only
        return @($Probe.Lines | Where-Object { $_ -clike "EXACT-COPY *" } | ForEach-Object { $_.Substring(11).Trim() })
    }
    # Return why a refusal test must be skipped, or an empty string when it can run. It is skipped only when the child would find exactly the pinned version somewhere the test doesn't control (an all-users install, which a 5.1 child always searches); any other installed version can't satisfy #Requires, so the test runs
    Function Get-SkipReason {
        Param ([String]$Exe, [String[]]$ModuleFolders, [String]$Name, [String]$Version)
        $Installed = @(Get-ExactCopy -Exe $Exe -ModuleFolders $ModuleFolders -Name $Name -Version $Version)
        # Determine if the child finds the exact version
        If ($Installed.Count -gt 0) {
            # Exact version is there; return the reason, naming each folder
            return ($Name + " " + $Version + " is installed where the child finds it: " + ($Installed -join "; "))
        }
        # Exact version is nowhere the child searches; return an empty string
        return ""
    }
    # Return the "STUB MODULE" lines of a run, one per module the child had loaded when the script's body started
    Function Get-LoadedModuleLine {
        Param ([PSCustomObject]$Run)
        return @($Run.Lines | Where-Object { $_ -clike "STUB MODULE *" } | ForEach-Object { $_.Trim() } | Sort-Object)
    }
}

AfterAll {
    Remove-OZOTestState
}

Describe "Module prerequisites and exit codes under #Requires, in a -File child (1.0.1 to 1.0.3)" -ForEach @(
    @{ HostName = "Windows PowerShell 5.1"; Key = "51" }
    @{ HostName = "PowerShell 7"; Key = "7" }
) {
    BeforeAll {
        $script:Exe = $(If ($Key -eq "51") { $script:PowerShell51 } Else { [String]($script:PowerShell7 | Select-Object -First 1) })
        # The fake OZOLogger with the pinned OZO and OZOFiles from their tags; and the lines a child prints when it loaded exactly those three
        $script:GoodFolders = @($script:LoggerFolder, $script:ExactFolder["OZO"], $script:ExactFolder["OZOFiles"])
        $script:GoodModuleLines = @(
            ("STUB MODULE OZO 1.11.0 " + $script:ExactBase["OZO"]),
            ("STUB MODULE OZOFiles 1.4.0 " + $script:ExactBase["OZOFiles"]),
            ("STUB MODULE OZOLogger 1.2.2 " + $script:LoggerBase)
        )
    }
    BeforeEach {
        If ([String]::IsNullOrEmpty($script:Exe) -eq $true) { Set-ItResult -Skipped -Because "PowerShell 7 isn't installed" }
    }
    It "RQ1 <HostName>: loads exactly OZO 1.11.0 and OZOFiles 1.4.0 from their release tags through #Requires, one copy of each module, and exits 0 when every VM is skipped" {
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders
        # Exactly three modules, each once, each from the folder the test gave: never an installed copy, and never a second OZOLogger
        Get-LoadedModuleLine -Run $Run | Should -Be $script:GoodModuleLines
        $Run.Out | Should -Match "(?m)^LOG Information: OZO Linux Lab Debian: Skipped\. VM already exists; skipping\.\s*$"
        $Run.Out | Should -Match "(?m)^LOG Information: Process complete\.\s*$"
        # The stubs ran, not real Hyper-V commands standing in for them
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VMSwitch\s*$"
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VM\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 0
    }
    It "RQ2 <HostName>: still exits 1 when a VM is Invalid, with the pinned OZO and OZOFiles loaded by #Requires" {
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders -Feature "Disabled"
        Get-LoadedModuleLine -Run $Run | Should -Be $script:GoodModuleLines
        $Run.Out | Should -Match "(?m)^LOG Error: The Hyper-V feature is not enabled\."
        $Run.Out | Should -Match "(?m)^LOG Error: OZO AD Lab Windows Client: Invalid\. "
        # The switch stub ran, not the real Get-VMSwitch
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VMSwitch\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 1
    }
    It "RQ3 <HostName>: refuses to run, exiting 1, when <Name> <Exact> is missing and <Present>, where 1.0.2 <Before>" -ForEach @(
        @{ Name = "OZO"; Exact = "1.11.0"; Other = "Newer"; Present = "only the newer 1.11.1 is there"; Before = "ran with the newer one" }
        @{ Name = "OZO"; Exact = "1.11.0"; Other = "Older"; Present = "only the older 1.10.0 is there"; Before = "ran with the older one" }
        @{ Name = "OZO"; Exact = "1.11.0"; Other = "None"; Present = "no version is there"; Before = "refused too" }
        @{ Name = "OZOLogger"; Exact = "1.2.2"; Other = "Newer"; Present = "only the newer 1.2.3 is there"; Before = "ran with the newer one" }
        @{ Name = "OZOLogger"; Exact = "1.2.2"; Other = "Older"; Present = "only the older 1.2.1 is there"; Before = "ran with the older one" }
        @{ Name = "OZOLogger"; Exact = "1.2.2"; Other = "None"; Present = "no version is there"; Before = "refused too" }
        @{ Name = "OZOFiles"; Exact = "1.4.0"; Other = "Newer"; Present = "only the newer 1.4.1 is there"; Before = "ran with the newer one" }
        @{ Name = "OZOFiles"; Exact = "1.4.0"; Other = "Older"; Present = "only the older 1.3.0 is there"; Before = "ran with the older one" }
        @{ Name = "OZOFiles"; Exact = "1.4.0"; Other = "None"; Present = "no version is there"; Before = "refused too" }
    ) {
        # The other two modules are there at their exact versions (the fake OZOLogger for the log); the module under test is there only at the other version, or not at all
        $Folders = @(ForEach ($ModuleName in @("OZO", "OZOLogger", "OZOFiles")) {
            If ($ModuleName -ne $Name) {
                If ($ModuleName -eq "OZOLogger") { $script:LoggerFolder } Else { $script:ExactFolder[$ModuleName] }
            } ElseIf ($Other -ne "None") {
                $script:OtherFolder[($Name + " " + $Other)]
            }
        })
        $Folders.Count | Should -Be $(If ($Other -eq "None") { 2 } Else { 3 })
        # Skip only when Get-SkipReason gives a reason (the SK tests below check that rule)
        $Reason = Get-SkipReason -Exe $script:Exe -ModuleFolders $Folders -Name $Name -Version $Exact
        # Determine if the case must be skipped
        If ($Reason -ne "") {
            # Prove the skip before taking it, so a case that could run fails and never skips: the reason is the rule's own, and it names no folder under the tests' own root, where only the other versions are
            $Reason | Should -BeLike ($Name + " " + $Exact + " is installed where the child finds it: ?*")
            $Reason | Should -Not -Match ([Regex]::Escape($script:Root))
            Set-ItResult -Skipped -Because $Reason
            return
        }
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $Folders
        # Nothing of the script ran: no module line, no log line, no stub
        $Run.Out | Should -Not -Match "(?m)^(LOG|STUB) "
        # The child's error text is wrapped at the console's width, between words, so a phrase can be split over two lines; match it with every run of white space made one space (powershell-pitfalls.md, the RequiredVersion entry)
        $Flat = $Run.Out -replace '\s+', ' '
        # The refusal is #Requires' own, naming the module case-sensitively, because a case-insensitive "OZO" also matches the file name in any error's position line
        $Flat | Should -Match "ScriptRequiresMissingModules|cannot be found with RequiredVersion"
        If ($Key -eq "51") {
            # Windows PowerShell 5.1 lists the missing module and names no version, even when another version is installed
            $Flat | Should -CMatch ("are missing: " + [Regex]::Escape($Name) + "\.")
            $Flat | Should -Not -Match "RequiredVersion"
            $Flat | Should -Not -Match ("\b" + [Regex]::Escape($Exact) + "\b")
        } Else {
            # PowerShell 7 names the module and the exact version
            $Flat | Should -CMatch ("The module '" + [Regex]::Escape($Name) + "' cannot be found with RequiredVersion '" + [Regex]::Escape($Exact) + "'")
        }
        $Run.Code | Should -Be 1
    }
    It "RQ4 <HostName>: exits 1, not 0, when an error stops the run inside the Main class, such as -Confirm in a non-interactive session (1.0.2)" {
        # No VM exists, so every VM validates and reaches ShouldProcess, which can't prompt under -NonInteractive and throws; 1.0.1 exited 0 here
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders -VMs "None" -Extra @("-Confirm")
        Get-LoadedModuleLine -Run $Run | Should -Be $script:GoodModuleLines
        # The Get-VM stub ran and returned no VMs, so no VM was skipped
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VM\s*$"
        $Run.Out | Should -Not -Match "Skipped\. VM already exists"
        # The run stopped at the prompt: nothing was created, no Hyper-V command beyond the stubs ran, and the class never finished
        $Run.Out | Should -Match "NonInteractive"
        $Run.Out | Should -Match 'Exception calling "ShouldProcess"'
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Out | Should -Not -Match "(?m)^LOG Information: Process complete\.\s*$"
        $Run.Code | Should -Be 1
    }
    It "RQ5 <HostName>: loads the exact versions, and one OZOLogger only, when newer versions of all three modules come first in PSModulePath, where 1.0.2 loaded the newer ones (1.0.3)" {
        # The newer fakes come first; with a minimum version, #Requires took the first folder that qualified, and OZOFiles loaded before OZOLogger would bring in the newest OZOLogger as well
        $Folders = @($script:OtherFolder["OZO Newer"], $script:OtherFolder["OZOLogger Newer"], $script:OtherFolder["OZOFiles Newer"]) + $script:GoodFolders
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $Folders
        Get-LoadedModuleLine -Run $Run | Should -Be $script:GoodModuleLines
        $Run.Out | Should -Match "(?m)^LOG Information: Process complete\.\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 0
    }
    It "RQ6 <HostName>: keeps exit code <Code> with the real OZO, OZOLogger and OZOFiles, all three from their release tags and loaded by exact version, when <Case> (1.0.3)" -ForEach @(
        @{ Code = 0; Case = "every VM is skipped"; Feature = "Enabled"; VMs = "All"; Extra = @(); Expect = "Process complete\." }
        @{ Code = 1; Case = "a VM is Invalid"; Feature = "Disabled"; VMs = "All"; Extra = @(); Expect = "The Hyper-V feature is not enabled\." }
        @{ Code = 1; Case = "an error stops the run inside the Main class"; Feature = "Enabled"; VMs = "None"; Extra = @("-Confirm"); Expect = "" }
    ) {
        # A module that #Requires loads can turn a -File run's exit code into 0 (powershell-pitfalls.md), and a fake can't show whether the real one does; so here nothing is faked but New-WinEvent, which the child copy stubs
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders @($script:ExactFolder["OZO"], $script:ExactFolder["OZOLogger"], $script:ExactFolder["OZOFiles"]) -Feature $Feature -VMs $VMs -Extra $Extra
        Get-LoadedModuleLine -Run $Run | Should -Be @(
            ("STUB MODULE OZO 1.11.0 " + $script:ExactBase["OZO"]),
            ("STUB MODULE OZOFiles 1.4.0 " + $script:ExactBase["OZOFiles"]),
            ("STUB MODULE OZOLogger 1.2.2 " + $script:ExactBase["OZOLogger"])
        )
        # The real OZOLogger ran and reached the event stub, not the fake logger and not the event log
        $Run.Out | Should -Not -Match "(?m)^LOG "
        $Run.Out | Should -Match "(?m)^STUB EVENT \d+: "
        If ($Expect -ne "") {
            $Run.Out | Should -Match ("(?m)^STUB EVENT \d+: " + $Expect)
        } Else {
            $Run.Out | Should -Match "NonInteractive"
            $Run.Out | Should -Not -Match "(?m)^STUB EVENT \d+: Process complete\."
        }
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VM"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be $Code
    }
    It "RQ7 <HostName>: refuses -VHDXDir at the host checks, exiting 1 and reaching no VM command, when it is <Case>, with OZOFiles from its release tag (1.0.3)" -ForEach @(
        @{ Case = "an existing file, which the writability check alone passes"; Target = "File"; Problem = "is a file, not a folder." }
        @{ Case = "a path where nothing is, as before"; Target = "Missing"; Problem = "does not exist or is not writable." }
    ) {
        # No VM exists, so a -VHDXDir that got past the host checks would send every VM on to New-VM, whose stub throws "STUB: unexpected"; before the fix that happened for a file
        $Path = $(If ($Target -eq "File") { $script:NotAFolder } Else { $script:NoSuchFolder })
        [String[]] $Arguments = $script:Arguments.Clone()
        $Arguments[2] | Should -BeExactly "-VHDXDir"
        $Arguments[3] = $Path
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders -VMs "None" -Arguments $Arguments
        Get-LoadedModuleLine -Run $Run | Should -Be $script:GoodModuleLines
        # One host error, and all four VMs Invalid with it
        $Message = "The VHDX folder '" + $Path + "' " + $Problem
        @($Run.Lines | Where-Object { $_.Trim() -ceq ("LOG Error: " + $Message) }).Count | Should -Be 1
        @($Run.Lines | Where-Object { $_.Trim() -cmatch ("^LOG Error: OZO (AD|Linux) Lab [A-Za-z ]+: Invalid\. " + [Regex]::Escape($Message) + "$") }).Count | Should -Be 4
        @($Run.Lines | Where-Object { $_ -clike "LOG Error: *" }).Count | Should -Be 5
        # The switch check ran, the VMs were never listed and no other Hyper-V command was reached
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VMSwitch\s*$"
        $Run.Out | Should -Not -Match "(?m)^STUB CALLED Get-VM\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 1
        # Nothing was written: the file is as it was, and nothing was created at the missing path
        [System.IO.File]::ReadAllText($script:NotAFolder) | Should -BeExactly "keep me"
        Test-Path -LiteralPath $script:NoSuchFolder | Should -BeFalse
    }
    It "SK1 <HostName>: the skip rule finds a module, and gives a reason to skip, only at exactly the version asked for: <Case>" -ForEach @(
        @{ Case = "the exact version alone is found"; Have = @("Exact"); Found = $true }
        @{ Case = "the exact version is found among a newer and an older one"; Have = @("Newer", "Exact", "Older"); Found = $true }
        @{ Case = "a newer version alone isn't"; Have = @("Newer"); Found = $false }
        @{ Case = "an older version alone isn't"; Have = @("Older"); Found = $false }
        @{ Case = "a newer and an older version together aren't"; Have = @("Newer", "Older"); Found = $false }
        @{ Case = "no version isn't"; Have = @(); Found = $false }
    ) {
        # A rule that also took a newer (or older) version for the exact one would skip refusal tests that can run, and the run would still pass
        $Folders = @($Have | ForEach-Object { $script:SkipProbeFolder[$_] })
        $Copies = @(Get-ExactCopy -Exe $script:Exe -ModuleFolders $Folders -Name "OZO.Test.SkipProbe" -Version "1.0.0")
        $Reason = Get-SkipReason -Exe $script:Exe -ModuleFolders $Folders -Name "OZO.Test.SkipProbe" -Version "1.0.0"
        If ($Found -eq $true) {
            $ExactBase = Join-Path -Path $script:SkipProbeFolder["Exact"] -ChildPath "OZO.Test.SkipProbe\1.0.0"
            $Copies | Should -Be @($ExactBase)
            $Reason | Should -Be ("OZO.Test.SkipProbe 1.0.0 is installed where the child finds it: " + $ExactBase)
        } Else {
            $Copies.Count | Should -Be 0
            $Reason | Should -BeExactly ""
        }
    }
    It "SK2 <HostName>: the skip rule's probe fails, and never gives a reason to skip or to run, when the child can't be asked" {
        # A folder name that ends the probe's command early makes the child exit nonzero; the probe must throw, so the test that called it fails
        { Get-SkipReason -Exe $script:Exe -ModuleFolders @($script:SkipProbeFolder["Exact"]) -Name "OZO.Test.SkipProbe; exit 7 #" -Version "1.0.0" } | Should -Throw -ExpectedMessage "The module probe in the child exited with 7:*"
    }
}
