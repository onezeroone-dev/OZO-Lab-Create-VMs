# Agent documentation: OZO Lab Create VMs

A single PowerShell script to be published to the PowerShell Gallery as `ozo-lab-create-vms`. It creates the Hyper-V VMs for the OZO labs: with `-AD`, the Windows AD domain controller and client; with `-Linux`, `OZO Linux Lab AlmaLinux` and `OZO Linux Lab Debian`; with neither switch, or both, all four (D21). It replaces `OZO-AD-Lab-Create-VMs` and `OZO-Linux-Lab-Create-VMs` (decided by the human 2026-12-05; see DECISIONS D10-D12). Its history was seeded from `OZO-Linux-Lab-Create-VMs` on 2026-12-05; the script is now `ozo-lab-create-vms.ps1`.

These files carry project state between sessions. They're written for an
agent, but they're readable by the human. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [THREAT-MODEL.md](THREAT-MODEL.md): what is in and out of scope for security, and the accepted risks. Read it before a security review or a change to `SECURITY.md`.
6. [SOURCES.md](SOURCES.md): research references.
7. [LOG.md](LOG.md): session history, if you need more context.
8. [HISTORY.md](HISTORY.md): finished text moved out of STATUS.md, word for word.

Approved plans are kept in [plans/](plans/), named
`<project>-<subject>-plan-<variant>.md`.

## Other project docs

- [../README.md](../README.md): user-facing description, VM settings, parameters, output, tests, licence and trademarks.
- [../CHANGELOG.md](../CHANGELOG.md): release history (1.0.0, unreleased).
- [../ozo-lab-create-vms.ps1](../ozo-lab-create-vms.ps1): the script, with comment-based help and `PSScriptInfo`.
- [../Tests/](../Tests/): Pester suite (`Unit/`, `Support/`, opt-in `Live/`) and the runner `Invoke-UnitTests.ps1`.
- Lab plan shared across projects: `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md` (build sheet and decisions; private, don't link it from public docs).
- Replaced repos, archived on GitHub 2026-12-09 and no longer cloned: `OZO-AD-Lab-Create-VMs` (the AD settings come from its script) and `OZO-Linux-Lab-Create-VMs` (the seed).
- OZO Lab global project, decisions and release order: `~/Git/Orchestrator/claude/global-projects/ozo-lab/OVERVIEW.md`; phase 1 review findings: `REWORK-PHASE1-REVIEW.md` in the same folder.

## Project handoff rules

- Never create, change or start a VM on `ZA-XPS-8940` from the unit tests. They must run **unelevated**; the runner refuses elevation. The Live set runs only with the human's go-ahead (see KNOWLEDGE.md).
- Keep `.COPYRIGHT`, the `.NOTES` licence notice, the README License and Trademarks sections and `Tests/Unit/Script.Tests.ps1` in agreement; the tests pin the copyright and notice text.
- After 1.0.0 is published, the output object shape, parameter names and defaults, and VM names are public: keep them backwards compatible.

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): coordination, decisions with the human, handoff
- Pshelly: PowerShell script, Pester suite, mutation testing; merged AD and Linux script (2026-12-05); D21-D24 (to 2026-12-10); 1.0.1, the switch to the OZO and OZOFiles module functions, D27, and the fixes from Contesta's audit (2026-12-16)
- PaulBlart: security review (L7 guards); SECURITY.md review (2026-12-05); review of D24's Downloads lookup (2026-12-10); security review of 1.0.1's switch to the module functions (2026-12-16)
- PaulBlart, Claude (consultant) (2026-12-26): the member threat model, [THREAT-MODEL.md](THREAT-MODEL.md), drafted with the code open, checked against the code and agreed with the human
- Commela (2026-12-26): `SECURITY.md` matched to the threat model; decision record corrections
- Commela: comments, comment-based help, README and CHANGELOG; merged README and CHANGELOG 1.0.0 (2026-12-05); D24 documentation pass (2026-12-10); 1.0.1 wording pass (2026-12-16)
- Contesta: test audit and independent runs; re-audit of the merged suite, green and sound (2026-12-05); D21-D24 audits (to 2026-12-10); 1.0.1 audit, green and sound (2026-12-16)
- Lawra: licensing, copyright and trademark review; model-script copyright lines checked (2026-12-19); merge licensing review; SECURITY.md and terms wording (2026-12-05)
- Linny: Hyper-V host, lab networking and Linux VM settings review for the merge (2026-12-05)
- Dinny: operator-experience and Windows client review for the merge (2026-12-05)
