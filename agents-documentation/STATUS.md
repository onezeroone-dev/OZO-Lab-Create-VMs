# Status: resume here

Last handoff: 2026-12-05

Version 1.0.0 is released (102/102 unit tests, Contesta's verdict "Green and sound", 2026-12-04). Both lab VMs exist on `ZA-XPS-8940`. On 2026-12-05 the human decided that version 1.0.1 creates the VMs with checkpoints turned off (D9). The approved plan is [plans/ozo-linux-lab-create-vms-checkpoints-plan-1.md](plans/ozo-linux-lab-create-vms-checkpoints-plan-1.md). **Nothing is implemented yet.** Work happens on the existing published `development` branch.

## Blocker

None. The human asked only for the plan; start implementing when they say so.

## Next steps

1. **Implement the plan**, once the human gives the go-ahead. The plan names who does what:
   - Pshelly changes the script and tests: `-CheckpointType "Disabled"` at `ozo-linux-lab-create-vms.ps1:354`, the comment at line 352, `.DESCRIPTION` at line 26, `.VERSION 1.0.1`, `Tests/Unit/Create.Tests.ps1:92-97`, `Tests/Unit/Script.Tests.ps1:79-80` and `Tests/Live/Live.Tests.ps1:80-87`. She first confirms that the updated Set-VM test fails against the 1.0.0 line.
   - Commela updates the README build-sheet table (lines 22-23) and the reason bullet (line 37), and adds a 1.0.1 row to the CHANGELOG.
2. **Run the unit tests** on both editions, unelevated (commands in KNOWLEDGE.md). Expect 102/102.
3. **Contesta's official run and audit,** started only after Pshelly and Commela have finished editing.
4. **Offer the human the Live set before merging.** It has never been run (D8). It's the only check, short of a real run, that `Set-VM` accepts `Disabled` together with automatic checkpoints off. It needs an elevated shell and the human's go-ahead.
5. **Update the Orchestrator lab notes** (`claude/labs/ozo-linux-lab.md` build sheet and checkpoint advice, `claude/labs/ozo-lab-host.md` drift note), then commit and push the Orchestrator repo.
6. **Offer to draft the squash message.** The human squash-merges `development` into `main` and publishes 1.0.1 to the PowerShell Gallery.

## Done but unverified

- `Tests/Live` has never been run; the human's real run of 1.0.0 stood in for it (D8).
- The elevation refusals were verified only by flipping the condition in a copy.
- The stubs used when the Hyper-V module is missing are untested on a machine without Hyper-V.

## Open questions

- **For PaulBlart:** MAC spoofing on the AlmaLinux VM's port of the shared `OZO AD Lab NAT` switch, which the AD lab DC also uses. Review it as part of the Linux lab's planned security review.
- **Family-wide (not this repo):** the inconsistent `.COPYRIGHT` wording across OZO scripts and modules, and the copied Sonic Healthcare "work product" line in sibling READMEs. Lawra offered to write one family LICENSING decision. Details are in KNOWLEDGE.md.
- Who set the AlmaLinux VM to Production checkpoints is unknown. The human chose to leave it (D9), so this question is only for the record.
