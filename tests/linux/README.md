# Linux smoke test plan

Setup and init behavior:

```bash
bash tests/linux/init.sh
```

Linux smoke tests should use the same tiers as Windows smoke tests.

This directory is a scaffold until the current Linux command plugins and engine
files are audited against `docs/contracts/commands.md`.

## Planned files

```text
smoke.sh                 Tier 0 and Tier 1 checks.
smoke-backend.sh         Tier 2 through Tier 4 gated backend checks.
smoke-interactive.sh     Tier 5 manual or pseudo-interactive checks.
```

## Contract

Linux tests should verify the same command behavior as Windows:

```text
help
version
plugins
check
list
status <target>
start <target>
stop <target>
enter <target>
snap <target> [name]
events [group] [limit]
timing [group] [limit]
```

Object-first grammar should also be verified:

```text
<target>
<target> status
<target> start
<target> stop
<target> enter
<target> snap [name]
<target> engine <engine>
```

Real-backend tests should skip unless the required backend and target are
configured explicitly.
