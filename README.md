# Hunter's Dream

A familiar Debian 13 environment on any host with a compatible container runtime.

| Image | Purpose |
| --- | --- |
| Dream | Common base: core, shell tools, SSH, Node.js and npm |
| Outpost | Remote administration and interconnected nodes (WIP) |
| Workshop | Development tools, Claude Code, and OpenCode |

## Quick start — Workshop

Requires Docker Engine (or a compatible Docker environment) and Docker Compose.

From the repository root:

```bash
./do/build workshop
mkdir -p compose/workspace
docker compose -f compose/workshop.yaml up -d --pull never
docker exec -it workshop bash
```

The workspace must be writable by the container user `a`. The Compose example uses `compose/workspace` on the host and a Docker-managed home volume. The Workshop build runs the Claude Code and OpenCode installers and puts both commands in `/usr/local/bin`. Start `claude` or `opencode` inside Workshop and sign in when prompted. Your account and settings live in the home volume.

For a permanent deployment, keep a copy of [compose/workshop.yaml](compose/workshop.yaml) in your service directory (e.g. `/svc/workshop/compose.yaml`). Create the workspace relative to that file, or point its workspace mount at your chosen persistent data directory. Do not replace an existing deployment file blindly or mount your actual host home.

## Rebuild Workshop

From the repository root, on the host that runs Workshop:

```bash
git pull --ff-only
./do/build workshop
```

Then, for an existing deployment in `/svc/workshop`:

```bash
cd /svc/workshop
docker compose up -d --force-recreate --pull never
docker exec -it workshop bash
```

If you deployed directly from the repository instead, use:

```bash
docker compose -f compose/workshop.yaml up -d --force-recreate --pull never
docker exec -it workshop bash
```

Use the same Compose project and file as the existing deployment. Ensure its image tag matches `versions/workshop` (currently `0.1.0`).

- Build creates a local image; it does not replace the running container or push to GHCR.
- Recreate replaces the container using the local image; the mounted home and workspace survive.
- Use a fresh build layer (`--no-cache` on the equivalent Docker build below) to rerun the upstream agent installers. If an older manual install is on your PATH, check which binary the shell selects with `type -a claude opencode`.
- Never use `docker compose down -v` unless you intend to remove the named volumes.

## Build other images

```bash
./do/build dream
./do/build outpost
./do/build workshop
```

Each build tags the image as `ghcr.io/axjab/<image>:<version>` and `ghcr.io/axjab/<image>:latest` using `versions/<image>`.

The equivalent Workshop build without the helper:

```bash
docker build --target workshop \
  -t "ghcr.io/axjab/workshop:$(cat versions/workshop)" \
  -t ghcr.io/axjab/workshop:latest .
```

For a build without cached layers, add `--no-cache`; add `--pull` to refresh upstream base images. The helper also attaches OCI version/source labels. Bare `docker build .` and `./do/build` default to Outpost for historical compatibility.

## Daily usage

For the running Workshop container:

```bash
docker exec -it workshop bash
docker logs workshop
docker stop workshop
docker start workshop
```

To inspect its network access:

```bash
docker exec workshop curl -I --max-time 15 https://example.com
docker exec workshop curl -I --max-time 15 https://api.anthropic.com
```

An HTTP response, even 401/403/404, confirms basic HTTPS connectivity to the responding endpoint; it does not verify model access or authentication.

Workshop uses ordinary Compose networking. Internet access is required; hardening is deferred. If you applied the retired Workshop firewall on a Linux host, inspect `sudo nft list table inet workshop_guard` and any persistent firewall configuration. Reverting Git alone does not remove live firewall rules. See the [revert commit](https://github.com/axjab/hunters-dream/commit/87029e7e75aefff37a43f2d4403aeeb0c857daf1). Do not flush the host firewall.

## Verify and diagnose

Check both binaries offline while masking the image home, as the Compose mount does:

```bash
docker run --rm --network none --tmpfs /home/a:mode=1777 \
  "ghcr.io/axjab/workshop:$(cat versions/workshop)" bash -ec '
    claude --version
    opencode --version
  '
```

From the repository on the host:

```bash
./do/doctor workshop
```

Or inside Workshop:

```bash
workshop-doctor
```

See [doctor usage](docs/WORKSHOP-DOCTOR.md) for testing a known Tailnet endpoint. These scripts inspect exposure; they do not harden the container.

## Repository layout

```
Dockerfile          # Dream, Outpost and Workshop build targets
rootfs/dream/       # Shared files
rootfs/outpost/     # Outpost-only files
rootfs/workshop/    # Workshop-only files
versions/          # Image tags
compose.yaml        # Existing Outpost deployment
compose/workshop.yaml
do/                 # Build, push and diagnostic helpers
docs/               # Architecture and decisions
tests/              # Validation
```

Outpost and Workshop both inherit Dream directly. Building either variant does not require a separately published Dream image.

## Development and release

```bash
bash tests/test-outpost-entrypoint.sh
bash tests/test-kindling-status.sh
bash tests/smoke-images.sh
```

The smoke test builds all three images and runs disposable offline checks; it does not test internet access or provider authentication.

Publishing is separate and requires explicit approval after validation and release review: `./do/push <image>`.

See [architecture](docs/ARCHITECTURE.md), [home and shell behavior](docs/HOME-SHELL.md), [nomenclature](docs/NOMENCLATURE.md) and [journal](docs/JOURNAL.md).
