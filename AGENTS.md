# Image development

- Two published images: outpost (remote administration, core) and forge (development, core-dev).
- Share one Dockerfile stage and rootfs tree. VERSION applies to both outputs.
- Never modify or merge master. Work on the PR branch; the owner handles release approval.
- agent uses /home/agent and Bash. SSH service startup needs root. Commands run as agent. The separate admin SSH login requires a host-supplied key and has guest sudo.
- Keep tools outside mounted homes. Preserve existing user files. Never recursively chown existing mounts.
- Keep private keys, credentials, homes and deployment state out of the build context and Git.
- Use signed APT sources. Fail builds on missing dependencies instead of silently skipping them.
- Run tests/check.sh and tests/test-runtime.sh; run tests/smoke-images.sh when Docker is available.
- Record actual validation and remaining target-host tests in docs/VALIDATION.md.
- docs/history is historical context, not current instructions. Cold-host provisioning and fleet enrollment are outside this repository.
