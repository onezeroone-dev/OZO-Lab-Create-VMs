# OZO Lab Create VMs Change Log

|Date|Version|Comment|
|----|-------|-------|
|2026-Dec-05|1.0.0|Initial release. Replaces `ozo-ad-lab-create-vms` and `ozo-linux-lab-create-vms`, as the `-AD` and `-Linux` modes of one script. The default switch is `OZO Lab NAT`, and an existing `OZO AD Lab NAT` switch is still found and used. Checkpoints are off for every VM; DHCP guard and router guard are on for every VM except the domain controller. The output objects are now `OZOLabVMResult`. See the README's "Upgrading from the earlier scripts" section.|
|2026-Dec-05|1.0.0|The closing message for the Active Directory lab says to start the domain controller first, or both VMs together, because the client waits up to 45 minutes for the domain controller.|
|2026-Dec-05|1.0.0|Packaging: the PSScriptInfo `.EXTERNALMODULEDEPENDENCIES` field is empty, so `Install-Script` installs the OZOFiles and OZOLogger modules from the PowerShell Gallery along with the script.|
|2026-Dec-07|1.0.0|With neither `-AD` nor `-Linux`, or with both, the script creates both labs (all four VMs) in one run; a problem with one VM doesn't stop the others. `-AD` or `-Linux` alone still creates only that lab. The closing message gives the next step for each lab whose VMs were created. The script exits with `1` if any VM is `Invalid`, `Failed` or `RollbackFailed`, and with `0` otherwise.|
|2026-Dec-08|1.0.0|The closing message for the Linux lab names only the Linux VMs created in that run, so a VM that already existed isn't listed for installation.|
|2026-Dec-09|1.0.0|The default `-ClientISOPath` and `-ServerISOPath` are `OZO-AD-Lab-Windows-Client.iso` and `OZO-AD-Lab-Windows-Server.iso`, the names the customized ISOs now have.|
|2026-Dec-10|1.0.0|The default `-AlmaLinuxISOPath` and `-DebianISOPath` are `OZO-Linux-Lab-AlmaLinux.iso` and `OZO-Linux-Lab-Debian.iso`, the customized ISOs that `ozo-lab-customize-isos` makes. When one isn't there and its path isn't given, the script uses the stock ISO (the earlier default) and logs a warning.|
|2026-Dec-10|1.0.0|The script requires OZOFiles 1.2.0 and OZOLogger 1.2.1 or later.|
|2026-Dec-10|1.0.0|The default ISO paths are in the *Downloads* folder of the account signed in to the desktop, which may not be the elevated account running the script. A missing customized Linux ISO also falls back to `almalinux.iso` or `debian.iso`, after the stock ISO's original file name. The closing message for the Linux lab warns that a customized ISO installs by itself and erases the VM's first disk. The message after a rollback says only what was removed.|
