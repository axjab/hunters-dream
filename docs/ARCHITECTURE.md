# Architecture and decision record

## Intent

Hunter's Dream is a small family of reproducible terminal environments, not a fleet manager or a universal operating system. Dream is the neutral shared base; Outpost and Workshop are siblings. Outpost is an independently managed node in progress. Workshop is for development and AI-assisted work, not inherently a trusted node.

## Decisions and rationale

| Decision | Why |
| --- | --- |
| One repository, one multi-stage Dockerfile | Three closely related images share a base and release tooling. Separate Dockerfiles/repositories are justified only when independent complexity warrants it. |
| Named targets dream, outpost, workshop | Each builds directly; both variants reuse the exact Dream stage. No external Dream image pull or publish ordering needed. The final default stage preserves bare docker build behavior. |
| rootfs/<target> overlays | Source reflects destination paths; shared files are copied once. Build-only scripts stay under dep/, not in runtime rootfs. |
| Universal core and Node/npm in Dream | The owner defines core as the universal dependency metapackage. Configure the shared APT source once, install core once, and copy Node 26/npm once. All images inherit the same versions and package source. Install explicitly required shared Debian tools and SSH client in Dream; package manager deduplicates dependencies already satisfied by core. Specialized core-sec, core-dev, core-osv and other metapackages remain opt-in per target based on concrete requirements. |
| Outpost adds nb and existing kindling | Preserve the existing personal environment while separating trusted-node behavior from the base. Tailscale lifecycle, identity, and actual peer access are WIP, not implemented here. |
| Workshop adds Go, Python, compiler and development tools | Covers immediate development languages without speculative toolchains. Claude Code, OpenCode, configuration and skills must be installed manually while the owner experiments; no agent npm manifest or automated installer. Generic skill source documents remain in the repository, not the image. |
| Separate versions | versions/<image> drives tags and image metadata. Existing root VERSION points to versions/outpost. Outpost moves to 0.2.5 to avoid reusing the pending 0.2.4 tag; new images start at 0.1.0. Rebuild variants when Dream receives fixes. |
| Deployment defines trust, not image | Credentials, access policies, mounts, container names and resource limits differ per instance. The same Workshop image can serve work, personal and experiments with independent state. |
| Outpost-only sudo rules | Integrates the proposed sudoedit change only where human administration is expected. Passwordless apt and sudoedit are effectively root inside Outpost. The shared APT bootstrap's temporary sudo rules are removed in the same build step. Dream and Workshop receive no persistent passwordless sudo rule from this Dockerfile; verify that core does not add its own rules; install image dependencies during build or explicitly use host-side docker exec -u root. This is a deliberate tightening from the original one-image design, not protection from a hostile outer host. |
| Kindling opt-in | Avoid unexpected network or secret-access checks during shell startup; keep existing checks for explicit diagnostics. The vault check can attempt decryption; do not run it without appropriate authorization. |
| No embedded trust | No VPN identity, keys, agent credentials, Docker socket, host namespaces, privileged mode or host-root mounts by default. Not installing Tailscale does not itself block LAN/Tailnet traffic. Enforce isolation outside Workshop. |
| Workshop network isolation | Dedicated external IPv4 bridge, all capabilities dropped and no-new-privileges. Provision host-side nftables rules before creating the bridge: block host INPUT, Tailnet routes, private/special destinations and IPv6; allow outbound public IPv4. See WORKSHOP-NETWORK.md. This is not a domain allowlist or a VM security boundary. |
| Build context allowlist | Only Dockerfile and explicit source inputs reach the build context; homes, Git metadata, workspaces and local environment files excluded. |

## Repository map

Dockerfile: one build graph. rootfs/dream: common runtime. rootfs/outpost: node-only overlay. dep: build inputs. versions: image versions. do: build/push and existing lifecycle helpers. compose.yaml: legacy Outpost deployment; compose/workshop.yaml: separate Workshop example. skills: additional reusable agent guidance. docs: current decisions and historical material. tests: shell regressions and image smoke tests.

## Integration resolution

All pending remote branches were inspected against master. The four zero-ahead branches were already ancestors; the newer rootfs branch is the implementation starting point, superseding older shell variants. The stacked cleanup and documentation branches are consolidated by removing the obsolete root .profile, duplicate shell sources and kindle.sh (owned by the separate cold-host provisioning project), adopting the rootfs layout and moving historical docs into docs. Retain a discoverable AGENTS.md at root instead of moving active instructions to docs. The prior long contract is archived. The branch mode-test helper is retained under tests and adapted to overlays. The sudoedit proposal applies only to Outpost. Existing version and default build/Compose conventions are preserved where practical. Original branches are not modified or deleted.

## Deployment and future work

Outpost's network/daemon, enrollment, Host Doctor, unique per-node credentials, Linux/Windows runtime support and automated provisioning are still open milestones. Consider an explicitly configured Tailscale sidecar with separate state before adding daemon supervision; no systemd or broad capabilities by default. Workshop users install and authenticate agents manually at runtime with separate homes and a dedicated workspace. Use an isolated dedicated VPS for unattended agents and explicit egress restrictions for sensitive networks. Local LLM serving is an external service, not a Workshop dependency. Use stronger isolation (e.g. VM) for adversarial workloads.

## Release and verification gates

No image is published or claimed to have built by this change. Build all targets; run the shell regression and image smoke tests; test persistence and login shells, verify fresh Workshop has neither agent nor agent-specific configuration, validate network containment before manual installation, and inspect package payloads, permissions and image history before release. The shared custom bootstrap is hash-checked; core is universal by design but its resolved dependency closure, maintainer scripts and privileges still require audit. nb remains Outpost-only because it is not a required shared dependency and uses a moving upstream download; consider moving it only after pinning/auditing it. Debian and Node base tags and APT repositories are floating, ; exact image reproducibility is not yet claimed. Prefer immutable release tags and digest pins once validated. No automated public publishing is introduced. Workshop no longer bundles proprietary agent binaries. Review redistribution terms if that changes.

References: https://docs.docker.com/build/building/multi-stage/ ; https://code.claude.com/docs/en/setup ; https://code.claude.com/docs/en/skills ; https://opencode.ai/docs/ ; https://opencode.ai/docs/skills ; https://opencode.ai/docs/config .
