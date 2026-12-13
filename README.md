# Outpost and Forge

Two Debian 13 amd64 environments, built from one shared runtime:

| Image | Purpose | Packages |
| --- | --- | --- |
| `ghcr.io/axjab/outpost` | Remote administration | `core`, a small editor, Claude Code and OpenCode |
| `ghcr.io/axjab/forge` | Local development | Everything above, `core-dev`, Node.js, npm and Codex |

There is no published common/base image. `VERSION` controls both release tags.
SSH starts automatically. Sessions use **agent**, **/home/agent**, and **Bash**.
The daemon starts as root. Regular SSH sessions and entrypoint commands run as agent.
SSH uses public keys, and only the optional admin login has sudo. Use
`docker compose exec --user root forge env HOME=/root bash` for maintenance from the host;
changes outside persistent mounts disappear on recreation. Add lasting system
packages to the image or its APT metapackages.

## Everyday commands

Make is the interface to this repository: every everyday task is a Make command.
Commands act on both images unless you name one after the command. The `do/` and
`tests/` scripts are what Make runs; use the Make commands.

| Command | What it does |
| --- | --- |
| `make` or `make help` | List the Make commands |
| `make build [forge\|outpost]` | Build the versioned images |
| `make forge` or `make outpost` | Short for `make build forge` or `make build outpost` |
| `make test [forge\|outpost]` | Run all tests; image tests need Docker |
| `make push [forge\|outpost]` | Publish locally built images (an explicit release step) |
| `make up [forge\|outpost]` | Start the demo, building any missing image |
| `make enter [forge\|outpost]` | Open a shell in a demo instance (default `forge`) |
| `make run [forge\|outpost]` | Open a disposable shell, without keys or SSH (default `forge`) |
| `make down` | Stop and remove the demo containers; volumes are kept |

Prerequisites: Linux amd64, GNU Make, Docker Engine with Compose v2, outbound access to
package registries, and an SSH key pair. The APT bootstrap supports Debian Trixie
amd64 only.

## Demo

```sh
# On the PR branch; master is owned by the repository owner.
git switch simplify/admin-dev
make build
make up
ssh -p 2201 agent@127.0.0.1   # outpost
ssh -p 2202 agent@127.0.0.1   # forge
make down                     # stop; `docker compose down -v` also discards the demo's data
```

The demo (`compose.yaml`) uses ordinary Docker, named volumes and loopback ports.
SSH accepts `~/.ssh/id_ed25519.pub`. To use another public-key file, set
`SSH_AUTHORIZED_KEYS` to its absolute path in `.env`. Never supply a private key.
The Compose secret is a mounted file, not an encrypted secret store.

HTTP is published as outpost `38080 -> 8080` and forge `48080 -> 8080`. Your
application must listen on `0.0.0.0:8080` inside the guest. No HTTP server is
started by the image.

`make up` does not rebuild an existing image. Run `make build` after a change,
then `make up`. `make up RUNTIME=kata` runs the demo as microVMs.
`make build ENGINE=podman` uses Podman to build; `make up` uses Docker.

## Daily-use VMs

`compose/vms.yaml` runs two `forge` guests, `workshop` and `vlab`, under the
`kata` runtime, with homes bound from `/home/workshop` and `/home/vlab`.

```sh
make forge
sudo mkdir -p /home/workshop /home/vlab
cp ~/.ssh/id_ed25519.pub compose/authorized_keys
IMAGE_VERSION="$(cat VERSION)" docker compose -f compose/vms.yaml up -d
ssh agent@"$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' workshop)"
```

Set `IMAGE_VERSION` on subsequent Compose commands to keep using the selected
release; without it the VM configuration defaults to `0.3.0`.

SSH uses the guest's bridge IP, which works from the Docker host and can change
after recreation. A populated home must be owned by the agent's UID and GID
(default `1000:1000`). For other numbers, build with
`make forge AGENT_UID=<uid> AGENT_GID=<gid>`.

## Optional admin login

To do maintenance over SSH, add `SSH_ADMIN_AUTHORIZED_KEYS=/absolute/path/to/admin.pub`
to `.env` (demo only) and run `make up RECREATE=1`. Use a separate SSH key whose
private part stays with you. Keep `SSH_AUTHORIZED_KEYS` for the regular
`agent` login.

```sh
ssh -i ~/.ssh/id_ed25519_guest_admin -p 2202 admin@127.0.0.1
sudo -i
```

`admin` has full sudo inside the guest without a password prompt. Its home is
`/home/admin` in the container and is separate from the persistent agent home.
The login is disabled when the admin key file is unset or empty. To disable it
again, remove the setting and recreate the instance with `make up RECREATE=1`.
For `docker run`, mount the public key at `/run/secrets/admin_authorized_keys`.
The remote Outpost Compose file uses the same setting. Apply key changes by
recreating its services with `up -d --build --force-recreate`.

## Networking and resources

Both Compose files give each instance a separate bridge and bind
`compose/kata-resolv.conf` onto `/etc/resolv.conf`. This applies the
previously tested workaround for an unreachable Docker `127.0.0.11` DNS stub in
Kata. Resolvers must be reachable from your host/VPN; replace them with your LAN
resolvers for private domains. DNS configuration cannot fix host firewall,
routing or VPN policy failures. Direct DNS also bypasses Docker service-name
resolution. This choice belongs in the Kata deployment, not in the image.

`cpus` is a workload CPU quota, not a guaranteed guest vCPU count.
`mem_limit` limits container memory: 4 GiB for each Forge instance and 2 GiB
for Outpost. Allow extra host memory for Kata.
Adjust each service independently. Apply changes with the same `up` command.

## Persistent state and bind mounts

Each demo service has its own named volumes for `/home/agent`, `/workspace`, and
`/var/lib/ssh`. The daily-use VMs bind their homes from the host and keep only
`/var/lib/ssh` in a named volume, so keep work under the home. The home retains AI login/session data and user-installed tools;
the SSH volume retains the server fingerprint. Do not share SSH state volumes
between instances. AI binaries live in `/usr/local/bin`, so a home mount cannot
hide them. The build records their versions and hashes in
`/usr/share/environments/agents.txt`. Rebuild to update the baked binaries.
The upstream installers currently select Claude's stable channel and OpenCode's
current release. Forge installs Codex from a version pinned in `Dockerfile`.
These are recorded builds, not bit-for-bit reproducible builds.

npm user installs use `~/.local`; `npm install -g <package>` needs no sudo.
Forge includes Helix (`hx`); outpost includes `vi`. `en_CA.UTF-8` and `en_US.UTF-8`
are generated. Interactive terminals display the current IP, even if a custom
Fastfetch configuration hides it. Noninteractive SSH stays quiet.

To collaborate on host directories, replace a named-volume entry with a bind:

```yaml
- type: bind
  source: /home/forge
  target: /home/agent
  bind:
    create_host_path: false
```

Create the directory first and align numeric UID/GID using the build arguments
above. The host and guest usernames can differ. The entrypoint initializes an
empty home only; it does not overwrite a populated home or recursively change
its ownership. Existing shell files remain yours; remove obsolete `/home/a`
references and duplicate custom welcome hooks when migrating. An unwritable
home causes a clear startup error. A populated workspace must also have the
permissions you intend.

## Optional remote Outpost with Tailscale

This is a **separate ordinary Docker deployment**, not an overlay for Kata:

```sh
docker compose --env-file .env -p remote-outpost -f compose/remote.yaml up -d --build
docker compose --env-file .env -p remote-outpost -f compose/remote.yaml logs tailscale
# Complete the first-login URL, or initiate enrollment:
docker compose --env-file .env -p remote-outpost -f compose/remote.yaml exec tailscale tailscale up --accept-dns=false
```

The official Tailscale sidecar owns the network namespace, TUN device and
`NET_ADMIN`; outpost shares that namespace. No host ports are published. Connect
using `ssh agent@<tailscale-ip>` (ordinary OpenSSH public-key authentication).
Tailnet policy must allow SSH. Enrollment state persists in its own volume.
The sidecar uses the `stable` tag; pin an approved digest for controlled rollouts.
This optional deployment needs a real Tailnet test before relying on it.
Recreate both services together when replacing the sidecar/network namespace.

## Validate before replacing an existing environment

```sh
make test            # shell checks, home tests, then build and smoke-test both images
# On a host with Kata installed:
TEST_RUNTIME=kata ./tests/smoke-images.sh
```

`make test forge` smoke-tests only Forge. Without Docker, `make test` runs the
shell checks and home tests and says that it skipped the image tests.

The smoke suite creates disposable key pairs, containers and volumes. It tests
real public-key SSH, quiet remote commands, IP display, locale, DNS/HTTPS,
mounted-home AI tools, distinct host identities, recreation persistence and
shutdown. It cleans up its own test resources. It does not enroll a Tailnet or
publish images. CI runs it on ordinary Docker; Kata must be tested on your host.
See [validation status](docs/VALIDATION.md).

## Migrate, update and roll back

1. Inspect the old container's mounts (`docker inspect <name>`) and actual user
   home (`getent passwd a`). Back up both `/home/a` and `/home/agent` if used, plus
   workspace data, while writers are stopped. Keep the old image tag/digest.
2. Test this candidate with **separate copies** of the data and an appropriate
   UID/GID. Do not mount the human's entire home. Preserve existing user data and
   credentials; check startup files for references to the old username.
3. If preserving an existing SSH identity, copy its host key files to the new
   instance's SSH state volume with root ownership and private-key mode `0600`.
   Otherwise verify the new fingerprint before replacing your known-host entry.
4. Test SSH, the AI tools, persistent files and networking; recreate the
   candidate and test again. Switch one environment at a time.
5. Roll back by stopping the candidate and starting the retained old image with
   its untouched original mounts. Never run `docker compose down -v` against
   state you need to keep.

After approval, only the owner merges master. Log in to `ghcr.io` with write
access before publishing. `make push forge` publishes only Forge;
`make push` publishes both versioned local images. Push never builds, and it
publishes nothing unless every selected image exists locally. Builds, tests and
CI do not publish.
