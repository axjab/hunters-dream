# Workshop doctor

Diagnostic baseline only. No hardening is implemented by these scripts. Default Compose networking may reach the host's LAN or Tailnet.

## Usage

From the repository on the outer host:

```bash
./do/doctor workshop
./do/doctor workshop 100.100.100.10 22
```

Replace the example IP and port with a known listening service on your own Tailnet. The script inspects Docker's effective runtime configuration, then runs the inner doctor. It tries one TCP connection from the outer host and one from Workshop, each with a five-second timeout. No subnet scanning, authentication, application payload, firewall edits, or privilege escalation. The outer host needs Docker access, jq and timeout. The inner doctor uses Python 3 to validate the supplied literal IPv4/IPv6 Tailnet address and TCP port. Run directly inside Workshop:

```bash
workshop-doctor
workshop-doctor 100.100.100.10 22
```

The inner doctor reports identity, kernel, namespace mapping, capabilities, seccomp, LSM, noninteractive sudo listing, mounts, sensitive device/socket presence, credential indicators (no contents or values), DNS/routes and cgroup limits. Host inspection reports mount sources, runtime privileges, namespace/network mode, device grants, ports, environment variable names, and resource constraints. Report output can reveal private infrastructure paths/IPs; review before sharing. Sudo listing can generate normal audit logs; connection probes can appear in service logs.

## Interpretation

- Inner TCP succeeds: the chosen Tailnet endpoint is reachable; no isolation claim is possible for it.
- Outer TCP succeeds but inner fails: this particular connection failed from Workshop, not proof that all Tailnet traffic is blocked.
- Both fail: inconclusive; use a known listening endpoint.
- No target: network reachability untested.

Exit 0 means the report completed, not that Workshop is secure. Exit 2 means invalid usage or an explicitly detected dependency/validation error; other execution failures can return nonzero. Inspect all findings, including unknowns. These scripts do not enumerate every vulnerability, test kernel exploits, audit every package, read credentials, or guarantee host isolation. They provide a baseline for later hardening.

## Agent installation

Claude Code and OpenCode are absent from the image build recipe, including automated npm install, configuration and skill deployment. Existing persistent homes may still contain manually installed agents. Rebuild and use a fresh container/home for a clean test. Auto-installation is deferred.
