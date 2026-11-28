# Hunter's Dream

> *The Hunter's Dream is your character's home base, where items are purchased, leveling up is conducted, and weapons are fortified and repaired. Your character can be transported back to the Hunter's Dream by speaking with Gatekeeper Messengers in the field.*
>
> — Bloodborne, [Hunter's Dream in-game description](https://bloodborne.fandom.com/wiki/Hunter%27s_Dream)

Hunter's Dream is a home base for portable, terminal-first computing: a family of Debian container images that provide familiar tools for administration, development and AI-assisted work, wherever they are deployed.

The name reflects the role of the Dream in Bloodborne: a place to prepare, maintain equipment and return between expeditions. In this project, Dream provides the common environment, Outpost extends it for connected operations, and Workshop equips it for building and experimentation.

One repository, one shared foundation, independent environments.

| Image | Purpose | Status |
| --- | --- | --- |
| `ghcr.io/axjab/dream` | Universal Debian userspace, core, Node/npm | Proposed 0.1.0 |
| `ghcr.io/axjab/outpost` | Managed, interconnected node | WIP; proposed 0.2.5 |
| `ghcr.io/axjab/workshop` | Development and interactive AI agents | Proposed 0.1.0 |

Dream contains the universal `core` metapackage, shared APT configuration, Node.js and npm, and common shell utilities. Both variants inherit it directly. Outpost adds administrative tools; Workshop adds development tools and agents. Optional `core-sec`, `core-dev`, `core-osv` and other specialized metapackages can be added to the relevant image when needed. The project source is maintained in [`axjab/hunters-dream`](https://github.com/axjab/hunters-dream). No packages are published by this PR.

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
