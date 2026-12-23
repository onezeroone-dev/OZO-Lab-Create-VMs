# Tests of the script's #Requires module prerequisites and exit codes, in a -File child of each edition, with the development OZO and OZOFiles modules and a fake OZOLogger (1.0.1 and 1.0.2)
BeforeAll {
    # Load the test doubles, which import the development OZO and OZOFiles modules and refuse an elevated session
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    $script:ScriptPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\ozo-lab-create-vms.ps1")).ProviderPath
    $script:Lines = [System.IO.File]::ReadAllLines($script:ScriptPath)
    $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:ScriptPath, [ref]$null, [ref]$null)
    $script:DevOZOBase = Split-Path -Path $script:OZODevModule["OZO"].Manifest -Parent
    $script:DevOZOFilesBase = Split-Path -Path $script:OZODevModule["OZOFiles"].Manifest -Parent
    # Read each development module's version from its manifest, so the tests follow its releases, and the minimum the script's #Requires asks for, which that version must meet
    $script:DevModuleVersion = @{}
    $script:RequiredModuleMinimum = @{}
    ForEach ($ModuleName in @("OZO", "OZOFiles")) { $script:DevModuleVersion[$ModuleName] = [Version](Import-PowerShellDataFile -LiteralPath $script:OZODevModule[$ModuleName].Manifest).ModuleVersion }
    ForEach ($Module in $script:Ast.ScriptRequirements.RequiredModules) { $script:RequiredModuleMinimum[$Module.Name] = $Module.Version }
    $script:Root = Join-Path -Path $TestDrive -ChildPath "Child"
    $null = New-Item -ItemType Directory -Path $script:Root -Force

    # Write a fake module under Root\<Folder>\<Name>\<Version>; the fake OZOLogger's New-OZOLogger prints each message, and nothing runs while a fake loads (powershell-pitfalls.md: exit code 0 under #Requires)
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
    $script:LoggerFolder = New-FakeModule -Folder "Logger" -Name "OZOLogger" -Version "1.2.1" -Guid "bfac40de-f4c1-4607-b0e6-ebd1ce8ca9a3" -Body 'Function New-OZOLogger { $Logger = [PSCustomObject]@{}; $Logger | Add-Member -MemberType ScriptMethod -Name Write -Value { Param ([String]$Message, [String]$Level) [Console]::WriteLine("LOG " + $Level + ": " + $Message) }; $Logger }'
    # Create versions just below the minimums, so a script that still asks for the older minimums fails RQ3
    $script:OldOZOFolder = New-FakeModule -Folder "OldOZO" -Name "OZO" -Version "1.9.1" -Guid "c3ef00b7-bd75-482f-bbe1-9291799943b9" -Body 'Function Get-OZOFakeOld { "old" }'
    $script:OldOZOFilesFolder = New-FakeModule -Folder "OldOZOFiles" -Name "OZOFiles" -Version "1.2.0" -Guid "00000000-0000-0000-0000-0000000000f1" -Body 'Function Test-OZOPath { $true }'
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

    # The hosts to run the child in: Windows PowerShell 5.1 always, and PowerShell 7 when it is installed
    $script:PowerShell51 = Join-Path -Path ([Environment]::SystemDirectory) -ChildPath "WindowsPowerShell\v1.0\powershell.exe"
    $script:PowerShell7 = @(Get-Command -Name pwsh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object { $_.Source })

    # Run a PowerShell child with the given module folders, Hyper-V feature state, existing VMs ("All" four, or "None") and extra arguments; return its output lines and exit code
    Function Invoke-Child {
        Param ([String]$Exe, [String[]]$ModuleFolders, [String]$Feature = "Enabled", [String[]]$Command = @(), [String]$VMs = "All", [String[]]$Extra = @())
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
                $Lines = @(& $Exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $script:Child @script:Arguments @Extra 2>&1 | ForEach-Object { [String]$_ })
            }
            $Code = $LASTEXITCODE
        } Finally {
            ForEach ($Key in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Key, $Saved[$Key], "Process") }
        }
        return [PSCustomObject]@{ Out = ($Lines -join "`n"); Lines = $Lines; Code = $Code }
    }
    # Return the folders, among those the child really searches, that hold a copy of the module at or above the minimum, which would let the child pass RQ3 (powershell-pitfalls.md: ask the child for its PSModulePath)
    Function Get-QualifyingCopy {
        Param ([String]$Exe, [String[]]$ModuleFolders, [String]$Name, [String]$Minimum)
        # Ask the child; each copy's folder follows a marker, so a warning or other output can't pass for a copy, and a failure stops the probe with a nonzero exit code
        $Probe = Invoke-Child -Exe $Exe -ModuleFolders $ModuleFolders -Command @(("`$ErrorActionPreference = 'Stop'; Get-Module -ListAvailable -Name " + $Name + " | Where-Object { `$_.Version -ge [Version]'" + $Minimum + "' } | ForEach-Object { 'QUALIFYING-COPY ' + `$_.ModuleBase }"))
        # Determine if the probe failed; a failed probe must fail the test, never skip it
        If ($Probe.Code -ne 0) {
            # Probe failed; throw with its output
            throw ("The module probe in the child exited with " + $Probe.Code + ": " + $Probe.Out)
        }
        # Return the folders from the marked lines only
        return @($Probe.Lines | Where-Object { $_ -clike "QUALIFYING-COPY *" } | ForEach-Object { $_.Substring(16).Trim() })
    }
}

AfterAll {
    Remove-OZOTestState
}

Describe "Module prerequisites and exit codes under #Requires, in a -File child (1.0.1 and 1.0.2)" -ForEach @(
    @{ HostName = "Windows PowerShell 5.1"; Key = "51" }
    @{ HostName = "PowerShell 7"; Key = "7" }
) {
    BeforeAll {
        $script:Exe = $(If ($Key -eq "51") { $script:PowerShell51 } Else { [String]($script:PowerShell7 | Select-Object -First 1) })
        $script:GoodFolders = @($script:LoggerFolder, (Split-Path -Path $script:DevOZOBase -Parent), (Split-Path -Path $script:DevOZOFilesBase -Parent))
    }
    BeforeEach {
        If ([String]::IsNullOrEmpty($script:Exe) -eq $true) { Set-ItResult -Skipped -Because "PowerShell 7 isn't installed" }
    }
    It "RQ1 <HostName>: loads the development OZO and OZOFiles through #Requires, never another copy, and exits 0 when every VM is skipped" {
        # The development copies meet the minimums the script's #Requires asks for
        ForEach ($ModuleName in @("OZO", "OZOFiles")) {
            $script:RequiredModuleMinimum[$ModuleName] | Should -Not -BeNullOrEmpty -Because ("the script's #Requires names " + $ModuleName + " with a minimum version")
            $script:DevModuleVersion[$ModuleName] | Should -BeGreaterOrEqual $script:RequiredModuleMinimum[$ModuleName]
        }
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders
        $Run.Out | Should -Match ("(?m)^STUB MODULE OZO " + [Regex]::Escape([String]$script:DevModuleVersion["OZO"]) + " " + [Regex]::Escape($script:DevOZOBase) + "\s*$")
        $Run.Out | Should -Match ("(?m)^STUB MODULE OZOFiles " + [Regex]::Escape([String]$script:DevModuleVersion["OZOFiles"]) + " " + [Regex]::Escape($script:DevOZOFilesBase) + "\s*$")
        $Run.Out | Should -Match "(?m)^LOG Information: OZO Linux Lab Debian: Skipped\. VM already exists; skipping\.\s*$"
        $Run.Out | Should -Match "(?m)^LOG Information: Process complete\.\s*$"
        # The stubs ran, not real Hyper-V commands standing in for them
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VMSwitch\s*$"
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VM\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 0
    }
    It "RQ2 <HostName>: still exits 1 when a VM is Invalid, with OZO and OZOFiles loaded by #Requires" {
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders -Feature "Disabled"
        $Run.Out | Should -Match ("(?m)^STUB MODULE OZO " + [Regex]::Escape([String]$script:DevModuleVersion["OZO"]) + " ")
        $Run.Out | Should -Match "(?m)^LOG Error: The Hyper-V feature is not enabled\."
        $Run.Out | Should -Match "(?m)^LOG Error: OZO AD Lab Windows Client: Invalid\. "
        # The switch stub ran, not the real Get-VMSwitch
        $Run.Out | Should -Match "(?m)^STUB CALLED Get-VMSwitch\s*$"
        $Run.Out | Should -Not -Match "STUB: unexpected"
        $Run.Code | Should -Be 1
    }
    It "RQ3 <HostName>: refuses to run, exiting 1, with <Name> <Old> instead of <Minimum>, where 1.0.0 would have exited 0" -ForEach @(
        @{ Name = "OZO"; Old = "1.9.1"; Minimum = "1.10.0" }
        @{ Name = "OZOFiles"; Old = "1.2.0"; Minimum = "1.3.0" }
    ) {
        If ($Name -eq "OZO") {
            $Folders = @($script:LoggerFolder, $script:OldOZOFolder, (Split-Path -Path $script:DevOZOFilesBase -Parent))
        } Else {
            $Folders = @($script:LoggerFolder, (Split-Path -Path $script:DevOZOBase -Parent), $script:OldOZOFilesFolder)
        }
        $Qualifying = @(Get-QualifyingCopy -Exe $script:Exe -ModuleFolders $Folders -Name $Name -Minimum $Minimum)
        If ($Qualifying.Count -gt 0) { Set-ItResult -Skipped -Because ($Name + " " + $Minimum + " or later is installed where the child finds it: " + ($Qualifying -join "; ")); return }
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $Folders
        $Run.Out | Should -Not -Match "(?m)^(LOG|STUB MODULE) "
        # The refusal is #Requires' own, naming the module case-sensitively, because a case-insensitive "OZO" also matches the file name in any error's position line; 5.1 lists the missing modules, 7 names the module and its minimum
        $Run.Out | Should -Match "ScriptRequiresMissingModules|cannot be found with ModuleVersion"
        If ($Key -eq "51") {
            $Run.Out | Should -CMatch ("are missing: " + [Regex]::Escape($Name) + "\.")
        } Else {
            $Run.Out | Should -CMatch ("The module '" + [Regex]::Escape($Name) + "' cannot be found with ModuleVersion '" + [Regex]::Escape($Minimum) + "'")
        }
        $Run.Code | Should -Be 1
    }
    It "RQ4 <HostName>: exits 1, not 0, when an error stops the run inside the Main class, such as -Confirm in a non-interactive session (1.0.2)" {
        # No VM exists, so every VM validates and reaches ShouldProcess, which can't prompt under -NonInteractive and throws; 1.0.1 exited 0 here
        $Run = Invoke-Child -Exe $script:Exe -ModuleFolders $script:GoodFolders -VMs "None" -Extra @("-Confirm")
        $Run.Out | Should -Match ("(?m)^STUB MODULE OZO " + [Regex]::Escape([String]$script:DevModuleVersion["OZO"]) + " ")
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
}
