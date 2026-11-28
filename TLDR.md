# Hunter's Dream — TL;DR

Dream is the shared Debian environment with the universal `core` metapackage, custom APT repository, Node.js/npm and common tools. Outpost adds the existing personal administration stack and optional kindling checks; independent network enrollment remains WIP. Workshop adds Go, Python, build tools, Claude Code, OpenCode and shared skills. All three build from one Dockerfile with named targets. Use separate deployments and persistent homes; never bake credentials into images. See [README](README.md) and [architecture](docs/ARCHITECTURE.md).
