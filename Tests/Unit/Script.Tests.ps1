BeforeAll {
    # Get the script path; parse it and read its text
    $script:ScriptPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\ozo-lab-create-vms.ps1")).ProviderPath
    $script:Tokens = $null
    $script:ParseErrors = $null
    $script:Ast = [System.Management.Automation.Language.Parser]::ParseFile($script:ScriptPath, [ref]$script:Tokens, [ref]$script:ParseErrors)
    $script:Text = Get-Content -LiteralPath $script:ScriptPath -Raw
    # Load the test doubles and write the script copy that runs unelevated
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    $script:ScriptUnderTest = New-OZOScriptUnderTest
}

AfterAll {
    # Remove the global fake environment
    Remove-OZOTestState
}

Describe "Script file" {
    It "parses without errors" {
        $script:ParseErrors | Should -BeNullOrEmpty
    }
    It "is ASCII" {
        $Bytes = [System.IO.File]::ReadAllBytes($script:ScriptPath)
        @($Bytes | Where-Object { $_ -gt 127 }).Count | Should -Be 0
    }
    It "has no trailing whitespace" {
        @(Get-Content -LiteralPath $script:ScriptPath | Where-Object { $_ -match '[ \t]+$' }).Count | Should -Be 0
    }
    It "spells every return keyword in lowercase" {
        @($script:Tokens | Where-Object { $_.Kind -eq [System.Management.Automation.Language.TokenKind]::Return -and $_.Text -cne "return" }).Count | Should -Be 0
    }
    It "requires elevation, Windows PowerShell 5.1 or later, and OZOFiles 1.1.0 and OZOLogger 1.1.0 or later" {
        $Requirements = $script:Ast.ScriptRequirements
        $Requirements.IsElevationRequired | Should -BeTrue
        $Requirements.RequiredPSVersion | Should -Be ([Version]"5.1")
        $Modules = @{}
        ForEach ($Module in $Requirements.RequiredModules) { $Modules[$Module.Name] = $Module.Version }
        $Modules["OZOFiles"] | Should -Be ([Version]"1.1.0")
        $Modules["OZOLogger"] | Should -Be ([Version]"1.1.0")
    }
    It "doesn't require the OZO module, which the old AD script used only for checks that #Requires -RunAsAdministrator now covers" {
        @($script:Ast.ScriptRequirements.RequiredModules | Where-Object { $_.Name -eq "OZO" }).Count | Should -Be 0
        $script:Text | Should -Not -Match 'Get-OZOUserInteractive|Test-OZOLocalAdministrator|Test-OZOHyperVAdministrator'
    }
    It "sets strict mode" {
        $script:Text | Should -Match '(?m)^Set-StrictMode -Version Latest'
    }
    It "passes -WhatIf:`$false to Test-OZOPath, because -WhatIf run with powershell.exe -File otherwise reaches the module function and the writability check fails" {
        # A mock can't tell -WhatIf:$false from no -WhatIf, so check the call in the source
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -eq "Test-OZOPath" }, $true))
        $Calls.Count | Should -Be 1
        $WhatIfArgument = $Calls[0].CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "WhatIf" }
        $WhatIfArgument.Argument.Extent.Text | Should -Be '$false'
    }
    It "passes -ErrorAction Stop to every Hyper-V, Dism, PSDrive, Split-Path and Remove-Item call, so Try/Catch sees non-terminating errors" {
        $HyperVCommands = @("Get-VM", "New-VM", "Set-VM", "Set-VMMemory", "Set-VMProcessor", "New-VHD", "Add-VMHardDiskDrive", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMKeyProtector", "Enable-VMTPM", "Set-VMNetworkAdapter", "Get-VMIntegrationService", "Enable-VMIntegrationService", "Remove-VM", "Get-VMSwitch")
        $Checked = @($HyperVCommands + @("Get-WindowsOptionalFeature", "Get-PSDrive", "Split-Path", "Remove-Item"))
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Checked -contains $Node.GetCommandName() }, $true))
        # Expect 23 calls: each listed command once, and Get-VM, Set-VMMemory (static and dynamic) and Set-VMFirmware (Secure Boot off and on) twice
        $Calls.Count | Should -Be 23
        ForEach ($Call in $Calls) {
            $ErrorAction = $Call.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "ErrorAction" }
            $Index = [Array]::IndexOf($Call.CommandElements, $ErrorAction)
            $Call.CommandElements[$Index + 1].Extent.Text | Should -Be "Stop" -Because $Call.Extent.Text
        }
    }
    It "calls Get-VM and Get-VMSwitch without -Name, which would treat the name as a wildcard pattern" {
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and @("Get-VM", "Get-VMSwitch") -contains $Node.GetCommandName() }, $true))
        $Calls.Count | Should -Be 3
        ForEach ($Call in $Calls) {
            @($Call.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "Name" }).Count | Should -Be 0
        }
    }
    It "never names integration services, whose display names are localized" {
        $script:Text | Should -Not -Match 'Enable-VMIntegrationService -VMName'
        $script:Text | Should -Not -Match '"Guest Service Interface"'
    }
    It "never uses Invoke-Expression" {
        $script:Text | Should -Not -Match 'Invoke-Expression|\biex\b'
    }
}

Describe "PSScriptInfo" {
    It "has version 1.0.0 and its own GUID, not the old scripts' GUIDs" {
        $script:Text | Should -Match '\.VERSION 1\.0\.0'
        $script:Text | Should -Match '\.GUID 3e6c6c4d-84ce-4315-997c-4152c50117f2'
        $script:Text | Should -Not -Match '15911562-b8c2-4cdc-bd8c-cdbe3265f746|e2071482-27a4-415c-b3db-43d5351d24bb'
    }
    It "points <_> at the OZO-Lab-Create-VMs repository" -ForEach @("LICENSEURI", "PROJECTURI", "RELEASENOTES") {
        $script:Text | Should -Match ("(?m)\." + $_ + " https://github\.com/onezeroone-dev/OZO-Lab-Create-VMs(/\S*)?\r?$")
    }
    It "has the author, company and copyright lines" {
        $script:Text | Should -Match '\.AUTHOR Andy Lievertz <alievertz@onezeroone\.dev>'
        $script:Text | Should -Match '\.COMPANYNAME One Zero One'
        $script:Text | Should -Match ('(?m)^    \.COPYRIGHT ' + [Regex]::Escape('Copyright (C) 2025-2026 Andy Lievertz. Released under the GNU General Public License, version 2 only (GPL-2.0-only).') + '\r?$')
    }
    It "leaves .EXTERNALMODULEDEPENDENCIES empty, because the modules are in the PowerShell Gallery and #Requires carries them" {
        # Publish-Script leaves the modules named in .EXTERNALMODULEDEPENDENCIES out of the published dependencies, so Install-Script wouldn't install them
        $Field = @($script:Text -split '\r?\n' | Where-Object { $_ -match '^\s*\.EXTERNALMODULEDEPENDENCIES\b' })
        $Field.Count | Should -Be 1
        $Field[0].Trim() | Should -BeExactly ".EXTERNALMODULEDEPENDENCIES"
        # Every module the script needs must then be in #Requires, which is where Publish-Script reads the dependencies from
        @($script:Ast.ScriptRequirements.RequiredModules.Name | Sort-Object) | Should -Be @("OZOFiles", "OZOLogger")
    }
}

Describe "Parameters and help" {
    BeforeAll {
        $script:Help = Get-Help -Name $script:ScriptUnderTest -Full
        $script:Command = Get-Command -Name $script:ScriptUnderTest
        $script:ParamBlock = $script:Ast.ParamBlock
    }
    It "supports ShouldProcess with ConfirmImpact Medium and has no default parameter set" {
        $Binding = $script:ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq "CmdletBinding" }
        ($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "SupportsShouldProcess" }).Argument.Extent.Text | Should -Be '$true'
        ($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "ConfirmImpact" }).Argument.Value | Should -Be "Medium"
        @($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "DefaultParameterSetName" }).Count | Should -Be 0
    }
    It "has exactly the AD and Linux parameter sets, each with its mandatory switch" {
        @($script:Command.ParameterSets.Name | Sort-Object) | Should -Be @("AD", "Linux")
        ForEach ($Set in @("AD", "Linux")) {
            $Parameter = ($script:Command.ParameterSets | Where-Object { $_.Name -eq $Set }).Parameters | Where-Object { $_.Name -eq $Set }
            $Parameter.IsMandatory | Should -BeTrue
        }
    }
    It "puts <Name> in <Sets>" -ForEach @(
        @{ Name = "ClientISOPath"; Sets = "AD" }
        @{ Name = "ServerISOPath"; Sets = "AD" }
        @{ Name = "AlmaLinuxISOPath"; Sets = "Linux" }
        @{ Name = "DebianISOPath"; Sets = "Linux" }
        @{ Name = "HyperVSwitch"; Sets = "AD,Linux" }
        @{ Name = "VHDXDir"; Sets = "AD,Linux" }
    ) {
        (@($script:Command.ParameterSets | Where-Object { $_.Parameters.Name -contains $Name } | ForEach-Object { $_.Name } | Sort-Object) -join ",") | Should -Be $Sets
    }
    It "defaults <Name> to <Default>, keeping the old scripts' parameter names" -ForEach @(
        @{ Name = "ClientISOPath"; Default = '(Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-AD-Lab-Client.iso")' }
        @{ Name = "ServerISOPath"; Default = '(Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-AD-Lab-Server.iso")' }
        @{ Name = "AlmaLinuxISOPath"; Default = '(Join-Path -Path $Env:UserProfile -ChildPath "Downloads\AlmaLinux-10.3-x86_64-boot.iso")' }
        @{ Name = "DebianISOPath"; Default = '(Join-Path -Path $Env:UserProfile -ChildPath "Downloads\debian-13.8.0-amd64-netinst.iso")' }
        @{ Name = "HyperVSwitch"; Default = '"OZO Lab NAT"' }
        @{ Name = "VHDXDir"; Default = '(Join-Path -Path $Env:ProgramData -ChildPath "Microsoft\Windows\Virtual Hard Disks")' }
    ) {
        $Parameter = $script:ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq $Name }
        $Parameter.DefaultValue.Extent.Text | Should -Be $Default
    }
    It "has a synopsis, a description naming the OZO Lab NAT switch, examples for both labs, inputs, outputs, links to the repository and the prerequisites URL, and notes" {
        $script:Help.Synopsis | Should -Not -BeNullOrEmpty
        ($script:Help.Description | Out-String) | Should -Match ([Regex]::Escape("OZO Lab NAT"))
        ($script:Help.Examples | Out-String) | Should -Match "-AD"
        ($script:Help.Examples | Out-String) | Should -Match "-Linux"
        ($script:Help.inputTypes | Out-String) | Should -Not -BeNullOrEmpty
        ($script:Help.returnValues | Out-String) | Should -Match "OZOLabVMResult"
        ($script:Help.relatedLinks | Out-String) | Should -Match "github.com/onezeroone-dev/OZO-Lab-Create-VMs"
        ($script:Help.relatedLinks | Out-String) | Should -Match ([Regex]::Escape("https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/"))
        ($script:Help.alertSet | Out-String) | Should -Match "Administrator"
    }
    It "has the copyright and GPL-2.0-only notice in .NOTES, and nothing after it" {
        $Notes = ($script:Help.alertSet | Out-String) -replace '\s+', ' '
        $Notes | Should -Match ([Regex]::Escape("Copyright (C) 2025-2026 Andy Lievertz. SPDX-License-Identifier: GPL-2.0-only."))
        $Notes | Should -Match ([Regex]::Escape("WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See https://www.gnu.org/licenses/old-licenses/gpl-2.0.html for details."))
        # A comment directly after the help block leaks into .NOTES; a blank line must separate them
        $Notes.Trim() | Should -Match "for details\.$"
    }
    It "documents the <_> parameter" -ForEach @("AD", "Linux", "ClientISOPath", "ServerISOPath", "AlmaLinuxISOPath", "DebianISOPath", "HyperVSwitch", "VHDXDir", "WhatIf", "Confirm") {
        $Name = $_
        $Parameter = $script:Help.parameters.parameter | Where-Object { $_.name -eq $Name }
        ($Parameter.description | Out-String).Trim() | Should -Not -BeNullOrEmpty
    }
    It "has a HelpMessage that matches the first sentence of the .PARAMETER help for <_>" -ForEach @("AD", "Linux", "ClientISOPath", "ServerISOPath", "AlmaLinuxISOPath", "DebianISOPath", "HyperVSwitch", "VHDXDir") {
        $Name = $_
        $Parameter = $script:ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq $Name }
        $HelpMessage = (($Parameter.Attributes | Where-Object { $_.TypeName.Name -eq "Parameter" }).NamedArguments | Where-Object { $_.ArgumentName -eq "HelpMessage" }).Argument.Value
        $HelpText = (($script:Help.parameters.parameter | Where-Object { $_.name -eq $Name }).description | Out-String).Trim()
        # A missing HelpMessage would make the pattern "*", which matches anything
        $HelpMessage | Should -Not -BeNullOrEmpty
        $HelpText | Should -BeLike ([WildcardPattern]::Escape($HelpMessage) + "*")
    }
}

Describe "Parameter sets" {
    BeforeAll {
        Add-OZOTestFailClosedMock
    }
    BeforeEach {
        Add-OZOTestMock
    }
    It "rejects <Case> before doing anything" -ForEach @(
        @{ Case = "neither -AD nor -Linux"; Arguments = @{} }
        @{ Case = "both -AD and -Linux"; Arguments = @{ AD = $true; Linux = $true } }
        @{ Case = "a Linux ISO with -AD"; Arguments = @{ AD = $true; AlmaLinuxISOPath = "C:\x.iso" } }
        @{ Case = "an AD ISO with -Linux"; Arguments = @{ Linux = $true; ClientISOPath = "C:\x.iso" } }
    ) {
        { & $script:ScriptUnderTest @Arguments } | Should -Throw -ErrorId "AmbiguousParameterSet*"
        Should -Invoke -CommandName New-OZOLogger -Times 0 -Exactly
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
    It "fails without prompting when neither switch is given in a -NonInteractive session" {
        # Run the copy in a child process of this edition; it must fail fast with the parameter-set error instead of waiting for input
        $Shell = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        $ErrorFile = Join-Path -Path $TestDrive -ChildPath "stderr.txt"
        $Process = Start-Process -FilePath $Shell -ArgumentList @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", ('"' + $script:ScriptUnderTest + '"')) -NoNewWindow -PassThru -RedirectStandardError $ErrorFile -RedirectStandardOutput (Join-Path -Path $TestDrive -ChildPath "stdout.txt")
        $Process.WaitForExit(60000) | Should -BeTrue
        $Process.ExitCode | Should -Not -Be 0
        # Windows PowerShell 5.1 wraps the error text at the console width, so compare with the whitespace collapsed
        ((Get-Content -LiteralPath $ErrorFile -Raw) -replace '\s+', ' ') | Should -Match "Parameter set cannot be resolved"
    }
}

Describe "Test seam" {
    BeforeAll {
        # Make every unmocked Hyper-V command throw
        Add-OZOTestFailClosedMock
    }
    BeforeEach {
        # Reset the fake environment and create a fresh folder; the dot-sourced script gets its parameters, so a seam regression can only reach the TestDrive
        Add-OZOTestMock
    }
    It "loads the classes without creating anything when dot-sourced with -<_>" -ForEach @("AD", "Linux") {
        $Parameters = New-OZOTestEnvironment -Mode $_
        $Loaded = & {
            . $script:ScriptUnderTest @Parameters
            [Main] -as [Type]
            [OZOLabVM] -as [Type]
        }
        $Loaded.Count | Should -Be 2
        $Loaded | Should -Not -Contain $null
        Should -Invoke -CommandName New-OZOLogger -Times 0 -Exactly
        Should -Invoke -CommandName Get-WindowsOptionalFeature -Times 0 -Exactly
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
    It "names the data disks so they can't collide with the OS disk" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        $VM = & {
            . $script:ScriptUnderTest @Parameters
            [OZOLabVM]::new([PSCustomObject]@{ VMName = "Example"; ProcessorCount = 1; MemoryBytes = 1GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 1GB; DataDiskCount = 2; DataDiskBytes = 1GB; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = "C:\Example.iso" }, "Linux", "Switch", "C:\VHDX", (New-OZOTestLogger))
        }
        $VM.OSDiskPath | Should -Be "C:\VHDX\Example.vhdx"
        $VM.DataDiskPaths | Should -Be @("C:\VHDX\Example Data 1.vhdx", "C:\VHDX\Example Data 2.vhdx")
        $VM.FullSizeBytes() | Should -Be 3GB
    }
}

Describe "Build sheets" {
    BeforeAll {
        $script:Definitions = & {
            . $script:ScriptUnderTest -Linux
            @{
                AD    = [OZOLabVM]::GetDefinitions("AD", @{ Client = "C:\c.iso"; Server = "C:\s.iso" })
                Linux = [OZOLabVM]::GetDefinitions("Linux", @{ AlmaLinux = "C:\a.iso"; Debian = "C:\d.iso" })
            }
        }
    }
    It "defines <VMName> with the agreed settings" -ForEach @(
        @{ Lab = "AD"; VMName = "OZO AD Lab Windows AD Domain Controller"; ProcessorCount = 1; MemoryBytes = 2GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $false; ISOPath = "C:\s.iso" }
        @{ Lab = "AD"; VMName = "OZO AD Lab Windows Client"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $true; ISOPath = "C:\c.iso" }
        @{ Lab = "Linux"; VMName = "OZO Linux Lab AlmaLinux"; ProcessorCount = 4; MemoryBytes = 12GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 80GB; DataDiskCount = 4; NestedVirtualization = $true; MacAddressSpoofing = $true; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = "C:\a.iso" }
        @{ Lab = "Linux"; VMName = "OZO Linux Lab Debian"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 40GB; DataDiskCount = 2; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = "C:\d.iso" }
    ) {
        $Definition = $script:Definitions[$Lab] | Where-Object { $_.VMName -eq $VMName }
        ForEach ($Property in @("ProcessorCount", "MemoryBytes", "MinimumMemoryBytes", "MemoryBufferPercent", "OSDiskBytes", "DataDiskCount", "NestedVirtualization", "MacAddressSpoofing", "SecureBootTemplate", "VirtualTPM", "NetworkGuards", "ISOPath")) {
            $Definition.$Property | Should -Be (Get-Variable -Name $Property -ValueOnly) -Because $Property
        }
    }
    It "defines exactly two VMs per lab, in creation order" {
        $script:Definitions.AD.VMName | Should -Be @("OZO AD Lab Windows AD Domain Controller", "OZO AD Lab Windows Client")
        $script:Definitions.Linux.VMName | Should -Be @("OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian")
    }
}
