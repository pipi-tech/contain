# smoke tiers

Smoke tests are split by backend risk and machine requirements.

## Tier 0: CLI grammar

No backend required.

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

```text
backend probe reports available/unavailable
optional backend failures do not crash check
selected backend line is stable
forced invalid backend fails cleanly
```

## Tier 2: Read-only real backend

Requires a configured backend and target.

```text
list
status <target>
```

## Tier 3: Lifecycle real backend

Requires explicit mutation opt-in.

```text
start <target>
stop <target>
```

## Tier 4: Artifact real backend

Creates files, snapshots, or exports.

```text
snap <target> [name]
snap overwrite refusal
artifact path verification
```

## Tier 5: Interactive backend

Manual or pseudo-interactive.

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
