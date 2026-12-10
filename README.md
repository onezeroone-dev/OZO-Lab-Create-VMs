# OZO Lab Create VMs

## Description
This script creates the Hyper-V virtual machines (VMs) for the One Zero One (OZO) labs. Run it without a switch to create both labs (all four VMs) in one run; use `-AD` for the Active Directory lab alone, or `-Linux` for the Linux lab alone. `-AD -Linux` together also creates both labs.

- **The Active Directory lab** is a disposable Windows domain, `contoso.com`, for learning and testing: a domain controller and a Windows 11 client. The [OZO Lab series](https://onezeroone.dev/ozo-lab-part-i-introduction/) explains it step by step; this script is its "create the virtual machines" step.
- **The Linux lab** is a disposable place to build, package and test Linux software, including ZFS backup tools, RPM and Debian packages, and kickstart installations: an AlmaLinux VM and a Debian VM.

The script checks the host first, then creates each VM with its disks, its installation ISO and the settings below. It doesn't start the VMs or install an operating system. A VM that already exists is skipped. When it creates both labs, a problem with one VM (for example, a missing ISO) doesn't stop the others. If a step fails part-way, the script removes that VM and deletes only the virtual hard disk (VHDX) files that it created in that run.

This script replaces `ozo-ad-lab-create-vms` and `ozo-linux-lab-create-vms`. If you used either of them, see [Upgrading from the earlier scripts](#upgrading-from-the-earlier-scripts).

## Virtual machines
### Active Directory lab
|Setting|OZO AD Lab Windows AD Domain Controller|OZO AD Lab Windows Client|
|-------|---------------------------------------|-------------------------|
|Installation ISO|`OZO-AD-Lab-Windows-Server.iso` (custom)|`OZO-AD-Lab-Windows-Client.iso` (custom)|
|Generation|2|2|
|Virtual processors|1|2|
|Memory|Dynamic, 512 MB to 2 GB, starting at 2 GB|Dynamic, 512 MB to 4 GB, starting at 4 GB|
|OS disk|128 GB, dynamically expanding|128 GB, dynamically expanding|
|Data disks|None|None|
|Secure Boot|On, Microsoft Windows template|On, Microsoft Windows template|
|Virtual TPM|On, with a local key protector|On, with a local key protector|
|DHCP guard and router guard|Off (this VM is the lab's DHCP server)|On|

The two custom ISOs are built by `ozo-lab-customize-isos`; if someone else built them, they hand them to you. The default paths expect both in your *Downloads* folder.

### Linux lab
|Setting|OZO Linux Lab AlmaLinux|OZO Linux Lab Debian|
|-------|-----------------------|--------------------|
|Installation ISO|`OZO-Linux-Lab-AlmaLinux.iso` (customized AlmaLinux 10 boot ISO)|`OZO-Linux-Lab-Debian.iso` (customized Debian 13 "trixie" netinst ISO)|
|Generation|2|2|
|Virtual processors|4|2|
|Memory|12 GB, static|4 GB, static|
|OS disk|80 GB, dynamically expanding|40 GB, dynamically expanding|
|Data disks (SCSI, for ZFS pools)|4 x 10 GB, dynamically expanding|2 x 10 GB, dynamically expanding|
|Nested virtualization|On|Off|
|MAC address spoofing|On|Off|
|Secure Boot|Off|Off|
|DHCP guard and router guard|On|On|

### Settings for every VM
- Processor compatibility for migration off.
- The DVD drive with the installation ISO is the first boot device.
- Checkpoints off, including automatic checkpoints.
- Automatic start action *Nothing*; automatic stop action *Shut down*.
- All integration services on.

The disk files are named after the VM: `<VM name>.vhdx` for the OS disk and `<VM name> Data <N>.vhdx` for each data disk.

### Why these settings
- **Dynamic memory for the Active Directory lab.** The lab most likely runs on a desktop computer, so the Windows VMs take only the memory they need.
- **Static memory for the Linux lab.** Nested hypervisors and the ZFS adaptive replacement cache (ARC) both work badly with dynamic memory.
- **Secure Boot and a virtual TPM for Windows.** Windows 11 needs them, and the domain controller gets the same settings. The local key protector ties each virtual TPM to this host.
- **Secure Boot off for Linux.** The distributions don't sign the OpenZFS kernel modules, so Secure Boot would need a Machine Owner Key enrolled at each VM's console. This is a deliberate trade-off for a disposable lab.
- **DHCP guard and router guard.** On every VM except the domain controller, Hyper-V drops DHCP server and router advertisement traffic from the VM, so a lab VM can't take over the lab network by answering as its DHCP server or router. The domain controller is the lab's DHCP server, so its guards are off. If a test needs a nested guest on the AlmaLinux VM to act as a DHCP server or router on the lab network, turn the guards off for that test with `Set-VMNetworkAdapter -VMName 'OZO Linux Lab AlmaLinux' -DhcpGuard Off -RouterGuard Off`, and back on afterwards.
- **Nested virtualization and MAC address spoofing (AlmaLinux only).** The AlmaLinux VM runs KVM guests, for example to test virtual-machine installs and kickstart files. The guests are bridged to the VM's network adapter and send traffic from their own MAC addresses, which Hyper-V drops unless spoofing is on. [Microsoft's nested virtualization documentation](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/nested-virtualization) says that "Virtualization applications other than Hyper-V aren't supported in Hyper-V virtual machines, and are likely to fail", and that "Microsoft doesn't test this scenario". Running KVM this way is therefore unsupported, and it hasn't been tested on the lab host yet.
- **Processor compatibility off.** Compatibility mode hides the x86-64-v3 processor instructions that AlmaLinux 10 needs.
- **Checkpoints off.** The labs are rebuilt from scratch rather than rolled back.
- **Version-free names.** The VM names don't include a release number, so they still fit after a major upgrade.

These settings suit an isolated, disposable lab. Don't use them for VMs that hold real data or connect to networks you don't trust. To report a security problem, see [SECURITY.md](SECURITY.md).

### Disk space and memory
|Lab|Memory with both VMs running|Disk space if every disk grows to its full size|
|---|----------------------------|------------------------------------------------|
|Active Directory|Up to 6 GB|256 GB|
|Linux|16 GB|180 GB|

The script logs a warning if creating the VMs could leave less than 50 GB free on the VHDX drive, but it still creates them.

## Prerequisites
- A Windows Hyper-V host prepared with `ozo-lab-implement-prerequisites -Installation`, as described in [OZO Lab Part III: Installation Prerequisites](https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/): Hyper-V enabled and the host restarted, and the `OZO Lab NAT` switch created. The script checks both before it creates anything. The Linux lab needs the same host preparation, but not the Active Directory VMs themselves.
- Windows PowerShell 5.1 or PowerShell 7, run as Administrator.
- The [OZOFiles](https://github.com/onezeroone-dev/OZOFiles-PowerShell-Module) module, version 1.2.0 or later, and the [OZOLogger](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module) module, version 1.2.1 or later.
- The installation ISOs:
  - for the Active Directory lab, the two custom ISOs, `OZO-AD-Lab-Windows-Server.iso` and `OZO-AD-Lab-Windows-Client.iso`;
  - for the Linux lab, the two customized ISOs that `ozo-lab-customize-isos` makes, `OZO-Linux-Lab-AlmaLinux.iso` and `OZO-Linux-Lab-Debian.iso`. You can use stock ISOs instead, but then you install each VM by hand: the AlmaLinux 10 boot ISO for x86_64, from [the AlmaLinux download page](https://almalinux.org/get-almalinux/), and the Debian 13 netinst ISO for amd64, from [the Debian network install page](https://www.debian.org/distrib/netinst).

The default ISO paths are these four customized file names in your *Downloads* folder. If a customized Linux ISO isn't there and you don't give that ISO's path, the script looks in the same folder for the stock file, `AlmaLinux-10.3-x86_64-boot.iso` or `debian-13.8.0-amd64-netinst.iso`, and logs a warning that it's using it. If your files have other names or are somewhere else, pass their paths with the ISO parameters.

The AlmaLinux ISO, customized or stock, installs over the network, so that VM needs internet access through the lab switch during installation; the switch's NAT provides it.

## Installation
This script is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). In an Administrator PowerShell session, run:

```powershell
Install-Module -Name OZOFiles, OZOLogger
Install-Script -Name ozo-lab-create-vms
```

## Syntax
### All (Default)
```powershell
ozo-lab-create-vms
    [-ClientISOPath <String>]
    [-ServerISOPath <String>]
    [-AlmaLinuxISOPath <String>]
    [-DebianISOPath <String>]
    [-HyperVSwitch <String>]
    [-VHDXDir <String>]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

### Both
```powershell
ozo-lab-create-vms
    -AD
    -Linux
    [-ClientISOPath <String>]
    [-ServerISOPath <String>]
    [-AlmaLinuxISOPath <String>]
    [-DebianISOPath <String>]
    [-HyperVSwitch <String>]
    [-VHDXDir <String>]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

### AD
```powershell
ozo-lab-create-vms
    -AD
    [-ClientISOPath <String>]
    [-ServerISOPath <String>]
    [-HyperVSwitch <String>]
    [-VHDXDir <String>]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

### Linux
```powershell
ozo-lab-create-vms
    -Linux
    [-AlmaLinuxISOPath <String>]
    [-DebianISOPath <String>]
    [-HyperVSwitch <String>]
    [-VHDXDir <String>]
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

The headings are the parameter set names that `Get-Help` shows. With neither `-AD` nor `-Linux` (the All set), or with both (the Both set), the script creates both labs. With one of them, it creates only that lab, and accepts only that lab's ISO parameters.

## Parameters
|Parameter|Lab|Description|Default|
|---------|---|-----------|-------|
|`AD`|AD|Creates the Active Directory lab VMs. Without `-Linux`, only these.|Off (with `-Linux` also off, both labs are created)|
|`Linux`|Linux|Creates the Linux lab VMs. Without `-AD`, only these.|Off (with `-AD` also off, both labs are created)|
|`ClientISOPath`|AD|Specifies the path to the custom Windows client ISO.|`$Env:UserProfile\Downloads\OZO-AD-Lab-Windows-Client.iso`|
|`ServerISOPath`|AD|Specifies the path to the custom Windows Server ISO.|`$Env:UserProfile\Downloads\OZO-AD-Lab-Windows-Server.iso`|
|`AlmaLinuxISOPath`|Linux|Specifies the path to the AlmaLinux 10 installation ISO. A path you give is used exactly, without the fallback to the stock ISO.|`$Env:UserProfile\Downloads\OZO-Linux-Lab-AlmaLinux.iso`, or the stock `AlmaLinux-10.3-x86_64-boot.iso` there|
|`DebianISOPath`|Linux|Specifies the path to the Debian 13 netinst ISO. A path you give is used exactly, without the fallback to the stock ISO.|`$Env:UserProfile\Downloads\OZO-Linux-Lab-Debian.iso`, or the stock `debian-13.8.0-amd64-netinst.iso` there|
|`HyperVSwitch`|Both|Specifies the name of the Hyper-V switch to connect the VMs to. A name you give is used exactly, without the fallback to `OZO AD Lab NAT`.|`OZO Lab NAT`, or an existing `OZO AD Lab NAT`|
|`VHDXDir`|Both|Specifies the folder for the VHDX files.|`$Env:ProgramData\Microsoft\Windows\Virtual Hard Disks`|
|`WhatIf`|Both|Shows what would happen if the script runs. The checks still run, including the VHDX folder writability check, which creates and deletes a temporary file; no VM or VHDX file is created.|Off|
|`Confirm`|Both|Prompts you for confirmation before creating each VM.|Off|

When you don't give `-HyperVSwitch`, the script uses `OZO Lab NAT`. A host that only has the older `OZO AD Lab NAT` switch keeps using it. If both exist, the script stops and asks you to choose one with `-HyperVSwitch`.

## Examples
### Example 1: Create both labs
```powershell
ozo-lab-create-vms
```

With all four ISOs in your *Downloads* folder, this command creates both labs: the two Active Directory lab VMs and the two Linux lab VMs. If one ISO is missing, the other VMs are still created; the VM without its ISO is reported as `Invalid`, and the script exits with `1`.

### Example 2: Create the Active Directory lab VMs
```powershell
ozo-lab-create-vms -AD
```

With the two custom ISOs in your *Downloads* folder, this command creates the domain controller and client VMs on the lab switch, with their disks in the default Hyper-V folder.

### Example 3: Create the Linux lab VMs
```powershell
ozo-lab-create-vms -Linux
```

With the two customized Linux ISOs in your *Downloads* folder, this command creates the AlmaLinux and Debian VMs.

### Example 4: Use ISOs from another folder
```powershell
ozo-lab-create-vms -Linux -AlmaLinuxISOPath "D:\ISO\AlmaLinux-10.3-x86_64-boot.iso" -DebianISOPath "D:\ISO\debian-13.8.0-amd64-netinst.iso"
```

This command creates the Linux lab VMs from stock ISOs in `D:\ISO`. Because the paths are given, the script doesn't look for other ISOs or warn that these aren't customized.

### Example 5: Check the host without creating anything
```powershell
ozo-lab-create-vms -AD -WhatIf
```

This command runs every check and shows which VMs would be created. Each VM that passed its checks is reported with the status `Declined`.

### Example 6: Show the status of each VM
```powershell
ozo-lab-create-vms -AD | Format-Table -Property VMName, Status
```

This command creates the Active Directory lab VMs and shows a table of each VM's name and status.

## Starting the VMs
The script doesn't start the VMs. For each lab whose VMs it created, it ends with a message saying what to do next, as described below.

### Active Directory lab
Start the domain controller first, or start both together: the client waits up to 45 minutes for the domain controller to answer, then joins the domain. The first time each VM starts from its ISO, Windows Setup shows "Press any key to boot from CD or DVD"; press a key in the VM's console window within a few seconds, or the VM won't start the installation. After that, each VM installs Windows from its custom ISO without anyone at the keyboard. The [OZO Lab README](https://github.com/onezeroone-dev/OZO-Lab) describes what each build does and what to expect, and [OZO Lab Part III: Install the VMs](https://onezeroone.dev/ozo-lab-part-iii-install-the-vms/) walks through it.

The custom ISOs erase the VM's first disk without asking. Boot them only in these VMs, never on a physical computer.

The custom ISOs contain Microsoft's evaluation software, and their answer files accept Microsoft's licence terms for you, so Windows Setup doesn't show them. By installing the VMs, you accept those terms. The [OZO Lab README](https://github.com/onezeroone-dev/OZO-Lab#license) says what they cover and how to read them.

### Linux lab
Start `OZO Linux Lab AlmaLinux` and `OZO Linux Lab Debian` in either order, and install each one from its ISO at the VM's console. The closing message names only the Linux VMs created in that run, so a VM that already existed isn't listed. What you do at the console depends on the ISO:

- **A customized ISO** shows a menu with one entry, waits 60 seconds (press Enter to skip the wait), and then installs by itself.
- **A stock ISO** shows the distribution's own menu, and you enter the install options by hand. If the script warned that it's using a stock ISO and you'd rather use the customized one, make it with `ozo-lab-customize-isos`, and put it in the VM's DVD drive before you start the VM: `Set-VMDvdDrive -VMName 'OZO Linux Lab Debian' -Path "$Env:UserProfile\Downloads\OZO-Linux-Lab-Debian.iso"`.

The customized ISOs erase the VM's first disk without asking. Boot them only in these VMs, never on a physical computer.

The AlmaLinux ISO, customized or stock, installs over the network, so that VM needs the lab switch's internet access during installation (see [Prerequisites](#prerequisites)).

## Outputs
The script writes one `OZOLabVMResult` object (a `PSCustomObject`) to the pipeline for each VM, in build-sheet order: the domain controller then the client, then AlmaLinux then Debian.

|Property|Description|
|--------|-----------|
|`VMName`|The VM's name.|
|`Lab`|The lab: `AD` or `Linux`.|
|`Status`|The outcome for this VM; see the next table.|
|`ProcessorCount`|The number of virtual processors.|
|`MemoryBytes`|The memory, in bytes: the static memory, or the startup and maximum memory when `DynamicMemory` is `True`.|
|`DynamicMemory`|`True` if the VM uses dynamic memory.|
|`NestedVirtualization`|`True` if nested virtualization (and MAC address spoofing) is on.|
|`SecureBoot`|`True` if Secure Boot is on.|
|`HyperVSwitch`|The switch the VM is connected to.|
|`ISOPath`|The ISO in the VM's DVD drive.|
|`OSDiskPath`|The path of the OS disk.|
|`DataDiskPaths`|The paths of the data disks, if any.|
|`Messages`|What happened, including the reason for any status other than `Created`.|

|Status|Meaning|
|------|-------|
|`Created`|The VM was created and configured.|
|`Skipped`|A VM with this name already exists, so it wasn't changed.|
|`Invalid`|A check failed (for example, the ISO is missing or one of the VM's VHDX files already exists), so nothing was created for this VM. If a host check fails, every VM is `Invalid`.|
|`Declined`|The VM passed its checks but wasn't created, because `-WhatIf` was used or you answered no at the `-Confirm` prompt.|
|`Failed`|A step failed part-way. The script removed the VM and deleted the VHDX files it had created in this run.|
|`RollbackFailed`|A step failed and the clean-up didn't finish. The VM, or some of its VHDX files, may be left; `Messages` lists what to remove by hand.|

The script also writes its progress, warnings and errors through OZOLogger. Whichever labs it creates, it exits with `1` if any VM is `Invalid`, `Failed` or `RollbackFailed`, and with `0` otherwise (`Created`, `Skipped` and `Declined` aren't failures).

## Notes
- Run the script in an Administrator PowerShell session. It declares `#Requires -RunAsAdministrator`, so it won't start in a session that isn't elevated.
- The host checks run first: the Hyper-V feature is enabled, the switch exists and the VHDX folder is writable. Every problem is reported at once, and if any check fails, nothing is created. Each VM is then checked on its own: its ISO must exist, and none of its VHDX files may exist yet. The script never overwrites or deletes a VHDX file that it didn't create in that run.
- The writability check creates and deletes a temporary file in the VHDX folder. It does this even with `-WhatIf`, so `-WhatIf` can report a folder that can't be written to.
- With `-Confirm`, the script asks once for each VM that passed its checks.

### Known limitations
- The Active Directory lab's VMs have been created with this script on a real host and installed, but the Linux lab's VMs haven't yet, and the live tests haven't been run. The unit tests replace Hyper-V with test doubles and check every setting above; only the live tests and a real run read back what Hyper-V actually creates.
- KVM nested inside Hyper-V isn't supported by Microsoft (see the nested virtualization reason above) and hasn't been tested on the lab host yet.

## Upgrading from the earlier scripts
This script replaces two earlier scripts. `ozo-ad-lab-create-vms` stays on the PowerShell Gallery unchanged and is no longer maintained; `ozo-linux-lab-create-vms` was never published there.

|Earlier script|Use instead|
|--------------|-----------|
|`ozo-ad-lab-create-vms`|`ozo-lab-create-vms -AD`|
|`ozo-linux-lab-create-vms`|`ozo-lab-create-vms -Linux`|

What changed:

- The default switch is `OZO Lab NAT`. An existing `OZO AD Lab NAT` switch is found and used, so an existing host keeps working without changes.
- The script no longer needs the OZO module.
- Checkpoints are off for every VM, and DHCP guard and router guard are on for every VM except the domain controller.
- The output objects are `OZOLabVMResult` objects, with the new `Lab`, `DynamicMemory` and `SecureBoot` properties.
- VMs that already exist aren't changed; to give an existing VM the new settings, remove it and run the script again, or change it with the Hyper-V cmdlets.

## Running the tests
The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. They replace Hyper-V, OZOFiles and OZOLogger with test doubles, so they don't need the OZO modules, and they never create, change or start a VM. They must not be run in an elevated session. Three safeguards keep them away from the real Hyper-V: the test script refuses to run elevated, any Hyper-V command without a specific mock throws, and the fake disks are created only under the Pester test drive (`TestDrive`). From the repository root, in a session that isn't elevated, run them in both PowerShell 7 and Windows PowerShell 5.1:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The test script exits with `0` only when the whole run passed. Otherwise it exits with the number of failed tests, test files and setup blocks (at least `1`), so a test file that fails to load also fails the run. It writes a warning for each skipped test; skipped tests don't change the exit code. In an elevated session, it refuses to run and exits with `1`. Add `-Output Detailed` to list every test. To install Pester, run `Install-Module -Name Pester -Scope CurrentUser -Force -SkipPublisherCheck`; `-Force` installs it beside the Pester 3.4.0 that ships with Windows.

To check the code with [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview), run:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

### Live tests
The live tests in `Tests\Live` create, check and remove a **real Hyper-V VM**. Run them only on a disposable Hyper-V host, in an elevated session, with the OZOFiles and OZOLogger modules installed. You opt in by setting the `OZO_LIVE_TESTS` environment variable to `1`; without it, the tests stop before anything is created. Replace the ISO path with the path of a real ISO file:

```powershell
$Env:OZO_LIVE_TESTS = "1"
$Container = New-PesterContainer -Path .\Tests\Live -Data @{ ISOPath = "C:\ISO\AlmaLinux-10.3-x86_64-boot.iso"; HyperVSwitch = "OZO Lab NAT" }
Invoke-Pester -Container $Container -Tag Live -Output Detailed
```

The tests create one VM named `OZO Lab Test <random>`, with its VHDX files in a new folder under `$Env:TEMP`, and never touch the real lab VM names. The test VM combines both labs' settings, so that every step runs: data disks, nested virtualization, MAC address spoofing, DHCP and router guard, Secure Boot with the Microsoft Windows template, and a virtual TPM. It uses static memory, because Hyper-V doesn't allow dynamic memory with nested virtualization. The VM is never started, and the tests remove it and its folder when they finish.

## Changelog
See [the OZO Lab Create VMs change log](CHANGELOG.md).

## License
Copyright (C) 2025-2026 Andy Lievertz.

This script is free software, released under the [GNU General Public License, version 2 only (GPL-2.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 11 and 12 of the licence.

## Trademarks
AlmaLinux is a trademark of the AlmaLinux OS Foundation. Debian is a registered trademark owned by Software in the Public Interest, Inc. Linux is the registered trademark of Linus Torvalds in the U.S. and other countries. Active Directory, Hyper-V, PowerShell, Windows and Windows Server are trademarks of the Microsoft group of companies. Claude and Claude Code are trademarks of Anthropic. This project isn't affiliated with, sponsored by or endorsed by any of these organisations; their names are used only to identify the software that the script works with or was built with.

## Acknowledgements
Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who supports the growth of my PowerShell skillset and enables me to contribute portions of my work product to the PowerShell community.

This project was developed with Claude (Anthropic) through Claude Code, working as a consultant alongside the agents Pshelly (PowerShell code and tests), PaulBlart (security review), Commela (comments and documentation), Contesta (test audit), Lawra (licensing review), Linny (Hyper-V host, networking and Linux VM review) and Dinny (operator-experience and Windows client review). The consultant and the agents are all Claude, run with different instructions. The maintainer, Andy Lievertz, directed and reviewed all of this work and remains responsible for it.
