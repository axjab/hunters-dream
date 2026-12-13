# Validation

Implemented on the PR branch; not deployed to the user's host and not published.

- Local Bash syntax, ShellCheck, Compose configuration parsing, and home-initialization behavior tests: passed.
- Both images built successfully in GitHub Actions. Authenticated SSH,
  package installation, DNS/HTTPS, locale, mounted-home AI execution, distinct
  SSH identities, recreation persistence and clean shutdown all passed.
  Evidence: [run 48779348771](https://github.com/axjab/hunters-dream/actions/runs/48779348771),
  implementation commit `2587be99539a6913dd012dfa0bd1ff6c03e68657`.
  CI installed Claude Code 2.1.332 and OpenCode 2.5.1.
  This editing environment has no local Docker/Podman engine; runtime tests
  were executed in CI, using ordinary Docker, not Kata.
- Kata DNS and microVM startup: target-host test required.
- Optional Tailscale enrollment and inbound/outbound access: target-host test required.
- Migration/rollback: documented; no existing user volumes were changed.

The package bootstrap download was compared to the existing pinned SHA-256:
`87b6108f3f8ff8d385213fecfe1c4fbb1c3632aa0699f489d5a1a7573f53de6e`.
The build uses signed APT metadata and fails on missing dependencies, including
core's gum version constraint (Charm's live amd64 index provides gum 2.0.2). It does not weaken those constraints.

## Compose layout and `do/up`

`compose.yaml` is now the demo and `compose/vms.yaml` the daily-use VMs. Static
checks, filesystem tests and Compose parsing passed. Neither file has been
started; the demo and the Kata VMs need a target-host test.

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

## Optional administrator

[Docker CI](https://github.com/axjab/hunters-dream/actions/runs/48784085290) verified
SSH and passwordless guest sudo for `admin` on both images, rejection of the
other account's key, sudo denial for `agent`, and admin login denial after
recreating the guest without the admin key. Both Compose files parsed locally.
Guest sudo under Kata still needs a target-host test.

## Codex in Forge

`tests/check.sh` and `tests/test-runtime.sh` passed locally. Installing the
pinned npm package into a temporary system-style prefix returned
`codex-cli 0.177.4`; the native binary's recorded SHA-256 verified, and
`codex sandbox -- /bin/true` passed on the local Linux host.

Docker is unavailable here. The image smoke test now checks Codex in Forge as
`agent` with a mounted home, including after container recreation. A Forge
build and smoke run in Docker, plus a Codex sandbox test in the target Kata
guest, are still pending.

## Make commands and Forge memory for 0.4.0

`make test` passed here: it ran the static checks and home-initialization tests
and reported that it skipped the image build and smoke tests because Docker is
not installed. With a stub image engine, verified:

- `make` and `make help` only print usage;
- `make build` builds both images; `make build forge`, `make forge` and
  `make outpost` build one;
- `make push` and `make push forge` publish without building, and a missing
  local tag blocks all publishing;
- with a stub `docker` command, `make test forge ENGINE=podman` built only
  Forge, with Docker, and the smoke test started only the Forge container (the
  stub cannot run it, so that run failed as expected);
- the demo's missing-image build path in `do/up`;
- `tests/smoke-images.sh` rejects an unknown image name.
- a typo such as `make build nope` fails before anything is built.

Forge's `mem_limit` is now 4g in the demo and both daily-use VMs; outpost stays
at 2g. No YAML parser was available here, so the Compose and CI edits (one
added key and three changed values) were checked by inspection only.

Pending on a Docker host: a real build, the image smoke tests, starting the
demo and VMs with the new memory limit, and a registry push by the owner.

## Make as the main interface

`make test` passed here; Docker is not installed, so it skipped the image build
and smoke tests. With stub `docker` commands, verified:

- `make up`, `make up forge`, and `make up forge RECREATE=1 RUNTIME=kata` call
  `docker compose up -d` with the expected services, `--force-recreate` and runtime;
- `make enter` and `make run` default to Forge and accept `outpost`; naming
  both images fails before anything runs;
- `make run ENGINE=podman` passes the engine to `do/run`;
- `make down` runs `docker compose down` without `-v`; `make down forge` fails;
- `tests/check.sh` fails when a Make command is missing from `make help`.

The CI workflow now runs `make test` as one step; its YAML was checked by
inspection only. Pending on a Docker host: the demo commands against real
containers.
