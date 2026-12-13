# Two-image implementation plan

Status: implemented on the PR branch; ordinary Docker acceptance passed; Kata/Tailscale acceptance and migration remain pending. The repository owner alone modifies or merges master.

## Outcome

Publish two Debian Trixie images with the role names outpost and forge.
One Dockerfile shares an internal stage. One VERSION drives both outputs.
outpost is for remote administration and includes core without core-dev. forge includes core-dev.
Both include Claude Code, OpenCode and a working SSH service.
Interactive sessions use agent, /bin/bash and /home/agent.
Interactive login shows current IP addresses. DNS works on first boot.
Tailscale is optional for remote administration.

## Ordered implementation checklist

Unchecked items may already have code; their target-host acceptance or deployment steps remain pending. See VALIDATION.md for evidence.

- [x] Create this replacement branch from master and record the disposition of the old PR stack.
- [x] 1. Replace obsolete agent instructions, build targets and release naming with the two-role contract. Port rootfs layout, explicit file permissions, build-context exclusions and useful tests from the old branches. Use one shared runtime tree. Remove stale duplicate documents and cold-host provisioning from the image project.
- [ ] 2. Build a minimal runnable common environment using signed APT sources and the published core dependencies. Verify the gum version constraint resolves against configured repositories. Add core-dev only in forge. Keep Node/npm in forge unless an inspected outpost dependency requires it. Measure the installed package closure and image size.
- [x] 3. Establish agent with a stable UID/GID, Bash and /home/agent. Implement idempotent fresh-home initialization. Preserve existing home contents. Document host bind-mount ownership and diagnose unwritable homes. Select sudo privileges explicitly rather than inheriting the old sudoedit proposal.
- [x] 4. Implement automatic OpenSSH startup, injected authorized public keys, unique persistent per-instance host keys, configuration validation and foreground logging. Service startup uses required privileges; login and AI processes run as agent. Add a bounded SSH health check. Verify actual authenticated SSH as well as the banner probe.
- [x] 5. Bake both AI applications outside the mountable home using verified upstream installation methods and recorded versions. Persist user authentication and user-installed tools under the home. Verify both commands with a fresh mounted home.
- [x] 6. Fix locale and shell initialization. Generate en_CA.UTF-8. Show the current local IP in Fastfetch or a simple fallback on interactive SSH and bash --login. Eliminate duplicate bashrc loading. Keep noninteractive commands quiet.
- [ ] 7. Ship a working local deployment with separate instance state and HTTP endpoints. Include the tested resolver-file mount in the Docker/Kata configuration. Test DNS and HTTPS on first startup and recreation. Test Podman networking separately. Keep microVM runtime configuration on the host and verify the selected runtime actually provides a VM.
- [ ] 8. Add an optional Tailscale deployment using persistent enrollment state. Prefer an official sidecar where the runtime supports the required connectivity. Test inbound SSH and outbound Tailnet access. Enrollment is a deployment step. No private identity belongs in the image.
- [ ] 9. Both images build and pass the ordinary Docker acceptance matrix. Repeat on Kata and validate optional Tailscale on the target host.
- [ ] 10. Back up existing guest state, inspect actual /home/a and /home/agent mounts, migrate to /home/agent and preserve ownership and credentials. Test one disposable candidate before replacing a running instance. Keep old images and state backups for rollback.
- [ ] 11. Update README with the tested build, launch, SSH, update and rollback commands. Present the final diff and test evidence for the owner's merge. Publish both versioned outputs from the owner-approved commit.

## Prior PR disposition

| PR | Preserve | Resolution |
| --- | --- | --- |
| #7 | rootfs layout and permission corrections | Superseded by this branch |
| #9 | clear build steps and APT layer cleanup | Superseded; reapply useful changes directly |
| #10 | stale-file removal | Superseded; carry cleanup forward |
| #11 | readable overview | Superseded; integrate current overview into README |
| #12 | supporting documents under docs | Superseded; retain active AGENTS.md at root |
| #13 | build-context allowlist, useful shared startup and tests | Superseded; replace three-image architecture |
| #14 | agents outside mounted home and masked-home verification | Superseded; provide both agents in both images |

The old branches remain available as source material.
#13 includes the earlier branch histories and the closed #8 sudoedit proposal.
#14 is based on #13. The older cleanup stack targets #7 -> #9 -> #10 -> #11 -> #12.
Relevant predecessor changes are now implemented; see VALIDATION.md for the mapping.

## Acceptance matrix

- Fresh outpost and forge start SSH without runtime package installation.
- SSH login reports agent, /home/agent and /bin/bash.
- DNS resolves and HTTPS succeeds on the intended deployment runtime.
- Both AI commands execute with a mounted home; authentication survives recreation.
- Interactive login displays the guest IP without duplicate output or locale warnings.
- Noninteractive SSH produces only the requested command output.
- Home files and SSH host fingerprints survive recreation.
- Independently initialized instances have distinct host identities.
- outpost has core and lacks core-dev; forge has core-dev.
- Container shutdown terminates services cleanly.
- Optional Tailscale enrollment survives recreation and provides intended connectivity.
- Migration preserves user data and rollback is documented and tested.

Implementation is present. See VALIDATION.md for executed checks and remaining runtime gates.
