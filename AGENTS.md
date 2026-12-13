# Image development

- Two published images: outpost (remote administration, core) and forge (development, core-dev).
- Share one Dockerfile stage and rootfs tree. VERSION applies to both outputs.
- Never modify or merge master. Work on the PR branch; the owner handles release approval.
- agent uses /home/agent and Bash. SSH service startup needs root. Commands run as agent. The separate admin SSH login requires a host-supplied key and has guest sudo.
- Keep tools outside mounted homes. Preserve existing user files. Never recursively chown existing mounts.
- Keep private keys, credentials, homes and deployment state out of the build context and Git.
- Use signed APT sources. Fail builds on missing dependencies instead of silently skipping them.
- Use Make, not ad hoc engine commands: `make help` lists commands; `make build [forge|outpost]` builds; `make test [forge|outpost]` validates (image build and smoke tests run only when Docker is installed). Naming no image means both.
- Never run `make push`; publishing is the owner's release step.
- Keep `make help`, README's command table and the Makefile in sync when changing commands.
- Record actual validation and remaining target-host tests in docs/VALIDATION.md.
- docs/history is historical context, not current instructions. Cold-host provisioning and fleet enrollment are outside this repository.
