#Requires -Version 5.1
#Requires -Modules @{ModuleName="OZOFiles";ModuleVersion="1.2.0"},@{ModuleName="OZOLogger";ModuleVersion="1.2.1"}
#Requires -RunAsAdministrator

<#PSScriptInfo
    .VERSION 1.0.0
    .GUID 3e6c6c4d-84ce-4315-997c-4152c50117f2
    .AUTHOR Andy Lievertz <alievertz@onezeroone.dev>
    .COMPANYNAME One Zero One
    .COPYRIGHT Copyright (C) 2025-2026 Andy Lievertz. Released under the GNU General Public License, version 2 only (GPL-2.0-only).
    .TAGS Hyper-V Lab ActiveDirectory Linux AlmaLinux Debian
    .LICENSEURI https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/blob/main/LICENSE
    .PROJECTURI https://github.com/onezeroone-dev/OZO-Lab-Create-VMs
    .ICONURI
    .EXTERNALMODULEDEPENDENCIES
    .REQUIREDSCRIPTS
    .EXTERNALSCRIPTDEPENDENCIES
    .RELEASENOTES https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/blob/main/CHANGELOG.md
    .PRIVATEDATA
#>

<#
    .SYNOPSIS
    Creates the Hyper-V virtual machines for the One Zero One labs: both labs by default, the Active Directory lab alone with -AD, or the Linux lab alone with -Linux.
    .DESCRIPTION
    The ozo-lab-create-vms script creates the virtual machines (VMs) for the One Zero One (OZO) labs in Hyper-V. It replaces ozo-ad-lab-create-vms and ozo-linux-lab-create-vms. With neither -AD nor -Linux, or with both, it creates the VMs of both labs; with one of them, it creates only that lab's VMs:

    -AD creates "OZO AD Lab Windows AD Domain Controller" (1 vCPU, dynamic memory from 512 MB to 2 GB) and "OZO AD Lab Windows Client" (2 vCPUs, dynamic memory from 512 MB to 4 GB) from the two custom ISOs, each with a 128 GB OS disk, Secure Boot with the Microsoft Windows template, and a virtual TPM. Start the domain controller first, or start both together: the client waits up to 45 minutes for the domain controller to answer.

    -Linux creates "OZO Linux Lab AlmaLinux" (4 vCPUs, 12 GB static memory, an 80 GB OS disk and four 10 GB data disks, nested virtualization and MAC address spoofing) and "OZO Linux Lab Debian" (2 vCPUs, 4 GB static memory, a 40 GB OS disk and two 10 GB data disks), with Secure Boot off, because the distributions don't sign the OpenZFS kernel modules.

    Every VM is Generation 2, has the installation ISO as its first boot device, checkpoints and automatic checkpoints off, and all integration services on. DHCP guard and router guard are on for every VM except the domain controller, which is the lab's DHCP server.

    The VMs connect to the "OZO Lab NAT" switch from ozo-lab-implement-prerequisites. A host that only has the older "OZO AD Lab NAT" switch keeps using it; if both exist, the script stops and asks you to choose one with -HyperVSwitch.

    Before it creates anything, the script checks that the Hyper-V feature is enabled, that the switch exists and that the VHDX folder is writable. For each VM, it then checks that the ISO exists and that none of the VM's VHDX files exist yet. A VM that already exists is skipped. If a step fails part-way, the script removes that VM and deletes only the VHDX files that this run created. It warns if the VHDX drive would have less than 50 GB free once every new disk grows to its full size.

    When it creates both labs, a problem with one lab's VMs (for example, a missing ISO) doesn't stop the other lab's VMs from being created. A problem with the host stops both.

    The script doesn't start the VMs; for each lab whose VMs it created, it ends with a message saying what to do next. It writes one OZOLabVMResult object per VM to the pipeline, AD lab first, and writes its messages through OZOLogger. Whichever labs it creates, it exits with 1 if any VM is Invalid, Failed or RollbackFailed, and with 0 otherwise.
    .PARAMETER AD
    Creates the Active Directory lab VMs. Without -Linux, it creates only these. With -Linux, or with neither switch, the script creates both labs.
    .PARAMETER Linux
    Creates the Linux lab VMs. Without -AD, it creates only these. With -AD, or with neither switch, the script creates both labs.
    .PARAMETER ClientISOPath
    Specifies the path to the custom Windows client ISO. Used for the AD lab, so not with -Linux alone. The default is $Env:UserProfile\Downloads\OZO-AD-Lab-Windows-Client.iso.
    .PARAMETER ServerISOPath
    Specifies the path to the custom Windows Server ISO. Used for the AD lab, so not with -Linux alone. The default is $Env:UserProfile\Downloads\OZO-AD-Lab-Windows-Server.iso.
    .PARAMETER AlmaLinuxISOPath
    Specifies the path to the AlmaLinux 10 installation ISO. Used for the Linux lab, so not with -AD alone. The default is $Env:UserProfile\Downloads\OZO-Linux-Lab-AlmaLinux.iso, the customized ISO that ozo-lab-customize-isos makes. If that file doesn't exist, the script uses the stock AlmaLinux-10.3-x86_64-boot.iso in the same folder, if it's there, and logs a warning. A path you give is used exactly, without that fallback.
    .PARAMETER DebianISOPath
    Specifies the path to the Debian 13 netinst ISO. Used for the Linux lab, so not with -AD alone. The default is $Env:UserProfile\Downloads\OZO-Linux-Lab-Debian.iso, the customized ISO that ozo-lab-customize-isos makes. If that file doesn't exist, the script uses the stock debian-13.8.0-amd64-netinst.iso in the same folder, if it's there, and logs a warning. A path you give is used exactly, without that fallback.
    .PARAMETER HyperVSwitch
    Specifies the name of the Hyper-V switch to connect the VMs to. By default, the script uses "OZO Lab NAT", or an existing "OZO AD Lab NAT" if only that switch exists. A name you give is used exactly, without that fallback.
    .PARAMETER VHDXDir
    Specifies the folder for the VHDX files. The default is $Env:ProgramData\Microsoft\Windows\Virtual Hard Disks.
    .PARAMETER WhatIf
    Shows what would happen if the script runs. The checks still run, including the VHDX folder writability check, which creates and deletes a temporary file; no VM or VHDX file is created.
    .PARAMETER Confirm
    Prompts you for confirmation before creating each VM.
    .EXAMPLE
    ozo-lab-create-vms
    Creates both labs (all four VMs) from the ISOs in your Downloads folder. If one ISO is missing, the other VMs are still created, and the script exits with 1.
    .EXAMPLE
    ozo-lab-create-vms -AD
    Creates the two AD lab VMs from the custom ISOs in your Downloads folder.
    .EXAMPLE
    ozo-lab-create-vms -Linux
    Creates the two Linux lab VMs with the default ISO paths, switch and VHDX folder.
    .EXAMPLE
    ozo-lab-create-vms -Linux -AlmaLinuxISOPath "D:\ISO\AlmaLinux-10.3-x86_64-boot.iso" -DebianISOPath "D:\ISO\debian-13.8.0-amd64-netinst.iso"
    Creates the Linux lab VMs from stock ISOs in D:\ISO.
    .EXAMPLE
    ozo-lab-create-vms -AD -WhatIf
    Runs the checks and shows which VMs would be created, without creating anything.
    .EXAMPLE
    ozo-lab-create-vms -AD | Format-Table -Property VMName,Status
    Creates the AD lab VMs and shows the status of each.
    .INPUTS
    None. You can't pipe objects to this script.
    .OUTPUTS
    PSCustomObject. One OZOLabVMResult object per VM, with the properties VMName, Lab, Status, ProcessorCount, MemoryBytes, DynamicMemory, NestedVirtualization, SecureBoot, HyperVSwitch, ISOPath, OSDiskPath, DataDiskPaths and Messages. Status is Created, Skipped (the VM already exists), Invalid (a check failed, so nothing was created), Declined (-WhatIf, or the confirmation was declined), Failed (a step failed and the VM and its new files were removed) or RollbackFailed (a step failed and the clean-up didn't finish; see Messages).
    .LINK
    https://github.com/onezeroone-dev/OZO-Lab-Create-VMs/blob/main/README.md
    .LINK
    https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/
    .NOTES
    Run this script in an Administrator PowerShell session (Windows PowerShell 5.1 or PowerShell 7). It requires the OZOFiles module (1.2.0 or later) and the OZOLogger module (1.2.1 or later). The VMs aren't started. Exit codes: 1 when any VM is Invalid, Failed or RollbackFailed, and 0 otherwise, in every mode. The writability check creates and deletes a temporary file in the VHDX folder, even with -WhatIf.

    Copyright (C) 2025-2026 Andy Lievertz. SPDX-License-Identifier: GPL-2.0-only. This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License version 2 as published by the Free Software Foundation. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See https://www.gnu.org/licenses/old-licenses/gpl-2.0.html for details.
#>

# Parameters
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact="Medium",DefaultParameterSetName="All")]
[OutputType([PSCustomObject])]
Param (
    [Parameter(Mandatory=$true,ParameterSetName="AD",HelpMessage="Creates the Active Directory lab VMs.")][Parameter(Mandatory=$true,ParameterSetName="Both",HelpMessage="Creates the Active Directory lab VMs.")][Switch]$AD,
    [Parameter(Mandatory=$true,ParameterSetName="Linux",HelpMessage="Creates the Linux lab VMs.")][Parameter(Mandatory=$true,ParameterSetName="Both",HelpMessage="Creates the Linux lab VMs.")][Switch]$Linux,
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the custom Windows client ISO.")][Parameter(Mandatory=$false,ParameterSetName="AD",HelpMessage="Specifies the path to the custom Windows client ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the custom Windows client ISO.")][ValidateNotNullOrEmpty()][String]$ClientISOPath = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-AD-Lab-Windows-Client.iso"),
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the custom Windows Server ISO.")][Parameter(Mandatory=$false,ParameterSetName="AD",HelpMessage="Specifies the path to the custom Windows Server ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the custom Windows Server ISO.")][ValidateNotNullOrEmpty()][String]$ServerISOPath = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-AD-Lab-Windows-Server.iso"),
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][Parameter(Mandatory=$false,ParameterSetName="Linux",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][ValidateNotNullOrEmpty()][String]$AlmaLinuxISOPath = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-Linux-Lab-AlmaLinux.iso"),
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][Parameter(Mandatory=$false,ParameterSetName="Linux",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][ValidateNotNullOrEmpty()][String]$DebianISOPath = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\OZO-Linux-Lab-Debian.iso"),

    [Parameter(Mandatory=$false,HelpMessage="Specifies the name of the Hyper-V switch to connect the VMs to.")][ValidateNotNullOrEmpty()][String]$HyperVSwitch = "OZO Lab NAT",
    [Parameter(Mandatory=$false,HelpMessage="Specifies the folder for the VHDX files.")][ValidateNotNullOrEmpty()][String]$VHDXDir = (Join-Path -Path $Env:ProgramData -ChildPath "Microsoft\Windows\Virtual Hard Disks")
)
# Use strict mode to catch uninitialized variables and missing properties
Set-StrictMode -Version Latest

# CLASSES
# Main class
Class Main {
    # PROPERTIES: Hidden Booleans
    Hidden [Boolean] $SwitchBound = $false
    # PROPERTIES: Hidden Int64s
    Hidden [Int64] $MinimumFreeBytes = 50GB
    # PROPERTIES: Hidden PSCustomObjects
    Hidden [PSCustomObject] $ozoLogger = $null
    # PROPERTIES: Hidden Strings
    Hidden [String] $DefaultSwitchName = "OZO Lab NAT"
    Hidden [String] $LegacySwitchName = "OZO AD Lab NAT"
    Hidden [String] $PrerequisitesURL = "https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/"
    # PROPERTIES: Strings
    [String] $HyperVSwitch = $null
    # PROPERTIES: String Arrays
    [String[]] $Labs = @()
    # PROPERTIES: OZOLabVM Lists
    [System.Collections.Generic.List[OZOLabVM]] $ozoVMs = @()
    # PROPERTIES: PSCustomObject Lists
    [System.Collections.Generic.List[PSCustomObject]] $Results = @()
    # PROPERTIES: String Lists
    [System.Collections.Generic.List[String]] $EnvironmentMessages = @()
    # METHODS: Constructor method
    Main([String[]]$Labs,[Hashtable]$ISOPaths,[String]$HyperVSwitch,[Boolean]$SwitchBound,[String]$VHDXDir,[System.Management.Automation.PSCmdlet]$Cmdlet) {
        # Set properties
        $this.Labs         = $Labs
        $this.HyperVSwitch = $HyperVSwitch
        $this.SwitchBound  = $SwitchBound
        # Create a logger object and log a process start message
        $this.ozoLogger = (New-OZOLogger)
        # Set the lab noun for the start message
        [String] $LabNoun = "lab"
        # Determine if more than one lab is being created
        If ($Labs.Count -gt 1) {
            # More than one lab; use the plural
            $LabNoun = "labs"
        }
        $this.ozoLogger.Write(("Process starting (" + ($Labs -join " and ") + " " + $LabNoun + ")."),"Information")
        # Iterate over the labs; each VM is validated on its own, so a lab whose ISO is missing doesn't stop the other lab
        ForEach ($Lab in $Labs) {
            # Iterate over the lab's build sheet; create a VM object for each definition
            ForEach ($Definition in [OZOLabVM]::GetDefinitions($Lab,$ISOPaths)) {
                $this.ozoVMs.Add([OZOLabVM]::new($Definition,$Lab,$HyperVSwitch,$VHDXDir,$this.ozoLogger))
            }
        }
        # Determine if the environment validates
        If ($this.ValidateEnvironment($VHDXDir) -eq $true) {
            # Environment validates; iterate over the VMs to set the resolved switch and validate each one
            ForEach ($ozoVM in $this.ozoVMs) {
                $ozoVM.HyperVSwitch = $this.HyperVSwitch
                $null = $ozoVM.Validate()
            }
            # Call TestFreeSpace to warn if the new disks could leave too little free space
            $this.TestFreeSpace($VHDXDir)
            # Iterate over the VMs that validated; create each one that ShouldProcess confirms
            ForEach ($ozoVM in ($this.ozoVMs | Where-Object {$_.Status -eq "Pending"})) {
                # Determine if ShouldProcess confirms creating the VM
                If ($Cmdlet.ShouldProcess($ozoVM.VMName,"Create Hyper-V virtual machine")) {
                    # ShouldProcess confirms; create the VM
                    $ozoVM.Create()
                } Else {
                    # ShouldProcess does not confirm; record that the VM was not created
                    $ozoVM.Decline()
                }
            }
        } Else {
            # Environment does not validate; mark every VM invalid with the environment messages
            ForEach ($ozoVM in $this.ozoVMs) {
                $ozoVM.Invalidate($this.EnvironmentMessages)
            }
        }
        # Iterate over the VMs to log each outcome and collect the results
        ForEach ($ozoVM in $this.ozoVMs) {
            $ozoVM.LogOutcome()
            $this.Results.Add($ozoVM.GetResult())
        }
        # Determine if any AD VM was created; tell the operator the start order
        If (@($this.ozoVMs | Where-Object {$_.Lab -eq "AD" -And $_.Status -eq "Created"}).Count -gt 0) {
            # AD VMs were created; log the start order
            $this.ozoLogger.Write("Next, start 'OZO AD Lab Windows AD Domain Controller', then 'OZO AD Lab Windows Client' (or both together; the client waits up to 45 minutes for the domain controller).","Information")
        }
        # Get the names of the Linux VMs created in this run, in build-sheet order; the next step names only these
        [String[]] $CreatedLinuxVMNames = @($this.ozoVMs | Where-Object {$_.Lab -eq "Linux" -And $_.Status -eq "Created"} | ForEach-Object {[String]$_.VMName})
        # Determine if more than one Linux VM was created
        If ($CreatedLinuxVMNames.Count -gt 1) {
            # More than one Linux VM was created; log the next step for each of them
            $this.ozoLogger.Write(("Next, start '" + ($CreatedLinuxVMNames -join "' and '") + "' in either order, and install each one from its ISO at the VM's console."),"Information")
        # ElseIf determine if one Linux VM was created
        } ElseIf ($CreatedLinuxVMNames.Count -eq 1) {
            # One Linux VM was created; log the next step for that VM only
            $this.ozoLogger.Write(("Next, start '" + $CreatedLinuxVMNames[0] + "' and install it from its ISO at the VM's console."),"Information")
        }
        # Log a process complete message
        $this.ozoLogger.Write("Process complete.","Information")
    }
    # METHODS: ValidateEnvironment method
    Hidden [Boolean] ValidateEnvironment([String]$VHDXDir) {
        # Control variable
        [Boolean] $Return = $true
        # Try to get the Hyper-V feature
        Try {
            $Feature = Get-WindowsOptionalFeature -Online -FeatureName "Microsoft-Hyper-V" -ErrorAction Stop
            # Success; determine if the feature is missing or not enabled
            If ($null -eq $Feature -Or [String]$Feature.State -ne "Enabled") {
                # Feature is missing or not enabled; record an error
                $this.AddEnvironmentError("The Hyper-V feature is not enabled. Run ozo-lab-implement-prerequisites -Installation; see " + $this.PrerequisitesURL)
                $Return = $false
            }
        } Catch {
            # Failure; record an error
            $this.AddEnvironmentError("Unable to check the Hyper-V feature (" + $_.Exception.Message + "). See " + $this.PrerequisitesURL)
            $Return = $false
        }
        # Try to get the Hyper-V switch names; Get-VMSwitch -Name treats the name as a wildcard pattern, so list them all and compare exactly
        Try {
            [String[]] $SwitchNames = @(Get-VMSwitch -ErrorAction Stop | ForEach-Object {[String]$_.Name})
            # Success; resolve the switch to use
            $Resolution = [Main]::ResolveSwitch($this.SwitchBound,$this.HyperVSwitch,$SwitchNames,$this.DefaultSwitchName,$this.LegacySwitchName)
            # Determine if the switch can't be resolved
            If ([String]::IsNullOrEmpty($Resolution.Error) -eq $false) {
                # Switch can't be resolved; record an error
                $this.AddEnvironmentError($Resolution.Error + " See " + $this.PrerequisitesURL)
                $Return = $false
            } Else {
                # Switch resolved; use it
                $this.HyperVSwitch = $Resolution.Name
                # Determine if there is a fallback note
                If ([String]::IsNullOrEmpty($Resolution.Note) -eq $false) {
                    # Note exists; log it
                    $this.ozoLogger.Write($Resolution.Note,"Information")
                }
            }
        } Catch {
            # Failure; record an error (the Hyper-V PowerShell module may be missing)
            $this.AddEnvironmentError("Unable to list the Hyper-V switches (" + $_.Exception.Message + "). See " + $this.PrerequisitesURL)
            $Return = $false
        }
        # Determine if the VHDX folder is not writable; WhatIf is off so -WhatIf can't make the check fail, and the check only writes and deletes a temporary file
        If ((Test-OZOPath -Path $VHDXDir -Writable -WhatIf:$false -Confirm:$false) -eq $false) {
            # Folder is not writable; record an error
            $this.AddEnvironmentError("The VHDX folder '" + $VHDXDir + "' does not exist or is not writable.")
            $Return = $false
        }
        # Return
        return $Return
    }
    # METHODS: ResolveSwitch static method
    static [PSCustomObject] ResolveSwitch([Boolean]$Bound,[String]$Requested,[String[]]$SwitchNames,[String]$DefaultName,[String]$LegacyName) {
        # Set up the resolution
        $Resolution = [PSCustomObject]@{ Name = $Requested; Note = ""; Error = "" }
        # Determine if a switch name was given; use it exactly, without the fallback
        If ($Bound -eq $true) {
            # Determine if the switch is missing
            If ($SwitchNames -notcontains $Requested) {
                # Switch is missing; set the error
                $Resolution.Error = ("The Hyper-V switch '" + $Requested + "' was not found.")
            }
            # Return
            return $Resolution
        }
        # Set whether each lab switch exists
        [Boolean] $HasDefault = ($SwitchNames -contains $DefaultName)
        [Boolean] $HasLegacy = ($SwitchNames -contains $LegacyName)
        # Determine if both lab switches exist
        If ($HasDefault -eq $true -And $HasLegacy -eq $true) {
            # Both exist; only one can be the lab network, and only a person knows which
            $Resolution.Error = ("Both the '" + $DefaultName + "' and '" + $LegacyName + "' switches exist. Choose one with -HyperVSwitch.")
        # ElseIf determine if only the default switch exists
        } ElseIf ($HasDefault -eq $true) {
            # Only the default switch exists; use it
            $Resolution.Name = $DefaultName
        # ElseIf determine if only the legacy switch exists
        } ElseIf ($HasLegacy -eq $true) {
            # Only the legacy switch exists; use it
            $Resolution.Name = $LegacyName
            $Resolution.Note = ("Using the existing switch '" + $LegacyName + "' from an earlier version of the lab.")
        } Else {
            # Neither exists; set the error
            $Resolution.Error = ("The Hyper-V switch '" + $DefaultName + "' was not found. Run ozo-lab-implement-prerequisites -Installation to create it.")
        }
        # Return
        return $Resolution
    }
    # METHODS: AddEnvironmentError method
    Hidden [Void] AddEnvironmentError([String]$Message) {
        # Record the message and log it
        $this.EnvironmentMessages.Add($Message)
        $this.ozoLogger.Write($Message,"Error")
    }
    # METHODS: TestFreeSpace method
    Hidden [Void] TestFreeSpace([String]$VHDXDir) {
        # Set the planned total to zero
        [Int64] $PlannedBytes = 0
        # Iterate over the VMs that validated; add the full size of every disk that will be created
        ForEach ($ozoVM in ($this.ozoVMs | Where-Object {$_.Status -eq "Pending"})) {
            $PlannedBytes += $ozoVM.FullSizeBytes()
        }
        # Determine if no disks will be created
        If ($PlannedBytes -eq 0) {
            # No disks will be created; return without checking
            return
        }
        # Try to get the free space on the VHDX drive; Split-Path fails for a UNC path, which has no drive letter to check
        Try {
            [String] $Qualifier = Split-Path -Path $VHDXDir -Qualifier -ErrorAction Stop
            $Drive = Get-PSDrive -Name $Qualifier.TrimEnd(":") -PSProvider FileSystem -ErrorAction Stop
            # Calculate the bytes left once every new disk grows to its full size
            [Int64] $RemainingBytes = [Int64]$Drive.Free - $PlannedBytes
            # Success; determine if the drive would drop below the minimum
            If ($RemainingBytes -lt $this.MinimumFreeBytes) {
                # Drive would drop below the minimum; log a warning
                $this.ozoLogger.Write(("Drive " + $Qualifier + " has " + [Math]::Round([Int64]$Drive.Free / 1GB) + " GB free. If every new disk grows to its full size (" + [Math]::Round($PlannedBytes / 1GB) + " GB), " + [Math]::Round($RemainingBytes / 1GB) + " GB will be left, below the recommended " + [Math]::Round($this.MinimumFreeBytes / 1GB) + " GB."),"Warning")
            }
        } Catch {
            # Failure; log that the check was skipped
            $this.ozoLogger.Write(("Unable to check the free space for '" + $VHDXDir + "' (" + $_.Exception.Message + ")."),"Information")
        }
    }
}
# OZOLabVM class
Class OZOLabVM {
    # PROPERTIES: Booleans
    [Boolean] $MacAddressSpoofing   = $false
    [Boolean] $NestedVirtualization = $false
    [Boolean] $NetworkGuards        = $true
    [Boolean] $VirtualTPM           = $false
    # PROPERTIES: Int32s
    [Int32] $DataDiskCount       = 0
    [Int32] $MemoryBufferPercent = 0
    [Int32] $ProcessorCount      = 0
    # PROPERTIES: Int64s
    [Int64] $DataDiskBytes      = 0
    [Int64] $MemoryBytes        = 0
    [Int64] $MinimumMemoryBytes = 0
    [Int64] $OSDiskBytes        = 0
    # PROPERTIES: Hidden Booleans
    Hidden [Boolean] $OwnsVM = $false
    # PROPERTIES: Hidden PSCustomObjects
    Hidden [PSCustomObject] $ozoLogger = $null
    # PROPERTIES: Hidden Strings
    Hidden [String] $VMId = ""
    # PROPERTIES: Hidden String Lists
    Hidden [System.Collections.Generic.List[String]] $OwnedFiles = @()
    # PROPERTIES: Strings
    [String] $FallbackISOPath    = ""
    [String] $HyperVSwitch       = $null
    [String] $ISOPath            = $null
    [String] $Lab                = $null
    [String] $OSDiskPath         = $null
    [String] $SecureBootTemplate = ""
    [String] $Status             = "Pending"
    [String] $VMName             = $null
    # PROPERTIES: String Lists
    [System.Collections.Generic.List[String]] $DataDiskPaths = @()
    [System.Collections.Generic.List[String]] $Messages      = @()
    # METHODS: Constructor method
    OZOLabVM([PSCustomObject]$Definition,[String]$Lab,[String]$HyperVSwitch,[String]$VHDXDir,[PSCustomObject]$Logger) {
        # Set properties from the definition
        $this.VMName               = $Definition.VMName
        $this.ProcessorCount       = $Definition.ProcessorCount
        $this.MemoryBytes          = $Definition.MemoryBytes
        $this.MinimumMemoryBytes   = $Definition.MinimumMemoryBytes
        $this.MemoryBufferPercent  = $Definition.MemoryBufferPercent
        $this.OSDiskBytes          = $Definition.OSDiskBytes
        $this.DataDiskCount        = $Definition.DataDiskCount
        $this.DataDiskBytes        = $Definition.DataDiskBytes
        $this.NestedVirtualization = $Definition.NestedVirtualization
        $this.MacAddressSpoofing   = $Definition.MacAddressSpoofing
        $this.SecureBootTemplate   = $Definition.SecureBootTemplate
        $this.VirtualTPM           = $Definition.VirtualTPM
        $this.NetworkGuards        = $Definition.NetworkGuards
        $this.ISOPath              = $Definition.ISOPath
        $this.FallbackISOPath      = $Definition.FallbackISOPath
        $this.Lab                  = $Lab
        $this.HyperVSwitch         = $HyperVSwitch
        $this.ozoLogger            = $Logger
        # Set the OS disk path; the OS disk is "<VMName>.vhdx" and the data disks are "<VMName> Data <N>.vhdx", so they can't collide
        $this.OSDiskPath = (Join-Path -Path $VHDXDir -ChildPath ($this.VMName + ".vhdx"))
        # Iterate over the data disk numbers to set each data disk path
        For ([Int32] $Disk = 1; $Disk -le $this.DataDiskCount; $Disk++) {
            $this.DataDiskPaths.Add((Join-Path -Path $VHDXDir -ChildPath ($this.VMName + " Data " + $Disk + ".vhdx")))
        }
    }
    # METHODS: GetDefinitions static method
    static [PSCustomObject[]] GetDefinitions([String]$Lab,[Hashtable]$ISOPaths) {
        # Determine if the lab is AD; each definition is one VM from that lab's build sheet
        If ($Lab -eq "AD") {
            # Lab is AD: dynamic memory with a 512 MB minimum, Secure Boot with the Windows template and a vTPM; the DC is the lab's DHCP server, so its adapter has no DHCP or router guard
            return @(
                [PSCustomObject]@{ VMName = "OZO AD Lab Windows AD Domain Controller"; ProcessorCount = 1; MemoryBytes = 2GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; DataDiskBytes = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $false; ISOPath = $ISOPaths["Server"]; FallbackISOPath = "" }
                [PSCustomObject]@{ VMName = "OZO AD Lab Windows Client"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; DataDiskBytes = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $true; ISOPath = $ISOPaths["Client"]; FallbackISOPath = "" }
            )
        }
        # Lab is Linux: static memory, because nested hypervisors and the ZFS ARC both work badly with dynamic memory; Secure Boot off, because the distributions don't sign the OpenZFS kernel modules
        return @(
            [PSCustomObject]@{ VMName = "OZO Linux Lab AlmaLinux"; ProcessorCount = 4; MemoryBytes = 12GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 80GB; DataDiskCount = 4; DataDiskBytes = 10GB; NestedVirtualization = $true; MacAddressSpoofing = $true; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = $ISOPaths["AlmaLinux"]; FallbackISOPath = $ISOPaths["AlmaLinuxFallback"] }
            [PSCustomObject]@{ VMName = "OZO Linux Lab Debian"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 40GB; DataDiskCount = 2; DataDiskBytes = 10GB; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = $ISOPaths["Debian"]; FallbackISOPath = $ISOPaths["DebianFallback"] }
        )
    }
    # METHODS: FullSizeBytes method
    [Int64] FullSizeBytes() {
        # Return the total size of the VM's disks when each grows to its full size
        return ($this.OSDiskBytes + ($this.DataDiskCount * $this.DataDiskBytes))
    }
    # METHODS: Validate method
    [Boolean] Validate() {
        # Try to list the existing VMs; filter with -eq, because Get-VM -Name treats the name as a wildcard pattern and writes an error when nothing matches
        Try {
            # Determine if the VM already exists
            If (@(Get-VM -ErrorAction Stop | Where-Object {$_.Name -eq $this.VMName}).Count -gt 0) {
                # VM exists; skip it
                $this.Messages.Add("VM already exists; skipping.")
                $this.Status = "Skipped"
                # Return
                return $false
            }
            # Success
        } Catch {
            # Failure; mark the VM invalid
            $this.Messages.Add(("Unable to list the existing VMs (" + $_.Exception.Message + ")."))
            $this.Status = "Invalid"
            # Return
            return $false
        }
        # Keep the customized ISO's path for the messages
        [String] $CustomizedISOPath = $this.ISOPath
        # Determine if the ISO does not exist
        If ((Test-Path -LiteralPath $this.ISOPath -PathType Leaf) -eq $false) {
            # ISO does not exist; determine if there is no fallback (an AD VM, or a path the operator gave)
            If ([String]::IsNullOrEmpty($this.FallbackISOPath) -eq $true) {
                # No fallback; mark the VM invalid
                $this.Messages.Add(("Cannot find the ISO '" + $this.ISOPath + "'."))
                $this.Status = "Invalid"
            # ElseIf determine if the fallback, a stock ISO, exists
            } ElseIf ((Test-Path -LiteralPath $this.FallbackISOPath -PathType Leaf) -eq $true) {
                # Fallback exists; use it
                $this.ISOPath = $this.FallbackISOPath
            } Else {
                # Neither ISO exists; mark the VM invalid
                $this.Messages.Add(("Cannot find the ISO '" + $this.ISOPath + "', which ozo-lab-customize-isos makes, or the stock ISO '" + $this.FallbackISOPath + "'."))
                $this.Status = "Invalid"
            }
        }
        # Iterate over the disk paths
        ForEach ($Path in $this.DiskPaths()) {
            # Determine if the path already exists; this guarantees that rollback only deletes files that this run created
            If ((Test-Path -LiteralPath $Path) -eq $true) {
                # Path exists; mark the VM invalid
                $this.Messages.Add(("The VHDX file '" + $Path + "' already exists; move or delete it, or use another -VHDXDir."))
                $this.Status = "Invalid"
            }
        }
        # Determine if the VM validated with the fallback ISO; a VM that can't be created doesn't need the warning
        If ($this.Status -eq "Pending" -And $this.ISOPath -ne $CustomizedISOPath) {
            # VM validated with the fallback ISO; warn that it isn't customized
            $this.ozoLogger.Write(($this.VMName + ": cannot find the customized ISO '" + $CustomizedISOPath + "', so using the stock ISO '" + $this.ISOPath + "'. A stock ISO isn't customized for the lab: it won't install by itself, so you enter the install options by hand at the VM's console. To avoid that, make the customized ISO with ozo-lab-customize-isos first."),"Warning")
        }
        # Return
        return ($this.Status -eq "Pending")
    }
    # METHODS: DiskPaths method
    Hidden [String[]] DiskPaths() {
        # Return the OS disk path followed by the data disk paths
        return (@($this.OSDiskPath) + $this.DataDiskPaths.ToArray())
    }
    # METHODS: Invalidate method
    [Void] Invalidate([System.Collections.Generic.List[String]]$Reasons) {
        # Iterate over the reasons to record each one
        ForEach ($Reason in $Reasons) {
            $this.Messages.Add($Reason)
        }
        # Set the status
        $this.Status = "Invalid"
    }
    # METHODS: Decline method
    [Void] Decline() {
        # Record that the VM was not created
        $this.Messages.Add("Not created, because -WhatIf was used or the confirmation was declined.")
        $this.Status = "Declined"
    }
    # METHODS: Create method
    [Void] Create() {
        # Track the current step for the error message
        [String] $Step = $null
        # Try to create and configure the VM
        Try {
            # Claim the VM's name, then the OS disk path; in that order, because a VM that appears may bring its own OS disk
            $Step = "create the VM and its OS disk"
            $this.ClaimVM()
            $this.ClaimFile($this.OSDiskPath)
            # Record the VM as this run's, so rollback may remove it even if New-VM fails part-way; then create it with its OS disk and network adapter, and keep its Id, because names aren't unique
            $this.OwnsVM = $true
            $this.VMId = (New-VM -Name $this.VMName -Generation 2 -MemoryStartupBytes $this.MemoryBytes -SwitchName $this.HyperVSwitch -NewVHDPath $this.OSDiskPath -NewVHDSizeBytes $this.OSDiskBytes -ErrorAction Stop).Id
            # Set the processor count and the automatic start and stop actions; turn checkpoints and automatic checkpoints off, because the labs are rebuilt rather than rolled back
            $Step = "configure the VM"
            Set-VM -Name $this.VMName -ProcessorCount $this.ProcessorCount -AutomaticStartAction "Nothing" -AutomaticStopAction "ShutDown" -CheckpointType "Disabled" -AutomaticCheckpointsEnabled $false -ErrorAction Stop
            # Set the step for the memory
            $Step = "configure the memory"
            # Determine if the VM has dynamic memory
            If ($this.MinimumMemoryBytes -gt 0) {
                # VM has dynamic memory; the startup and maximum are the build-sheet memory
                Set-VMMemory -VMName $this.VMName -DynamicMemoryEnabled $true -StartupBytes $this.MemoryBytes -MinimumBytes $this.MinimumMemoryBytes -MaximumBytes $this.MemoryBytes -Buffer $this.MemoryBufferPercent -ErrorAction Stop
            } Else {
                # VM has static memory
                Set-VMMemory -VMName $this.VMName -DynamicMemoryEnabled $false -StartupBytes $this.MemoryBytes -ErrorAction Stop
            }
            # Set nested virtualization, which is only allowed while the VM is off; turn processor compatibility off, because it hides the x86-64-v3 instructions that AlmaLinux 10 needs
            $Step = "configure the processor"
            Set-VMProcessor -VMName $this.VMName -ExposeVirtualizationExtensions $this.NestedVirtualization -CompatibilityForMigrationEnabled $false -ErrorAction Stop
            # Iterate over the data disk paths to create and attach each data disk
            ForEach ($Path in $this.DataDiskPaths) {
                $Step = ("create the data disk '" + $Path + "'")
                $this.ClaimFile($Path)
                $null = New-VHD -Path $Path -SizeBytes $this.DataDiskBytes -Dynamic -ErrorAction Stop
                $Step = ("attach the data disk '" + $Path + "'")
                Add-VMHardDiskDrive -VMName $this.VMName -ControllerType SCSI -Path $Path -ErrorAction Stop
            }
            # Add a DVD drive with the ISO
            $Step = "add the DVD drive"
            $DvdDrive = Add-VMDvdDrive -VMName $this.VMName -Path $this.ISOPath -Passthru -ErrorAction Stop
            # Set the step for the firmware
            $Step = "configure the firmware"
            # Determine if the VM has no Secure Boot template
            If ([String]::IsNullOrEmpty($this.SecureBootTemplate) -eq $true) {
                # No template; turn Secure Boot off and make the DVD drive the first boot device
                Set-VMFirmware -VMName $this.VMName -EnableSecureBoot Off -FirstBootDevice $DvdDrive -ErrorAction Stop
            } Else {
                # Template; turn Secure Boot on with it and make the DVD drive the first boot device
                Set-VMFirmware -VMName $this.VMName -EnableSecureBoot On -SecureBootTemplate $this.SecureBootTemplate -FirstBootDevice $DvdDrive -ErrorAction Stop
            }
            # Determine if the VM has a virtual TPM
            If ($this.VirtualTPM -eq $true) {
                # VM has a virtual TPM; the key protector must exist before the TPM is enabled, and the local key protector ties the TPM to this host's guardian
                $Step = "set the key protector"
                Set-VMKeyProtector -VMName $this.VMName -NewLocalKeyProtector -ErrorAction Stop
                $Step = "enable the virtual TPM"
                Enable-VMTPM -VMName $this.VMName -ErrorAction Stop
            }
            # Set MAC address spoofing, so nested guests bridged to this VM's adapter can reach the network; set DHCP guard and router guard, so a lab VM can't answer as a DHCP server or router unless it is the DC
            $Step = "configure the network adapter"
            Set-VMNetworkAdapter -VMName $this.VMName -MacAddressSpoofing ([OZOLabVM]::OnOff($this.MacAddressSpoofing)) -DhcpGuard ([OZOLabVM]::OnOff($this.NetworkGuards)) -RouterGuard ([OZOLabVM]::OnOff($this.NetworkGuards)) -ErrorAction Stop
            # Turn on every integration service; they're read from the VM because their display names are localized
            $Step = "turn on the integration services"
            Get-VMIntegrationService -VMName $this.VMName -ErrorAction Stop | Enable-VMIntegrationService -ErrorAction Stop
            # Success; record the Created status
            $this.Messages.Add("Created.")
            $this.Status = "Created"
        } Catch {
            # Failure; record the failed step and roll back
            $this.Messages.Add(("Failed to " + $Step + ": " + $_.Exception.Message))
            $this.RollBack()
        }
    }
    # METHODS: OnOff static method
    static [String] OnOff([Boolean]$Value) {
        # Return the Hyper-V On/Off value for a Boolean
        # Determine if the value is true
        If ($Value -eq $true) {
            # Value is true; return On
            return "On"
        }
        # Value is false; return Off
        return "Off"
    }
    # METHODS: ClaimVM method
    Hidden [Void] ClaimVM() {
        # Determine if a VM with this name appeared after validation
        If (@(Get-VM -ErrorAction Stop | Where-Object {$_.Name -eq $this.VMName}).Count -gt 0) {
            # VM appeared after validation; it is not this run's, so stop before creating anything
            throw ("A VM named '" + $this.VMName + "' appeared after validation.")
        }
    }
    # METHODS: ClaimFile method
    Hidden [Void] ClaimFile([String]$Path) {
        # Determine if the file appeared after validation
        If ((Test-Path -LiteralPath $Path) -eq $true) {
            # File appeared after validation; it is not this run's, so stop without claiming it
            throw ("The VHDX file '" + $Path + "' appeared after validation.")
        }
        # Record the file as this run's, so rollback may delete it even if the step that creates it fails part-way
        $this.OwnedFiles.Add($Path)
    }
    # METHODS: RollBack method
    Hidden [Void] RollBack() {
        # Try to remove the VM
        Try {
            # Iterate over the VMs that this run created; remove each one, which does not delete its VHDX files
            ForEach ($VM in $this.ExistingOwnedVMs()) {
                Remove-VM -VM $VM -Force -ErrorAction Stop
            }
            # Success
        } Catch {
            # Failure; leave the VHDX files, because the VM may still use them
            $this.Messages.Add(("Unable to remove the VM (" + $_.Exception.Message + "); the VM and these VHDX files were left for manual clean-up: " + ($this.ExistingOwnedFiles() -join "; ")))
            $this.Status = "RollbackFailed"
            # Return
            return
        }
        # Control variable
        [Boolean] $Complete = $true
        # Iterate over the files that this run created
        ForEach ($Path in $this.ExistingOwnedFiles()) {
            # Try to delete the file
            Try {
                Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
                # Success
            } Catch {
                # Failure; record the file for manual clean-up
                $this.Messages.Add(("Unable to delete '" + $Path + "' (" + $_.Exception.Message + "); delete it manually."))
                $Complete = $false
            }
        }
        # Determine if the rollback completed
        If ($Complete -eq $true) {
            # Rollback completed; set Failed, because the VM was not created
            $this.Messages.Add("Rolled back: removed the VM and the VHDX files this run created.")
            $this.Status = "Failed"
        } Else {
            # Rollback did not complete; set RollbackFailed
            $this.Status = "RollbackFailed"
        }
    }
    # METHODS: ExistingOwnedVMs method
    Hidden [Object[]] ExistingOwnedVMs() {
        # Determine if this run never called New-VM
        If ($this.OwnsVM -eq $false) {
            # New-VM was never called; any VM with this name is not this run's
            return @()
        }
        # List the VMs
        [Object[]] $VMs = @(Get-VM -ErrorAction Stop)
        # Determine if New-VM returned the VM's Id
        If ([String]::IsNullOrEmpty($this.VMId) -eq $false) {
            # New-VM returned the Id; return the VM that has it
            return @($VMs | Where-Object {$_.Id -eq $this.VMId})
        }
        # New-VM failed, so there's no Id; it may still have created the VM, and no VM had this name just before, so find it by name
        [Object[]] $NamedVMs = @($VMs | Where-Object {$_.Name -eq $this.VMName})
        # Determine if more than one VM has this name
        If ($NamedVMs.Count -gt 1) {
            # More than one VM has this name; stop, because there's no way to tell which is this run's
            throw ("more than one VM is named '" + $this.VMName + "'")
        }
        # Return
        return $NamedVMs
    }
    # METHODS: ExistingOwnedFiles method
    Hidden [String[]] ExistingOwnedFiles() {
        # Return the files that this run created and that still exist
        return @($this.OwnedFiles | Where-Object {(Test-Path -LiteralPath $_) -eq $true})
    }
    # METHODS: LogOutcome method
    [Void] LogOutcome() {
        # Default to the Information level
        [String] $Level = "Information"
        # Determine if the status is a failure
        If (@("Invalid","Failed","RollbackFailed") -Contains $this.Status) {
            # Status is a failure; use the Error level
            $Level = "Error"
        }
        # Log the outcome
        $this.ozoLogger.Write(($this.VMName + ": " + $this.Status + ". " + ($this.Messages -join " ")),$Level)
    }
    # METHODS: GetResult method
    [PSCustomObject] GetResult() {
        # Return a result object for the pipeline
        return [PSCustomObject]@{
            PSTypeName           = "OZOLabVMResult"
            VMName               = $this.VMName
            Lab                  = $this.Lab
            Status               = $this.Status
            ProcessorCount       = $this.ProcessorCount
            MemoryBytes          = $this.MemoryBytes
            DynamicMemory        = ($this.MinimumMemoryBytes -gt 0)
            NestedVirtualization = $this.NestedVirtualization
            SecureBoot           = ([String]::IsNullOrEmpty($this.SecureBootTemplate) -eq $false)
            HyperVSwitch         = $this.HyperVSwitch
            ISOPath              = $this.ISOPath
            OSDiskPath           = $this.OSDiskPath
            DataDiskPaths        = $this.DataDiskPaths.ToArray()
            Messages             = $this.Messages.ToArray()
        }
    }
}

# MAIN
# Determine if the script was run rather than dot-sourced; the tests dot-source it to load the classes without creating anything
If ($MyInvocation.InvocationName -ne ".") {
    # Collect the ISO paths for every lab
    [Hashtable] $ISOPaths = @{ Client = $ClientISOPath; Server = $ServerISOPath; AlmaLinux = $AlmaLinuxISOPath; Debian = $DebianISOPath }
    # Determine if the AlmaLinux ISO path was not given
    If ($PSBoundParameters.ContainsKey("AlmaLinuxISOPath") -eq $false) {
        # Path was not given; fall back to the stock ISO if the customized one doesn't exist
        $ISOPaths["AlmaLinuxFallback"] = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\AlmaLinux-10.3-x86_64-boot.iso")
    }
    # Determine if the Debian ISO path was not given
    If ($PSBoundParameters.ContainsKey("DebianISOPath") -eq $false) {
        # Path was not given; fall back to the stock ISO if the customized one doesn't exist
        $ISOPaths["DebianFallback"] = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads\debian-13.8.0-amd64-netinst.iso")
    }
    # Set the labs from the parameter set: neither switch (the All set) or both switches (the Both set) create both labs
    [String[]] $Labs = @("AD","Linux")
    # Determine if one lab was chosen with -AD or -Linux alone
    If (@("AD","Linux") -Contains $PSCmdlet.ParameterSetName) {
        # One lab was chosen; create only that lab
        $Labs = @($PSCmdlet.ParameterSetName)
    }
    # Create the VMs and write one result object per VM to the pipeline
    [PSCustomObject[]] $Results = ([Main]::new($Labs,$ISOPaths,$HyperVSwitch,$PSBoundParameters.ContainsKey("HyperVSwitch"),$VHDXDir,$PSCmdlet)).Results
    $Results
    # Determine if any VM failed a check or a step; Created, Skipped and Declined are not failures
    If (@($Results | Where-Object {@("Invalid","Failed","RollbackFailed") -Contains $_.Status}).Count -gt 0) {
        # A VM failed; exit with 1
        exit 1
    }
    # No VM failed; exit with 0
    exit 0
}
