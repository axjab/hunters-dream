# Workshop network setup (Linux Docker Engine)

Goal: public IPv4 internet access, no direct outer-host services, LAN or Tailnet. A bridge by itself is not a firewall. Compose cannot enforce destination CIDR restrictions. This recipe assumes a rootful Docker Engine on Linux and a normal Tailscale TUN interface (tailscale0). It does not configure Docker Desktop/Windows, rootless networking, or a userspace VPN proxy.

## Before deployment

Stop any existing Workshop container before changing networking. Keep volumes; do not use down -v. Inspect the host routes and add any other protected network ranges or VPN interfaces to compose/workshop.nft before applying. The default ranges include RFC1918, CGNAT (Tailnet), link-local, loopback and other special-use networks. All forwarded IPv6 is blocked. The rules also reject direct access to any host-local service and new forwarded connections into Workshop.

From the repository root, on the **outer host**:

```bash
ip route show table all
ip -6 route show table all
sudo nft -c -f compose/workshop.nft
sudo nft -f compose/workshop.nft
sudo nft list table inet workshop_guard
docker network create --driver bridge --ipv6=false \
  --opt com.docker.network.bridge.name=br-workshop \
  workshop-egress
docker network inspect workshop-egress
```

The nft file creates/replaces only its own table. Do not flush the host's whole ruleset or modify Docker/Tailscale-managed tables. If the network already exists, inspect it: verify IPv6 is disabled, bridge name is br-workshop and no unrelated containers are attached. Do not recreate a network used by unrelated deployments.

Persist the nft file using the host's existing firewall management (e.g. include it from the persistent nftables configuration), ensure the rules are loaded before Workshop starts after reboot, and verify that firewall reloads preserve Docker/Tailscale rules. The external network persists separately; Compose refuses to create it automatically. This is a setup gate, not an automatic firewall-presence check. If rules are missing, do not start Workshop. For a completely offline experiment, remove the service networks and top-level networks stanza and set network_mode: none.

## Start and validate

```bash
./do/build workshop
mkdir -p compose/workspace
docker compose -f compose/workshop.yaml up -d --force-recreate
docker compose -f compose/workshop.yaml exec workshop bash
```

Ensure workspace ownership matches user a. The existing named volume is preserved; a fresh volume is required to test a pristine home. Manual user-level agent installations in the home persist independently of the image.

Inside Workshop, test an ordinary public HTTPS endpoint (curl -I --max-time 10 https://example.com). Test a known reachable Tailnet service, LAN service and host bridge gateway using their actual IPs and known listening ports; connections should fail. Confirm the same service is reachable from the outer host as a positive control. On the host, inspect counters with sudo nft list table inet workshop_guard; blocked connection attempts must increment the relevant rules. Recheck after a host reboot/firewall reload. Do not mistake an already unavailable service for proof of isolation.

## Limits

Public internet destinations remain reachable, including public reverse proxies, relay services and publicly exposed endpoints of your own infrastructure. Add explicit protected public prefixes or use an independently enforced egress allowlist/proxy if required. The firewall cannot protect secrets deliberately mounted into Workshop. Dedicated bridge only: do not attach another container, use host networking, expose ports, mount sockets or grant capabilities. No-new-privileges disables privilege gains via setuid/sudo; some nested sandbox features may require a separate review. Do not disable the security options just to get an agent working. Public DNS is explicitly selected to avoid intentionally inheriting MagicDNS; this is not a DNS/domain security policy.

References: https://docs.docker.com/engine/network/firewall-nftables/ ; https://docs.docker.com/engine/network/drivers/bridge/ ; https://tailscale.com/docs/reference/reserved-ip-addresses .
