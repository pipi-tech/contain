# Linux smoke test plan

Setup and init behavior:

```bash
bash tests/linux/init.sh
```

Linux smoke tests should use the same tiers as Windows smoke tests.

This directory contains lazy-loader and init coverage. Full tiered command and
real-backend smoke remain scaffolded until the Linux adapters are audited
against `docs/contracts/commands.md`.

## Current files

```text
init.sh                  Shell/PATH init plan, mutation, and idempotence checks.
discovery.sh             Breadth/depth consent boundary and registry checks.
targets.sh               Immutable JSON trunk, history state, and quarantine checks.
lazy-loader.sh           Loader and category-list checks.
```

## Planned files

```text
smoke.sh                 Tier 0 and Tier 1 checks.
smoke-backend.sh         Tier 2 through Tier 4 gated backend checks.
smoke-interactive.sh     Tier 5 manual or pseudo-interactive checks.
```

Cross-runtime target parity is driven from Windows against WSL:

```powershell
pwsh -File tests/windows/target-parity.ps1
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
