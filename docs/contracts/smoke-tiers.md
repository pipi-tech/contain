# smoke tiers

Smoke tests are split by backend risk and machine requirements.

Tiers run in sequence. Tests inside a tier may run in parallel only when they do
not share mutable state.

```text
Tier 0 mutex -> run Tier 0 checks in parallel where safe -> barrier
Tier 1 mutex -> run Tier 1 checks in parallel where safe -> barrier
Tier 2 mutex -> run read-only backend checks -> barrier
Tier 3 mutex -> run lifecycle checks only with mutation opt-in -> barrier
Tier 4 mutex -> run artifact checks only with artifact opt-in -> barrier
Tier 5 mutex -> run interactive/pseudo-interactive checks -> barrier
```

This gives sequential tier progression with parallel work inside each tier.

## Tier 0: CLI grammar

No backend required.
Can run in parallel when each command writes independent or append-only runtime
records.

```text
help
version
plugins
check core section
events
timing
unknown command
missing required args
```

## Tier 1: Backend detection

No real workload mutation.
Can run in parallel by backend when probes are read-only.

```text
backend probe reports available/unavailable
optional backend failures do not crash check
selected backend line is stable
forced invalid backend fails cleanly
```

## Tier 2: Read-only real backend

Requires a configured backend and target.
Can run in parallel across targets only when backend list/status commands are
read-only.

```text
list
status <target>
```

## Tier 3: Lifecycle real backend

Requires explicit mutation opt-in.
Run with a per-target mutex.

```text
start <target>
stop <target>
```

## Tier 4: Artifact real backend

Creates files, snapshots, or exports.
Run with a per-target and per-artifact mutex.

```text
snap <target> [name]
snap overwrite refusal
artifact path verification
```

## Tier 5: Interactive backend

Manual or pseudo-interactive.
Run one interactive session per target unless a backend provides a safe
non-interactive probe.

```text
enter <target>
```

## Suggested environment knobs

```text
CONTAIN_TEST_BACKEND=wsl
CONTAIN_TEST_TARGET=Ubuntu
CONTAIN_TEST_ALLOW_MUTATION=1
CONTAIN_TEST_SNAP_NAME=smoke-test-snap
```

Default behavior:

```text
Tier 0 runs always.
Tier 1 runs always but treats optional backends as optional.
Tier 2 skips unless a real target is configured or discoverable.
Tier 3 skips unless mutation is explicitly allowed.
Tier 4 skips unless artifact creation is explicitly allowed.
Tier 5 is manual until a safe automation strategy exists.
```

Windows default smoke keeps real-backend checks skipped unless `-RunRealBackend`
is passed. Real WSL checks live in `tests/windows/smoke-wsl.ps1`.

On Windows WSL, Tier 5 can also be tested non-interactively:

```text
contain enter <target> uname -s
```
