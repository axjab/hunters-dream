# Hunter's Dream — agent contract

Read [architecture](docs/ARCHITECTURE.md), [journal](docs/JOURNAL.md) and relevant source before changing anything. For Bash, read [Bash engineering skill](docs/bash-engineering-SKILL.md).

- Maintain one repository and one Dockerfile with sibling targets derived from Dream. Add a variant only for a distinct software responsibility.
- Install universal `core`, shared APT configuration, Node/npm and common dependencies in Dream only. Add specialized `core-*` metapackages to the appropriate target only when required.
- Keep Dream neutral; keep node-specific trust, enrollment and kindling in Outpost, and development tools in Workshop. Do not bake agent binaries, agent-specific configuration or skills into Workshop until the owner explicitly approves the installation procedure.
- No new lifecycle CLI, service supervisor, host administration bridge or speculative framework. Keep Docker/Kiri lifecycle operations external.
- Preserve existing user interfaces and original branches; use a focused PR when asked. Never merge or publish without explicit approval.
- Keep secrets, identities, private topology, host home, sockets and vault data out of public source and images. Review dependencies, scripts, layers and build context before publication. Workshop is not a security sandbox by itself. Use its dedicated external bridge and enforce host-side firewall rules before starting an online instance.
- Use explicit package/version choices, inspect actual code, run applicable tests, and document decisions and unverified gates. Do not claim tests passed without evidence.
- Keep home initialization non-destructive; never share a volume between separate trust domains.
- Historical Outpost contract is archived under docs/history; this file supersedes its outdated architecture and ZIP workflow for GitHub PR work.
