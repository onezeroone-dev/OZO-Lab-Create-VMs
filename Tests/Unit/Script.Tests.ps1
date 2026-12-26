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
    It "requires elevation, Windows PowerShell 5.1 or later, and exactly OZO 1.11.0, OZOLogger 1.2.2 and OZOFiles 1.4.0, in that order (1.0.3)" {
        $Requirements = $script:Ast.ScriptRequirements
        $Requirements.IsElevationRequired | Should -BeTrue
        $Requirements.RequiredPSVersion | Should -Be ([Version]"5.1")
        # RequiredVersion is the exact version; OZOLogger comes before OZOFiles, so OZOFiles' own OZOLogger minimum is met by the exact OZOLogger and no second one is loaded
        @($Requirements.RequiredModules | ForEach-Object { $_.Name + " " + $_.RequiredVersion }) | Should -Be @("OZO 1.11.0", "OZOLogger 1.2.2", "OZOFiles 1.4.0")
        # No entry has a minimum or a maximum, which would make a range of it, or a GUID
        ForEach ($Module in $Requirements.RequiredModules) {
            $Module.Version | Should -BeNullOrEmpty -Because $Module.Name
            $Module.MaximumVersion | Should -BeNullOrEmpty -Because $Module.Name
            $Module.Guid | Should -BeNullOrEmpty -Because $Module.Name
        }
        # The whole line, as the three OZO Lab host scripts share it
        $ModuleLines = @(Get-Content -LiteralPath $script:ScriptPath | Where-Object { $_ -match '^#Requires\s+-Modules\b' })
        $ModuleLines.Count | Should -Be 1
        $ModuleLines[0] | Should -BeExactly '#Requires -Modules @{ModuleName="OZO";RequiredVersion="1.11.0"},@{ModuleName="OZOLogger";RequiredVersion="1.2.2"},@{ModuleName="OZOFiles";RequiredVersion="1.4.0"}'
        (Get-Content -LiteralPath $script:ScriptPath)[1] | Should -BeExactly $ModuleLines[0]
    }
    It "is tested against the same module versions that it requires: the tests' tag list names OZO 1.11.0, OZOLogger 1.2.2 and OZOFiles 1.4.0, in the #Requires order (1.0.3)" {
        # OZOTestDoubles.ps1 takes each module from the Git tag in this list; a pin that moves in the list only fails here, and one that moves in the script only fails in the test above
        @($script:OZOPinnedModule.Keys | ForEach-Object { $_ + " " + $script:OZOPinnedModule[$_].Version + " " + $script:OZOPinnedModule[$_].Tag }) | Should -Be @("OZO 1.11.0 v1.11.0", "OZOLogger 1.2.2 v1.2.2", "OZOFiles 1.4.0 v1.4.0")
        # The modules loaded in this session are those versions, from the tagged copies
        ForEach ($ModuleName in @("OZO", "OZOLogger", "OZOFiles")) {
            $Loaded = @(Get-Module -Name $ModuleName)
            $Loaded.Count | Should -Be 1 -Because $ModuleName
            [String]$Loaded[0].Version | Should -Be $script:OZOPinnedModule[$ModuleName].Version
            $Loaded[0].ModuleBase | Should -Be $script:OZOTaggedModuleBase[$ModuleName]
        }
    }
    It "doesn't use the old AD script's OZO checks, which #Requires -RunAsAdministrator covers" {
        $script:Text | Should -Not -Match 'Get-OZOUserInteractive|Test-OZOLocalAdministrator|Test-OZOHyperVAdministrator'
    }
    It "uses the OZO and OZOFiles functions instead of its own copies (1.0.1)" {
        # The module functions are called, unqualified, so that the tests' mocks reach them
        $Called = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() })
        ForEach ($Name in @("Get-OZODesktopUserSid", "Get-OZOUserDownloadsPath", "Resolve-OZOAccountName", "Get-OZOReparsePoint", "Test-OZOZoneIdentifier")) {
            $Called | Should -Contain $Name
        }
        $script:Text | Should -Not -Match '\b(OZO|OZOFiles)\\'
        # The copies, and the CIM and attribute reads they made, are gone
        $Methods = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.FunctionMemberAst] }, $true) | ForEach-Object { $_.Name })
        ForEach ($Name in @("GetDesktopSids", "GetDownloadsDirectory", "GetAccountName", "TestSidFormat", "TestDownloadMark")) {
            $Methods | Should -Not -Contain $Name
        }
        $Called | Should -Not -Contain "Get-CimInstance"
        $Called | Should -Not -Contain "Invoke-CimMethod"
        $script:Text | Should -Not -Match 'GetAttributes|Zone\.Identifier'
    }
    It "passes -ErrorAction Stop to Get-OZOUserDownloadsPath and Get-OZOReparsePoint, so their refusals reach the Catch blocks (1.0.1)" {
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and @("Get-OZOUserDownloadsPath", "Get-OZOReparsePoint") -contains $Node.GetCommandName() }, $true))
        $Calls.Count | Should -Be 2
        ForEach ($Call in $Calls) {
            $ErrorAction = $Call.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "ErrorAction" }
            $Index = [Array]::IndexOf($Call.CommandElements, $ErrorAction)
            $Index | Should -BeGreaterThan 0 -Because $Call.Extent.Text
            $Call.CommandElements[$Index + 1].Extent.Text | Should -Be "Stop" -Because $Call.Extent.Text
        }
    }
    It "sets strict mode" {
        $script:Text | Should -Match '(?m)^Set-StrictMode -Version Latest'
    }
    It "passes -WhatIf:`$false to Test-OZOPath, because -WhatIf run with powershell.exe -File otherwise reaches the module function and the writability check fails" {
        # The Test-OZOPath mock takes no notice of -WhatIf, so check the call in the source
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -eq "Test-OZOPath" }, $true))
        $Calls.Count | Should -Be 1
        $WhatIfArgument = $Calls[0].CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "WhatIf" }
        $WhatIfArgument.Argument.Extent.Text | Should -Be '$false'
    }
    It "passes -ErrorAction Stop to every Hyper-V, Dism, PSDrive, Split-Path and Remove-Item call, so Try/Catch sees non-terminating errors" {
        $HyperVCommands = @("Get-VM", "New-VM", "Set-VM", "Set-VMMemory", "Set-VMProcessor", "New-VHD", "Add-VMHardDiskDrive", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMKeyProtector", "Enable-VMTPM", "Set-VMNetworkAdapter", "Get-VMIntegrationService", "Enable-VMIntegrationService", "Remove-VM", "Get-VMSwitch")
        $Checked = @($HyperVCommands + @("Get-WindowsOptionalFeature", "Get-PSDrive", "Split-Path", "Remove-Item"))
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Checked -contains $Node.GetCommandName() }, $true))
        # Expect 24 calls: each listed command once, except Get-VM (validate, create and roll back) three times, and Set-VMMemory (static and dynamic) and Set-VMFirmware (Secure Boot off and on) twice; the CIM calls moved into the OZO module in 1.0.1
        $Calls.Count | Should -Be 24
        ForEach ($Call in $Calls) {
            $ErrorAction = $Call.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq "ErrorAction" }
            $Index = [Array]::IndexOf($Call.CommandElements, $ErrorAction)
            $Call.CommandElements[$Index + 1].Extent.Text | Should -Be "Stop" -Because $Call.Extent.Text
        }
    }
    It "calls Get-VM and Get-VMSwitch without -Name, which would treat the name as a wildcard pattern" {
        $Calls = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and @("Get-VM", "Get-VMSwitch") -contains $Node.GetCommandName() }, $true))
        $Calls.Count | Should -Be 4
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
    It "has version 1.0.3 and its own GUID, not the old scripts' GUIDs" {
        $script:Text | Should -Match '(?m)\.VERSION 1\.0\.3\r?$'
        $script:Text | Should -Match '\.GUID 3e6c6c4d-84ce-4315-997c-4152c50117f2'
        $script:Text | Should -Not -Match '15911562-b8c2-4cdc-bd8c-cdbe3265f746|e2071482-27a4-415c-b3db-43d5351d24bb'
    }
    It "points <_> at the OZO-Lab-Create-VMs repository" -ForEach @("LICENSEURI", "PROJECTURI", "RELEASENOTES") {
        $script:Text | Should -Match ("(?m)\." + $_ + " https://github\.com/onezeroone-dev/OZO-Lab-Create-VMs(/\S*)?\r?$")
    }
    It "has the author and company lines, and the GPL-3.0-only copyright line (1.0.3)" {
        $script:Text | Should -Match '\.AUTHOR Andy Lievertz <alievertz@onezeroone\.dev>'
        $script:Text | Should -Match '\.COMPANYNAME One Zero One'
        $script:Text | Should -Match ('(?m)^    \.COPYRIGHT ' + [Regex]::Escape('Copyright (C) 2026 Andy Lievertz. Released under the GNU General Public License, version 3 only (GPL-3.0-only).') + '\r?$')
    }
    It "leaves .EXTERNALMODULEDEPENDENCIES empty, because the modules are in the PowerShell Gallery and #Requires carries them" {
        # Publish-Script leaves the modules named in .EXTERNALMODULEDEPENDENCIES out of the published dependencies, so Install-Script wouldn't install them
        $Field = @($script:Text -split '\r?\n' | Where-Object { $_ -match '^\s*\.EXTERNALMODULEDEPENDENCIES\b' })
        $Field.Count | Should -Be 1
        $Field[0].Trim() | Should -BeExactly ".EXTERNALMODULEDEPENDENCIES"
        # Every module the script needs must then be in #Requires, which is where Publish-Script reads the dependencies from
        @($script:Ast.ScriptRequirements.RequiredModules.Name | Sort-Object) | Should -Be @("OZO", "OZOFiles", "OZOLogger")
    }
}

Describe "Parameters and help" {
    BeforeAll {
        $script:Help = Get-Help -Name $script:ScriptUnderTest -Full
        $script:Command = Get-Command -Name $script:ScriptUnderTest
        $script:ParamBlock = $script:Ast.ParamBlock
    }
    It "supports ShouldProcess with ConfirmImpact Medium and defaults to the All parameter set, which creates both labs" {
        $Binding = $script:ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq "CmdletBinding" }
        ($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "SupportsShouldProcess" }).Argument.Extent.Text | Should -Be '$true'
        ($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "ConfirmImpact" }).Argument.Value | Should -Be "Medium"
        ($Binding.NamedArguments | Where-Object { $_.ArgumentName -eq "DefaultParameterSetName" }).Argument.Value | Should -Be "All"
    }
    It "has exactly the All, AD, Both and Linux parameter sets, with the switches mandatory where they appear" {
        @($script:Command.ParameterSets.Name | Sort-Object) | Should -Be @("AD", "All", "Both", "Linux")
        ForEach ($Pair in @(@("AD", "AD"), @("Linux", "Linux"), @("Both", "AD"), @("Both", "Linux"))) {
            $Parameter = ($script:Command.ParameterSets | Where-Object { $_.Name -eq $Pair[0] }).Parameters | Where-Object { $_.Name -eq $Pair[1] }
            $Parameter.IsMandatory | Should -BeTrue -Because ($Pair -join ":")
        }
        @(($script:Command.ParameterSets | Where-Object { $_.Name -eq "All" }).Parameters.Name | Where-Object { @("AD", "Linux") -contains $_ }).Count | Should -Be 0
    }
    It "puts <Name> in <Sets>" -ForEach @(
        @{ Name = "AD"; Sets = "AD,Both" }
        @{ Name = "Linux"; Sets = "Both,Linux" }
        @{ Name = "ClientISOPath"; Sets = "AD,All,Both" }
        @{ Name = "ServerISOPath"; Sets = "AD,All,Both" }
        @{ Name = "AlmaLinuxISOPath"; Sets = "All,Both,Linux" }
        @{ Name = "DebianISOPath"; Sets = "All,Both,Linux" }
        @{ Name = "HyperVSwitch"; Sets = "AD,All,Both,Linux" }
        @{ Name = "VHDXDir"; Sets = "AD,All,Both,Linux" }
    ) {
        (@($script:Command.ParameterSets | Where-Object { $_.Parameters.Name -contains $Name } | ForEach-Object { $_.Name } | Sort-Object) -join ",") | Should -Be $Sets
    }
    It "defaults <Name> to <Default>, keeping the old scripts' parameter names" -ForEach @(
        @{ Name = "HyperVSwitch"; Default = '"OZO Lab NAT"' }
        @{ Name = "VHDXDir"; Default = '(Join-Path -Path $Env:ProgramData -ChildPath "Microsoft\Windows\Virtual Hard Disks")' }
    ) {
        $Parameter = $script:ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq $Name }
        $Parameter.DefaultValue.Extent.Text | Should -Be $Default
    }
    It "has no parameter default for <Name>, and its help gives the default folder and file names that the script uses" -ForEach @(
        @{ Name = "ClientISOPath"; Files = @("OZO-AD-Lab-Windows-Client.iso") }
        @{ Name = "ServerISOPath"; Files = @("OZO-AD-Lab-Windows-Server.iso") }
        @{ Name = "AlmaLinuxISOPath"; Files = @("OZO-Linux-Lab-AlmaLinux.iso", "AlmaLinux-10.3-x86_64-boot.iso", "almalinux.iso") }
        @{ Name = "DebianISOPath"; Files = @("OZO-Linux-Lab-Debian.iso", "debian-13.8.0-amd64-netinst.iso", "debian.iso") }
    ) {
        # The default depends on who is signed in to the desktop, so the Main class sets it; a default here would be a second, wrong answer
        $Parameter = $script:ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq $Name }
        $Parameter.DefaultValue | Should -BeNullOrEmpty
        $HelpText = (($script:Help.parameters.parameter | Where-Object { $_.name -eq $Name }).description | Out-String) -replace '\s+', ' '
        $HelpText | Should -Match ([Regex]::Escape("The default is " + $Files[0] + " in the Downloads folder of the account signed in to the desktop"))
        $HelpText | Should -Not -Match "UserProfile"
        # The same names, in the same order, are in the help and in the script's list of defaults
        $Positions = @(ForEach ($File in $Files) { $HelpText.IndexOf($File, [System.StringComparison]::Ordinal) })
        $Positions | Should -Not -Contain -1
        $Positions | Should -Be @($Positions | Sort-Object)
        $script:Text | Should -Match ([Regex]::Escape(($Name -replace 'ISOPath$', '') + ' = @("' + ($Files -join '","') + '")'))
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
    It "ends .NOTES with the copyright and GPL-3.0-only notice, version 3 only and never 'or later', and nothing after it, because a Gallery install has no LICENSE file (1.0.3)" {
        $Notes = ($script:Help.alertSet | Out-String) -replace '\s+', ' '
        # The licence paragraph is the last one, starting at its copyright line
        $Index = $Notes.LastIndexOf("Copyright (C)")
        $Index | Should -BeGreaterThan 0
        # A comment directly after the help block leaks into .NOTES; a blank line must separate them, so the notice ends the notes
        $Notes.Substring($Index).Trim() | Should -BeExactly 'Copyright (C) 2026 Andy Lievertz. SPDX-License-Identifier: GPL-3.0-only. This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 only. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See https://www.gnu.org/licenses/gpl-3.0.html for details.'
        $Notes | Should -Not -Match 'any later version|GPL-3\.0-or-later|GPL-2\.0|old-licenses|version 2'
    }
    It "says in .NOTES exactly which module versions the script requires, never 'or later' (1.0.3)" {
        $Notes = ($script:Help.alertSet | Out-String) -replace '\s+', ' '
        $Notes | Should -Match ([Regex]::Escape("It requires exactly these module versions: OZO 1.11.0, OZOLogger 1.2.2 and OZOFiles 1.4.0."))
        $Notes | Should -Not -Match 'or later'
        # No other version of the three modules is named anywhere in the help
        $script:Text.Substring(0, $script:Text.IndexOf("# Parameters")) | Should -Not -Match '1\.10\.0|1\.3\.0'
    }
    It "says in the README's License section that the script is GPL-3.0-only, with version 3's warranty sections, never 'or later' (1.0.3)" {
        $Readme = [System.IO.File]::ReadAllText((Join-Path -Path $PSScriptRoot -ChildPath "..\..\README.md"))
        # Should -Match doesn't set $Matches here, so match with .NET
        $Match = [Regex]::Match($Readme, '(?ms)^## License\r?\n(.*?)^## ')
        $Match.Success | Should -BeTrue
        $Section = $Match.Groups[1].Value
        $Section | Should -Match '(?m)^Copyright \(C\) 2026 Andy Lievertz\.\r?$'
        $Section | Should -Match ([Regex]::Escape('released under the [GNU General Public License, version 3 only (GPL-3.0-only)](LICENSE)'))
        $Section | Should -Match 'see sections 15 and 16 of the licence'
        $Section | Should -Not -Match 'or later|any later version|GPL-3\.0-or-later|GPL-2\.0-only\)\]|sections 11 and 12|All rights reserved'
    }
    It "has a LICENSE file that is the unmodified GNU General Public License, version 3 (gnu.org's gpl-3.0.txt) (1.0.3)" {
        $License = [System.IO.File]::ReadAllText((Join-Path -Path $PSScriptRoot -ChildPath "..\..\LICENSE")).Replace("`r`n", "`n")
        $License | Should -Match '\A\s*GNU GENERAL PUBLIC LICENSE\n\s*Version 3, 29 June 2007\n'
        # SHA-256 of https://www.gnu.org/licenses/gpl-3.0.txt with LF line endings; the checkout has CRLF (.gitattributes)
        $Sha = [System.Security.Cryptography.SHA256]::Create()
        $Hash = -join @($Sha.ComputeHash([System.Text.Encoding]::ASCII.GetBytes($License)) | ForEach-Object { $_.ToString("x2") })
        $Sha.Dispose()
        $Hash | Should -Be "3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986"
    }
    It "documents the <_> parameter" -ForEach @("AD", "Linux", "ClientISOPath", "ServerISOPath", "AlmaLinuxISOPath", "DebianISOPath", "HyperVSwitch", "VHDXDir", "WhatIf", "Confirm") {
        $Name = $_
        $Parameter = $script:Help.parameters.parameter | Where-Object { $_.name -eq $Name }
        ($Parameter.description | Out-String).Trim() | Should -Not -BeNullOrEmpty
    }
    It "has a HelpMessage that matches the first sentence of the .PARAMETER help for <_>" -ForEach @("AD", "Linux", "ClientISOPath", "ServerISOPath", "AlmaLinuxISOPath", "DebianISOPath", "HyperVSwitch", "VHDXDir") {
        $Name = $_
        $Parameter = $script:ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq $Name }
        # A parameter in several sets has one Parameter attribute per set; each must carry the same HelpMessage
        $Attributes = @($Parameter.Attributes | Where-Object { $_.TypeName.Name -eq "Parameter" })
        $HelpMessages = @($Attributes | ForEach-Object { ($_.NamedArguments | Where-Object { $_.ArgumentName -eq "HelpMessage" }).Argument.Value })
        $HelpMessages.Count | Should -Be $Attributes.Count
        @($HelpMessages | Sort-Object -Unique).Count | Should -Be 1
        $HelpMessage = $HelpMessages[0]
        $HelpText = (($script:Help.parameters.parameter | Where-Object { $_.name -eq $Name }).description | Out-String).Trim()
        # A missing HelpMessage would make the pattern "*", which matches anything
        $HelpMessage | Should -Not -BeNullOrEmpty
        $HelpText | Should -BeLike ([WildcardPattern]::Escape($HelpMessage) + "*")
    }
}

Describe "Parameter sets" {
    BeforeAll {
        # Write a probe with the script's CmdletBinding and parameter block that only reports the parameter set it bound to, so binding can be tested without running anything
        $Attributes = ($script:ParamBlock.Attributes | ForEach-Object { $_.Extent.Text }) -join "`r`n"
        $script:ProbePath = Join-Path -Path $TestDrive -ChildPath "ParameterSetProbe.ps1"
        Set-Content -LiteralPath $script:ProbePath -Value ($Attributes + "`r`n" + $script:ParamBlock.Extent.Text + "`r`n" + '$PSCmdlet.ParameterSetName')
        # Invoke-OZOProbe function; runs the probe in a -NonInteractive child process of this edition, because a missing mandatory switch would otherwise prompt and wait for input
        Function Invoke-OZOProbe {
            Param ([String[]]$Arguments)
            $Shell = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
            $Name = [Guid]::NewGuid().Guid
            $ErrorFile = Join-Path -Path $TestDrive -ChildPath ($Name + ".err")
            $OutputFile = Join-Path -Path $TestDrive -ChildPath ($Name + ".out")
            $Process = Start-Process -FilePath $Shell -ArgumentList (@("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", ('"' + $script:ProbePath + '"')) + $Arguments) -NoNewWindow -PassThru -RedirectStandardError $ErrorFile -RedirectStandardOutput $OutputFile
            # Windows PowerShell 5.1 reports a null ExitCode unless the process handle is read while the process runs
            $null = $Process.Handle
            $Process.WaitForExit(60000) | Should -BeTrue
            # Windows PowerShell 5.1 wraps the error text at the console width, so collapse the whitespace
            [PSCustomObject]@{
                ExitCode = $Process.ExitCode
                Output   = ([System.IO.File]::ReadAllText($OutputFile)).Trim()
                Error    = ([System.IO.File]::ReadAllText($ErrorFile)) -replace '\s+', ' '
            }
        }
    }
    It "resolves <Case> to the <Set> parameter set" -ForEach @(
        @{ Case = "no arguments"; Arguments = @(); Set = "All" }
        @{ Case = "only -HyperVSwitch and -VHDXDir"; Arguments = @("-HyperVSwitch", "S", "-VHDXDir", "C:\V"); Set = "All" }
        @{ Case = "an AD ISO and a Linux ISO without a switch"; Arguments = @("-ClientISOPath", "C:\c.iso", "-DebianISOPath", "C:\d.iso"); Set = "All" }
        @{ Case = "-AD and -Linux"; Arguments = @("-AD", "-Linux"); Set = "Both" }
        @{ Case = "-AD -Linux with every ISO"; Arguments = @("-AD", "-Linux", "-ClientISOPath", "C:\c.iso", "-ServerISOPath", "C:\s.iso", "-AlmaLinuxISOPath", "C:\a.iso", "-DebianISOPath", "C:\d.iso"); Set = "Both" }
        @{ Case = "-AD alone"; Arguments = @("-AD"); Set = "AD" }
        @{ Case = "-AD with an AD ISO"; Arguments = @("-AD", "-ServerISOPath", "C:\s.iso"); Set = "AD" }
        @{ Case = "-Linux alone"; Arguments = @("-Linux"); Set = "Linux" }
        @{ Case = "-Linux with a Linux ISO"; Arguments = @("-Linux", "-AlmaLinuxISOPath", "C:\a.iso"); Set = "Linux" }
    ) {
        $Probe = Invoke-OZOProbe -Arguments $Arguments
        $Probe.Error.Trim() | Should -BeNullOrEmpty
        $Probe.ExitCode | Should -Be 0
        $Probe.Output | Should -Be $Set
    }
    It "rejects <Case> without prompting" -ForEach @(
        @{ Case = "a Linux ISO with -AD"; Arguments = @("-AD", "-AlmaLinuxISOPath", "C:\x.iso") }
        @{ Case = "a Debian ISO with -AD"; Arguments = @("-AD", "-DebianISOPath", "C:\x.iso") }
        @{ Case = "an AD ISO with -Linux"; Arguments = @("-Linux", "-ClientISOPath", "C:\x.iso") }
        @{ Case = "an AD Server ISO with -Linux"; Arguments = @("-Linux", "-ServerISOPath", "C:\x.iso") }
    ) {
        # The Both set is the only one with both parameters, and it needs the other switch, so binding fails on the missing switch
        $Probe = Invoke-OZOProbe -Arguments $Arguments
        $Probe.ExitCode | Should -BeGreaterThan 0
        $Probe.Output | Should -BeNullOrEmpty
        $Probe.Error | Should -Match "missing mandatory parameters|Parameter set cannot be resolved"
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
    It "treats a path that can't be checked for a link as a problem, and a missing file or folder as none" {
        $Missing = Join-Path -Path $TestDrive -ChildPath "missing.iso"
        $MissingFolder = Join-Path -Path $TestDrive -ChildPath "missing\missing.iso"
        $Problems = & {
            . $script:ScriptUnderTest -Linux
            ForEach ($Path in @("C:\a|b.iso", $Missing, $MissingFolder)) { [Main]::GetLinkProblem($Path) }
        }
        $Problems[0] | Should -Match "^can't be checked for a link \(.+\)$"
        $Problems[1] | Should -BeExactly ""
        $Problems[2] | Should -BeExactly ""
    }
    It "names the data disks so they can't collide with the OS disk" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        $VM = & {
            . $script:ScriptUnderTest @Parameters
            [OZOLabVM]::new([PSCustomObject]@{ VMName = "Example"; ProcessorCount = 1; MemoryBytes = 1GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 1GB; DataDiskCount = 2; DataDiskBytes = 1GB; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = "C:\Example.iso"; FallbackISOPaths = @(); ISOProblem = ""; ISOIsDefault = $false }, "Linux", "Switch", "C:\VHDX", (New-OZOTestLogger))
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
