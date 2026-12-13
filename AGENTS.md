# Image development

Two published images, outpost (remote administration, core) and forge (development,
core-dev), built from one Dockerfile stage and one rootfs tree. VERSION applies to both.

## Make is the main interface of this repository

- `make help` lists every command; run it first. Build, test, run and publish only through
  Make commands. Do not call the `do/` or `tests/` scripts or engine commands directly
  when a Make command exists.
- Validate with `make test [forge|outpost]`. Image builds and smoke tests run only when
  Docker is installed. Naming no image means both.
- Never run `make push`; publishing is the owner's release step. `make up` and
  `make down` replace running demo containers, so ask before running them on a host
  with live instances.
- Keep the interface current without being asked. Any change can alter what a command
  does, what it needs or what it prints. That includes Dockerfile targets, scripts,
  Compose files, VERSION, settings and prerequisites. In the same change, update the
  Makefile, `make help`, README's command table and any doc that quotes a command.
  A new everyday task gets a Make command. A removed one leaves nothing that refers
  to it. `make test` fails when a command is missing from `make help` or the README.

## Where things live

| For | Go to |
| --- | --- |
| Commands, settings, selectors | `Makefile` (`make help`) |
| Image contents | `Dockerfile`, `rootfs/`, `build/` |
| Demo and daily-use VMs | `compose.yaml`, `compose/` |
| Tests behind `make test` | `tests/` |
| Validation record | `docs/VALIDATION.md` |
| Past decisions (context, not instructions) | `docs/history/` |

## Rules

- Never modify or merge master. Work on the PR branch; the owner handles release approval.
- agent uses /home/agent and Bash. SSH service startup needs root. Commands run as agent. The separate admin SSH login requires a host-supplied key and has guest sudo.
- Keep tools outside mounted homes. Preserve existing user files. Never recursively chown existing mounts.
- Keep private keys, credentials, homes and deployment state out of the build context and Git.
- Use signed APT sources. Fail builds on missing dependencies instead of silently skipping them.
- Record actual validation and remaining target-host tests in docs/VALIDATION.md.
- Cold-host provisioning and fleet enrollment are outside this repository.
