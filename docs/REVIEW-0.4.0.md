# Review notes for 0.4.0

What changed on `simplify/admin-dev` in the session of 2026-12-13, and how to
check it by hand. None of it has been built with Docker or published yet.

## TL;DR

- **Make replaces `do/build` and `do/push`.** Plain `make` only prints help.
  The grammar is `make <command> [forge|outpost]`; naming no image means both.
- **`make test` runs everything:** shell checks, home tests, then a fresh image
  build and the smoke tests when Docker is installed.
- **`make push` never builds** and publishes nothing unless every selected image
  exists locally.
- **Forge gets 4 GiB of memory** instead of 2 GiB: the demo `forge` and both
  daily-use VMs (`workshop`, `vlab`). Outpost stays at 2 GiB.
- **VERSION is 0.4.0.** The daily-use VMs can now select an image with
  `IMAGE_VERSION` and still default to `0.3.0`.

## The commands

| Command | Result |
| --- | --- |
| `make`, `make help` | Prints usage; builds nothing |
| `make build` | Builds `ghcr.io/axjab/outpost:0.4.0` and `ghcr.io/axjab/forge:0.4.0` |
| `make build forge`, `make forge` | Builds Forge only (`outpost` works the same way) |
| `make test` | `tests/check.sh`, `tests/test-runtime.sh`, then with Docker: `make build` and `tests/smoke-images.sh` |
| `make test forge` | The same, building and smoke-testing Forge only |
| `make push` | Checks both local tags exist, then pushes both |
| `make push forge` | Checks and pushes Forge only |
| `make build nope` | Fails immediately with "Unknown command or image" |

`ENGINE=podman` applies to build and push. `make test` always builds with Docker,
because the smoke tests run under Docker. `AGENT_UID` and `AGENT_GID` still
apply to builds. The earlier `ROLE=` variable is gone; it was never released.

## Every file touched

| File | Change |
| --- | --- |
| `Makefile` | New: `help`, `build`, `test`, `push`, image names as selectors |
| `do/build`, `do/push` | Deleted; replaced by Make |
| `do/up` | Builds missing demo images with `make build <image>` |
| `tests/smoke-images.sh` | Accepts image names (`forge`, `outpost`); default both |
| `.github/workflows/images.yaml` | Build step runs `make build` (plain `make` now only prints help) |
| `compose.yaml` | Demo `forge` has `mem_limit: 4g`; comment now says images come from Make |
| `compose/vms.yaml` | `workshop` and `vlab` have `mem_limit: 4g`; image tag from `IMAGE_VERSION`, default `0.3.0` |
| `VERSION` | `0.3.0` to `0.4.0` |
| `README.md` | Command table, demo, VM, validation and release text use Make; memory limits stated |
| `AGENTS.md` | Agents use Make for builds and tests and never run `make push` |
| `docs/VALIDATION.md` | Records what was verified here and what is pending |
| `docs/REVIEW-0.4.0.md` | These notes |

Also on this branch, committed earlier the same day: `223bbd0` adds the
Codex CLI to Forge. It has not been built or smoke-tested in Docker yet either,
so the build and smoke steps below cover it too.

## Test it by hand

Run these on the Docker host, from the repository root.

1. **Help is the default.** `make` prints usage and starts no build.
2. **Typos fail early.** `make build nope` exits with "Unknown command or
   image" and builds nothing.
3. **One image.** `make forge`, then
   `docker image ls ghcr.io/axjab/forge` shows tag `0.4.0`.
4. **Full test.** `make test` ends with `outpost: ... passed.` and
   `forge: ... passed.` lines. `make test forge` prints only the Forge line.
   This also proves Codex works in Forge.
5. **Demo memory.** `./do/up forge` builds any missing 0.4.0 image, then
   recreates the demo Forge on it with the new limit. Then
   `docker inspect -f '{{.HostConfig.Memory}}' "$(docker compose ps -q forge)"`
   prints `4294967296`. Outpost still prints `2147483648`.
6. **VM memory.** `IMAGE_VERSION=0.4.0 docker compose -f compose/vms.yaml up -d`,
   then `docker inspect -f '{{.HostConfig.Memory}}' workshop` (and `vlab`)
   prints `4294967296`. Leave out `IMAGE_VERSION` to keep the VMs on `0.3.0`
   and change only the memory limit.
7. **Push, without publishing.** `make -n push forge` prints the `image inspect`
   and `push` commands for Forge only and runs nothing. Publishing for real
   (`docker login ghcr.io`, then `make push`) is the owner's release step.
8. **CI.** The "Image acceptance" workflow passes on the PR branch.

## Watch out

- Steps 5 and 6 **recreate the container**. Every SSH session and agent running
  inside it ends. Homes, workspaces and SSH host keys persist.
- Under Kata, the guest needs host memory beyond the 4 GiB limit. Running
  both VMs plus the demo Forge can use more than 12 GiB of host memory.
  To change a limit, edit `mem_limit` in the Compose file and run the same
  `up -d` command again.
- `make push` publishes to `ghcr.io`, so only the owner should run it, after approval.
