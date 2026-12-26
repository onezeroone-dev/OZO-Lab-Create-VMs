# OZO Lab Create VMs

## Description
This script creates the Hyper-V virtual machines (VMs) for the One Zero One (OZO) labs. Run it without a switch to create both labs (all four VMs) in one run; use `-AD` for the Active Directory lab alone, or `-Linux` for the Linux lab alone. `-AD -Linux` together also creates both labs.

- **The Active Directory lab** is a disposable Windows domain, `contoso.com`, for learning and testing: a domain controller and a Windows 11 client. The [OZO Lab series](https://onezeroone.dev/ozo-lab-part-i-introduction/) explains it step by step; this script automates [Part III: Create the Virtual Machines](https://onezeroone.dev/ozo-lab-part-iii-create-the-virtual-machines/).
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

The [ozo-lab-customize-isos](https://github.com/onezeroone-dev/OZO-Lab-Customize-ISOs) script builds the two custom ISOs; if someone else built them, they hand them to you. [Where the script looks for the ISOs](#where-the-script-looks-for-the-isos) says where to put them.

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
- **Nested virtualization and MAC address spoofing (AlmaLinux only).** The AlmaLinux VM can run guests of its own with KVM, the Linux hypervisor, for example to test virtual-machine installs and kickstart files. A guest bridged to the VM's network adapter sends traffic from its own MAC address, which Hyper-V drops unless spoofing is on. [Microsoft's nested virtualization documentation](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/nested-virtualization) says that "Virtualization applications other than Hyper-V aren't supported in Hyper-V virtual machines, and are likely to fail", and that "Microsoft doesn't test this scenario". Running KVM this way is therefore unsupported. It has worked on the lab host, with one guest processor setting; see [Known limitations](#known-limitations).
- **Processor compatibility off.** Compatibility mode hides the x86-64-v3 processor instructions that AlmaLinux 10 needs.
- **Checkpoints off.** The labs are rebuilt from scratch rather than rolled back.
- **Version-free names.** The VM names don't include a release number, so they still fit after a major upgrade.

These settings suit a disposable lab. Don't use them for VMs that hold real data or connect to networks you don't trust. The lab network isn't fully isolated: the VMs can reach your local network through network address translation (NAT), and Windows Firewall is off and Remote Desktop is on in the Active Directory VMs once they're installed. For the risks, and to report a security problem, see [SECURITY.md](SECURITY.md).

### Disk space and memory
|Lab|Memory with both VMs running|Disk space if every disk grows to its full size|
|---|----------------------------|------------------------------------------------|
|Active Directory|Up to 6 GB|256 GB|
|Linux|16 GB|180 GB|

The script logs a warning if creating the VMs could leave less than 50 GB free on the VHDX drive, but it still creates them.

## Prerequisites
- A Windows Hyper-V host prepared with [ozo-lab-implement-prerequisites](https://github.com/onezeroone-dev/OZO-Lab-Implement-Prerequisites) `-Installation`, as described in [OZO Lab Part III: Installation Prerequisites](https://onezeroone.dev/ozo-lab-part-iii-installation-prerequisites/): Hyper-V enabled and the host restarted, and the `OZO Lab NAT` switch created. The script checks both before it creates anything. The Linux lab needs the same host preparation, but not the Active Directory VMs themselves.
- Windows PowerShell 5.1 or PowerShell 7, run as Administrator.
- The [OZO](https://github.com/onezeroone-dev/OZO-PowerShell-Module), [OZOFiles](https://github.com/onezeroone-dev/OZOFiles-PowerShell-Module) and [OZOLogger](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module) modules, which the script loads when it starts. It requires exact versions of the OZO, OZOFiles and OZOLogger modules. `Install-Script` installs them with the script, beside any other versions you have.
- The installation ISOs:
  - for the Active Directory lab, the two custom ISOs, `OZO-AD-Lab-Windows-Server.iso` and `OZO-AD-Lab-Windows-Client.iso`;
  - for the Linux lab, the two customized ISOs that `ozo-lab-customize-isos` makes, `OZO-Linux-Lab-AlmaLinux.iso` and `OZO-Linux-Lab-Debian.iso`. You can use stock ISOs (the distributions' own, unchanged) instead, but then you install each VM by hand: the AlmaLinux 10 boot ISO for x86_64, from [the AlmaLinux download page](https://almalinux.org/get-almalinux/), and the Debian 13 netinst ISO for amd64, from [the Debian network install page](https://www.debian.org/distrib/netinst).
- For the AlmaLinux VM, internet access during installation. Its ISO, customized or stock, installs over the network; the lab switch's network address translation (NAT) provides the access.

### Where the script looks for the ISOs
The script uses an ISO path you give exactly as you give it. For any other ISO, it looks in one *Downloads* folder: the one that belongs to the account signed in to the desktop, where `ozo-lab-customize-isos` saves the ISOs. If you elevated with a different account, the script doesn't normally look in that account's folder.

- **If the script can't tell who is signed in,** or can't find that account's *Downloads* folder, it looks in the *Downloads* folder of the account that runs it.
- **If File Explorer runs as more than one account in the session,** the script can't tell whose folder to use. Each VM whose ISO path you didn't give is then `Invalid`, unless it already exists.
- **If your files have other names or are somewhere else,** pass their paths with the ISO parameters. Do the same if you moved your *Downloads* folder: the script looks only in the `Downloads` folder inside the account's profile folder.
- **If you elevated as a different account and something in that folder is a link** (rare), the script doesn't follow it. A VM whose ISO is a link is `Invalid`, and so is every VM without a path if the folder itself is a link. Give the ISO's path to use it anyway.

For the Linux lab, if a customized ISO isn't in that folder, the script uses the first stock ISO it finds there, and logs a warning that names it:

|VM|Customized ISO|Stock ISOs, in the order the script looks for them|
|--|--------------|--------------------------------------------------|
|AlmaLinux|`OZO-Linux-Lab-AlmaLinux.iso`|`AlmaLinux-10.3-x86_64-boot.iso`, then `almalinux.iso`|
|Debian|`OZO-Linux-Lab-Debian.iso`|`debian-13.8.0-amd64-netinst.iso`, then `debian.iso`|

If a custom or customized ISO that the script finds by its default name is marked as downloaded from the internet or another computer, the script logs a warning and carries on. That's expected if someone else built the ISO and you downloaded it, but start the VM only if you trust where the ISO came from.

## Installation
This script is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). In an Administrator PowerShell session, run:

```powershell
Install-Script -Name ozo-lab-create-vms
```

This command also installs the modules that the script requires. If the script then says that modules are missing, see [Troubleshooting](#troubleshooting).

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
|`ClientISOPath`|AD|Specifies the path to the custom Windows client ISO.|`OZO-AD-Lab-Windows-Client.iso` in the [default *Downloads* folder](#where-the-script-looks-for-the-isos)|
|`ServerISOPath`|AD|Specifies the path to the custom Windows Server ISO.|`OZO-AD-Lab-Windows-Server.iso` in the [default *Downloads* folder](#where-the-script-looks-for-the-isos)|
|`AlmaLinuxISOPath`|Linux|Specifies the path to the AlmaLinux 10 installation ISO. A path you give is used exactly, without the fallback to the stock ISO.|`OZO-Linux-Lab-AlmaLinux.iso` in the [default *Downloads* folder](#where-the-script-looks-for-the-isos), or a stock ISO there|
|`DebianISOPath`|Linux|Specifies the path to the Debian 13 netinst ISO. A path you give is used exactly, without the fallback to the stock ISO.|`OZO-Linux-Lab-Debian.iso` in the [default *Downloads* folder](#where-the-script-looks-for-the-isos), or a stock ISO there|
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

With all four ISOs in the [default *Downloads* folder](#where-the-script-looks-for-the-isos), this command creates both labs: the two Active Directory lab VMs and the two Linux lab VMs. If one ISO is missing, the other VMs are still created; the VM without its ISO is reported as `Invalid`, and the script exits with `1`.

### Example 2: Create the Active Directory lab VMs
```powershell
ozo-lab-create-vms -AD
```

With the two custom ISOs in the default *Downloads* folder, this command creates the domain controller and client VMs on the lab switch, with their disks in the default Hyper-V folder.

### Example 3: Create the Linux lab VMs
```powershell
ozo-lab-create-vms -Linux
```

With the two customized Linux ISOs in the default *Downloads* folder, this command creates the AlmaLinux and Debian VMs.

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
Start `OZO Linux Lab AlmaLinux` and `OZO Linux Lab Debian` in either order, and install each one from its ISO at the VM's console. The closing message names only the Linux VMs created in that run, so a VM that already existed isn't listed. It also warns that a customized ISO installs by itself and erases the VM's first disk. What you do at the console depends on the ISO:

- **A customized ISO** shows a menu with one entry, waits 60 seconds (press Enter to skip the wait), and then installs by itself.
- **A stock ISO** shows the distribution's own menu, and you enter the install options by hand. The script warns you when it uses one because it couldn't find the customized ISO.

If you got that warning and would rather use the customized ISO, make it with `ozo-lab-customize-isos`. Before you start the VM, put the ISO in its DVD drive, replacing `D:\ISO` with the folder that holds the ISO:

```powershell
Set-VMDvdDrive -VMName "OZO Linux Lab Debian" -Path "D:\ISO\OZO-Linux-Lab-Debian.iso"
```

The [OZO Lab README](https://github.com/onezeroone-dev/OZO-Lab) describes what each customized ISO installs, and how to sign in the first time.

The customized ISOs erase the VM's first disk (the OS disk) without asking, and leave the data disks alone. Boot them only in these VMs, never on a physical computer.

## Outputs
The script writes one `OZOLabVMResult` object (a `PSCustomObject`) to the pipeline for each VM, in this order: the domain controller, the client, AlmaLinux, Debian.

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
|`Failed`|A step failed part-way. The script removed the VM and deleted the VHDX files it had created in this run, if any; `Messages` says what it removed.|
|`RollbackFailed`|A step failed and the clean-up didn't finish. The VM, or some of its VHDX files, may be left; `Messages` lists what to remove by hand.|

The script also writes its progress, warnings and errors through OZOLogger. Whichever labs it creates, it exits with `1` if any VM is `Invalid`, `Failed` or `RollbackFailed`, and with `0` otherwise (`Created`, `Skipped` and `Declined` aren't failures). If an unexpected error stops the run, for example `-Confirm` in a session that can't ask (`-NonInteractive`), it writes the error and exits with `1`.

## Notes
- Run the script in an Administrator PowerShell session. It declares `#Requires -RunAsAdministrator`, so it won't start in a session that isn't elevated.
- The host checks run first: the Hyper-V feature is enabled, the switch exists and the VHDX folder exists and is writable (a file given as `-VHDXDir` is refused). Every problem is reported at once, and if any check fails, nothing is created. Each VM is then checked on its own: its ISO must exist, and none of its VHDX files may exist yet. The script never overwrites or deletes a VHDX file that it didn't create in that run.
- The writability check creates and deletes a temporary file in the VHDX folder. It does this even with `-WhatIf`, so `-WhatIf` can report a folder that can't be written to.
- An ISO whose path you don't give may be refused because it's a link, or logged as downloaded; see [Where the script looks for the ISOs](#where-the-script-looks-for-the-isos).
- With `-Confirm`, the script asks once for each VM that passed its checks.

### Known limitations
- Both labs' VMs have been created with this script on a real host and installed (for the Linux lab, every setting above was read back from Hyper-V and matched), but the live tests haven't been run. The unit tests replace Hyper-V with test doubles and check every setting above; only the live tests and a real run read back what Hyper-V actually creates.
- KVM nested inside Hyper-V isn't supported by Microsoft (see [Why these settings](#why-these-settings)). On the lab host it works, but a KVM guest can stop responding early in its boot unless its `tsc-deadline` processor feature is off: with `virt-install`, use `--cpu host-passthrough,disable=tsc-deadline`.

### Troubleshooting
**The script says that modules are missing.** The script starts only with the exact module versions it requires. Windows PowerShell 5.1 says only that a module such as OZO is missing, even when a newer version is installed; PowerShell 7 also names the version. Run `Install-Script -Name ozo-lab-create-vms -Force` in the same PowerShell you run the script in (Windows PowerShell 5.1 or PowerShell 7). Running `Install-Script` again without `-Force` doesn't install missing modules. If you use PSResourceGet (the `Install-PSResource` command) instead of `Install-Script`, run `Install-PSResource -Name ozo-lab-create-vms -Reinstall`, which installs the required modules.

## Upgrading from the earlier scripts
This script replaces two earlier scripts. `ozo-ad-lab-create-vms` stays on the PowerShell Gallery unchanged and is no longer maintained; `ozo-linux-lab-create-vms` was never published there.

|Earlier script|Use instead|
|--------------|-----------|
|`ozo-ad-lab-create-vms`|`ozo-lab-create-vms -AD`|
|`ozo-linux-lab-create-vms`|`ozo-lab-create-vms -Linux`|

What changed:

- The default switch is `OZO Lab NAT`. An existing `OZO AD Lab NAT` switch is found and used, so an existing host keeps working without changes.
- Version 1.0.0 didn't need the OZO module; versions 1.0.1 and later do, because they use the module's shared functions to find the desktop account and its *Downloads* folder. `Install-Script` installs it with the script.
- Checkpoints are off for every VM, and DHCP guard and router guard are on for every VM except the domain controller.
- The output objects are `OZOLabVMResult` objects, with the new `Lab`, `DynamicMemory` and `SecureBoot` properties.
- VMs that already exist aren't changed; to give an existing VM the new settings, remove it and run the script again, or change it with the Hyper-V cmdlets.

## Running the tests
The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. They replace Hyper-V with test doubles and capture what the script logs, so they never create, change or start a VM, and never write to the Windows Event Log. They must not be run in an elevated session. Three safeguards keep them away from the real Hyper-V: the test script refuses to run elevated, any Hyper-V command without a specific mock throws, and the fake disks are created only under the Pester test drive (`TestDrive`).

The tests use the OZO, OZOFiles and OZOLogger modules at the exact versions the script requires. They read each one from its release tag in the module's Git repository, and never use an installed copy. So they need [Git](https://git-scm.com), and [OZO-PowerShell-Module](https://github.com/onezeroone-dev/OZO-PowerShell-Module), [OZOFiles-PowerShell-Module](https://github.com/onezeroone-dev/OZOFiles-PowerShell-Module) and [OZOLogger-PowerShell-Module](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module) cloned beside this repository, in folders with those names. Those repositories can be on any branch: the tests read only the tags, and change nothing there. If Git, a repository or a tag is missing, the tests fail; to get a missing tag, run `git fetch --tags` in that module's repository.

Some tests run a copy of the script in a new Windows PowerShell 5.1 and PowerShell 7 process, to check its module requirements and exit codes. From the repository root, in a session that isn't elevated, run them in both PowerShell 7 and Windows PowerShell 5.1:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The test script exits with `0` only when the whole run passed. Otherwise it exits with `1`, so a test file that fails to load also fails the run. It writes a warning for each skipped test; skipped tests don't change the exit code. The tests that check that Windows PowerShell 5.1 refuses to start without the exact module versions are skipped on a computer that has those versions installed for all users, because Windows PowerShell 5.1 always finds them there. In an elevated session, the test script refuses to run and exits with `1`. Add `-Output Detailed` to list every test. To install Pester, run `Install-Module -Name Pester -Scope CurrentUser -Force -SkipPublisherCheck`; `-Force` installs it beside the Pester 3.4.0 that ships with Windows.

To check the code with [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview), run:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

### Live tests
The live tests in `Tests\Live` create, check and remove a **real Hyper-V VM**. Run them only on a disposable Hyper-V host, in an elevated session, with the exact versions of the OZO, OZOFiles and OZOLogger modules that the script requires installed. You opt in by setting the `OZO_LIVE_TESTS` environment variable to `1`; without it, the tests stop before anything is created. Replace the ISO path with the path of a real ISO file:

```powershell
$Env:OZO_LIVE_TESTS = "1"
$Container = New-PesterContainer -Path .\Tests\Live -Data @{ ISOPath = "C:\ISO\AlmaLinux-10.3-x86_64-boot.iso"; HyperVSwitch = "OZO Lab NAT" }
Invoke-Pester -Container $Container -Tag Live -Output Detailed
```

The tests create one VM named `OZO Lab Test <random>`, with its VHDX files in a new folder under `$Env:TEMP`, and never touch the real lab VM names. The test VM combines both labs' settings, so that every step runs: data disks, nested virtualization, MAC address spoofing, DHCP and router guard, Secure Boot with the Microsoft Windows template, and a virtual TPM. It uses static memory, because Hyper-V doesn't allow dynamic memory with nested virtualization. The VM is never started, and the tests remove it and its folder when they finish.

## Changelog
See [the OZO Lab Create VMs change log](CHANGELOG.md).

## License
Copyright (C) 2026 Andy Lievertz.

This script is free software, released under the [GNU General Public License, version 3 only (GPL-3.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 15 and 16 of the licence. Version 1.0.3 is the first release under version 3; versions 1.0.2 and earlier were released under version 2 of the licence, and keep the licence they shipped with.

## Trademarks
AlmaLinux is a trademark of the AlmaLinux OS Foundation. Debian is a registered trademark owned by Software in the Public Interest, Inc. Linux is the registered trademark of Linus Torvalds in the U.S. and other countries. Active Directory, Hyper-V, PowerShell, Windows and Windows Server are trademarks of the Microsoft group of companies. Claude and Claude Code are trademarks of Anthropic. This project isn't affiliated with, sponsored by or endorsed by any of these organisations; their names are used only to identify the software that the script works with or was built with.

## Acknowledgements
Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who supports the growth of my PowerShell skillset and enables me to contribute portions of my work product to the PowerShell community.

This project was developed with Claude (Anthropic) through Claude Code. The maintainer, Andy Lievertz, directed and reviewed all of this work and remains responsible for it.
