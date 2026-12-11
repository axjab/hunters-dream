# Outpost and Forge

Two Debian 13 amd64 environments, built from one shared runtime:

| Image | Purpose | Packages |
| --- | --- | --- |
| `ghcr.io/axjab/outpost` | Remote administration | `core`, a small editor, Claude Code and OpenCode |
| `ghcr.io/axjab/forge` | Local development | Everything above, `core-dev`, Node.js and npm |

There is no published common/base image. `VERSION` controls both release tags.
SSH starts automatically. Sessions use **agent**, **/home/agent**, and **Bash**.
The daemon starts as root. Regular SSH sessions and entrypoint commands run as agent.
SSH uses public keys, and only the optional admin login has sudo. Use
`docker compose exec --user root forge env HOME=/root bash` for maintenance from the host;
changes outside persistent mounts disappear on recreation. Add lasting system
packages to the image or its APT metapackages.

## Build and start locally

Prerequisites: Linux amd64, Docker Engine with Compose v2, a configured `kata`
runtime, outbound access to package registries, and an existing SSH key pair.
The repository's APT bootstrap currently supports Debian Trixie amd64 only.

```sh
# On the PR branch; master is owned by the repository owner.
git switch simplify/admin-dev
printf 'SSH_AUTHORIZED_KEYS=%s\n' "$HOME/.ssh/id_ed25519.pub" > .env
# Optional: make agent's numeric ownership match your host account.
printf 'AGENT_UID=%s\nAGENT_GID=%s\n' "$(id -u)" "$(id -g)" >> .env
./do/up
```

Change the public-key path if necessary. `authorized_keys` may contain multiple
public keys. Never supply a private key. The Compose secret is a mounted file,
not an encrypted secret store. A missing/empty key file prevents SSH startup.
For manual `docker run`, mount it read-only at `/run/secrets/authorized_keys`.
An existing `~/.ssh/authorized_keys` is also supported (normal SSH permissions apply).

```sh
docker compose ps
ssh agent@"$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$(docker compose ps -q forge)")"
# Or enter without SSH:
./do/enter forge
```

Direct bridge-IP access is for the local Linux Docker host; IPs can change after
recreation. No host SSH port is needed there. For a remote Docker host, use a
trusted tunnel, an explicit loopback SSH publication, or the optional Tailnet
setup below. HTTP is published on loopback: outpost `18080 -> 8080`, forge
`28080 -> 8080`. Your application must listen on `0.0.0.0:8080` inside the guest.
No HTTP server is started by the image.

`./do/build [outpost|forge|all]` builds versioned images without starting services.
`ENGINE=podman ./do/build` uses Podman for builds; the default Compose file is
specifically Docker/Kata. Podman/krun deployment needs its own runtime validation.
`./do/run forge` starts a disposable Bash session without keys or SSH.

## Optional admin login

To do maintenance over SSH, add `SSH_ADMIN_AUTHORIZED_KEYS=/absolute/path/to/admin.pub`
to your Compose `.env` and run `./do/up --force-recreate`. Use a separate SSH key whose
private part stays with you. Keep `SSH_AUTHORIZED_KEYS` for the regular
`agent` login.

```sh
ssh -i ~/.ssh/id_ed25519_guest_admin admin@<guest-ip>
sudo -i
```

`admin` has full sudo inside the guest without a password prompt. Its home is
`/home/admin` in the container and is separate from the persistent agent home.
The login is disabled when the admin key file is unset or empty. To disable it
again, remove the setting and recreate the instance with `./do/up --force-recreate`.
For `docker run`, mount the public key at `/run/secrets/admin_authorized_keys`.
The remote Outpost Compose file uses the same setting. Apply key changes by
recreating its services with `up -d --build --force-recreate`.

## Networking and resources

The local Compose file gives each instance a separate bridge and binds
`compose/kata-resolv.conf` read-only onto `/etc/resolv.conf`. This applies the
previously tested workaround for an unreachable Docker `127.0.0.11` DNS stub in
Kata. Resolvers must be reachable from your host/VPN; replace them with your LAN
resolvers for private domains. DNS configuration cannot fix host firewall,
routing or VPN policy failures. Direct DNS also bypasses Docker service-name
resolution. This choice belongs in the Kata deployment, not in the image.

`cpus: 3` is a workload CPU quota, not a guaranteed guest vCPU count.
`mem_limit: 2g` limits container memory; allow extra host memory for Kata.
Adjust each service independently. Apply changes with `./do/up`.

## Persistent state and bind mounts

Each service has its own named volumes for `/home/agent`, `/workspace`, and
`/var/lib/ssh`. The home retains AI login/session data and user-installed tools;
the SSH volume retains the server fingerprint. Do not share SSH state volumes
between instances. AI binaries live in `/usr/local/bin`, so a home mount cannot
hide them. The build records their versions and hashes in
`/usr/share/environments/agents.txt`. Rebuild to update the baked binaries.
The upstream installers currently select Claude's stable channel and OpenCode's
current release; these are recorded builds, not bit-for-bit reproducible builds.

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
./tests/check.sh
./tests/test-runtime.sh
./do/build
./tests/smoke-images.sh
# On a host with Kata installed:
TEST_RUNTIME=kata ./tests/smoke-images.sh
```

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
4. Test SSH, both AI tools, persistent files and networking; recreate the
   candidate and test again. Switch one environment at a time.
5. Roll back by stopping the candidate and starting the retained old image with
   its untouched original mounts. Never run `docker compose down -v` against
   state you need to keep.

After approval, only the owner merges master. `./do/push` explicitly publishes
both versioned local images; builds and CI do not publish. Repository renaming
is intentionally separate from this image simplification.
