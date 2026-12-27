BeforeAll {
    # Load the test doubles and write the script copy that runs unelevated
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestDoubles.ps1")
    $script:ScriptUnderTest = New-OZOScriptUnderTest
    $script:PrerequisitesURL = "https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/"
    # Make every unmocked Hyper-V command throw, then check that the specific mocks reach the class methods before any test runs
    Add-OZOTestFailClosedMock
    Add-OZOTestMock
    Assert-OZOTestMockReach -Path $script:ScriptUnderTest
    # Get-Result function; returns the result for one VM
    Function Get-Result {
        Param ([Object[]]$Results, [String]$VMName)
        $Results | Where-Object { $_.VMName -eq $VMName }
    }
    # The warning that ends every Linux next step, whole
    $script:LinuxISOCaution = " Caution: an ISO made by ozo-lab-customize-isos installs by itself after 60 seconds, and erases the VM's first disk (the OS disk, not the data disks) without asking. A stock ISO erases nothing until you enter the install options by hand."
    # Invoke-LinuxNextStepCase function; runs one Linux next-step case (existing VMs skipped, Debian optionally failing) and checks every next-step message
    Function Invoke-LinuxNextStepCase {
        Param ([String]$Mode, [String[]]$Existing, [String]$Failure, [String[]]$Expected)
        $Parameters = New-OZOTestEnvironment -Mode $Mode
        ForEach ($ExistingVM in $Existing) {
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $ExistingVM })
        }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        # Prove the case set up what it claims: the existing VMs were skipped, Debian failed if asked, and the rest of the Linux lab was created
        $FailedCount = 0
        If ($Failure -ne "None") {
            $FailedCount = 1
            (Get-Result -Results $Results -VMName "OZO Linux Lab Debian").Status | Should -Be $Failure
            $LASTEXITCODE | Should -Be 1
        } Else {
            $LASTEXITCODE | Should -Be 0
        }
        @($Results | Where-Object { $_.Lab -eq "Linux" -and $_.Status -eq "Skipped" }).Count | Should -Be $Existing.Count
        @($Results | Where-Object { $_.Lab -eq "Linux" -and $_.Status -eq "Created" }).Count | Should -Be (2 - $Existing.Count - $FailedCount)
        # Every next-step message of any lab or wording, compared whole and in order: only the AD cue (when the AD lab was built) and the expected Linux text
        [String[]] $AllExpected = @()
        If ($Mode -eq "All") {
            $AllExpected += "Next, start 'OZO AD Lab Windows AD Domain Controller', then 'OZO AD Lab Windows Client' (or both together; the client waits up to 45 minutes for the domain controller)."
        }
        ForEach ($Text in $Expected) { $AllExpected += ($Text + $script:LinuxISOCaution) }
        [String[]] $NextSteps = @(Get-OZOTestLogMessage -Level Information | Where-Object { $_ -notmatch '^(Process starting \(.+\)\.|Process complete\.|OZO (AD|Linux) Lab [^:]+: (Created\. Created\.|Skipped\. VM already exists; skipping\.))$' })
        $NextSteps.Count | Should -Be $AllExpected.Count
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
        If ($AllExpected.Count -gt 0) {
            $NextSteps | Should -Be $AllExpected
        }
    }
}

AfterAll {
    # Remove the global fake environment
    Remove-OZOTestState
}

# Each lab's build sheet, as the tests expect it; the AD values come from the old ozo-ad-lab-create-vms.ps1:62-63,173-189
Describe "ozo-lab-create-vms -<Mode>" -ForEach @(
    @{
        Mode = "Linux"
        FullSizeGB = 180
        SecondSizeGB = 60
        VMs = @(
            @{ TargetVM = "OZO Linux Lab AlmaLinux"; ISOKey = "AlmaLinuxISOPath"; Cpu = 4; Memory = 12GB; MinMemory = 0; BufferPercent = 0; OSDisk = 80GB; DataCount = 4; Nested = $true; MacSpoof = "On"; SecureBoot = "Off"; Template = ""; TPM = $false; Guard = "On" }
            @{ TargetVM = "OZO Linux Lab Debian"; ISOKey = "DebianISOPath"; Cpu = 2; Memory = 4GB; MinMemory = 0; BufferPercent = 0; OSDisk = 40GB; DataCount = 2; Nested = $false; MacSpoof = "Off"; SecureBoot = "Off"; Template = ""; TPM = $false; Guard = "On" }
        )
        RollbackCommands = @("Set-VM", "Set-VMMemory", "Set-VMProcessor", "New-VHD", "Add-VMHardDiskDrive", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMNetworkAdapter", "Get-VMIntegrationService", "Enable-VMIntegrationService")
    }
    @{
        Mode = "AD"
        FullSizeGB = 256
        SecondSizeGB = 128
        VMs = @(
            @{ TargetVM = "OZO AD Lab Windows AD Domain Controller"; ISOKey = "ServerISOPath"; Cpu = 1; Memory = 2GB; MinMemory = 512MB; BufferPercent = 5; OSDisk = 128GB; DataCount = 0; Nested = $false; MacSpoof = "Off"; SecureBoot = "On"; Template = "MicrosoftWindows"; TPM = $true; Guard = "Off" }
            @{ TargetVM = "OZO AD Lab Windows Client"; ISOKey = "ClientISOPath"; Cpu = 2; Memory = 4GB; MinMemory = 512MB; BufferPercent = 5; OSDisk = 128GB; DataCount = 0; Nested = $false; MacSpoof = "Off"; SecureBoot = "On"; Template = "MicrosoftWindows"; TPM = $true; Guard = "On" }
        )
        RollbackCommands = @("Set-VM", "Set-VMMemory", "Set-VMProcessor", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMKeyProtector", "Enable-VMTPM", "Set-VMNetworkAdapter", "Get-VMIntegrationService", "Enable-VMIntegrationService")
    }
) {
    BeforeEach {
        # Reset the fake environment and create a fresh folder with the lab's ISOs
        Add-OZOTestMock
        $script:Parameters = New-OZOTestEnvironment -Mode $Mode
        $script:First = $VMs[0].TargetVM
        $script:Second = $VMs[1].TargetVM
    }

    Describe "Creating both VMs" {
        BeforeEach {
            # Run the script once; keep its results and the VHDX folder
            $script:Results = @(& $script:ScriptUnderTest @script:Parameters)
            $script:VHDXDir = $script:Parameters.VHDXDir
        }
        It "writes one Created result object per VM, in build-sheet order" {
            $script:Results.Count | Should -Be 2
            $script:Results.VMName | Should -Be @($script:First, $script:Second)
            $script:Results.Status | Should -Be @("Created", "Created")
            Get-OZOTestLogMessage -Level Error | Should -BeNullOrEmpty
        }
        It "keeps the output shape: the OZOLabVMResult type name and the property names in order" {
            # Callers depend on this shape after 1.0.0; change it only in a compatible way
            $script:Results[0].PSObject.TypeNames[0] | Should -Be "OZOLabVMResult"
            @($script:Results[0].PSObject.Properties.Name) | Should -Be @("VMName", "Lab", "Status", "ProcessorCount", "MemoryBytes", "DynamicMemory", "NestedVirtualization", "SecureBoot", "HyperVSwitch", "ISOPath", "OSDiskPath", "DataDiskPaths", "Messages")
            , $script:Results[0].DataDiskPaths | Should -BeOfType [String[]]
            , $script:Results[0].Messages | Should -BeOfType [String[]]
        }
        It "reports the build-sheet values and paths for <TargetVM>" -ForEach $VMs {
            $Result = Get-Result -Results $script:Results -VMName $TargetVM
            $Result.Lab | Should -Be $Mode
            $Result.ProcessorCount | Should -Be $Cpu
            $Result.MemoryBytes | Should -Be $Memory
            $Result.DynamicMemory | Should -Be ($MinMemory -gt 0)
            $Result.NestedVirtualization | Should -Be $Nested
            $Result.SecureBoot | Should -Be ($SecureBoot -eq "On")
            $Result.HyperVSwitch | Should -Be "OZO [Unit] Test Switch"
            $Result.ISOPath | Should -Be $script:Parameters[$ISOKey]
            $Result.OSDiskPath | Should -Be (Join-Path -Path $script:VHDXDir -ChildPath ($TargetVM + ".vhdx"))
            $Expected = @(For ($Disk = 1; $Disk -le $DataCount; $Disk++) { Join-Path -Path $script:VHDXDir -ChildPath ($TargetVM + " Data " + $Disk + ".vhdx") })
            @($Result.DataDiskPaths) | Should -Be $Expected
        }
        It "never starts a VM" {
            Should -Invoke -CommandName Start-VM -Times 0 -Exactly
        }
        It "creates <TargetVM> as Generation 2 with <Memory> startup bytes, a <OSDisk>-byte OS disk and the switch" -ForEach $VMs {
            $OSDiskPath = Join-Path -Path $script:VHDXDir -ChildPath ($TargetVM + ".vhdx")
            Should -Invoke -CommandName New-VM -Times 1 -Exactly -ParameterFilter {
                $Name -eq $TargetVM -and $Generation -eq 2 -and $MemoryStartupBytes -eq $Memory -and $SwitchName -eq "OZO [Unit] Test Switch" -and $NewVHDPath -eq $OSDiskPath -and $NewVHDSizeBytes -eq $OSDisk
            }
        }
        It "sets <Cpu> vCPUs, start action Nothing, stop action ShutDown, and checkpoints and automatic checkpoints off on <TargetVM>" -ForEach $VMs {
            Should -Invoke -CommandName Set-VM -Times 1 -Exactly -ParameterFilter {
                $Name -eq $TargetVM -and $ProcessorCount -eq $Cpu -and "$AutomaticStartAction" -eq "Nothing" -and "$AutomaticStopAction" -eq "ShutDown" -and "$CheckpointType" -eq "Disabled" -and $AutomaticCheckpointsEnabled -eq $false
            }
        }
        It "sets the memory of <TargetVM>: <Memory> bytes, minimum <MinMemory> (0 means static), buffer <BufferPercent>%" -ForEach $VMs {
            # Determine if the VM has dynamic memory; the data key is BufferPercent, because the mock's -Buffer parameter would hide a key named Buffer
            If ($MinMemory -gt 0) {
                Should -Invoke -CommandName Set-VMMemory -Times 1 -Exactly -ParameterFilter {
                    $VMName -eq $TargetVM -and $DynamicMemoryEnabled -eq $true -and $StartupBytes -eq $Memory -and $MinimumBytes -eq $MinMemory -and $MaximumBytes -eq $Memory -and $Buffer -eq $BufferPercent
                }
            } Else {
                Should -Invoke -CommandName Set-VMMemory -Times 1 -Exactly -ParameterFilter {
                    $VMName -eq $TargetVM -and $DynamicMemoryEnabled -eq $false -and $StartupBytes -eq $Memory -and $null -eq $MinimumBytes -and $null -eq $Buffer
                }
            }
        }
        It "sets nested virtualization to <Nested> and processor compatibility off on <TargetVM>" -ForEach $VMs {
            Should -Invoke -CommandName Set-VMProcessor -Times 1 -Exactly -ParameterFilter {
                $VMName -eq $TargetVM -and $ExposeVirtualizationExtensions -eq $Nested -and $CompatibilityForMigrationEnabled -eq $false
            }
        }
        It "creates and attaches <DataCount> dynamic 10 GB data disks for <TargetVM>" -ForEach $VMs {
            For ($Disk = 1; $Disk -le $DataCount; $Disk++) {
                $DiskPath = Join-Path -Path $script:VHDXDir -ChildPath ($TargetVM + " Data " + $Disk + ".vhdx")
                Should -Invoke -CommandName New-VHD -Times 1 -Exactly -ParameterFilter { $Path -eq $DiskPath -and $SizeBytes -eq 10GB -and $Dynamic.IsPresent }
                Should -Invoke -CommandName Add-VMHardDiskDrive -Times 1 -Exactly -ParameterFilter { $VMName -eq $TargetVM -and $Path -eq $DiskPath -and "$ControllerType" -eq "SCSI" }
            }
            $NotExpected = Join-Path -Path $script:VHDXDir -ChildPath ($TargetVM + " Data " + ($DataCount + 1) + ".vhdx")
            Should -Invoke -CommandName New-VHD -Times 0 -Exactly -ParameterFilter { $Path -eq $NotExpected }
        }
        It "creates only the OS and data disks, and no other files" {
            $DataTotal = $VMs[0].DataCount + $VMs[1].DataCount
            Should -Invoke -CommandName New-VHD -Times $DataTotal -Exactly
            @(Get-ChildItem -LiteralPath $script:VHDXDir -File).Count | Should -Be ($DataTotal + 2)
        }
        It "adds the ISO as a DVD drive, makes it the first boot device and sets Secure Boot <SecureBoot> on <TargetVM>" -ForEach $VMs {
            $ISOPath = $script:Parameters[$ISOKey]
            Should -Invoke -CommandName Add-VMDvdDrive -Times 1 -Exactly -ParameterFilter { $VMName -eq $TargetVM -and $Path -eq $ISOPath -and $Passthru.IsPresent }
            Should -Invoke -CommandName Set-VMFirmware -Times 1 -Exactly -ParameterFilter {
                $VMName -eq $TargetVM -and "$EnableSecureBoot" -eq $SecureBoot -and "$SecureBootTemplate" -eq $Template -and $FirstBootDevice.DvdVMName -eq $TargetVM -and $FirstBootDevice.DvdPath -eq $ISOPath
            }
        }
        It "gives <TargetVM> a virtual TPM: <TPM>, with the key protector set before the TPM is enabled" -ForEach $VMs {
            # Determine if a TPM is expected
            If ($TPM -eq $true) {
                Should -Invoke -CommandName Set-VMKeyProtector -Times 1 -Exactly -ParameterFilter { $VMName -eq $TargetVM -and $NewLocalKeyProtector.IsPresent }
                Should -Invoke -CommandName Enable-VMTPM -Times 1 -Exactly -ParameterFilter { $VMName -eq $TargetVM }
                $Log = @((Get-OZOTestState).CallLog)
                [Array]::IndexOf($Log, "Set-VMKeyProtector " + $TargetVM) | Should -BeLessThan ([Array]::IndexOf($Log, "Enable-VMTPM " + $TargetVM))
            } Else {
                Should -Invoke -CommandName Set-VMKeyProtector -Times 0 -Exactly -ParameterFilter { $VMName -eq $TargetVM }
                Should -Invoke -CommandName Enable-VMTPM -Times 0 -Exactly -ParameterFilter { $VMName -eq $TargetVM }
            }
        }
        It "sets MAC address spoofing <MacSpoof> and DHCP and router guard <Guard> on <TargetVM> (PaulBlart L7)" -ForEach $VMs {
            Should -Invoke -CommandName Set-VMNetworkAdapter -Times 1 -Exactly -ParameterFilter {
                $VMName -eq $TargetVM -and "$MacAddressSpoofing" -eq $MacSpoof -and "$DhcpGuard" -eq $Guard -and "$RouterGuard" -eq $Guard
            }
        }
        It "turns on every integration service of both VMs, read from each VM" {
            ForEach ($VM in $VMs) {
                $Target = $VM.TargetVM
                Should -Invoke -CommandName Get-VMIntegrationService -Times 1 -Exactly -ParameterFilter { $VMName -eq $Target }
            }
            Should -Invoke -CommandName Enable-VMIntegrationService -Times 12 -Exactly
        }
        It "doesn't remove anything" {
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
        }
        It "logs the start, each VM and the end" {
            $Messages = @(Get-OZOTestLogMessage -Level Information)
            $Messages[0] | Should -Be ("Process starting (" + $Mode + " lab).")
            $Messages[-1] | Should -Be "Process complete."
            ($Messages -join "`n") | Should -Match ([Regex]::Escape($script:First + ": Created"))
            ($Messages -join "`n") | Should -Match ([Regex]::Escape($script:Second + ": Created"))
        }
    }

    Describe "Switch fallback" {
        BeforeEach {
            # Use the default switch name, so the fallback runs
            $script:Parameters.Remove("HyperVSwitch")
        }
        It "case <Case>: <Description>" -ForEach @(
            @{ Case = 1; Description = "only OZO Lab NAT exists: uses it"; Switches = @("OZO Lab NAT", "Default Switch"); Bound = $null; Status = "Created"; Used = "OZO Lab NAT"; Pattern = $null }
            @{ Case = 2; Description = "only OZO AD Lab NAT exists: uses it and logs that"; Switches = @("OZO AD Lab NAT"); Bound = $null; Status = "Created"; Used = "OZO AD Lab NAT"; Pattern = "Using the existing switch 'OZO AD Lab NAT'" }
            @{ Case = 3; Description = "both exist: stops and asks for -HyperVSwitch (the human's decision)"; Switches = @("OZO Lab NAT", "OZO AD Lab NAT"); Bound = $null; Status = "Invalid"; Used = $null; Pattern = "Choose one with -HyperVSwitch" }
            @{ Case = 4; Description = "neither exists: names OZO Lab NAT and the prerequisites"; Switches = @("Default Switch"); Bound = $null; Status = "Invalid"; Used = $null; Pattern = "switch 'OZO Lab NAT' was not found. Run ozo-lab-implement-prerequisites -Installation" }
            @{ Case = 5; Description = "an explicit missing name doesn't fall back to OZO AD Lab NAT"; Switches = @("OZO AD Lab NAT"); Bound = "Missing Switch"; Status = "Invalid"; Used = $null; Pattern = "switch 'Missing Switch' was not found" }
            @{ Case = 6; Description = "an explicit OZO AD Lab NAT works while both exist"; Switches = @("OZO Lab NAT", "OZO AD Lab NAT"); Bound = "OZO AD Lab NAT"; Status = "Created"; Used = "OZO AD Lab NAT"; Pattern = $null }
            @{ Case = 7; Description = "an explicit OZO Lab NAT works while both exist"; Switches = @("OZO Lab NAT", "OZO AD Lab NAT"); Bound = "OZO Lab NAT"; Status = "Created"; Used = "OZO Lab NAT"; Pattern = $null }
            @{ Case = 8; Description = "a name that only starts with the lab switch name isn't the lab switch"; Switches = @("OZO Lab NAT Old"); Bound = $null; Status = "Invalid"; Used = $null; Pattern = "switch 'OZO Lab NAT' was not found" }
        ) {
            (Get-OZOTestState).Switches = $Switches
            # Determine if a switch name is given
            If ($null -ne $Bound) { $script:Parameters.HyperVSwitch = $Bound }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @($Status, $Status)
            # Determine if the VMs were created
            If ($null -ne $Used) {
                $Results.HyperVSwitch | Should -Be @($Used, $Used)
                Should -Invoke -CommandName New-VM -Times 2 -Exactly -ParameterFilter { $SwitchName -eq $Used }
            } Else {
                Should -Invoke -CommandName New-VM -Times 0 -Exactly
                ($Results[0].Messages -join " ") | Should -Match ([Regex]::Escape($script:PrerequisitesURL))
            }
            # Determine if a message is expected
            If ($null -ne $Pattern) {
                ((Get-OZOTestLogMessage) -join " ") | Should -Match ([Regex]::Escape($Pattern))
            }
        }
    }

    Describe "Skipping and per-VM checks" {
        It "skips an existing VM and still creates the other" {
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $script:First })
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $script:First).Status | Should -Be "Skipped"
            (Get-Result -Results $Results -VMName $script:Second).Status | Should -Be "Created"
            Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $script:First }
            Should -Invoke -CommandName New-VM -Times 1 -Exactly -ParameterFilter { $Name -eq $script:Second }
            # The existing VM is left exactly as it was
            (Get-OZOTestState).VMs.Name | Should -Be @($script:First, $script:Second)
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            ForEach ($Command in @("Set-VM", "Set-VMMemory", "Set-VMProcessor", "Add-VMHardDiskDrive", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMNetworkAdapter", "Set-VMKeyProtector", "Enable-VMTPM", "Get-VMIntegrationService")) {
                Should -Invoke -CommandName $Command -Times 0 -Exactly -ParameterFilter { $PesterBoundParameters.VMName -eq $script:First -or $PesterBoundParameters.Name -eq $script:First }
            }
            Get-OZOTestLogMessage -Level Error | Should -BeNullOrEmpty
        }
        It "doesn't treat a VM whose name only starts with the lab VM name as the lab VM" {
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = ($script:First + " Old") })
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $script:First).Status | Should -Be "Created"
        }
        It "marks a VM invalid when its ISO is missing and still creates the other" {
            Remove-Item -LiteralPath $script:Parameters[$VMs[1].ISOKey]
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Second = Get-Result -Results $Results -VMName $script:Second
            $Second.Status | Should -Be "Invalid"
            ($Second.Messages -join " ") | Should -Match "Cannot find the ISO"
            (Get-Result -Results $Results -VMName $script:First).Status | Should -Be "Created"
            Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $script:Second }
            ((Get-OZOTestLogMessage -Level Error) -join " ") | Should -Match ([Regex]::Escape($script:Second + ": Invalid"))
        }
        It "marks a VM invalid when its OS VHDX file already exists, leaves that file alone and never deletes it (old AD rollback defect)" {
            $Existing = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($script:First + ".vhdx")
            Set-Content -LiteralPath $Existing -Value "keep me"
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $script:First
            $First.Status | Should -Be "Invalid"
            ($First.Messages -join " ") | Should -Match "already exists"
            Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $script:First }
            Get-Content -LiteralPath $Existing | Should -Be "keep me"
            (Get-Result -Results $Results -VMName $script:Second).Status | Should -Be "Created"
        }
        It "marks both VMs invalid when the VM list can't be read" {
            Mock -CommandName Get-VM -MockWith { Write-Error -Message "Injected Get-VM failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @("Invalid", "Invalid")
            ($Results[0].Messages -join " ") | Should -Match "Injected Get-VM failure"
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
        }
    }

    Describe "Environment checks" {
        It "creates nothing and points to the prerequisites when <Case>" -ForEach @(
            @{ Case = "the Hyper-V feature is disabled"; Setup = { (Get-OZOTestState).FeatureState = "Disabled" }; Pattern = "Hyper-V feature is not enabled" }
            @{ Case = "the Hyper-V feature is pending a restart (state, not presence; old AD defect)"; Setup = { (Get-OZOTestState).FeatureState = "EnablePending" }; Pattern = "Hyper-V feature is not enabled" }
            @{ Case = "the Hyper-V feature can't be read"; Setup = { Mock -CommandName Get-WindowsOptionalFeature -MockWith { Write-Error -Message "Injected feature failure" } }; Pattern = "Unable to check the Hyper-V feature" }
            @{ Case = "the switch is missing"; Setup = { (Get-OZOTestState).Switches = @("Default Switch") }; Pattern = "switch 'OZO \[Unit] Test Switch' was not found" }
            @{ Case = "the switches can't be listed"; Setup = { Mock -CommandName Get-VMSwitch -MockWith { Write-Error -Message "Injected switch failure" } }; Pattern = "Unable to list the Hyper-V switches" }
        ) {
            . $Setup
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @("Invalid", "Invalid")
            ($Results[0].Messages -join " ") | Should -Match $Pattern
            ($Results[0].Messages -join " ") | Should -Match ([Regex]::Escape($script:PrerequisitesURL))
            ((Get-OZOTestLogMessage -Level Error) -join " ") | Should -Match $Pattern
            Should -Invoke -CommandName Get-VM -Times 0 -Exactly
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
            Should -Invoke -CommandName New-VHD -Times 0 -Exactly
        }
        It "creates nothing when the VHDX folder isn't writable" {
            (Get-OZOTestState).Writable = $false
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @("Invalid", "Invalid")
            ($Results[1].Messages -join " ") | Should -Match "is not writable"
            Should -Invoke -CommandName Test-OZOPath -Times 1 -Exactly -ParameterFilter { $Path -eq $script:Parameters.VHDXDir -and $Writable.IsPresent }
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
        }
        It "creates nothing when -VHDXDir is a file, which the writability check alone would pass<Case> (1.0.3)" -ForEach @(
            @{ Case = ""; Extra = @{} }
            @{ Case = ", with -WhatIf"; Extra = @{ WhatIf = $true } }
        ) {
            # The mocked Test-OZOPath answers True, as the real one in OZOFiles 1.4.0 does for a file that can be opened for writing; before the fix both VMs went on to New-VM, or were Declined under -WhatIf
            $File = Join-Path -Path $script:Parameters.VHDXDir -ChildPath "OZO.Test.NotAFolder.txt"
            [System.IO.File]::WriteAllText($File, "keep me")
            $script:Parameters.VHDXDir = $File
            # Reset the exit code, so the test sees only its own run's exit code; the test before this one leaves 1
            $global:LASTEXITCODE = -1
            $Results = @(& $script:ScriptUnderTest @script:Parameters @Extra)
            $Results.Status | Should -Be @("Invalid", "Invalid")
            $Expected = "The VHDX folder '" + $File + "' is a file, not a folder."
            ForEach ($Result in $Results) { $Result.Messages | Should -Be @($Expected) }
            @(Get-OZOTestLogMessage -Level Error | Where-Object { $_ -ceq $Expected }).Count | Should -Be 1
            $LASTEXITCODE | Should -Be 1
            # The writability check was not run for a file, so a file that can't be opened for writing gets this one error and not a second
            Should -Invoke -CommandName Test-OZOPath -Times 0 -Exactly
            # The VMs were never listed, nothing was created and the file is as it was
            Should -Invoke -CommandName Get-VM -Times 0 -Exactly
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
            Should -Invoke -CommandName New-VHD -Times 0 -Exactly
            [System.IO.File]::ReadAllText($File) | Should -BeExactly "keep me"
        }
        It "reports every environment problem at once" {
            (Get-OZOTestState).FeatureState = "Disabled"
            (Get-OZOTestState).Switches = @()
            (Get-OZOTestState).Writable = $false
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results[0].Messages.Count | Should -Be 3
        }
    }

    Describe "Free-space warning" {
        It "warns when the VHDX drive would drop below 50 GB free" {
            # Both VMs at full size need FullSizeGB; that plus 20 GB free leaves 20 GB
            (Get-OZOTestState).FreeBytes = [Int64](($FullSizeGB + 20) * 1GB)
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @("Created", "Created")
            ((Get-OZOTestLogMessage -Level Warning) -join " ") | Should -Match ("\(" + $FullSizeGB + " GB\), 20 GB will be left, below the recommended 50 GB")
        }
        It "counts only the VMs that will be created" {
            # Only the second VM will be created; its size plus 60 GB free leaves 60 GB
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $script:First })
            (Get-OZOTestState).FreeBytes = [Int64](($SecondSizeGB + 60) * 1GB)
            $null = & $script:ScriptUnderTest @script:Parameters
            Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
        }
        It "doesn't warn when exactly 50 GB would be left" {
            (Get-OZOTestState).FreeBytes = [Int64](($FullSizeGB + 50) * 1GB)
            $null = & $script:ScriptUnderTest @script:Parameters
            Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
        }
        It "warns when 1 byte less than 50 GB would be left" {
            (Get-OZOTestState).FreeBytes = [Int64](($FullSizeGB + 50) * 1GB - 1)
            $null = & $script:ScriptUnderTest @script:Parameters
            @(Get-OZOTestLogMessage -Level Warning).Count | Should -Be 1
        }
        It "skips the check for a UNC VHDX folder, which has no drive letter" {
            # The fake New-VM refuses paths outside the TestDrive, so both VMs fail and roll back; only the free-space check matters here
            $script:Parameters.VHDXDir = "\\ozo-unit-test.invalid\share\Virtual Hard Disks"
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            ((Get-OZOTestLogMessage -Level Information) -join " ") | Should -Match ([Regex]::Escape("Unable to check the free space for '\\ozo-unit-test.invalid\share\Virtual Hard Disks'"))
            Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
            Should -Invoke -CommandName Get-PSDrive -Times 0 -Exactly
            ($Results[0].Messages -join " ") | Should -Match "refused a path outside the TestDrive"
        }
        It "doesn't warn when there is enough space" {
            $null = & $script:ScriptUnderTest @script:Parameters
            Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
        }
        It "skips the check without failing when the drive can't be read" {
            Mock -CommandName Get-PSDrive -MockWith { Write-Error -Message "Injected drive failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $Results.Status | Should -Be @("Created", "Created")
            ((Get-OZOTestLogMessage -Level Information) -join " ") | Should -Match "Unable to check the free space"
        }
    }

    Describe "Rollback" {
        It "rolls back the first VM and only its new files when <_> fails" -ForEach $RollbackCommands {
            $Command = $_
            $Target = $script:First
            # Create an unrelated VHDX file that must survive the rollback
            $Unrelated = Join-Path -Path $script:Parameters.VHDXDir -ChildPath "Unrelated.vhdx"
            Set-Content -LiteralPath $Unrelated -Value "keep me"
            # Create VMs that this run didn't create, which must survive too
            $Others = @(($Target + " Old"), "OZO Unrelated VM")
            ForEach ($Other in $Others) { (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Other }) }
            # Fail the step for the first VM only; determine the command, because some need parameter types removed
            If ($Command -eq "Set-VMFirmware") {
                Mock -CommandName $Command -RemoveParameterType FirstBootDevice -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMName -eq $Target }
            } ElseIf ($Command -eq "Enable-VMIntegrationService") {
                Mock -CommandName $Command -RemoveParameterType VMIntegrationService -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMIntegrationService.ServiceVMName -eq $Target }
            } ElseIf ($Command -eq "New-VHD") {
                Mock -CommandName $Command -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Path -like ("*" + $Target + " Data*") }
            } Else {
                Mock -CommandName $Command -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMName -eq $Target -or $Name -eq $Target }
            }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "Failed"
            ($First.Messages -join " ") | Should -Match "Injected failure"
            $First.Messages[-1] | Should -BeExactly "Rolled back: removed the VM and the VHDX files this run created."
            Should -Invoke -CommandName Remove-VM -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.VM.Name -eq $Target -and $Force.IsPresent }
            @(Get-ChildItem -LiteralPath $script:Parameters.VHDXDir -Filter ($Target + "*")).Count | Should -Be 0
            Get-Content -LiteralPath $Unrelated | Should -Be "keep me"
            (Get-OZOTestState).VMs.Name | Should -Be ($Others + @($script:Second))
            ForEach ($VM in $VMs) { Test-Path -LiteralPath $script:Parameters[$VM.ISOKey] | Should -BeTrue }
            ((Get-OZOTestLogMessage -Level Error) -join " ") | Should -Match ([Regex]::Escape($Target + ": Failed"))
            # Check that the second VM is unaffected
            (Get-Result -Results $Results -VMName $script:Second).Status | Should -Be "Created"
            @(Get-ChildItem -LiteralPath $script:Parameters.VHDXDir -Filter ($script:Second + "*")).Count | Should -Be ($VMs[1].DataCount + 1)
        }
        It "removes the VM and the OS disk when New-VM fails after creating them" {
            $Target = $script:First
            Mock -CommandName New-VM -MockWith {
                $null = New-Item -ItemType File -Path $NewVHDPath -Force
                (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Name })
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $Name -eq $Target }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $Target).Status | Should -Be "Failed"
            Should -Invoke -CommandName Remove-VM -Times 1 -Exactly
            Test-Path -LiteralPath (Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")) | Should -BeFalse
        }
        It "doesn't call Remove-VM when New-VM fails before creating the VM" {
            $Target = $script:First
            # Another VM, whose name only starts with the target's, must survive
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = ($Target + " Old") })
            Mock -CommandName New-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Name -eq $Target }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $Target).Status | Should -Be "Failed"
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            $First = Get-Result -Results $Results -VMName $Target
            $First.Messages[-1] | Should -BeExactly "Nothing to roll back: there was no VM or VHDX file from this run to remove."
        }
        It "says what it removed when New-VM fails after creating only <Case>" -ForEach @(
            @{ Case = "the VM"; MakesVM = $true; Expected = "Rolled back: removed the VM this run created." }
            @{ Case = "the OS disk"; MakesVM = $false; Expected = "Rolled back: removed the VHDX files this run created." }
        ) {
            $Target = $script:First
            Mock -CommandName New-VM -MockWith {
                If ($MakesVM -eq $true) {
                    (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Name })
                } Else {
                    $null = New-Item -ItemType File -Path $NewVHDPath -Force
                }
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $Name -eq $Target }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "Failed"
            $First.Messages[-1] | Should -BeExactly $Expected
            Should -Invoke -CommandName Remove-VM -Times ([Int32]$MakesVM) -Exactly
            @(Get-ChildItem -LiteralPath $script:Parameters.VHDXDir -Filter ($Target + "*")).Count | Should -Be 0
        }
        It "doesn't mention VHDX files when the VM can't be removed and there are none" {
            $Target = $script:First
            Mock -CommandName New-VM -MockWith {
                (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Name })
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $Name -eq $Target }
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { throw "Injected removal failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "RollbackFailed"
            $First.Messages[-1] | Should -BeExactly "Unable to remove the VM (Injected removal failure); the VM was left for manual clean-up."
        }
        It "stops without claiming a VHDX file that appears after validation" {
            $Target = $script:First
            # The OS disk is claimed before New-VM, so plant it during the free-space check, which runs between validation and creation
            $Late = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            Mock -CommandName Test-OZOPath -MockWith { $true }
            Mock -CommandName Get-PSDrive -MockWith { Set-Content -LiteralPath $Late -Value "not ours"; [PSCustomObject]@{ Name = $Name; Free = [Int64]500GB } }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "Failed"
            ($First.Messages -join " ") | Should -Match "appeared after validation"
            $First.Messages[-1] | Should -BeExactly "Nothing to roll back: there was no VM or VHDX file from this run to remove."
            Get-Content -LiteralPath $Late | Should -Be "not ours"
            Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $Target }
        }
        It "never removes a VM of the same name that appears after validation, <Case>" -ForEach @(
            @{ Case = "with its VHDX file"; HasFile = $true }
            @{ Case = "when New-VM then fails"; HasFile = $false }
        ) {
            $Target = $script:First
            $Late = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            # Add the VM, and its VHDX file if it has one, during the free-space check, which runs between validation and creation
            Mock -CommandName Get-PSDrive -MockWith {
                If ($HasFile -eq $true) { Set-Content -LiteralPath $Late -Value "not ours" }
                (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Target })
                [PSCustomObject]@{ Name = $Name; Free = [Int64]500GB }
            }
            If ($HasFile -eq $false) {
                Mock -CommandName New-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Name -eq $Target }
            }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            # The VM that appeared, and its file, survive
            (Get-OZOTestState).VMs.Name | Should -Be @($Target, $script:Second)
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            If ($HasFile -eq $true) { Get-Content -LiteralPath $Late | Should -Be "not ours" }
            # This run never tried to create a second VM of that name, and says why
            Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $Target }
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "Failed"
            ($First.Messages -join " ") | Should -Match ([Regex]::Escape("A VM named '" + $Target + "' appeared after validation."))
            $First.Messages[-1] | Should -BeExactly "Nothing to roll back: there was no VM or VHDX file from this run to remove."
            (Get-Result -Results $Results -VMName $script:Second).Status | Should -Be "Created"
        }
        It "never deletes the VHDX file of a VM that appears just before this run claims the name" {
            $Target = $script:First
            $Late = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            $Calls = [System.Collections.Generic.List[Int32]]::new()
            # Get-VM runs once per VM during validation, then as the first VM is created; add the VM and its VHDX file at that third call
            Mock -CommandName Get-VM -MockWith {
                $Calls.Add(1)
                If ($Calls.Count -eq 3) {
                    Set-Content -LiteralPath $Late -Value "not ours"
                    (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Target; Id = [Guid]::NewGuid() })
                }
                (Get-OZOTestState).VMs.ToArray()
            }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $Target).Status | Should -Be "Failed"
            Get-Content -LiteralPath $Late | Should -Be "not ours"
            (Get-OZOTestState).VMs.Name | Should -Be @($Target, $script:Second)
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
        }
        It "removes only its own VM when another of the same name appears after New-VM" {
            $Target = $script:First
            # Record this run's VM, add the other one, then fail
            Mock -CommandName Set-VMMemory -MockWith {
                $OwnVM.Add((Get-OZOTestState).VMs[0])
                (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Target })
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $VMName -eq $Target }
            $OwnVM = [System.Collections.Generic.List[Object]]::new()
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            (Get-Result -Results $Results -VMName $Target).Status | Should -Be "Failed"
            $OwnVM.Count | Should -Be 1
            Should -Invoke -CommandName Remove-VM -Times 1 -Exactly
            (Get-OZOTestState).VMs.Name | Should -Be @($Target, $script:Second)
            (Get-OZOTestState).VMs.Contains($OwnVM[0]) | Should -BeFalse
        }
        It "removes only its own VHDX files when its VM has gone and another has taken the name" {
            $Target = $script:First
            $OSDisk = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            $OwnVM = [System.Collections.Generic.List[Object]]::new()
            $DiskSeen = [System.Collections.Generic.List[Boolean]]::new()
            $OtherVM = [PSCustomObject]@{ Name = $Target; Id = [Guid]::NewGuid() }
            # Take this run's VM away, add the other one, then fail
            Mock -CommandName Set-VMMemory -MockWith {
                $OwnVM.Add((Get-OZOTestState).VMs[0])
                $DiskSeen.Add((Test-Path -LiteralPath $OSDisk))
                (Get-OZOTestState).VMs.RemoveAt(0)
                (Get-OZOTestState).VMs.Add($OtherVM)
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $VMName -eq $Target }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            # Prove the case set up what it claims: the VM taken away was this run's, and its OS disk existed
            $OwnVM.Name | Should -Be @($Target)
            $DiskSeen | Should -Be @($true)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "Failed"
            $First.Messages[-1] | Should -BeExactly "Rolled back: removed the VHDX files this run created."
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            (Get-OZOTestState).VMs.Name | Should -Be @($Target, $script:Second)
            (Get-OZOTestState).VMs.Contains($OtherVM) | Should -BeTrue
            Test-Path -LiteralPath $OSDisk | Should -BeFalse
        }
        It "removes neither VM when New-VM fails and two have the name, so it can't tell which is its own" {
            $Target = $script:First
            $OSDisk = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            Mock -CommandName New-VM -MockWith {
                $null = New-Item -ItemType File -Path $NewVHDPath -Force
                ForEach ($Number in 1..2) { (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Target }) }
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $Name -eq $Target }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "RollbackFailed"
            ($First.Messages -join " ") | Should -Match ([Regex]::Escape("more than one VM is named '" + $Target + "'"))
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            (Get-OZOTestState).VMs.Name | Should -Be @($Target, $Target, $script:Second)
            Test-Path -LiteralPath $OSDisk | Should -BeTrue
        }
        It "reports RollbackFailed and leaves the files when the VM can't be removed" {
            $Target = $script:First
            Mock -CommandName Set-VMMemory -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMName -eq $Target }
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { Write-Error -Message "Injected removal failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "RollbackFailed"
            ($First.Messages -join " ") | Should -Match "Injected removal failure"
            ($First.Messages -join " ") | Should -Match "the VM and these VHDX files were left for manual clean-up: "
            ($First.Messages -join " ") | Should -Not -Match "Rolled back|Nothing to roll back"
            ($First.Messages -join " ") | Should -Match ([Regex]::Escape($Target + ".vhdx"))
            Test-Path -LiteralPath (Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")) | Should -BeTrue
            ((Get-OZOTestLogMessage -Level Error) -join " ") | Should -Match ([Regex]::Escape($Target + ": RollbackFailed"))
            (Get-Result -Results $Results -VMName $script:Second).Status | Should -Be "Created"
        }
        It "reports RollbackFailed when a VHDX file can't be deleted" {
            $Target = $script:First
            Mock -CommandName Set-VMMemory -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMName -eq $Target }
            Mock -CommandName Remove-Item -MockWith { Write-Error -Message "Injected delete failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "RollbackFailed"
            ($First.Messages -join " ") | Should -Match "Injected delete failure"
            # The VM was removed, but none of its files were
            $First.Messages[-1] | Should -BeExactly "Rolled back in part: removed the VM this run created."
            Should -Invoke -CommandName Remove-VM -Times 1 -Exactly
        }
        It "doesn't say it rolled anything back when New-VM creates only the OS disk and that can't be deleted" {
            $Target = $script:First
            $OSDisk = Join-Path -Path $script:Parameters.VHDXDir -ChildPath ($Target + ".vhdx")
            Mock -CommandName New-VM -MockWith {
                $null = New-Item -ItemType File -Path $NewVHDPath -Force
                Write-Error -Message "Injected failure"
            } -ParameterFilter { $Name -eq $Target }
            Mock -CommandName Remove-Item -MockWith { Write-Error -Message "Injected delete failure" }
            $Results = @(& $script:ScriptUnderTest @script:Parameters)
            $First = Get-Result -Results $Results -VMName $Target
            $First.Status | Should -Be "RollbackFailed"
            ($First.Messages -join " ") | Should -Match "Injected failure"
            $First.Messages[-1] | Should -BeExactly ("Unable to delete '" + $OSDisk + "' (Injected delete failure); delete it manually.")
            ($First.Messages -join " ") | Should -Not -Match "Rolled back"
            Should -Invoke -CommandName Remove-VM -Times 0 -Exactly
            Test-Path -LiteralPath $OSDisk | Should -BeTrue
        }
    }

    Describe "WhatIf" {
        It "runs the checks but creates nothing" {
            $Results = @(& $script:ScriptUnderTest @script:Parameters -WhatIf)
            $Results.Status | Should -Be @("Declined", "Declined")
            Should -Invoke -CommandName Get-WindowsOptionalFeature -Times 1 -Exactly
            Should -Invoke -CommandName Test-OZOPath -Times 1 -Exactly
            ForEach ($Command in @("New-VM", "Set-VM", "Set-VMMemory", "Set-VMProcessor", "New-VHD", "Add-VMHardDiskDrive", "Add-VMDvdDrive", "Set-VMFirmware", "Set-VMKeyProtector", "Enable-VMTPM", "Set-VMNetworkAdapter", "Enable-VMIntegrationService", "Remove-VM")) {
                Should -Invoke -CommandName $Command -Times 0 -Exactly
            }
            @(Get-ChildItem -LiteralPath $script:Parameters.VHDXDir).Count | Should -Be 0
        }
        It "still reports an existing VM as skipped" {
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $script:Second })
            $Results = @(& $script:ScriptUnderTest @script:Parameters -WhatIf)
            $Results.Status | Should -Be @("Declined", "Skipped")
        }
        It "names each VM as the ShouldProcess target" {
            # WhatIf messages go to the host, so a transcript is the only way to read them
            $Transcript = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid + ".txt")
            $null = Start-Transcript -LiteralPath $Transcript
            Try {
                $null = & $script:ScriptUnderTest @script:Parameters -WhatIf
            } Finally {
                $null = Stop-Transcript
            }
            $Text = Get-Content -LiteralPath $Transcript -Raw
            $Text | Should -Match ([Regex]::Escape('What if: Performing the operation "Create Hyper-V virtual machine" on target "' + $script:First + '"'))
            $Text | Should -Match ([Regex]::Escape('What if: Performing the operation "Create Hyper-V virtual machine" on target "' + $script:Second + '"'))
        }
        It "creates both VMs with -Confirm:`$false" {
            $Results = @(& $script:ScriptUnderTest @script:Parameters -Confirm:$false)
            $Results.Status | Should -Be @("Created", "Created")
        }
    }

    Describe "Parameter validation" {
        It "rejects an empty ISO path, -HyperVSwitch or -VHDXDir before doing anything" {
            ForEach ($Name in @($VMs[0].ISOKey, $VMs[1].ISOKey, "HyperVSwitch", "VHDXDir")) {
                $Copy = $script:Parameters.Clone()
                $Copy[$Name] = ""
                { & $script:ScriptUnderTest @Copy } | Should -Throw -ErrorId "ParameterArgumentValidationError*" -Because $Name
            }
            Should -Invoke -CommandName New-OZOLogger -Times 0 -Exactly
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
        }
    }
}

Describe "Lab-specific behaviour" {
    BeforeEach {
        Add-OZOTestMock
    }
    It "Linux: deletes the earlier data disks when the third data disk fails" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        Mock -CommandName New-VHD -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Path -like "*AlmaLinux Data 3.vhdx" }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        ($Results | Where-Object { $_.VMName -eq "OZO Linux Lab AlmaLinux" }).Status | Should -Be "Failed"
        Should -Invoke -CommandName New-VHD -Times 2 -Exactly -ParameterFilter { $Path -like "*AlmaLinux Data*" -and $Path -notlike "*Data 3.vhdx" }
        @(Get-ChildItem -LiteralPath $Parameters.VHDXDir -Filter "*AlmaLinux*").Count | Should -Be 0
    }
    It "Linux: says the rollback was partial when only some VHDX files can be deleted" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        Mock -CommandName Add-VMDvdDrive -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $VMName -eq "OZO Linux Lab AlmaLinux" }
        Mock -CommandName Remove-Item -MockWith { [System.IO.File]::Delete("$LiteralPath") }
        Mock -CommandName Remove-Item -MockWith { throw "Injected delete failure" } -ParameterFilter { "$LiteralPath" -like "*AlmaLinux Data 2.vhdx" }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Alma = $Results | Where-Object { $_.VMName -eq "OZO Linux Lab AlmaLinux" }
        $Alma.Status | Should -Be "RollbackFailed"
        $Alma.Messages[-1] | Should -BeExactly "Rolled back in part: removed the VM and some of the VHDX files this run created."
        @(Get-ChildItem -LiteralPath $Parameters.VHDXDir -Filter "*AlmaLinux*").Name | Should -Be @("OZO Linux Lab AlmaLinux Data 2.vhdx")
    }
    It "Linux: stops without claiming a data disk that appears after validation" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        $Late = Join-Path -Path $Parameters.VHDXDir -ChildPath "OZO Linux Lab AlmaLinux Data 1.vhdx"
        Mock -CommandName Set-VMProcessor -MockWith { Set-Content -LiteralPath $Late -Value "not ours" } -ParameterFilter { $VMName -eq "OZO Linux Lab AlmaLinux" }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Alma = $Results | Where-Object { $_.VMName -eq "OZO Linux Lab AlmaLinux" }
        $Alma.Status | Should -Be "Failed"
        ($Alma.Messages -join " ") | Should -Match "appeared after validation"
        Get-Content -LiteralPath $Late | Should -Be "not ours"
        Test-Path -LiteralPath (Join-Path -Path $Parameters.VHDXDir -ChildPath "OZO Linux Lab AlmaLinux.vhdx") | Should -BeFalse
    }
    It "Linux: marks a VM invalid when its third data disk already exists" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        Set-Content -LiteralPath (Join-Path -Path $Parameters.VHDXDir -ChildPath "OZO Linux Lab AlmaLinux Data 3.vhdx") -Value "keep me"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        ($Results | Where-Object { $_.VMName -eq "OZO Linux Lab AlmaLinux" }).Status | Should -Be "Invalid"
        Should -Invoke -CommandName New-VHD -Times 0 -Exactly -ParameterFilter { $Path -like "*AlmaLinux*" }
    }
    It "AD: tells the operator to start the domain controller first, or both together" {
        $Parameters = New-OZOTestEnvironment -Mode AD
        $null = & $script:ScriptUnderTest @Parameters
        ((Get-OZOTestLogMessage -Level Information) -join " ") | Should -Match ([Regex]::Escape("Next, start 'OZO AD Lab Windows AD Domain Controller', then 'OZO AD Lab Windows Client' (or both together; the client waits up to 45 minutes for the domain controller)."))
    }
    It "AD: doesn't give the start-order cue when nothing was created" {
        $Parameters = New-OZOTestEnvironment -Mode AD
        $null = & $script:ScriptUnderTest @Parameters -WhatIf
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Next, start 'OZO AD Lab"
    }
    It "Linux: never gives the AD start-order cue" {
        $Parameters = New-OZOTestEnvironment -Mode Linux
        $null = & $script:ScriptUnderTest @Parameters
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Domain Controller"
    }
}

Describe "Both labs in one run" {
    BeforeEach {
        Add-OZOTestMock
        # Reset the exit code, so each test sees only its own run's exit code
        $global:LASTEXITCODE = -1
    }
    It "exits with 1 when <Case>, and still creates the other lab" -ForEach @(
        @{ Case = "Set-VM fails for one VM (Failed)"; Target = "OZO Linux Lab Debian"; RemoveFails = $false; Status = "Failed" }
        @{ Case = "Set-VM and Remove-VM fail for one VM (RollbackFailed)"; Target = "OZO Linux Lab Debian"; RemoveFails = $true; Status = "RollbackFailed" }
        @{ Case = "Set-VM fails for the domain controller (Failed)"; Target = "OZO AD Lab Windows AD Domain Controller"; RemoveFails = $false; Status = "Failed" }
    ) {
        $Parameters = New-OZOTestEnvironment -Mode All
        Mock -CommandName Set-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Name -eq $Target }
        If ($RemoveFails) {
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { Write-Error -Message "Injected remove failure" } -ParameterFilter { $PesterBoundParameters.VM.Name -eq $Target }
        }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        ($Results | Where-Object { $_.VMName -eq $Target }).Status | Should -Be $Status
        @($Results | Where-Object { $_.VMName -ne $Target }).Status | Should -Be @("Created", "Created", "Created")
    }
    It "sets exit code 1 and rethrows when an exception escapes the Main constructor (1.0.2)" {
        $Parameters = New-OZOTestEnvironment -Mode All
        # New-OZOLogger is the first command the constructor calls, outside any Try in the class
        Mock -CommandName New-OZOLogger -MockWith { throw [System.InvalidOperationException]::new("injected") }
        { & $script:ScriptUnderTest @Parameters } | Should -Throw "*injected*"
        $LASTEXITCODE | Should -Be 1
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
    It "exits with 0 when a VM is Skipped and the others are Created" {
        $Parameters = New-OZOTestEnvironment -Mode All
        (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = "OZO Linux Lab AlmaLinux" })
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created", "Skipped", "Created")
        $LASTEXITCODE | Should -Be 0
    }
    It "creates all four VMs, AD lab first, with <Case>" -ForEach @(
        @{ Case = "neither -AD nor -Linux"; Mode = "All" }
        @{ Case = "-AD and -Linux together"; Mode = "Both" }
    ) {
        $Parameters = New-OZOTestEnvironment -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.VMName | Should -Be @("OZO AD Lab Windows AD Domain Controller", "OZO AD Lab Windows Client", "OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian")
        $Results.Lab | Should -Be @("AD", "AD", "Linux", "Linux")
        $Results.Status | Should -Be @("Created", "Created", "Created", "Created")
        $Results.ISOPath | Should -Be @($Parameters.ServerISOPath, $Parameters.ClientISOPath, $Parameters.AlmaLinuxISOPath, $Parameters.DebianISOPath)
        Should -Invoke -CommandName New-VM -Times 4 -Exactly
        Should -Invoke -CommandName New-OZOLogger -Times 1 -Exactly
        Should -Invoke -CommandName Get-VMSwitch -Times 1 -Exactly
        $Information = (Get-OZOTestLogMessage -Level Information) -join " "
        $Information | Should -Match ([Regex]::Escape("Process starting (AD and Linux labs)."))
        $Information | Should -Match ([Regex]::Escape("Next, start 'OZO AD Lab Windows AD Domain Controller'"))
        $Information | Should -Match ([Regex]::Escape("Next, start 'OZO Linux Lab AlmaLinux' and 'OZO Linux Lab Debian'"))
        Get-OZOTestLogMessage -Level Error | Should -BeNullOrEmpty
    }
    It "builds the <Built> lab when an ISO of the <Broken> lab is missing, reports that lab's VM Invalid and exits with 1" -ForEach @(
        @{ Broken = "Linux"; Built = "AD"; ISOKey = "DebianISOPath"; MissingVM = "OZO Linux Lab Debian"; OtherBrokenVM = "OZO Linux Lab AlmaLinux"; Cue = "Next, start 'OZO AD Lab Windows AD Domain Controller'"; NoCue = "Next, start 'OZO Linux Lab" }
        @{ Broken = "AD"; Built = "Linux"; ISOKey = "ServerISOPath"; MissingVM = "OZO AD Lab Windows AD Domain Controller"; OtherBrokenVM = "OZO AD Lab Windows Client"; Cue = "Next, start 'OZO Linux Lab AlmaLinux'"; NoCue = "Next, start 'OZO AD Lab" }
    ) {
        $Parameters = New-OZOTestEnvironment -Mode All
        Remove-Item -LiteralPath $Parameters[$ISOKey]
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Count | Should -Be 4
        $Missing = $Results | Where-Object { $_.VMName -eq $MissingVM }
        $Missing.Status | Should -Be "Invalid"
        ($Missing.Messages -join " ") | Should -Match ([Regex]::Escape("Cannot find the ISO '" + $Parameters[$ISOKey] + "'."))
        # Each VM is checked on its own, so the broken lab's other VM is still created
        ($Results | Where-Object { $_.VMName -eq $OtherBrokenVM }).Status | Should -Be "Created"
        @($Results | Where-Object { $_.Lab -eq $Built }).Status | Should -Be @("Created", "Created")
        Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $MissingVM }
        Should -Invoke -CommandName New-VM -Times 3 -Exactly
        $Information = (Get-OZOTestLogMessage -Level Information) -join " "
        $Information | Should -Match ([Regex]::Escape($Cue))
        ((Get-OZOTestLogMessage -Level Error) -join " ") | Should -Match ([Regex]::Escape($MissingVM + ": Invalid."))
    }
    It "gives only the cue of the lab whose VMs were created when the other lab's VMs both fail their checks" {
        $Parameters = New-OZOTestEnvironment -Mode Both
        Remove-Item -LiteralPath $Parameters.AlmaLinuxISOPath, $Parameters.DebianISOPath
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Status | Should -Be @("Created", "Created", "Invalid", "Invalid")
        $Information = (Get-OZOTestLogMessage -Level Information) -join " "
        $Information | Should -Match ([Regex]::Escape("Next, start 'OZO AD Lab Windows AD Domain Controller'"))
        $Information | Should -Not -Match ([Regex]::Escape("Next, start 'OZO Linux Lab"))
    }
    It "-<Mode>: names only the Linux VMs created in this run in the Linux next step, when <Case>" -ForEach @(
        @{ Mode = "All"; Case = "both are created"; Existing = @(); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and 'OZO Linux Lab Debian' in either order, and install each one from its ISO at the VM's console.") }
        @{ Mode = "All"; Case = "only AlmaLinux is created"; Existing = @("OZO Linux Lab Debian"); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
        @{ Mode = "All"; Case = "only Debian is created"; Existing = @("OZO Linux Lab AlmaLinux"); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab Debian' and install it from its ISO at the VM's console.") }
        @{ Mode = "All"; Case = "neither is created"; Existing = @("OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian"); Failure = "None"; Expected = @() }
        @{ Mode = "All"; Case = "Debian is Failed"; Existing = @(); Failure = "Failed"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
        @{ Mode = "All"; Case = "Debian is RollbackFailed"; Existing = @(); Failure = "RollbackFailed"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
    ) {
        # Make Set-VM (and for RollbackFailed, Remove-VM) fail for Debian, so it isn't Created
        If ($Failure -ne "None") {
            Mock -CommandName Set-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $PesterBoundParameters.Name -eq "OZO Linux Lab Debian" }
        }
        If ($Failure -eq "RollbackFailed") {
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { Write-Error -Message "Injected remove failure" } -ParameterFilter { $PesterBoundParameters.VM.Name -eq "OZO Linux Lab Debian" }
        }
        Invoke-LinuxNextStepCase -Mode $Mode -Existing $Existing -Failure $Failure -Expected $Expected
    }
    It "marks all four VMs Invalid and exits with 1 when a host check fails" {
        $Parameters = New-OZOTestEnvironment -Mode All
        (Get-OZOTestState).FeatureState = "Disabled"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Status | Should -Be @("Invalid", "Invalid", "Invalid", "Invalid")
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
    It "creates nothing under -WhatIf, reports all four VMs Declined and exits with 0" {
        $Parameters = New-OZOTestEnvironment -Mode All
        $Results = @(& $script:ScriptUnderTest @Parameters -WhatIf)
        $LASTEXITCODE | Should -Be 0
        $Results.Status | Should -Be @("Declined", "Declined", "Declined", "Declined")
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
}

Describe "Single lab unchanged" {
    BeforeEach {
        Add-OZOTestMock
        # Reset the exit code, so each test sees only its own run's exit code
        $global:LASTEXITCODE = -1
    }
    It "-<Mode> exits with 1 when <Status>" -ForEach @(
        @{ Mode = "AD"; Target = "OZO AD Lab Windows Client"; RemoveFails = $false; Status = "Failed" }
        @{ Mode = "Linux"; Target = "OZO Linux Lab AlmaLinux"; RemoveFails = $true; Status = "RollbackFailed" }
    ) {
        $Parameters = New-OZOTestEnvironment -Mode $Mode
        Mock -CommandName Set-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $Name -eq $Target }
        If ($RemoveFails) {
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { Write-Error -Message "Injected remove failure" } -ParameterFilter { $PesterBoundParameters.VM.Name -eq $Target }
        }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        ($Results | Where-Object { $_.VMName -eq $Target }).Status | Should -Be $Status
        $LASTEXITCODE | Should -Be 1
    }
    It "-<_> exits with 0 when one VM is Skipped" -ForEach @("AD", "Linux") {
        $Parameters = New-OZOTestEnvironment -Mode $_
        $Existing = @{ AD = "OZO AD Lab Windows Client"; Linux = "OZO Linux Lab Debian" }[$_]
        (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = $Existing })
        $Results = @(& $script:ScriptUnderTest @Parameters)
        ($Results | Where-Object { $_.VMName -eq $Existing }).Status | Should -Be "Skipped"
        $LASTEXITCODE | Should -Be 0
    }
    It "-<Mode> creates only that lab's two VMs, gives only its cue and exits with 0" -ForEach @(
        @{ Mode = "AD"; VMs = @("OZO AD Lab Windows AD Domain Controller", "OZO AD Lab Windows Client"); Other = "Next, start 'OZO Linux Lab" }
        @{ Mode = "Linux"; VMs = @("OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian"); Other = "Next, start 'OZO AD Lab" }
    ) {
        $Parameters = New-OZOTestEnvironment -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.VMName | Should -Be $VMs
        Should -Invoke -CommandName New-VM -Times 2 -Exactly
        $Messages = (Get-OZOTestLogMessage) -join " "
        $Messages | Should -Match ([Regex]::Escape("Process starting (" + $Mode + " lab)."))
        $Messages | Should -Not -Match ([Regex]::Escape($Other))
        # Only the Linux lab's next step warns about ISOs that install by themselves
        ($Messages -match "installs by itself after 60 seconds") | Should -Be ($Mode -eq "Linux")
    }
    It "-<Mode>: names only the Linux VMs created in this run in the Linux next step, when <Case>" -ForEach @(
        @{ Mode = "Linux"; Case = "both are created"; Existing = @(); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and 'OZO Linux Lab Debian' in either order, and install each one from its ISO at the VM's console.") }
        @{ Mode = "Linux"; Case = "only AlmaLinux is created"; Existing = @("OZO Linux Lab Debian"); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
        @{ Mode = "Linux"; Case = "only Debian is created"; Existing = @("OZO Linux Lab AlmaLinux"); Failure = "None"; Expected = @("Next, start 'OZO Linux Lab Debian' and install it from its ISO at the VM's console.") }
        @{ Mode = "Linux"; Case = "neither is created"; Existing = @("OZO Linux Lab AlmaLinux", "OZO Linux Lab Debian"); Failure = "None"; Expected = @() }
        @{ Mode = "Linux"; Case = "Debian is Failed"; Existing = @(); Failure = "Failed"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
        @{ Mode = "Linux"; Case = "Debian is RollbackFailed"; Existing = @(); Failure = "RollbackFailed"; Expected = @("Next, start 'OZO Linux Lab AlmaLinux' and install it from its ISO at the VM's console.") }
    ) {
        # Make Set-VM (and for RollbackFailed, Remove-VM) fail for Debian, so it isn't Created
        If ($Failure -ne "None") {
            Mock -CommandName Set-VM -MockWith { Write-Error -Message "Injected failure" } -ParameterFilter { $PesterBoundParameters.Name -eq "OZO Linux Lab Debian" }
        }
        If ($Failure -eq "RollbackFailed") {
            Mock -CommandName Remove-VM -RemoveParameterType VM -MockWith { Write-Error -Message "Injected remove failure" } -ParameterFilter { $PesterBoundParameters.VM.Name -eq "OZO Linux Lab Debian" }
        }
        Invoke-LinuxNextStepCase -Mode $Mode -Existing $Existing -Failure $Failure -Expected $Expected
    }
    It "-<_> exits with 1 when one of its ISOs is missing" -ForEach @("AD", "Linux") {
        $Parameters = New-OZOTestEnvironment -Mode $_
        $Key = @{ AD = "ClientISOPath"; Linux = "AlmaLinuxISOPath" }[$_]
        Remove-Item -LiteralPath $Parameters[$Key]
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        @($Results | Where-Object { $_.Status -eq "Invalid" }).Count | Should -Be 1
    }
}

Describe "Default Linux ISOs" {
    BeforeEach {
        Add-OZOTestMock
        # Reset the exit code, and point the default ISO folder at an empty folder in the TestDrive, so the real Downloads folder is never read
        $global:LASTEXITCODE = -1
        $script:SavedUserProfile = $Env:UserProfile
        $Env:UserProfile = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $script:Downloads = Join-Path -Path $Env:UserProfile -ChildPath "Downloads"
        $null = New-Item -ItemType Directory -Path $script:Downloads -Force
        # Get-LinuxParameter function; returns the parameters for a mode without the Linux ISO paths, so their defaults apply
        Function Get-LinuxParameter {
            Param ([String]$Mode)
            $Parameters = New-OZOTestEnvironment -Mode $Mode
            $Parameters.Remove("AlmaLinuxISOPath")
            $Parameters.Remove("DebianISOPath")
            $Parameters
        }
        # Add-DownloadsISO function; creates empty ISO files in the fake Downloads folder
        Function Add-DownloadsISO {
            Param ([String[]]$Name)
            ForEach ($File in $Name) { $null = New-Item -ItemType File -Path (Join-Path -Path $script:Downloads -ChildPath $File) }
        }
    }
    AfterEach {
        $Env:UserProfile = $script:SavedUserProfile
    }
    It "-<Mode>: uses the customized ISOs without a warning, even when the stock ISOs are there too" -ForEach @(@{ Mode = "Linux" }, @{ Mode = "All" }, @{ Mode = "Both" }) {
        Add-DownloadsISO -Name "OZO-Linux-Lab-AlmaLinux.iso", "OZO-Linux-Lab-Debian.iso", "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        ForEach ($Pair in @(@("OZO Linux Lab AlmaLinux", "OZO-Linux-Lab-AlmaLinux.iso"), @("OZO Linux Lab Debian", "OZO-Linux-Lab-Debian.iso"))) {
            $Result = Get-Result -Results $Results -VMName $Pair[0]
            $Result.Status | Should -Be "Created"
            $Result.ISOPath | Should -Be (Join-Path -Path $script:Downloads -ChildPath $Pair[1])
            $TargetVM = $Pair[0]
            $CustomizedPath = Join-Path -Path $script:Downloads -ChildPath $Pair[1]
            Should -Invoke -CommandName Add-VMDvdDrive -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.VMName -eq $TargetVM -and $PesterBoundParameters.Path -eq $CustomizedPath }
        }
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "-<Mode>: falls back to the stock ISOs, with one warning per VM that names both ISOs and says what differs" -ForEach @(@{ Mode = "Linux" }, @{ Mode = "All" }, @{ Mode = "Both" }) {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Warnings = @(Get-OZOTestLogMessage -Level Warning)
        $Warnings.Count | Should -Be 2
        $Index = 0
        ForEach ($Case in @(@("OZO Linux Lab AlmaLinux", "OZO-Linux-Lab-AlmaLinux.iso", "AlmaLinux-10.3-x86_64-boot.iso"), @("OZO Linux Lab Debian", "OZO-Linux-Lab-Debian.iso", "debian-13.8.0-amd64-netinst.iso"))) {
            $TargetVM = $Case[0]
            $StockPath = Join-Path -Path $script:Downloads -ChildPath $Case[2]
            $Result = Get-Result -Results $Results -VMName $TargetVM
            $Result.Status | Should -Be "Created"
            $Result.ISOPath | Should -Be $StockPath
            Should -Invoke -CommandName Add-VMDvdDrive -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.VMName -eq $TargetVM -and $PesterBoundParameters.Path -eq $StockPath }
            $Warnings[$Index] | Should -Match ("^" + [Regex]::Escape($TargetVM + ":"))
            $Warnings[$Index] | Should -Match ([Regex]::Escape("customized ISO '" + (Join-Path -Path $script:Downloads -ChildPath $Case[1]) + "'"))
            $Warnings[$Index] | Should -Match ([Regex]::Escape("stock ISO '" + $StockPath + "'"))
            $Warnings[$Index] | Should -Match "it won't install by itself, so you enter the install options by hand"
            $Warnings[$Index] | Should -Match "ozo-lab-customize-isos"
            $Index++
        }
    }
    It "decides for each VM on its own: one customized ISO and one stock ISO give one warning" {
        Add-DownloadsISO -Name "OZO-Linux-Lab-AlmaLinux.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        @($Results.ISOPath | Split-Path -Leaf) | Should -Be @("OZO-Linux-Lab-AlmaLinux.iso", "debian-13.8.0-amd64-netinst.iso")
        $Warnings = @(Get-OZOTestLogMessage -Level Warning)
        $Warnings.Count | Should -Be 1
        $Warnings[0] | Should -Match "^OZO Linux Lab Debian:"
    }
    It "uses <Expected>, with <Warnings> warning(s), when Downloads has <Present>" -ForEach @(
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; Present = @("almalinux.iso"); Expected = "almalinux.iso"; Warnings = 1 }
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; Present = @("almalinux.iso", "AlmaLinux-10.3-x86_64-boot.iso"); Expected = "AlmaLinux-10.3-x86_64-boot.iso"; Warnings = 1 }
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; Present = @("almalinux.iso", "OZO-Linux-Lab-AlmaLinux.iso"); Expected = "OZO-Linux-Lab-AlmaLinux.iso"; Warnings = 0 }
        @{ TargetVM = "OZO Linux Lab Debian"; Present = @("debian.iso"); Expected = "debian.iso"; Warnings = 1 }
        @{ TargetVM = "OZO Linux Lab Debian"; Present = @("debian.iso", "debian-13.8.0-amd64-netinst.iso"); Expected = "debian-13.8.0-amd64-netinst.iso"; Warnings = 1 }
        @{ TargetVM = "OZO Linux Lab Debian"; Present = @("debian.iso", "OZO-Linux-Lab-Debian.iso"); Expected = "OZO-Linux-Lab-Debian.iso"; Warnings = 0 }
    ) {
        Add-DownloadsISO -Name $Present
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $ExpectedPath = Join-Path -Path $script:Downloads -ChildPath $Expected
        $Result = Get-Result -Results $Results -VMName $TargetVM
        $Result.Status | Should -Be "Created"
        $Result.ISOPath | Should -Be $ExpectedPath
        Should -Invoke -CommandName Add-VMDvdDrive -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.VMName -eq $TargetVM -and $PesterBoundParameters.Path -eq $ExpectedPath }
        $Logged = @(Get-OZOTestLogMessage -Level Warning)
        $Logged.Count | Should -Be $Warnings
        # The warning names the stock ISO that is used
        If ($Warnings -gt 0) {
            $Logged[0] | Should -Match ([Regex]::Escape("so using the stock ISO '" + $ExpectedPath + "'."))
        }
        # The other VM, which has no ISO, never gets this one
        ($Results | Where-Object { $_.VMName -ne $TargetVM }).Status | Should -Be "Invalid"
    }
    It "never takes a folder for an ISO: <TargetVM> is <Status> when <AsFolder> is a folder and <AsFile> a file" -ForEach @(
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; AsFolder = "almalinux.iso"; AsFile = "nothing"; Status = "Invalid"; Expected = "OZO-Linux-Lab-AlmaLinux.iso" }
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; AsFolder = "AlmaLinux-10.3-x86_64-boot.iso"; AsFile = "almalinux.iso"; Status = "Created"; Expected = "almalinux.iso" }
        @{ TargetVM = "OZO Linux Lab AlmaLinux"; AsFolder = "OZO-Linux-Lab-AlmaLinux.iso"; AsFile = "almalinux.iso"; Status = "Created"; Expected = "almalinux.iso" }
        @{ TargetVM = "OZO Linux Lab Debian"; AsFolder = "debian.iso"; AsFile = "nothing"; Status = "Invalid"; Expected = "OZO-Linux-Lab-Debian.iso" }
        @{ TargetVM = "OZO Linux Lab Debian"; AsFolder = "debian-13.8.0-amd64-netinst.iso"; AsFile = "debian.iso"; Status = "Created"; Expected = "debian.iso" }
    ) {
        $null = [System.IO.Directory]::CreateDirectory([System.IO.Path]::Combine($script:Downloads, $AsFolder))
        If ($AsFile -ne "nothing") { Add-DownloadsISO -Name $AsFile }
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Result = Get-Result -Results $Results -VMName $TargetVM
        $Result.Status | Should -Be $Status
        $Result.ISOPath | Should -Be (Join-Path -Path $script:Downloads -ChildPath $Expected)
        If ($Status -eq "Invalid") {
            $Result.Messages.Count | Should -Be 1
            $Result.Messages[0] | Should -Match ("^" + [Regex]::Escape("Cannot find the ISO '" + $Result.ISOPath + "'"))
            Should -Invoke -CommandName New-VM -Times 0 -Exactly
        }
        @(Get-OZOTestLogMessage -Level Warning).Count | Should -Be ([Int32]($Status -eq "Created"))
    }
    It "never uses a short name for a given -<ISOKey>" -ForEach @(
        @{ ISOKey = "AlmaLinuxISOPath"; TargetVM = "OZO Linux Lab AlmaLinux" }
        @{ ISOKey = "DebianISOPath"; TargetVM = "OZO Linux Lab Debian" }
    ) {
        Add-DownloadsISO -Name "almalinux.iso", "debian.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Parameters[$ISOKey] = Join-Path -Path $script:Downloads -ChildPath "missing.iso"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Result = Get-Result -Results $Results -VMName $TargetVM
        $Result.Status | Should -Be "Invalid"
        $Result.Messages | Should -Be @("Cannot find the ISO '" + $Parameters[$ISOKey] + "'.")
    }
    It "reports Invalid, leading with the customized ISO, when neither ISO exists" {
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        ForEach ($Case in @(@("OZO Linux Lab AlmaLinux", "OZO-Linux-Lab-AlmaLinux.iso", "AlmaLinux-10.3-x86_64-boot.iso", "almalinux.iso"), @("OZO Linux Lab Debian", "OZO-Linux-Lab-Debian.iso", "debian-13.8.0-amd64-netinst.iso", "debian.iso"))) {
            $Result = Get-Result -Results $Results -VMName $Case[0]
            $Result.Status | Should -Be "Invalid"
            $Result.ISOPath | Should -Be (Join-Path -Path $script:Downloads -ChildPath $Case[1])
            ($Result.Messages -join " ") | Should -Be ("Cannot find the ISO '" + (Join-Path -Path $script:Downloads -ChildPath $Case[1]) + "', which ozo-lab-customize-isos makes, or the stock ISO '" + (Join-Path -Path $script:Downloads -ChildPath $Case[2]) + "' or '" + (Join-Path -Path $script:Downloads -ChildPath $Case[3]) + "'.")
        }
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "never falls back from a given -<ISOKey>, even one that names the default path" -ForEach @(
        @{ ISOKey = "AlmaLinuxISOPath"; TargetVM = "OZO Linux Lab AlmaLinux"; File = "OZO-Linux-Lab-AlmaLinux.iso" }
        @{ ISOKey = "DebianISOPath"; TargetVM = "OZO Linux Lab Debian"; File = "OZO-Linux-Lab-Debian.iso" }
    ) {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Parameters[$ISOKey] = Join-Path -Path $script:Downloads -ChildPath $File
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Result = Get-Result -Results $Results -VMName $TargetVM
        $Result.Status | Should -Be "Invalid"
        ($Result.Messages -join " ") | Should -Be ("Cannot find the ISO '" + $Parameters[$ISOKey] + "'.")
        # The other VM, whose path wasn't given, still falls back
        ($Results | Where-Object { $_.VMName -ne $TargetVM }).Status | Should -Be "Created"
        @(Get-OZOTestLogMessage -Level Warning).Count | Should -Be 1
    }
    It "uses a given -<ISOKey>, without a warning, even when Downloads has every ISO" -ForEach @(
        @{ ISOKey = "AlmaLinuxISOPath"; TargetVM = "OZO Linux Lab AlmaLinux"; File = "AlmaLinux-10.3-x86_64-boot.iso" }
        @{ ISOKey = "DebianISOPath"; TargetVM = "OZO Linux Lab Debian"; File = "debian-13.8.0-amd64-netinst.iso" }
    ) {
        Add-DownloadsISO -Name "OZO-Linux-Lab-AlmaLinux.iso", "OZO-Linux-Lab-Debian.iso", "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        # Give a stock ISO in another folder, whose name has wildcard characters
        $Folder = Join-Path -Path $TestDrive -ChildPath ("given [1] " + [Guid]::NewGuid().Guid)
        $null = [System.IO.Directory]::CreateDirectory($Folder)
        $Given = Join-Path -Path $Folder -ChildPath $File
        [System.IO.File]::WriteAllText($Given, "iso")
        $Parameters[$ISOKey] = $Given
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created")
        (Get-Result -Results $Results -VMName $TargetVM).ISOPath | Should -Be $Given
        Should -Invoke -CommandName Add-VMDvdDrive -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.VMName -eq $TargetVM -and $PesterBoundParameters.Path -eq $Given }
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "reports Invalid when a given -<ISOKey> is missing, even when Downloads has every ISO" -ForEach @(
        @{ ISOKey = "AlmaLinuxISOPath"; TargetVM = "OZO Linux Lab AlmaLinux" }
        @{ ISOKey = "DebianISOPath"; TargetVM = "OZO Linux Lab Debian" }
    ) {
        Add-DownloadsISO -Name "OZO-Linux-Lab-AlmaLinux.iso", "OZO-Linux-Lab-Debian.iso", "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Parameters[$ISOKey] = Join-Path -Path $TestDrive -ChildPath "missing.iso"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Result = Get-Result -Results $Results -VMName $TargetVM
        $Result.Status | Should -Be "Invalid"
        $Result.Messages | Should -Be @("Cannot find the ISO '" + $Parameters[$ISOKey] + "'.")
        Should -Invoke -CommandName New-VM -Times 0 -Exactly -ParameterFilter { $Name -eq $TargetVM }
    }
    It "-All: never gives an AD VM a Linux ISO when the AD ISOs are missing" {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "All"
        Remove-Item -LiteralPath $Parameters.ServerISOPath, $Parameters.ClientISOPath
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Invalid", "Invalid", "Created", "Created")
        $Results[0].Messages | Should -Be @("Cannot find the ISO '" + $Parameters.ServerISOPath + "'.")
        $Results[1].Messages | Should -Be @("Cannot find the ISO '" + $Parameters.ClientISOPath + "'.")
    }
    It "doesn't warn about a stock ISO that was given" {
        $Parameters = New-OZOTestEnvironment -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created")
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "-AD: never mentions the Linux ISOs" {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = New-OZOTestEnvironment -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created")
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Linux|stock|customized"
    }
    It "doesn't warn about <Case>" -ForEach @(
        @{ Case = "a VM that already exists"; Status = "Skipped" }
        @{ Case = "a VM whose VHDX file already exists"; Status = "Invalid" }
    ) {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        # Stop only AlmaLinux from being created
        If ($Status -eq "Skipped") {
            (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = "OZO Linux Lab AlmaLinux" })
        } Else {
            $null = New-Item -ItemType File -Path (Join-Path -Path $Parameters.VHDXDir -ChildPath "OZO Linux Lab AlmaLinux.vhdx")
        }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @($Status, "Created")
        $Warnings = @(Get-OZOTestLogMessage -Level Warning)
        $Warnings.Count | Should -Be 1
        $Warnings[0] | Should -Match "^OZO Linux Lab Debian:"
    }
    It "doesn't warn when a host check fails" {
        Add-DownloadsISO -Name "AlmaLinux-10.3-x86_64-boot.iso", "debian-13.8.0-amd64-netinst.iso"
        (Get-OZOTestState).FeatureState = "Disabled"
        $Parameters = Get-LinuxParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Invalid", "Invalid")
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
}

Describe "Desktop account's Downloads" {
    BeforeEach {
        Add-OZOTestMock
        $global:LASTEXITCODE = -1
        # Point the running account's profile at one TestDrive folder and the fake desktop account's at another, whose name has wildcard characters; the SIDs belong to no real account, so each is its own name
        $script:SavedUserProfile = $Env:UserProfile
        $Root = Join-Path -Path $TestDrive -ChildPath ([Guid]::NewGuid().Guid)
        $Env:UserProfile = Join-Path -Path $Root -ChildPath "running"
        $script:RunningDownloads = Join-Path -Path $Env:UserProfile -ChildPath "Downloads"
        $script:DesktopProfile = Join-Path -Path $Root -ChildPath "desk [1] top"
        $script:DesktopDownloads = Join-Path -Path $script:DesktopProfile -ChildPath "Downloads"
        $script:ISONames = @("OZO-AD-Lab-Windows-Server.iso", "OZO-AD-Lab-Windows-Client.iso", "OZO-Linux-Lab-AlmaLinux.iso", "OZO-Linux-Lab-Debian.iso")
        # Put every ISO in both folders, so a result's path shows which folder was used
        ForEach ($Folder in @($script:RunningDownloads, $script:DesktopDownloads)) {
            $null = [System.IO.Directory]::CreateDirectory($Folder)
            ForEach ($ISOName in $script:ISONames) { [System.IO.File]::WriteAllText([System.IO.Path]::Combine($Folder, $ISOName), "iso") }
        }
        $script:DesktopSid = "S-1-5-21-1-2-3-1001"
        $script:OtherSid = "S-1-5-21-1-2-3-1002"
        (Get-OZOTestState).Profiles[$script:DesktopSid] = $script:DesktopProfile
        # Get-DefaultParameter function; returns the parameters for a mode without the ISO paths, so their defaults apply
        Function Get-DefaultParameter {
            Param ([String]$Mode)
            $Parameters = New-OZOTestEnvironment -Mode $Mode
            ForEach ($Key in @("ClientISOPath", "ServerISOPath", "AlmaLinuxISOPath", "DebianISOPath")) { $Parameters.Remove($Key) }
            $Parameters
        }
        # Add-FakeExplorer function; adds a fake File Explorer process for each owner; Windows reports its path as "C:\WINDOWS\Explorer.EXE", so the default has the same capitals
        Function Add-FakeExplorer {
            Param ([String[]]$Sid, [String]$Program = "Explorer.EXE", [Int32]$ReturnValue = 0)
            (Get-OZOTestState).Explorers += @(ForEach ($Owner in $Sid) { [PSCustomObject]@{ ExecutablePath = (Join-Path -Path $Env:SystemRoot -ChildPath $Program); Sid = $Owner; ReturnValue = $ReturnValue } })
        }
        # Add-TestJunction function; creates a junction with cmd.exe, because New-Item reads the brackets in a path as wildcards on 5.1, and proves that it is a link
        $script:Junctions = @()
        Function Add-TestJunction {
            Param ([String]$Path, [String]$Target)
            $null = & cmd.exe /c mklink /J $Path $Target
            $script:Junctions += $Path
            ([System.IO.File]::GetAttributes($Path) -band [System.IO.FileAttributes]::ReparsePoint) | Should -Not -Be 0
            $global:LASTEXITCODE = -1
        }
        # Copy-PathRecordingScript function; writes a copy of the script whose Test-Path calls go to a recorder, because a pass-through mock of Test-Path calls itself until the call stack overflows
        Function Copy-PathRecordingScript {
            [System.Collections.Generic.List[String]] $TestedPaths = @()
            Add-Member -InputObject (Get-OZOTestState) -MemberType NoteProperty -Name TestedPaths -Value $TestedPaths -Force
            $Text = [System.IO.File]::ReadAllText($script:ScriptUnderTest)
            $Copy = Join-Path -Path $TestDrive -ChildPath "recording.ps1"
            [System.IO.File]::WriteAllText($Copy, $Text.Replace('Test-Path', 'Test-RecordedPath'))
            $Copy
        }
        # Test-RecordedPath function; records the path, then calls the real Test-Path
        Function Test-RecordedPath {
            [CmdletBinding()]
            Param ([String]$LiteralPath, [String]$PathType = "Any")
            (Get-OZOTestState).TestedPaths.Add($LiteralPath)
            Test-Path -LiteralPath $LiteralPath -PathType $PathType
        }
        # Add-DownloadMark function; marks a file as downloaded from the internet, as a browser does, and proves the mark is there
        Function Add-DownloadMark {
            Param ([String]$Path)
            Set-Content -LiteralPath $Path -Stream "Zone.Identifier" -Value "[ZoneTransfer]`r`nZoneId=3"
            Get-Content -LiteralPath $Path -Stream "Zone.Identifier" -ErrorAction Stop | Should -Contain "ZoneId=3"
        }
    }
    AfterEach {
        $Env:UserProfile = $script:SavedUserProfile
        # Remove each junction, not what it leads to, before Pester clears the TestDrive
        ForEach ($Junction in $script:Junctions) { [System.IO.Directory]::Delete($Junction) }
    }
    It "looks in the desktop account's Downloads for all four ISOs, and says so once, <Case>" -ForEach @(
        @{ Case = "with no switch"; Mode = "All"; Extra = @{}; Status = "Created"; Copies = 1 }
        @{ Case = "with both switches"; Mode = "Both"; Extra = @{}; Status = "Created"; Copies = 1 }
        @{ Case = "under -WhatIf"; Mode = "All"; Extra = @{ WhatIf = $true }; Status = "Declined"; Copies = 1 }
        @{ Case = "with two File Explorer processes of that account"; Mode = "All"; Extra = @{}; Status = "Created"; Copies = 2 }
    ) {
        Add-FakeExplorer -Sid (@($script:DesktopSid) * $Copies)
        $Parameters = Get-DefaultParameter -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters @Extra)
        $LASTEXITCODE | Should -Be 0
        $Results.Status | Should -Be (@($Status) * 4)
        $Results.ISOPath | Should -Be @($script:ISONames | ForEach-Object { [System.IO.Path]::Combine($script:DesktopDownloads, $_) })
        $Notes = @(Get-OZOTestLogMessage -Level Information | Where-Object { $_ -match "Downloads" })
        $Notes | Should -Be @("Looking for the ISOs in " + $script:DesktopDownloads + ", the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop.")
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "looks for the stock ISOs in the desktop account's Downloads, not the running account's" {
        Add-FakeExplorer -Sid $script:DesktopSid
        ForEach ($File in $script:ISONames[2, 3]) { [System.IO.File]::Delete([System.IO.Path]::Combine($script:DesktopDownloads, $File)) }
        [System.IO.File]::WriteAllText([System.IO.Path]::Combine($script:DesktopDownloads, "almalinux.iso"), "iso")
        $Parameters = Get-DefaultParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Invalid")
        $Results[0].ISOPath | Should -Be ([System.IO.Path]::Combine($script:DesktopDownloads, "almalinux.iso"))
        ($Results[1].Messages -join " ") | Should -Match ([Regex]::Escape("Cannot find the ISO '" + [System.IO.Path]::Combine($script:DesktopDownloads, "OZO-Linux-Lab-Debian.iso") + "'"))
    }
    It "looks in the running account's Downloads, without a message, when <Case>" -ForEach @(
        @{ Case = "the same account is signed in"; OwnerSid = "current"; FakeExe = "Explorer.EXE"; Code = 0 }
        @{ Case = "File Explorer isn't running"; OwnerSid = "none"; FakeExe = "Explorer.EXE"; Code = 0 }
        @{ Case = "the only explorer.exe isn't Windows' own"; OwnerSid = "S-1-5-21-1-2-3-1001"; FakeExe = "Temp\explorer.exe"; Code = 0 }
        @{ Case = "the owner can't be read"; OwnerSid = "S-1-5-21-1-2-3-1001"; FakeExe = "Explorer.EXE"; Code = 2 }
        @{ Case = "the owner isn't a SID"; OwnerSid = "S-1-5' OR SID LIKE '%"; FakeExe = "Explorer.EXE"; Code = 0 }
        @{ Case = "the process query fails"; OwnerSid = "error"; FakeExe = "Explorer.EXE"; Code = 0 }
    ) {
        If ($OwnerSid -eq "current") {
            Add-FakeExplorer -Sid ([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
        } ElseIf ($OwnerSid -eq "error") {
            Mock -CommandName Get-CimInstance -ModuleName OZO -MockWith { throw "Injected CIM failure" }
        } ElseIf ($OwnerSid -ne "none") {
            Add-FakeExplorer -Sid $OwnerSid -Program $FakeExe -ReturnValue $Code
        }
        $Parameters = Get-DefaultParameter -Mode "All"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames | ForEach-Object { Join-Path -Path $script:RunningDownloads -ChildPath $_ })
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Downloads"
        # The desktop account was looked for, so the fake was reached, but no profile was
        Should -Invoke -CommandName Get-CimInstance -ModuleName OZO -Times 1 -Exactly
    }
    It "looks in the running account's Downloads, without a message, when explorer.exe's path is <Case>" -ForEach @(
        @{ Case = "null"; ProgramPath = $null }
        @{ Case = "empty"; ProgramPath = "" }
    ) {
        (Get-OZOTestState).Explorers = @([PSCustomObject]@{ ExecutablePath = $ProgramPath; Sid = $script:DesktopSid; ReturnValue = 0 })
        $Parameters = Get-DefaultParameter -Mode "All"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames | ForEach-Object { Join-Path -Path $script:RunningDownloads -ChildPath $_ })
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Downloads"
        Should -Invoke -CommandName Get-CimInstance -ModuleName OZO -Times 1 -Exactly
        Should -Invoke -CommandName Invoke-CimMethod -ModuleName OZO -Times 0 -Exactly
    }
    It "ignores another account's explorer.exe that isn't Windows' own, listed <Order>" -ForEach @(@{ Order = "first" }, @{ Order = "last" }) {
        If ($Order -eq "first") { Add-FakeExplorer -Sid $script:OtherSid -Program "Temp\explorer.exe" }
        Add-FakeExplorer -Sid $script:DesktopSid
        If ($Order -eq "last") { Add-FakeExplorer -Sid $script:OtherSid -Program "Temp\explorer.exe" }
        (Get-OZOTestState).Explorers.Count | Should -Be 2
        $Parameters = Get-DefaultParameter -Mode "All"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames | ForEach-Object { [System.IO.Path]::Combine($script:DesktopDownloads, $_) })
        Get-OZOTestLogMessage -Level Warning | Should -BeNullOrEmpty
    }
    It "looks in the running account's Downloads, without a message, when one File Explorer's owner is known and the <Order> one's <Case>" -ForEach @(
        @{ Case = "lookup returns an error code"; Order = "first"; Code = 2; Calls = 1 }
        @{ Case = "lookup returns an error code"; Order = "last"; Code = 2; Calls = 2 }
        @{ Case = "lookup throws"; Order = "first"; Code = 0; Calls = 1 }
        @{ Case = "lookup throws"; Order = "last"; Code = 0; Calls = 2 }
    ) {
        $Unreadable = $script:OtherSid
        If ($Case -eq "lookup throws") {
            Mock -CommandName Invoke-CimMethod -ModuleName OZO -RemoveParameterType InputObject -MockWith { throw "Injected owner failure" } -ParameterFilter { $InputObject.Sid -eq $Unreadable }
        }
        If ($Order -eq "first") { Add-FakeExplorer -Sid $Unreadable -ReturnValue $Code }
        Add-FakeExplorer -Sid $script:DesktopSid
        If ($Order -eq "last") { Add-FakeExplorer -Sid $Unreadable -ReturnValue $Code }
        $Parameters = Get-DefaultParameter -Mode "All"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames | ForEach-Object { Join-Path -Path $script:RunningDownloads -ChildPath $_ })
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Downloads"
        # The unreadable owner was asked for, but no profile was
        Should -Invoke -CommandName Invoke-CimMethod -ModuleName OZO -Times $Calls -Exactly
        Should -Invoke -CommandName Get-CimInstance -ModuleName OZO -Times 1 -Exactly
    }
    It "names the desktop account, not its SID, when Windows knows its name" {
        $SystemSid = "S-1-5-18"
        $SystemName = [System.Security.Principal.SecurityIdentifier]::new($SystemSid).Translate([System.Security.Principal.NTAccount]).Value
        $SystemName | Should -Not -Be $SystemSid
        (Get-OZOTestState).Profiles[$SystemSid] = $script:DesktopProfile
        Add-FakeExplorer -Sid $SystemSid
        $Parameters = Get-DefaultParameter -Mode "AD"
        $null = & $script:ScriptUnderTest @Parameters
        @(Get-OZOTestLogMessage -Level Information | Where-Object { $_ -match "Downloads" }) | Should -Be @("Looking for the ISOs in " + $script:DesktopDownloads + ", the Downloads folder of " + $SystemName + ", who is signed in to this desktop.")
    }
    It "warns and looks in the running account's Downloads when <Case>" -ForEach @(
        @{ Case = "the desktop account has no profile"; Break = "profile" }
        @{ Case = "its profile has no folder"; Break = "path" }
        @{ Case = "its profile has no Downloads folder"; Break = "folder" }
        @{ Case = "its Downloads is a file"; Break = "file" }
        @{ Case = "the profile query fails"; Break = "query" }
    ) {
        Add-FakeExplorer -Sid $script:DesktopSid
        If ($Break -eq "profile") { (Get-OZOTestState).Profiles.Remove($script:DesktopSid) }
        If ($Break -eq "path") { (Get-OZOTestState).Profiles[$script:DesktopSid] = "" }
        If ($Break -eq "folder" -or $Break -eq "file") { [System.IO.Directory]::Delete($script:DesktopDownloads, $true) }
        If ($Break -eq "file") { [System.IO.File]::WriteAllText($script:DesktopDownloads, "not a folder") }
        If ($Break -eq "query") { Mock -CommandName Get-CimInstance -ModuleName OZO -MockWith { throw "Injected profile failure" } -ParameterFilter { $ClassName -eq "Win32_UserProfile" } }
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames[0, 1] | ForEach-Object { Join-Path -Path $script:RunningDownloads -ChildPath $_ })
        @(Get-OZOTestLogMessage -Level Warning) | Should -Be @("Unable to find the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, so looking for the ISOs in " + $script:RunningDownloads + ".")
    }
    It "reports every VM Invalid, naming both accounts and the parameter to use, when File Explorer runs as two accounts" {
        Add-FakeExplorer -Sid $script:DesktopSid, $script:OtherSid
        $Parameters = Get-DefaultParameter -Mode "All"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Status | Should -Be @("Invalid", "Invalid", "Invalid", "Invalid")
        $Keys = @("Server", "Client", "AlmaLinux", "Debian")
        For ($Index = 0; $Index -lt 4; $Index++) {
            $Results[$Index].Messages.Count | Should -Be 1
            $Results[$Index].Messages[0] | Should -BeExactly ("Can't tell whose Downloads folder to look in for the ISO, because File Explorer runs as more than one account in this session: " + $script:DesktopSid + " (" + $script:DesktopSid + ") and " + $script:OtherSid + " (" + $script:OtherSid + "). Give the ISO's path with -" + $Keys[$Index] + "ISOPath; or close the File Explorer windows of every account but yours, or sign out and back in, and run this script again.")
        }
        Should -Invoke -CommandName New-VM -Times 0 -Exactly
    }
    It "still creates a VM whose ISO path was given, and skips one that exists, when File Explorer runs as two accounts" {
        Add-FakeExplorer -Sid $script:DesktopSid, $script:OtherSid
        (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = "OZO AD Lab Windows Client" })
        $Parameters = Get-DefaultParameter -Mode "All"
        $Parameters["DebianISOPath"] = [System.IO.Path]::Combine($script:DesktopDownloads, "OZO-Linux-Lab-Debian.iso")
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Invalid", "Skipped", "Invalid", "Created")
        $Results[3].ISOPath | Should -Be $Parameters["DebianISOPath"]
    }
    It "-<Mode>: never looks for the desktop account when every ISO path is given" -ForEach @(@{ Mode = "AD" }, @{ Mode = "Linux" }, @{ Mode = "All" }, @{ Mode = "Both" }) {
        Add-FakeExplorer -Sid $script:DesktopSid, $script:OtherSid
        $Parameters = New-OZOTestEnvironment -Mode $Mode
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        @($Results.Status | Sort-Object -Unique) | Should -Be @("Created")
        Should -Invoke -CommandName Get-CimInstance -ModuleName OZO -Times 0 -Exactly
    }
    It "uses the given path for one ISO and the desktop account's Downloads for the other" {
        Add-FakeExplorer -Sid $script:DesktopSid
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Parameters["ClientISOPath"] = Join-Path -Path $script:RunningDownloads -ChildPath "OZO-AD-Lab-Windows-Client.iso"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created")
        $Results.ISOPath | Should -Be @([System.IO.Path]::Combine($script:DesktopDownloads, "OZO-AD-Lab-Windows-Server.iso"), $Parameters["ClientISOPath"])
    }
    It "refuses a desktop account's Downloads that is a link, without opening it, and neither falls back nor looks elsewhere" {
        # Move the real folder away and leave a junction in its place; cmd.exe, because New-Item reads the brackets as wildcards on 5.1
        $Target = Join-Path -Path $script:DesktopProfile -ChildPath "elsewhere"
        [System.IO.Directory]::Move($script:DesktopDownloads, $Target)
        Add-TestJunction -Path $script:DesktopDownloads -Target $Target
        Add-FakeExplorer -Sid $script:DesktopSid
        (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = "OZO AD Lab Windows Client" })
        $LinkPath = $script:DesktopDownloads
        $Parameters = Get-DefaultParameter -Mode "All"
        $RecordingScript = Copy-PathRecordingScript
        $Parameters["DebianISOPath"] = [System.IO.Path]::Combine($script:RunningDownloads, "OZO-Linux-Lab-Debian.iso")
        $Results = @(& $RecordingScript @Parameters)
        $LASTEXITCODE | Should -Be 1
        # An existing VM is still skipped, and a VM whose path was given is still created
        $Results.Status | Should -Be @("Invalid", "Skipped", "Invalid", "Created")
        ForEach ($Case in @(@(0, "Server"), @(2, "AlmaLinux"))) {
            $Results[$Case[0]].Messages | Should -Be @("Refusing to look for the ISO in '" + $LinkPath + "', the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, because it is a link. A link in another account's folder could lead anywhere, such as to another computer. Give the ISO's path with -" + $Case[1] + "ISOPath.")
        }
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "Looking for the ISOs|Unable to find"
        # The recorder was reached, but never with the link or anything under it
        (Get-OZOTestState).TestedPaths | Should -Contain $Parameters["DebianISOPath"]
        @((Get-OZOTestState).TestedPaths | Where-Object { $_.StartsWith($LinkPath) }) | Should -BeNullOrEmpty
    }
    It "refuses the desktop account's Downloads, naming it, when OZO refuses it <Case> (1.0.1)" -ForEach @(
        @{ Case = "as a link that is no longer one by the second check"; ErrorId = "OZODownloadsPathIsLink"; Reason = "is a link" }
        @{ Case = "because it can't be checked for a link"; ErrorId = "OZODownloadsPathUnchecked"; Reason = "can't be checked for a link" }
    ) {
        # The real folder isn't a link, so the script's own second check finds nothing; the refusal must still stand, for the module's reason
        Add-FakeExplorer -Sid $script:DesktopSid
        $Refused = $script:DesktopDownloads
        Mock -CommandName Get-OZOUserDownloadsPath -MockWith { throw [System.Management.Automation.ErrorRecord]::new([System.IO.IOException]::new("Injected refusal"), $ErrorId, [System.Management.Automation.ErrorCategory]::SecurityError, $Refused) }
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Status | Should -Be @("Invalid", "Invalid")
        $Results[0].Messages | Should -Be @("Refusing to look for the ISO in '" + $Refused + "', the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, because it " + $Reason + ". A link in another account's folder could lead anywhere, such as to another computer. Give the ISO's path with -ServerISOPath.")
        $DesktopSid = $script:DesktopSid
        Should -Invoke -CommandName Get-OZOUserDownloadsPath -Times 1 -Exactly -ParameterFilter { $Sid -eq $DesktopSid }
    }
    It "refuses the desktop account's Downloads when OZO's refusal carries the function name in its ID, as Write-Error -ErrorId gives it (1.0.1)" {
        # An advanced function in this scope hides the module's, so the script's own call (with -ErrorAction Stop, from the class method) reaches it; Write-Error then gives the real "<ID>,<function>" form, which a thrown ErrorRecord doesn't
        Add-FakeExplorer -Sid $script:DesktopSid
        $Refused = $script:DesktopDownloads
        Function Get-OZOUserDownloadsPath {
            [CmdletBinding()]
            Param ([Parameter(Mandatory = $true)][String] $Sid)
            Write-Error -Message ("Injected refusal for " + $Sid) -ErrorId "OZODownloadsPathIsLink" -Category SecurityError -TargetObject $Refused
        }
        # Prove the double gives the qualified form the script must split
        $Caught = $null
        Try { Get-OZOUserDownloadsPath -Sid $script:DesktopSid -ErrorAction Stop } Catch { $Caught = $_ }
        $Caught.FullyQualifiedErrorId | Should -Be "OZODownloadsPathIsLink,Get-OZOUserDownloadsPath"
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results.Status | Should -Be @("Invalid", "Invalid")
        $Results[0].Messages | Should -Be @("Refusing to look for the ISO in '" + $Refused + "', the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, because it is a link. A link in another account's folder could lead anywhere, such as to another computer. Give the ISO's path with -ServerISOPath.")
    }
    It "warns and looks in the running account's Downloads when OZO fails for another reason (1.0.1)" {
        Add-FakeExplorer -Sid $script:DesktopSid
        $Refused = $script:DesktopDownloads
        Mock -CommandName Get-OZOUserDownloadsPath -MockWith { throw [System.Management.Automation.ErrorRecord]::new([System.InvalidOperationException]::new("Injected failure"), "SomethingElse", [System.Management.Automation.ErrorCategory]::NotSpecified, $Refused) }
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.ISOPath | Should -Be @($script:ISONames[0, 1] | ForEach-Object { Join-Path -Path $script:RunningDownloads -ChildPath $_ })
        @(Get-OZOTestLogMessage -Level Warning) | Should -Be @("Unable to find the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, so looking for the ISOs in " + $script:RunningDownloads + ".")
    }
    It "refuses the desktop account's Downloads, with the reason, when it can't be checked for a link (1.0.1)" {
        # OZO returns the folder, but by the script's own second check it can't be read; the brackets in its name make no difference to a literal path
        Add-FakeExplorer -Sid $script:DesktopSid
        $Unreadable = $script:DesktopDownloads
        Mock -CommandName Get-OZOReparsePoint -MockWith { throw [System.UnauthorizedAccessException]::new("Injected access denied") } -ParameterFilter { $LiteralPath -eq $Unreadable }
        $Parameters = Get-DefaultParameter -Mode "AD"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Results[1].Messages | Should -Be @("Refusing to look for the ISO in '" + $script:DesktopDownloads + "', the Downloads folder of " + $script:DesktopSid + ", who is signed in to this desktop, because it can't be checked for a link (Injected access denied). A link in another account's folder could lead anywhere, such as to another computer. Give the ISO's path with -ClientISOPath.")
    }
    It "refuses <File> in another account's Downloads when it is a link, without opening it or falling back" -ForEach @(
        @{ File = "OZO-AD-Lab-Windows-Server.iso"; Index = 0; Key = "Server" }
        @{ File = "OZO-AD-Lab-Windows-Client.iso"; Index = 1; Key = "Client" }
        @{ File = "OZO-Linux-Lab-AlmaLinux.iso"; Index = 2; Key = "AlmaLinux" }
        @{ File = "AlmaLinux-10.3-x86_64-boot.iso"; Index = 2; Key = "AlmaLinux" }
        @{ File = "almalinux.iso"; Index = 2; Key = "AlmaLinux" }
        @{ File = "OZO-Linux-Lab-Debian.iso"; Index = 3; Key = "Debian" }
        @{ File = "debian-13.8.0-amd64-netinst.iso"; Index = 3; Key = "Debian" }
        @{ File = "debian.iso"; Index = 3; Key = "Debian" }
    ) {
        Add-FakeExplorer -Sid $script:DesktopSid
        # Leave only stock Linux ISOs and the AD ISOs, then replace one file with a link, so a fall-through would find another ISO; a junction stands in for a symbolic link, which needs a privilege to create
        ForEach ($ISOName in $script:ISONames[2, 3]) { [System.IO.File]::Delete([System.IO.Path]::Combine($script:DesktopDownloads, $ISOName)) }
        ForEach ($ISOName in @("AlmaLinux-10.3-x86_64-boot.iso", "almalinux.iso", "debian-13.8.0-amd64-netinst.iso", "debian.iso")) { [System.IO.File]::WriteAllText([System.IO.Path]::Combine($script:DesktopDownloads, $ISOName), "iso") }
        $LinkPath = [System.IO.Path]::Combine($script:DesktopDownloads, $File)
        [System.IO.File]::Delete($LinkPath)
        Add-TestJunction -Path $LinkPath -Target $script:RunningDownloads
        $Parameters = Get-DefaultParameter -Mode "All"
        $RecordingScript = Copy-PathRecordingScript
        $Results = @(& $RecordingScript @Parameters)
        $LASTEXITCODE | Should -Be 1
        $Expected = @("Created", "Created", "Created", "Created")
        $Expected[$Index] = "Invalid"
        $Results.Status | Should -Be $Expected
        $Results[$Index].Messages | Should -Be @("Refusing to use '" + $LinkPath + "', because it is a link. It's in another account's Downloads folder, where a link could lead anywhere, such as to another computer. Give the ISO's path with -" + $Key + "ISOPath, or replace the link with the ISO itself.")
        # The recorder was reached for ISOs in the desktop account's Downloads, but never with the link; the OZO module's Get-OZOUserDownloadsPath now checks the folder itself
        @((Get-OZOTestState).TestedPaths | Where-Object { $_.StartsWith($script:DesktopDownloads + "\") }).Count | Should -BeGreaterThan 0
        (Get-OZOTestState).TestedPaths | Should -Not -Contain $LinkPath
    }
    It "names the customized ISO when every path is a link" {
        Add-FakeExplorer -Sid $script:DesktopSid
        [System.IO.File]::Delete([System.IO.Path]::Combine($script:DesktopDownloads, "OZO-Linux-Lab-Debian.iso"))
        ForEach ($ISOName in @("OZO-Linux-Lab-Debian.iso", "debian-13.8.0-amd64-netinst.iso", "debian.iso")) { Add-TestJunction -Path ([System.IO.Path]::Combine($script:DesktopDownloads, $ISOName)) -Target $script:RunningDownloads }
        $Parameters = Get-DefaultParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Invalid")
        $Results[1].Messages.Count | Should -Be 1
        $Results[1].Messages[0] | Should -Match ([Regex]::Escape("Refusing to use '" + [System.IO.Path]::Combine($script:DesktopDownloads, "OZO-Linux-Lab-Debian.iso") + "'"))
    }
    It "doesn't refuse a link at an ISO's name in the running account's own Downloads" {
        Add-FakeExplorer -Sid ([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
        # A junction isn't a file, so the script falls back to the stock ISO, as it always has
        $LinkPath = [System.IO.Path]::Combine($script:RunningDownloads, "OZO-Linux-Lab-Debian.iso")
        [System.IO.File]::Delete($LinkPath)
        Add-TestJunction -Path $LinkPath -Target $script:DesktopDownloads
        $Stock = [System.IO.Path]::Combine($script:RunningDownloads, "debian.iso")
        [System.IO.File]::WriteAllText($Stock, "iso")
        $Parameters = Get-DefaultParameter -Mode "Linux"
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", "Created")
        $Results[1].ISOPath | Should -Be $Stock
    }
    It "still follows a link in <Case>" -ForEach @(
        @{ Case = "the running account's own Downloads"; Given = $false }
        @{ Case = "a path that was given, even in another account's Downloads"; Given = $true }
    ) {
        $Parameters = Get-DefaultParameter -Mode "AD"
        If ($Given -eq $true) {
            # Another account is signed in, and both given paths go through its linked Downloads
            Add-FakeExplorer -Sid $script:DesktopSid
            $LinkPath = $script:DesktopDownloads
            $Parameters["ServerISOPath"] = [System.IO.Path]::Combine($LinkPath, $script:ISONames[0])
            $Parameters["ClientISOPath"] = [System.IO.Path]::Combine($LinkPath, $script:ISONames[1])
        } Else {
            Add-FakeExplorer -Sid ([System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
            $LinkPath = $script:RunningDownloads
        }
        $Target = $LinkPath + " elsewhere"
        [System.IO.Directory]::Move($LinkPath, $Target)
        Add-TestJunction -Path $LinkPath -Target $Target
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.Status | Should -Be @("Created", "Created")
        $Results.ISOPath | Should -Be @($script:ISONames[0, 1] | ForEach-Object { [System.IO.Path]::Combine($LinkPath, $_) })
    }
    It "warns, and still creates the VM, when <File> in <Place> Downloads is marked as downloaded<Extra>" -ForEach @(
        @{ File = "OZO-AD-Lab-Windows-Server.iso"; Index = 0; VMName = "OZO AD Lab Windows AD Domain Controller"; Place = "another account's"; Extra = "" }
        @{ File = "OZO-AD-Lab-Windows-Client.iso"; Index = 1; VMName = "OZO AD Lab Windows Client"; Place = "another account's"; Extra = "" }
        @{ File = "OZO-Linux-Lab-AlmaLinux.iso"; Index = 2; VMName = "OZO Linux Lab AlmaLinux"; Place = "another account's"; Extra = "" }
        @{ File = "OZO-Linux-Lab-Debian.iso"; Index = 3; VMName = "OZO Linux Lab Debian"; Place = "another account's"; Extra = "" }
        @{ File = "OZO-Linux-Lab-Debian.iso"; Index = 3; VMName = "OZO Linux Lab Debian"; Place = "the running account's"; Extra = "" }
        @{ File = "OZO-Linux-Lab-Debian.iso"; Index = 3; VMName = "OZO Linux Lab Debian"; Place = "the running account's"; Extra = ", under -WhatIf" }
    ) {
        $Folder = $script:RunningDownloads
        If ($Place -eq "another account's") {
            Add-FakeExplorer -Sid $script:DesktopSid
            $Folder = $script:DesktopDownloads
        }
        $Marked = [System.IO.Path]::Combine($Folder, $File)
        Add-DownloadMark -Path $Marked
        $Parameters = Get-DefaultParameter -Mode "All"
        $Status = "Created"
        If ($Extra -ne "") {
            $Parameters["WhatIf"] = $true
            $Status = "Declined"
        }
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $LASTEXITCODE | Should -Be 0
        $Results.Status | Should -Be (@($Status) * 4)
        $Results[$Index].ISOPath | Should -Be $Marked
        @(Get-OZOTestLogMessage -Level Warning) | Should -Be @($VMName + ": the ISO '" + $Marked + "' is marked as downloaded from the internet or another computer. This script doesn't check it, so start the VM only if you trust where the ISO came from.")
    }
    It "doesn't warn that an ISO is marked as downloaded when <Case>" -ForEach @(
        @{ Case = "its path was given"; Status = "Created" }
        @{ Case = "the VM already exists"; Status = "Skipped" }
        @{ Case = "the VM's VHDX file already exists"; Status = "Invalid" }
        @{ Case = "it's a stock ISO, which has its own warning"; Status = "Created" }
    ) {
        $Marked = [System.IO.Path]::Combine($script:RunningDownloads, "OZO-Linux-Lab-Debian.iso")
        $Parameters = Get-DefaultParameter -Mode "Linux"
        $Warnings = 0
        If ($Case -eq "its path was given") { $Parameters["DebianISOPath"] = $Marked }
        If ($Status -eq "Skipped") { (Get-OZOTestState).VMs.Add([PSCustomObject]@{ Name = "OZO Linux Lab Debian" }) }
        If ($Status -eq "Invalid") { [System.IO.File]::WriteAllText([System.IO.Path]::Combine($Parameters.VHDXDir, "OZO Linux Lab Debian.vhdx"), "") }
        If ($Case -match "stock") {
            $Stock = [System.IO.Path]::Combine($script:RunningDownloads, "debian.iso")
            [System.IO.File]::Move($Marked, $Stock)
            $Marked = $Stock
            $Warnings = 1
        }
        Add-DownloadMark -Path $Marked
        $Results = @(& $script:ScriptUnderTest @Parameters)
        $Results.Status | Should -Be @("Created", $Status)
        @(Get-OZOTestLogMessage -Level Warning).Count | Should -Be $Warnings
        ((Get-OZOTestLogMessage) -join " ") | Should -Not -Match "marked as downloaded"
    }
}
