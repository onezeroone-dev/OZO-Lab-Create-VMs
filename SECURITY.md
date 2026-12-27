# Security policy

## Supported versions
Only the latest release of `ozo-lab-create-vms` gets security fixes. The scripts it replaces, `ozo-ad-lab-create-vms` and `ozo-linux-lab-create-vms`, aren't maintained.

## Reporting a vulnerability
Please report security problems privately, not in a public issue:

- **Preferred:** use GitHub's private vulnerability reporting: on this repository's **Security** tab, select **Report a vulnerability**.
- **Or by email:** alievertz@onezeroone.dev.

Say which version you used, what you found and how to reproduce it. This is a one-person project maintained in spare time: reports are read and answered as soon as possible, but there's no guaranteed response time, and fixes come with no warranty (see [License](README.md#license)).

## Attacks from accounts on the same computer
On the computer that runs the lab's scripts, an attack from another account counts as a vulnerability when it works every time, with only a standard user's rights, through a path that such an account controls by default (for example, a folder it's allowed to create). It isn't treated as a vulnerability if it depends on winning a race, on the right to create symbolic links (or Developer Mode), or on code already running as an administrator or as the operator. Finding out whether a file exists, or stalling or failing a run, isn't treated as one either. The operator is the person who runs the lab's scripts; that includes their everyday account once it's in the Hyper-V Administrators group, which is close to full administrator access.

The [threat model](agents-documentation/THREAT-MODEL.md) gives the details, and what else is in and out of scope. If you aren't sure whether something counts, report it.

## Risks accepted by design
The VMs this script creates are for a disposable test lab. Some of their settings, including ones that the [OZO Lab](https://github.com/onezeroone-dev/OZO-Lab) installation ISOs make, would be unsafe anywhere else, and they're deliberate. Reports about these alone aren't treated as vulnerabilities:

- **The lab's passwords are published on purpose.** Keep the lab on its own disposable network: never connect its switch to your local network (LAN) or expose it with port forwarding, and never reuse these passwords or the lab VMs for anything real.
- **The lab network isn't fully isolated: lab VMs can reach your LAN** through network address translation (NAT), with the host's IP address. So treat them as untrusted, and don't rely on the host's address to protect anything on your LAN.
- **Windows Firewall is off and Remote Desktop is on** in both Active Directory lab VMs once they're installed. The installation ISOs do this, not this script.
- **The AlmaLinux VM has nested virtualization and MAC address spoofing on,** and Secure Boot is off on both Linux VMs.
- **The domain controller's DHCP guard and router guard are off,** because it's the lab's DHCP server.
- **The custom Active Directory ISOs and the customized Linux ISOs erase the first disk without asking.** Boot each one only in the lab VM it's made for, never on a physical computer.

A way around one of these safeguards is still worth reporting: for example, a lab VM that can be reached from outside the host, or a script run that overwrites or deletes a file it didn't create.
