# Hunter's Dream

Hunter's Dream is a collection of Debian-based container images for remote administration, software development and working with AI agents.

Dream is the base image. It contains the universal `core` package, Node.js, npm and the common configuration inherited by all other images. Outpost extends Dream for communication with other hosts and remote administration. Workshop extends Dream with development tools for working with AI agents, which are installed manually.

All images are maintained in the same repository. Additional images and specialized packages such as `core-sec`, `core-dev` and `core-osv` can be added as needed.

| Image | Purpose | Status |
| --- | --- | --- |
| `ghcr.io/axjab/dream` | Common base image | Proposed 0.1.0 |
| `ghcr.io/axjab/outpost` | Remote administration and inter-host communication | WIP; proposed 0.2.5 |
| `ghcr.io/axjab/workshop` | Development and AI agents | Proposed 0.1.0 |

## Build and use

```bash
./do/build dream
./do/build outpost
./do/build workshop
```

Omitting the image argument preserves the existing Outpost default. Direct `docker build .` also defaults to Outpost. Build targets inherit the same Dream stage directly; no registry pull of Dream is needed. Publish an image only after its tests, release audit and applicable license review:

```bash
./do/push workshop
```

Use the existing Outpost Compose deployment, or copy `compose/workshop.yaml` to your chosen service directory (e.g. `/svc/workshop/compose.yaml`). The Workshop example mounts a dedicated named home and a dedicated local workspace. Create the workspace and make it writable by the container UID/GID. Workshop uses ordinary Docker networking for now; hardening is deferred.

```bash
docker compose -f compose/workshop.yaml up -d
docker compose -f compose/workshop.yaml exec workshop bash
```

Claude Code and OpenCode are not preinstalled. Install and configure them manually as user a during experiments. Do not mount your real host home or credentials. A home volume from an older deployment may still contain manually installed agents or credentials; use a fresh volume if a clean experiment is required.

## Security diagnostics

Run `./do/doctor workshop` on the outer host or `workshop-doctor` inside Workshop. Supply a known Tailnet IP and listening TCP port to test actual connectivity; see [doctor usage](docs/WORKSHOP-DOCTOR.md). No hardening or firewall changes are performed.

## Validation

```bash
bash tests/test-outpost-entrypoint.sh
bash tests/test-kindling-status.sh
bash tests/smoke-images.sh
```

The final command builds and runs all three local images. It does not push, enroll, or authenticate.

See [architecture and decisions](docs/ARCHITECTURE.md), [home and shell behavior](docs/HOME-SHELL.md), [nomenclature](docs/NOMENCLATURE.md) and [journal](docs/JOURNAL.md).
