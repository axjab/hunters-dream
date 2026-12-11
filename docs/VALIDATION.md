# Validation

Implemented on the PR branch; not deployed to the user's host and not published.

- Local Bash syntax, ShellCheck, Compose configuration parsing, and home-initialization behavior tests: passed.
- Actual image build, package closure, authenticated SSH and lifecycle tests:
  pending execution in CI / a Docker-capable host. This editing environment has
  neither Docker nor Podman installed.
- Kata DNS and microVM startup: target-host test required.
- Optional Tailscale enrollment and inbound/outbound access: target-host test required.
- Migration/rollback: documented; no existing user volumes were changed.

The package bootstrap download was compared to the existing pinned SHA-256:
`87b6108f3f8ff8d385213fecfe1c4fbb1c3632aa0699f489d5a1a7573f53de6e`.
The build uses signed APT metadata and fails on missing dependencies, including
core's gum version constraint (Charm's live amd64 index provides gum 2.0.2). It does not weaken those constraints.

## Old PRs incorporated

| PR | Implementation in this branch |
| --- | --- |
| #7 | One `rootfs/` source tree; explicit executable/config and directory permissions |
| #9 | Commented build stages; APT install/index cleanup kept together |
| #10 | Removed stale dotfiles, testfile, duplicated shell sources and cold-host kindle code |
| #11 | Replaced stale overview with current README and concrete launch/test steps |
| #12 | Supporting material and historical logs under `docs/`; short active AGENTS.md |
| #13 | Build-context allowlist, empty-home initialization, build helpers and runtime tests; three published images removed |
| #14 | Both native AI installers, binaries outside mounted homes, mounted-home execution checks in both images |

The old fleet/kindling checks and workshop-specific doctor were replaced by a
bounded SSH health probe and explicit runtime smoke tests. Their assumptions
about enrollment do not belong in generic image health. The inherited sudoedit
proposal is not retained; there are no permanent sudo grants.
