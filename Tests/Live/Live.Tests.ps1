<#
    .SYNOPSIS
    Opt-in live tests that create, check and remove real Hyper-V VMs with test-only names.
    .DESCRIPTION
    These tests change the Hyper-V host, so Invoke-UnitTests.ps1 never runs them. Run them only on a disposable Hyper-V host, in an elevated session, with the OZO, OZOFiles and OZOLogger modules installed, and opt in by setting OZO_LIVE_TESTS to 1; otherwise BeforeAll throws before anything is created:

        $Env:OZO_LIVE_TESTS = "1"
        $Container = New-PesterContainer -Path .\Tests\Live -Data @{ ISOPath = "C:\ISO\AlmaLinux-10.3-x86_64-boot.iso"; HyperVSwitch = "OZO Lab NAT" }
        Invoke-Pester -Container $Container -Tag Live -Output Detailed

    The tests dot-source the script to load its classes without running it, then create one VM named "OZO Lab Test <random>" with its VHDX files in a new folder under $Env:TEMP. They never use the real lab VM names. The test VM combines both labs' settings so that every step runs except dynamic memory, which Hyper-V doesn't allow with nested virtualization: data disks, nested virtualization, MAC address spoofing, DHCP and router guard, Secure Boot with the Microsoft Windows template, and a virtual TPM. The VM is never started. AfterAll removes the VM and the folder.
    .PARAMETER ISOPath
    Specifies a real ISO file to attach to the test VM.
    .PARAMETER HyperVSwitch
    Specifies the switch to connect the test VM to. The default is "OZO Lab NAT".
#>

# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'The parameters are used in the BeforeAll and It blocks, which the rule cannot follow.')]
Param (
    [Parameter(Mandatory = $false)][String]$ISOPath = "",
    [Parameter(Mandatory = $false)][String]$HyperVSwitch = "OZO Lab NAT"
)

BeforeAll {
    # Control variable; AfterAll cleans up only when this is true
    $script:LiveEnabled = $false
    # Get whether the session is elevated
    $Elevated = (New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    # Determine if the run is not opted in; it needs an elevated session, OZO_LIVE_TESTS set to 1 and an ISO
    If ($Elevated -eq $false -Or $Env:OZO_LIVE_TESTS -ne "1" -Or [String]::IsNullOrEmpty($ISOPath)) {
        # Run is not opted in; throw before anything is created
        throw "The live tests change the Hyper-V host. Run them elevated, with `$Env:OZO_LIVE_TESTS set to 1 and -Data @{ ISOPath = '<ISO>' }."
    }
    # Run is opted in; record it so AfterAll cleans up
    $script:LiveEnabled = $true
    # Capture the parameters before dot-sourcing, because the script's own parameters (such as HyperVSwitch) would shadow them
    $script:LiveISOPath = $ISOPath
    $script:LiveSwitch = $HyperVSwitch
    # Set the script path and the test-only VM name and folder
    $script:ScriptPath = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\ozo-lab-create-vms.ps1")).ProviderPath
    $script:TestVMName = "OZO Lab Test " + ([Guid]::NewGuid().Guid.Substring(0, 8))
    $script:TestVHDXDir = Join-Path -Path $Env:TEMP -ChildPath $script:TestVMName
    # Create the test folder
    $null = New-Item -ItemType Directory -Path $script:TestVHDXDir -Force
    # Create a fake logger, so the tests don't write events
    $script:Logger = [PSCustomObject]@{ Messages = [System.Collections.Generic.List[String]]::new() }
    $script:Logger | Add-Member -MemberType ScriptMethod -Name Write -Value { Param ([String]$Message, [String]$Level) $this.Messages.Add($Level + ": " + $Message) }
    # Dot-source the script in a child scope to load the classes without running it, then build the test VM object; nested virtualization is on, so every setting is exercised
    $script:VM = & {
        . $script:ScriptPath -Linux -AlmaLinuxISOPath $script:LiveISOPath -DebianISOPath $script:LiveISOPath -HyperVSwitch $script:LiveSwitch -VHDXDir $script:TestVHDXDir
        [OZOLabVM]::new([PSCustomObject]@{
            VMName               = $script:TestVMName
            ProcessorCount       = 2
            MemoryBytes          = 2GB
            MinimumMemoryBytes   = 0
            MemoryBufferPercent  = 0
            OSDiskBytes          = 20GB
            DataDiskCount        = 2
            DataDiskBytes        = 1GB
            NestedVirtualization = $true
            MacAddressSpoofing   = $true
            SecureBootTemplate   = "MicrosoftWindows"
            VirtualTPM           = $true
            NetworkGuards        = $true
            ISOPath              = $script:LiveISOPath
            FallbackISOPaths     = @()
            ISOProblem           = ""
            ISOIsDefault         = $false
        }, "Linux", $script:LiveSwitch, $script:TestVHDXDir, $script:Logger)
    }
}

AfterAll {
    # Determine if the run was opted in
    If ($script:LiveEnabled -eq $true) {
        # Run was opted in; remove the test VM if it still exists, then the test folder
        Get-VM | Where-Object { $_.Name -eq $script:TestVMName } | Remove-VM -Force
        Remove-Item -LiteralPath $script:TestVHDXDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Describe "Creating a VM on a real Hyper-V host" -Tag "Live" {
    It "validates and creates the test VM" {
        $script:VM.Validate() | Should -BeTrue
        $script:VM.Create()
        $script:VM.Status | Should -Be "Created" -Because ($script:VM.Messages -join " ")
    }
    It "has Generation 2, static memory, and checkpoints and automatic checkpoints off" {
        $VM = Get-VM -Name $script:TestVMName
        $VM.Generation | Should -Be 2
        $VM.ProcessorCount | Should -Be 2
        $VM.MemoryStartup | Should -Be 2GB
        $VM.DynamicMemoryEnabled | Should -BeFalse
        "$($VM.CheckpointType)" | Should -Be "Disabled"
        $VM.AutomaticCheckpointsEnabled | Should -BeFalse
        "$($VM.AutomaticStartAction)" | Should -Be "Nothing"
        "$($VM.AutomaticStopAction)" | Should -Be "ShutDown"
        "$($VM.State)" | Should -Be "Off"
    }
    It "has nested virtualization on and processor compatibility off" {
        $Processor = Get-VMProcessor -VMName $script:TestVMName
        $Processor.ExposeVirtualizationExtensions | Should -BeTrue
        $Processor.CompatibilityForMigrationEnabled | Should -BeFalse
    }
    It "has Secure Boot on with the Microsoft Windows template, a vTPM, and the DVD drive as the first boot device" {
        $Firmware = Get-VMFirmware -VMName $script:TestVMName
        "$($Firmware.SecureBoot)" | Should -Be "On"
        $Firmware.SecureBootTemplate | Should -Be "MicrosoftWindows"
        $Firmware.BootOrder[0].Device.Path | Should -Be $script:LiveISOPath
        (Get-VMSecurity -VMName $script:TestVMName).TpmEnabled | Should -BeTrue
    }
    It "has the OS disk and both data disks attached to the SCSI controller" {
        $Drives = @(Get-VMHardDiskDrive -VMName $script:TestVMName)
        $Drives.Path | Should -Be (@($script:VM.OSDiskPath) + $script:VM.DataDiskPaths)
        ForEach ($Drive in $Drives) { "$($Drive.ControllerType)" | Should -Be "SCSI" }
    }
    It "has dynamic disks of the right sizes: a 20 GB OS disk and 1 GB data disks" {
        $OSDisk = Get-VHD -Path $script:VM.OSDiskPath
        "$($OSDisk.VhdType)" | Should -Be "Dynamic"
        $OSDisk.Size | Should -Be 20GB
        ForEach ($Path in $script:VM.DataDiskPaths) {
            $DataDisk = Get-VHD -Path $Path
            "$($DataDisk.VhdType)" | Should -Be "Dynamic"
            $DataDisk.Size | Should -Be 1GB
        }
    }
    It "has MAC address spoofing, DHCP guard and router guard on, and every integration service enabled" {
        $Adapter = Get-VMNetworkAdapter -VMName $script:TestVMName
        "$($Adapter.MacAddressSpoofing)" | Should -Be "On"
        "$($Adapter.DhcpGuard)" | Should -Be "On"
        "$($Adapter.RouterGuard)" | Should -Be "On"
        $Adapter.SwitchName | Should -Be $script:LiveSwitch
        @(Get-VMIntegrationService -VMName $script:TestVMName | Where-Object { $_.Enabled -eq $false }).Count | Should -Be 0
    }
    It "rolls back: removes the VM and deletes only its VHDX files" {
        $Unrelated = Join-Path -Path $script:TestVHDXDir -ChildPath "Unrelated.vhdx"
        Set-Content -LiteralPath $Unrelated -Value "keep me"
        $script:VM.RollBack()
        $script:VM.Status | Should -Be "Failed"
        @(Get-VM | Where-Object { $_.Name -eq $script:TestVMName }).Count | Should -Be 0
        @(Get-ChildItem -LiteralPath $script:TestVHDXDir -File).Name | Should -Be @("Unrelated.vhdx")
    }
}
