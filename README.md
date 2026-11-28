# Hunter's Dream

A family of terminal-first Debian 13 container images. One source repository; a common foundation and independent variants.

| Image | Purpose | Status |
| --- | --- | --- |
| `ghcr.io/axjab/dream` | Lean shared userspace | Proposed 0.1.0 |
| `ghcr.io/axjab/outpost` | Managed, interconnected node | WIP; proposed 0.2.5 |
| `ghcr.io/axjab/workshop` | Development and interactive AI agents | Proposed 0.1.0 |

Dream is the parent build stage of both variants; Workshop does not inherit Outpost. The repository currently remains `axjab/outpost` until its owner renames it. No packages are published by this PR.

## Build and use

```bash
./do/build dream
./do/build outpost
./do/build workshop
```

Omitting the image argument preserves the existing Outpost default. Direct `docker build .` also defaults to Outpost. Build targets inherit the same Dream stage directly; no registry pull of Dream is needed. Publish an image only after its tests, release audit and license/redistribution review (especially Claude Code in Workshop):

```bash
./do/push workshop
```

Use the existing Outpost Compose deployment, or copy `compose/workshop.yaml` to your chosen service directory (e.g. `/svc/workshop/compose.yaml`). The Workshop example mounts a dedicated named home and a dedicated local workspace; create the workspace and make it writable by the container UID/GID before starting.

```bash
docker compose -f compose/workshop.yaml up -d
docker compose -f compose/workshop.yaml exec workshop bash
```

Inside Workshop, use `opencode` or `claude` and authenticate interactively. Do not mount your real host home or credentials. The example is not a network-isolation policy; enforce access restrictions at the outer host before exposing sensitive services.

## Validation

```bash
bash tests/test-outpost-entrypoint.sh
bash tests/test-kindling-status.sh
bash tests/smoke-images.sh
```

The final command builds and runs all three local images. It does not push, enroll, or authenticate.

See [architecture and decisions](docs/ARCHITECTURE.md), [home and shell behavior](docs/HOME-SHELL.md), [nomenclature](docs/NOMENCLATURE.md) and [journal](docs/JOURNAL.md).
