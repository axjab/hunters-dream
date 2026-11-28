# Home and Bash startup

All three targets inherit user `a`, `/usr/local/bin/dream-entrypoint` and the root-owned skeleton at `/etc/dream/skel`. The entrypoint copies defaults only into a completely empty, writable home. Existing homes remain untouched. Outpost retains compatibility aliases for its old entrypoint and skeleton.

`/etc/bash.bashrc` loads `/etc/bash.d/*.sh` for interactive Bash. The login profile sources user-owned `~/.bashrc`. Fastfetch and the current target version appear once per interactive entry. Outpost's kindling checks run explicitly via `outpost-kindling-status` or when opting in with `OUTPOST_CHECK_KINDLING=1`.

Version files live under `/usr/share/<image>/version`; derived images also retain the Dream version. Source versions are `versions/<image>`; root VERSION is a compatibility link to the Outpost version.

Mount independent homes per instance. Application credentials, sessions and preferences belong in the named home volume; actual project files belong in a dedicated host workspace. Changes to the container root are disposable. Workshop's skills are image-managed under /usr/local/share/workshop/skills and exposed to both agents via their system skill directories, independently of home initialization.

Run `bash tests/test-outpost-entrypoint.sh` and `bash tests/smoke-images.sh`. Verify real login/non-login behavior and recreation with a disposable test volume before deployment.
