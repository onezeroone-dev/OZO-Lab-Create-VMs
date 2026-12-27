# Threat model

This file says what this repository protects, against whom, and which risks
are accepted. Security findings are rated against it.

Agreed with the human: 2026-12-26. Last security review: 2026-12-16 (round 1).

**Inherits from:** OZO Lab, the threat model shared by the lab's repositories. It's kept privately; what a reader needs from it is in [SECURITY.md](../SECURITY.md).

**Tier:** Published: other people install `ozo-lab-create-vms` from the PowerShell Gallery and run it as administrator on their own Hyper-V hosts. It listens on no network and holds nobody's data.

Drafted on 2026-12-26 with the code open (version 1.0.2). The last review
covered version 1.0.1's switch to the shared module functions; 1.0.2
changed only the exit code when an unexpected error stops the run. This
file holds only what this repo adds to the shared model. "D4" and the like
are entries in [DECISIONS.md](DECISIONS.md).

## Worth protecting

- **VMs and VHDX files already on the host that the run didn't create.**
  The script creates VMs and disk files, and its rollback removes them.
- **The sign-in of the administrator account that runs the script.**
  Opening a file through a link to another computer would send that
  account's network sign-in response there (D25).

## In scope

- **The Downloads folder of the account signed in to the desktop.** When
  no ISO path is given, the script looks there, and that account may not
  be the one running the script. This is the one place where this script
  reads through a path that another account controls by default: the
  folder lookup, the link checks, the existence checks and the attaching
  of the ISO to a VM.
- **What the script sets on each VM:** its switch, DHCP guard and router
  guard, MAC address spoofing, nested virtualization, Secure Boot, the
  virtual TPM and its local key protector, and every integration service
  turned on. A setting that gives a lab VM more over the host or the LAN
  than the README's tables say is a finding.
- **The three modules the script loads:** OZO, OZOFiles and OZOLogger.
  From version 1.0.3 `#Requires` names an exact version of each, and
  `Install-Script` installs those versions beside any others. This limits
  accidents and drift: a newer version published under those names isn't
  loaded until a release of this script moves the pin. It isn't a defence
  against someone who can publish as the author, who can publish this
  script with any pin. It is a version number, not a hash: nothing checks
  a module's files or signature when it loads. A fix in a module reaches
  operators only with a release of this script.

## Out of scope

- **A path the operator gives** (`-ClientISOPath`, `-ServerISOPath`,
  `-AlmaLinuxISOPath`, `-DebianISOPath`, `-VHDXDir`) is used exactly as
  given: no link check and no download warning. The README says so.
- **What is on an ISO.** The script checks that the file exists, never
  its contents or where it came from.
- **Anything after the VM is created.** The script never starts a VM.
  What an ISO does at first boot belongs to OZO-Lab and
  OZO-Lab-Customize-ISOs.

## Safety mechanisms

- The host checks that run before anything is created: Hyper-V enabled,
  the switch found by its exact name, the VHDX folder writable. With
  both `OZO Lab NAT` and `OZO AD Lab NAT` present, nothing is created
  (D13).
- A VM whose VHDX file already exists is `Invalid`. The VM's name and
  each file are checked again just before they are created, and rollback
  removes the VM by the Id that `New-VM` returned (D23).
- With File Explorer running as two accounts, only the VMs whose ISO
  path wasn't given are `Invalid`; the others are still created (D24).
- The warnings for a stock ISO used in place of a customized one, and
  for low free space on the VHDX drive.
- An ISO found by its default name and marked as downloaded is used
  after a warning; the script doesn't ask or refuse (D25).
- The unit tests' guards against the real Hyper-V: they refuse to run
  elevated, any Hyper-V command without a mock throws, and fake disks
  exist only under the Pester test drive. The live tests need
  `OZO_LIVE_TESTS=1`.

Not safety mechanisms: the refusal of a link in another account's
Downloads folder (D25), and DHCP guard and router guard on the VMs (D15).
They are security controls.

## Accepted risks

Decided by the human on the dates shown; the reopening conditions were
agreed on 2026-12-26.

| # | Risk accepted | Why | Accepted | Reopen when |
|---|---|---|---|---|
| 1 | DHCP guard and router guard are off on the domain controller (D15). | It is the lab's DHCP server. | 2026-12-05 | The lab's DHCP service moves off the domain controller, or a script connects that VM to anything but the internal NAT switch. |
| 2 | The AlmaLinux VM has nested virtualization and MAC address spoofing on (D4). | It runs KVM guests of its own, and a guest bridged to the VM's adapter sends from its own MAC address, which Hyper-V drops unless spoofing is on. | 2026-12-04 | A security review objects to MAC address spoofing (D4), or nested guests stop being a purpose of the lab. |

## Noted, no change

- **Informational:** an ISO in the Downloads folder can be replaced
  after the script's checks and before the VM first starts (D25, I1).
  Precondition: the account whose Downloads folder it is. The script
  never starts a VM, and whoever replaces the ISO gains only a lab VM.
  Accepted 2026-12-10. (Out of scope since 2026-12-26.)
- **Informational:** the account signed in to the desktop can stall an
  elevated run (D25, I3). Precondition: that account. It costs time
  only. Accepted 2026-12-10. (Out of scope since 2026-12-26.)
- **Informational:** an ISO whose download mark can't be read gets no
  warning. Precondition: a customized ISO at its default name whose
  `Zone.Identifier` stream the running account can't read. Review of
  2026-12-16.
- **Low:** the link check runs once, at the start, so a link put in
  place after it is followed (D25, "left over"). Precondition: the
  Downloads folder is another account's, and that account swaps the file
  between the check and its use. Review of 2026-12-10. (Out of scope
  since 2026-12-26: a race.)
- **Low:** a VM with a lab VM's name, or its VHDX file, that appears
  between the last check and `New-VM` can be removed by rollback if
  `New-VM` then fails (D23). Precondition: a second run, or someone with
  Hyper-V rights, creating it in those milliseconds. Test audit of
  2026-12-10.
- **Informational:** the link refusal is tested with junctions only, not
  with a symbolic link to a file or to a network share; the desktop
  account lookup is tested with test doubles only. No precondition: a
  gap in verification. Review of 2026-12-10.
- A module with the required version number in a folder that comes
  earlier on the module path is loaded in place of the installed one.
  Precondition: write access to the module folders or the module path of
  the account that runs the script, which is that account or an
  administrator. Review of 2026-12-26. (Out of scope.)
- **Informational:** in a PowerShell session that has also loaded a
  newer version of a required module (by `Import-Module`, or by calling
  a command that only the newer version has), a later run in that
  session calls the newer version. Precondition: none; no attacker. A
  new session loads only the required versions. Review of 2026-12-26.
