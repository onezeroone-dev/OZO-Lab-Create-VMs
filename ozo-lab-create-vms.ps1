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

    For an ISO whose path you don't give, the script looks in the Downloads folder of the account signed in to the desktop, which may not be the elevated account running the script; that's where ozo-lab-customize-isos saves the ISOs. If it can't tell who is signed in, or can't find that account's Downloads folder, it looks in the Downloads folder of the account running it. It looks only in the Downloads folder inside the account's profile folder, so if you moved yours, give the ISO paths. If File Explorer runs as more than one account in this session, the script can't tell whose Downloads folder to use, so a VM whose ISO path you didn't give is Invalid, unless it already exists; a VM whose ISO path you gave isn't affected.

    If you elevated as a different account and didn't give an ISO's path, the script won't follow a link in the signed-in account's Downloads folder: a VM whose ISO is a link is Invalid, and so is every VM without a path if the folder itself is a link. Give the path to use it anyway. The script also logs a warning, but carries on, if a customized ISO that it found by its default name is marked as downloaded from the internet or another computer.

    Before it creates anything, the script checks that the Hyper-V feature is enabled, that the switch exists and that the VHDX folder is writable. For each VM, it then checks that the ISO exists and that none of the VM's VHDX files exist yet. A VM that already exists is skipped. If a step fails part-way, the script removes that VM and deletes only the VHDX files that this run created. It warns if the VHDX drive would have less than 50 GB free once every new disk grows to its full size.

    When it creates both labs, a problem with one lab's VMs (for example, a missing ISO) doesn't stop the other lab's VMs from being created. A problem with the host stops both.

    The script doesn't start the VMs; for each lab whose VMs it created, it ends with a message saying what to do next. It writes one OZOLabVMResult object per VM to the pipeline, AD lab first, and writes its messages through OZOLogger. Whichever labs it creates, it exits with 1 if any VM is Invalid, Failed or RollbackFailed, and with 0 otherwise.
    .PARAMETER AD
    Creates the Active Directory lab VMs. Without -Linux, it creates only these. With -Linux, or with neither switch, the script creates both labs.
    .PARAMETER Linux
    Creates the Linux lab VMs. Without -AD, it creates only these. With -AD, or with neither switch, the script creates both labs.
    .PARAMETER ClientISOPath
    Specifies the path to the custom Windows client ISO. Used for the AD lab, so not with -Linux alone. The default is OZO-AD-Lab-Windows-Client.iso in the Downloads folder of the account signed in to the desktop.
    .PARAMETER ServerISOPath
    Specifies the path to the custom Windows Server ISO. Used for the AD lab, so not with -Linux alone. The default is OZO-AD-Lab-Windows-Server.iso in the Downloads folder of the account signed in to the desktop.
    .PARAMETER AlmaLinuxISOPath
    Specifies the path to the AlmaLinux 10 installation ISO. Used for the Linux lab, so not with -AD alone. The default is OZO-Linux-Lab-AlmaLinux.iso in the Downloads folder of the account signed in to the desktop, the customized ISO that ozo-lab-customize-isos makes. If that file doesn't exist, the script uses the stock ISO in the same folder, named AlmaLinux-10.3-x86_64-boot.iso or almalinux.iso (in that order), if one is there, and logs a warning. A path you give is used exactly, without that fallback.
    .PARAMETER DebianISOPath
    Specifies the path to the Debian 13 netinst ISO. Used for the Linux lab, so not with -AD alone. The default is OZO-Linux-Lab-Debian.iso in the Downloads folder of the account signed in to the desktop, the customized ISO that ozo-lab-customize-isos makes. If that file doesn't exist, the script uses the stock ISO in the same folder, named debian-13.8.0-amd64-netinst.iso or debian.iso (in that order), if one is there, and logs a warning. A path you give is used exactly, without that fallback.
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
    Creates both labs (all four VMs) from the ISOs in the default Downloads folder. If one ISO is missing, the other VMs are still created, and the script exits with 1.
    .EXAMPLE
    ozo-lab-create-vms -AD
    Creates the two AD lab VMs from the custom ISOs in the default Downloads folder.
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
    PSCustomObject. One OZOLabVMResult object per VM, with the properties VMName, Lab, Status, ProcessorCount, MemoryBytes, DynamicMemory, NestedVirtualization, SecureBoot, HyperVSwitch, ISOPath, OSDiskPath, DataDiskPaths and Messages. Status is Created, Skipped (the VM already exists), Invalid (a check failed, so nothing was created), Declined (-WhatIf, or the confirmation was declined), Failed (a step failed, and whatever this run had created for the VM was removed) or RollbackFailed (a step failed and the clean-up didn't finish; see Messages).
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
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the custom Windows client ISO.")][Parameter(Mandatory=$false,ParameterSetName="AD",HelpMessage="Specifies the path to the custom Windows client ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the custom Windows client ISO.")][ValidateNotNullOrEmpty()][String]$ClientISOPath,
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the custom Windows Server ISO.")][Parameter(Mandatory=$false,ParameterSetName="AD",HelpMessage="Specifies the path to the custom Windows Server ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the custom Windows Server ISO.")][ValidateNotNullOrEmpty()][String]$ServerISOPath,
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][Parameter(Mandatory=$false,ParameterSetName="Linux",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the AlmaLinux 10 installation ISO.")][ValidateNotNullOrEmpty()][String]$AlmaLinuxISOPath,
    [Parameter(Mandatory=$false,ParameterSetName="All",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][Parameter(Mandatory=$false,ParameterSetName="Linux",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][Parameter(Mandatory=$false,ParameterSetName="Both",HelpMessage="Specifies the path to the Debian 13 netinst ISO.")][ValidateNotNullOrEmpty()][String]$DebianISOPath,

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
        # Create a logger object
        $this.ozoLogger = (New-OZOLogger)
        # Set the lab noun for the start message
        [String] $LabNoun = "lab"
        # Determine if more than one lab is being created
        If ($Labs.Count -gt 1) {
            # More than one lab; use the plural
            $LabNoun = "labs"
        }
        # Log a process start message
        $this.ozoLogger.Write(("Process starting (" + ($Labs -join " and ") + " " + $LabNoun + ")."),"Information")
        # Set the ISO paths; use the ones the operator gave, and a default for each of the others
        [Hashtable] $ResolvedISOPaths = $this.ResolveISOPaths($Labs,$ISOPaths)
        # Iterate over the labs; each VM is validated on its own, so a lab whose ISO is missing doesn't stop the other lab
        ForEach ($Lab in $Labs) {
            # Iterate over the lab's build sheet; create a VM object for each definition
            ForEach ($Definition in [OZOLabVM]::GetDefinitions($Lab,$ResolvedISOPaths)) {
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
        # Determine if any AD VM was created
        If (@($this.ozoVMs | Where-Object {$_.Lab -eq "AD" -And $_.Status -eq "Created"}).Count -gt 0) {
            # AD VMs were created; log the start order
            $this.ozoLogger.Write("Next, start 'OZO AD Lab Windows AD Domain Controller', then 'OZO AD Lab Windows Client' (or both together; the client waits up to 45 minutes for the domain controller).","Information")
        }
        # Get the names of the Linux VMs created in this run, in build-sheet order; the next step names only these
        [String[]] $CreatedLinuxVMNames = @($this.ozoVMs | Where-Object {$_.Lab -eq "Linux" -And $_.Status -eq "Created"} | ForEach-Object {[String]$_.VMName})
        # Set the warning that ends the next step; it covers both kinds of ISO, because the operator may have given the path of either
        [String] $LinuxISOWarning = " Caution: an ISO made by ozo-lab-customize-isos installs by itself after 60 seconds, and erases the VM's first disk (the OS disk, not the data disks) without asking. A stock ISO erases nothing until you enter the install options by hand."
        # Determine if more than one Linux VM was created
        If ($CreatedLinuxVMNames.Count -gt 1) {
            # More than one Linux VM was created; log the next step for each of them
            $this.ozoLogger.Write(("Next, start '" + ($CreatedLinuxVMNames -join "' and '") + "' in either order, and install each one from its ISO at the VM's console." + $LinuxISOWarning),"Information")
        # ElseIf determine if one Linux VM was created
        } ElseIf ($CreatedLinuxVMNames.Count -eq 1) {
            # One Linux VM was created; log the next step for that VM only
            $this.ozoLogger.Write(("Next, start '" + $CreatedLinuxVMNames[0] + "' and install it from its ISO at the VM's console." + $LinuxISOWarning),"Information")
        }
        # Log a process complete message
        $this.ozoLogger.Write("Process complete.","Information")
    }
    # METHODS: ResolveISOPaths method
    Hidden [Hashtable] ResolveISOPaths([String[]]$Labs,[Hashtable]$GivenPaths) {
        # Set the default file names of each lab's ISOs, in the order to look for them; for Linux, the customized ISO, then the stock ISO's original name, then the short name that ozo-lab-customize-isos uses
        [Hashtable] $DefaultNames = @{
            AD    = @{ Server = @("OZO-AD-Lab-Windows-Server.iso"); Client = @("OZO-AD-Lab-Windows-Client.iso") }
            Linux = @{ AlmaLinux = @("OZO-Linux-Lab-AlmaLinux.iso","AlmaLinux-10.3-x86_64-boot.iso","almalinux.iso"); Debian = @("OZO-Linux-Lab-Debian.iso","debian-13.8.0-amd64-netinst.iso","debian.iso") }
        }
        # Start with the paths the operator gave, which are used exactly
        [Hashtable] $ISOPaths = $GivenPaths.Clone()
        # Set up the ISOs whose paths were not given
        [Hashtable] $Missing = @{}
        # Iterate over the labs to collect them
        ForEach ($Lab in $Labs) {
            # Iterate over the lab's ISOs
            ForEach ($Key in $DefaultNames[$Lab].Keys) {
                # Determine if the path was not given
                If ($GivenPaths.ContainsKey($Key) -eq $false) {
                    # Path was not given; it needs a default
                    $Missing[$Key] = $DefaultNames[$Lab][$Key]
                }
            }
        }
        # Determine if every path was given
        If ($Missing.Count -eq 0) {
            # Every path was given; return without looking for a Downloads folder, so a problem with it can't affect the run
            return $ISOPaths
        }
        # Find the Downloads folder
        $Downloads = $this.FindDownloads()
        # Iterate over the ISOs that need a default; set each one's path, fallback paths and problem (why the default can't be used, or an empty string)
        ForEach ($Key in $Missing.Keys) {
            [String[]] $Paths = @($Missing[$Key] | ForEach-Object {Join-Path -Path $Downloads.Directory -ChildPath $_})
            $ISOPaths[$Key] = $Paths[0]
            $ISOPaths[($Key + "Fallback")] = [String[]]@($Paths | Select-Object -Skip 1)
            $ISOPaths[($Key + "Problem")] = ""
            $ISOPaths[($Key + "IsDefault")] = $true
            # Determine if the Downloads folder can't be used
            If ([String]::IsNullOrEmpty($Downloads.Problem) -eq $false) {
                # Downloads folder can't be used; say how to give this ISO's path instead
                $ISOPaths[($Key + "Problem")] = ($Downloads.Problem + " Give the ISO's path with -" + $Key + "ISOPath" + $Downloads.Advice)
            # ElseIf determine if the Downloads folder is another account's
            } ElseIf ($Downloads.OtherAccount -eq $true) {
                # Downloads folder is another account's, and that account could put a link there; check every path the ISO could have before anything opens one
                # Iterate over the paths
                ForEach ($Path in $Paths) {
                    # Check the path for a link
                    [String] $LinkProblem = [Main]::GetLinkProblem($Path)
                    # Determine if this is the first path that is a link, or can't be checked
                    If ([String]::IsNullOrEmpty($ISOPaths[($Key + "Problem")]) -eq $true -And [String]::IsNullOrEmpty($LinkProblem) -eq $false) {
                        # Path is a link, or can't be checked; refuse it, and don't fall back to another ISO
                        $ISOPaths[($Key + "Problem")] = ("Refusing to use '" + $Path + "', because it " + $LinkProblem + ". It's in another account's Downloads folder, where a link could lead anywhere, such as to another computer. Give the ISO's path with -" + $Key + "ISOPath, or replace the link with the ISO itself.")
                    }
                }
            }
        }
        # Return
        return $ISOPaths
    }
    # METHODS: FindDownloads method
    Hidden [PSCustomObject] FindDownloads() {
        # Start with the running account's Downloads folder; the desktop may be signed in as another account, and its Downloads folder is where ozo-lab-customize-isos saves the ISOs
        $Downloads = [PSCustomObject]@{ Directory = (Join-Path -Path $Env:UserProfile -ChildPath "Downloads"); OtherAccount = $false; Problem = ""; Advice = "." }
        # Get the accounts the desktop is signed in as
        [String[]] $DesktopSids = [Main]::GetDesktopSids()
        # Determine if File Explorer runs as more than one account in this session
        If ($DesktopSids.Count -gt 1) {
            # File Explorer runs as several accounts; never guess which one's Downloads folder to use
            $Downloads.Problem = ("Can't tell whose Downloads folder to look in for the ISO, because File Explorer runs as more than one account in this session: " + (@($DesktopSids | ForEach-Object {[Main]::GetAccountName($_) + " (" + $_ + ")"}) -join " and ") + ".")
            $Downloads.Advice = "; or close the File Explorer windows of every account but yours, or sign out and back in, and run this script again."
            # Return
            return $Downloads
        }
        # Determine if the desktop account is unknown, or is the running account
        If ($DesktopSids.Count -eq 0 -Or $DesktopSids[0] -eq [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value) {
            # Desktop account is unknown or is the running account; use the running account's Downloads folder
            return $Downloads
        }
        # Desktop account is another account; get its name and Downloads folder
        [String] $AccountName = [Main]::GetAccountName($DesktopSids[0])
        [String] $Directory = [Main]::GetDownloadsDirectory($DesktopSids[0])
        # Determine if its Downloads folder was found
        If ([String]::IsNullOrEmpty($Directory) -eq $false) {
            # Downloads folder was found; use it
            $Downloads.Directory = $Directory
            $Downloads.OtherAccount = $true
            # Check the folder for a link
            [String] $LinkProblem = [Main]::GetLinkProblem($Directory)
            # Determine if it is a link, or can't be checked
            If ([String]::IsNullOrEmpty($LinkProblem) -eq $false) {
                # Downloads folder is a link, or can't be checked; refuse it
                $Downloads.Problem = ("Refusing to look for the ISO in '" + $Directory + "', the Downloads folder of " + $AccountName + ", who is signed in to this desktop, because it " + $LinkProblem + ". A link in another account's folder could lead anywhere, such as to another computer.")
                # Return
                return $Downloads
            }
            # Downloads folder is not a link; log whose it is
            $this.ozoLogger.Write(("Looking for the ISOs in " + $Directory + ", the Downloads folder of " + $AccountName + ", who is signed in to this desktop."),"Information")
        } Else {
            # Downloads folder was not found; log a warning and keep the running account's
            $this.ozoLogger.Write(("Unable to find the Downloads folder of " + $AccountName + ", who is signed in to this desktop, so looking for the ISOs in " + $Downloads.Directory + "."),"Warning")
        }
        # Return
        return $Downloads
    }
    # METHODS: TestSidFormat static method
    static [Boolean] TestSidFormat([String]$Sid) {
        # Return whether the text is S-1- followed only by digits and hyphens, so it is safe in a CIM filter
        return ($Sid -match '\AS-1-[0-9-]+\z')
    }
    # METHODS: GetDesktopSids static method
    static [String[]] GetDesktopSids() {
        # Set up the accounts found
        [System.Collections.Generic.List[String]] $Sids = @()
        # Try to read the owners of this session's File Explorer processes; the method matches ozo-lab-customize-isos, so that both scripts use the same Downloads folder
        Try {
            # Get this session's Id and the path of Windows' own File Explorer
            [Int32] $SessionId = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
            [String] $ExplorerPath = (Join-Path -Path $Env:SystemRoot -ChildPath "explorer.exe")
            # Iterate over this session's explorer.exe processes
            ForEach ($Explorer in @(Get-CimInstance -ClassName Win32_Process -Filter ("Name='explorer.exe' AND SessionId=" + $SessionId) -ErrorAction Stop)) {
                # Determine if the program is Windows' own, because a program named explorer.exe elsewhere must not pose as the desktop
                If ([String]::Equals([String]$Explorer.ExecutablePath,$ExplorerPath,[System.StringComparison]::OrdinalIgnoreCase) -eq $true) {
                    # Program is Windows' own; get its owner, with -WhatIf and -Confirm off, because this only reads, and -WhatIf must look in the same folder as a real run
                    $Owner = Invoke-CimMethod -InputObject $Explorer -MethodName GetOwnerSid -WhatIf:$false -Confirm:$false -ErrorAction Stop
                    # Determine if the owner could not be read
                    If ($null -eq $Owner -Or [Int32]$Owner.ReturnValue -ne 0 -Or [Main]::TestSidFormat([String]$Owner.Sid) -eq $false) {
                        # Owner could not be read; the desktop account is unknown
                        return [String[]]@()
                    }
                    # Determine if this owner is new
                    If ($Sids.Contains([String]$Owner.Sid) -eq $false) {
                        # Owner is new; keep it
                        $Sids.Add([String]$Owner.Sid)
                    }
                }
            }
            # Success
        } Catch {
            # Failure; the desktop account is unknown
            return [String[]]@()
        }
        # Return
        return $Sids.ToArray()
    }
    # METHODS: GetDownloadsDirectory static method
    static [String] GetDownloadsDirectory([String]$Sid) {
        # Try to find the account's profile; GetDesktopSids checked that the SID is safe in the filter
        Try {
            $UserProfiles = @(Get-CimInstance -ClassName Win32_UserProfile -Filter ("SID='" + $Sid + "'") -ErrorAction Stop)
            # Success; determine if the profile has a folder
            If ($UserProfiles.Count -gt 0 -And [String]::IsNullOrEmpty([String]$UserProfiles[0].LocalPath) -eq $false) {
                # Profile has a folder; set its Downloads folder
                [String] $Directory = (Join-Path -Path ([String]$UserProfiles[0].LocalPath) -ChildPath "Downloads" -ErrorAction Stop)
                # Determine if the Downloads folder is a link, or can't be checked
                If ([String]::IsNullOrEmpty([Main]::GetLinkProblem($Directory)) -eq $false) {
                    # Downloads folder is a link, or can't be checked; return it without opening it, and the caller refuses it
                    return $Directory
                }
                # Determine if the Downloads folder exists
                If ((Test-Path -LiteralPath $Directory -PathType Container -ErrorAction Stop) -eq $true) {
                    # Downloads folder exists; return it
                    return $Directory
                }
            }
        } Catch {
            # Failure; return an empty string, and the caller warns
            return ""
        }
        # Not found; return an empty string, and the caller warns
        return ""
    }
    # METHODS: GetLinkProblem static method
    static [String] GetLinkProblem([String]$Path) {
        # Return why a path in another account's folder must not be used, or an empty string; opening a linked file, or looking inside a linked folder, could sign in to another computer as this account
        # Try to read the path's own attributes, which doesn't follow a link at the end of the path
        Try {
            # Determine if the path is a link of any kind (a symbolic link, a junction or another reparse point)
            If (([System.IO.File]::GetAttributes($Path) -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                # Path is a link; return why it must not be used
                return "is a link"
            }
        } Catch [System.IO.FileNotFoundException],[System.IO.DirectoryNotFoundException] {
            # Nothing is there, so there is no link to follow; return an empty string
            return ""
        } Catch {
            # Failure; attributes can't be read, so it might be a link
            return ("can't be checked for a link (" + $_.Exception.Message + ")")
        }
        # Path is not a link; return an empty string
        return ""
    }
    # METHODS: GetAccountName static method
    static [String] GetAccountName([String]$Sid) {
        # Try to translate the SID to an account name
        Try {
            # Success; return the account name
            return ([System.Security.Principal.SecurityIdentifier]::new($Sid).Translate([System.Security.Principal.NTAccount]).Value)
        } Catch {
            # Failure; return the SID itself
            return $Sid
        }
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
    [Boolean] $ISOIsDefault         = $false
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
    [String] $HyperVSwitch       = $null
    [String] $ISOPath            = $null
    [String] $ISOProblem         = ""
    [String] $Lab                = $null
    [String] $OSDiskPath         = $null
    [String] $SecureBootTemplate = ""
    [String] $Status             = "Pending"
    [String] $VMName             = $null
    # PROPERTIES: String Arrays
    [String[]] $FallbackISOPaths = @()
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
        $this.ISOProblem           = $Definition.ISOProblem
        $this.ISOIsDefault         = $Definition.ISOIsDefault
        $this.FallbackISOPaths     = @($Definition.FallbackISOPaths | Where-Object {[String]::IsNullOrEmpty($_) -eq $false})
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
                [PSCustomObject]@{ VMName = "OZO AD Lab Windows AD Domain Controller"; ProcessorCount = 1; MemoryBytes = 2GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; DataDiskBytes = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $false; ISOPath = $ISOPaths["Server"]; FallbackISOPaths = @(); ISOProblem = $ISOPaths["ServerProblem"]; ISOIsDefault = [Boolean]$ISOPaths["ServerIsDefault"] }
                [PSCustomObject]@{ VMName = "OZO AD Lab Windows Client"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 512MB; MemoryBufferPercent = 5; OSDiskBytes = 128GB; DataDiskCount = 0; DataDiskBytes = 0; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = "MicrosoftWindows"; VirtualTPM = $true; NetworkGuards = $true; ISOPath = $ISOPaths["Client"]; FallbackISOPaths = @(); ISOProblem = $ISOPaths["ClientProblem"]; ISOIsDefault = [Boolean]$ISOPaths["ClientIsDefault"] }
            )
        }
        # Lab is Linux: static memory, because nested hypervisors and the ZFS ARC both work badly with dynamic memory; Secure Boot off, because the distributions don't sign the OpenZFS kernel modules
        return @(
            [PSCustomObject]@{ VMName = "OZO Linux Lab AlmaLinux"; ProcessorCount = 4; MemoryBytes = 12GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 80GB; DataDiskCount = 4; DataDiskBytes = 10GB; NestedVirtualization = $true; MacAddressSpoofing = $true; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = $ISOPaths["AlmaLinux"]; FallbackISOPaths = $ISOPaths["AlmaLinuxFallback"]; ISOProblem = $ISOPaths["AlmaLinuxProblem"]; ISOIsDefault = [Boolean]$ISOPaths["AlmaLinuxIsDefault"] }
            [PSCustomObject]@{ VMName = "OZO Linux Lab Debian"; ProcessorCount = 2; MemoryBytes = 4GB; MinimumMemoryBytes = 0; MemoryBufferPercent = 0; OSDiskBytes = 40GB; DataDiskCount = 2; DataDiskBytes = 10GB; NestedVirtualization = $false; MacAddressSpoofing = $false; SecureBootTemplate = ""; VirtualTPM = $false; NetworkGuards = $true; ISOPath = $ISOPaths["Debian"]; FallbackISOPaths = $ISOPaths["DebianFallback"]; ISOProblem = $ISOPaths["DebianProblem"]; ISOIsDefault = [Boolean]$ISOPaths["DebianIsDefault"] }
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
        # Keep the preferred ISO's path, which the fallback may replace; the messages name it
        [String] $CustomizedISOPath = $this.ISOPath
        # Determine if the default ISO path can't be used
        If ([String]::IsNullOrEmpty($this.ISOProblem) -eq $false) {
            # Default ISO path can't be used; mark the VM invalid
            $this.Messages.Add($this.ISOProblem)
            $this.Status = "Invalid"
        # ElseIf determine if the ISO does not exist
        } ElseIf ((Test-Path -LiteralPath $this.ISOPath -PathType Leaf) -eq $false) {
            # ISO does not exist; find the first fallback, a stock ISO, that exists
            [String] $StockISOPath = [String]($this.FallbackISOPaths | Where-Object {(Test-Path -LiteralPath $_ -PathType Leaf) -eq $true} | Select-Object -First 1)
            # Determine if there are no fallbacks (an AD VM, or a path the operator gave)
            If ($this.FallbackISOPaths.Count -eq 0) {
                # No fallbacks; mark the VM invalid
                $this.Messages.Add(("Cannot find the ISO '" + $this.ISOPath + "'."))
                $this.Status = "Invalid"
            # ElseIf determine if a fallback exists
            } ElseIf ([String]::IsNullOrEmpty($StockISOPath) -eq $false) {
                # Fallback exists; use it
                $this.ISOPath = $StockISOPath
            } Else {
                # No ISO exists; mark the VM invalid
                $this.Messages.Add(("Cannot find the ISO '" + $this.ISOPath + "', which ozo-lab-customize-isos makes, or the stock ISO '" + ($this.FallbackISOPaths -join "' or '") + "'."))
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
        # ElseIf determine if the VM validated with a customized ISO that was found by its default name, and Windows has marked the ISO as downloaded
        } ElseIf ($this.Status -eq "Pending" -And $this.ISOIsDefault -eq $true -And [OZOLabVM]::TestDownloadMark($this.ISOPath) -eq $true) {
            # ISO is marked as downloaded; ozo-lab-customize-isos never makes one that is, so warn, but carry on, because a colleague may have built it
            $this.ozoLogger.Write(($this.VMName + ": the ISO '" + $this.ISOPath + "' is marked as downloaded from the internet or another computer. This script doesn't check it, so start the VM only if you trust where the ISO came from."),"Warning")
        }
        # Return
        return ($this.Status -eq "Pending")
    }
    # METHODS: TestDownloadMark static method
    static [Boolean] TestDownloadMark([String]$Path) {
        # Return whether the file has a Zone.Identifier stream, which Windows adds to a file that came from the internet or another computer
        # Try to get the stream
        Try {
            $null = Get-Item -LiteralPath $Path -Stream "Zone.Identifier" -Force -ErrorAction Stop
            # Success; file has the mark
            return $true
        } Catch {
            # Failure; file has no mark, or it can't be read; return false
            return $false
        }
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
        # Set up what was removed, for the closing message
        [System.Collections.Generic.List[String]] $Removed = @()
        # Try to remove the VM
        Try {
            # Iterate over the VMs that this run created; remove each one, which does not delete its VHDX files
            ForEach ($VM in $this.ExistingOwnedVMs()) {
                Remove-VM -VM $VM -Force -ErrorAction Stop
                $Removed.Add("the VM")
            }
            # Success
        } Catch {
            # Failure; leave the VHDX files, because the VM may still use them
            [String] $Left = "the VM was left for manual clean-up."
            [String[]] $LeftFiles = $this.ExistingOwnedFiles()
            # Determine if this run created any VHDX files
            If ($LeftFiles.Count -gt 0) {
                # Files were created; name them
                $Left = ("the VM and these VHDX files were left for manual clean-up: " + ($LeftFiles -join "; "))
            }
            $this.Messages.Add(("Unable to remove the VM (" + $_.Exception.Message + "); " + $Left))
            $this.Status = "RollbackFailed"
            # Return
            return
        }
        # Control variable
        [Boolean] $Complete = $true
        # Set the count of files deleted
        [Int32] $DeletedCount = 0
        # Iterate over the files that this run created
        ForEach ($Path in $this.ExistingOwnedFiles()) {
            # Try to delete the file
            Try {
                Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
                $DeletedCount++
                # Success
            } Catch {
                # Failure; record the file for manual clean-up
                $this.Messages.Add(("Unable to delete '" + $Path + "' (" + $_.Exception.Message + "); delete it manually."))
                $Complete = $false
            }
        }
        # Determine if any files were deleted
        If ($DeletedCount -gt 0) {
            # Files were deleted; add them to what was removed
            $Removed.Add("the VHDX files")
        }
        # Determine if the rollback did not complete
        If ($Complete -eq $false) {
            # Rollback did not complete; set RollbackFailed
            $this.Status = "RollbackFailed"
            # Determine if anything was removed
            If ($Removed.Count -gt 0) {
                # Something was removed; say what, because the other messages only name what is left
                $this.Messages.Add(("Rolled back in part: removed " + (($Removed -join " and ") -replace "the VHDX files","some of the VHDX files") + " this run created."))
            }
        # ElseIf determine if anything was removed
        } ElseIf ($Removed.Count -gt 0) {
            # Rollback completed; set Failed, because the VM was not created
            $this.Messages.Add(("Rolled back: removed " + ($Removed -join " and ") + " this run created."))
            $this.Status = "Failed"
        } Else {
            # Nothing to remove; set Failed, because the VM was not created
            $this.Messages.Add("Nothing to roll back: there was no VM or VHDX file from this run to remove.")
            $this.Status = "Failed"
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
    # Collect the ISO paths that were given; the Main class sets a default for each of the others
    [Hashtable] $ISOPaths = @{}
    # Iterate over the ISOs
    ForEach ($Key in @("Client","Server","AlmaLinux","Debian")) {
        # Determine if the ISO's path was given
        If ($PSBoundParameters.ContainsKey($Key + "ISOPath") -eq $true) {
            # Path was given; use it exactly
            $ISOPaths[$Key] = $PSBoundParameters[($Key + "ISOPath")]
        }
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
