# contain command contract

contain is a command language for container and VM backends.

Backends are adapters. They do not define the language. Every OS-specific
implementation should satisfy the same command contract where the backend can
support the required capability.

## Command flow

```text
user command
  -> CLI entrypoint
  -> command parser
  -> command contract
  -> backend capability check
  -> backend adapter
  -> backend tool
  -> normalized output
  -> normalized exit code
  -> events and timing records
```

## Common rules

Numbered shared rules live in `common-rules.md`.

Short form:

```text
0 means zen: command completed successfully.
1 means not zen: usage, target, backend, or runtime failure.
Backend tools may be noisy. contain output must be stable.
Events and timing should be written when runtime initialization allows it.
```

## Command forms

contain supports two command surfaces.

See `command-string-structure.md` for the normative slot order, slot-1 parser
decision, and accepted/cut command shapes.

User/object form:

```text
contain <target>
contain <target> <action>
contain <target> engine <engine>
```

Developer/debug form:

```text
contain <command> [args]
contain engine <engine> <command> [args]
```

The Windows and Linux runtimes implement the developer/debug form and the first
object-form translations for target actions. Category-qualified engine and
snapshot forms remain planned contract work.

## Command stubs

### contain help

```text
requires backend: no
requires target: no
success:
  print usage and command list
  exit 0
failure:
  only runtime/bootstrap failure should fail
```

### contain version

```text
requires backend: no
requires target: no
success:
  print contain version
  exit 0
```

### contain plugins

```text
requires backend: no
requires target: no
success:
  print registered commands/plugins
  exit 0
```

### contain examples [set|all|inventory|request] [--verbose]

```text
requires backend: no
requires target: no
success:
  print the ordered-set index by default
  print Sets 01 through N for numeric selectors 1 through 13
  print the containment ladder for selector levels
  print the final dual topology for selector devbox
  print the exhaustive command appendix for selector inventory
  print the input-order and model-handoff protocol for selector request
  print the complete catalog for all --verbose
  preserve RUNNABLE, PARTIAL, and ARCHITECTURE labels
  exit 0
failure:
  unknown selector, extra argument, or missing committed catalog exits 1
```

The committed source is `docs/examples/ordered-sets.md`.

### contain init [--mode shell|path] [--yes] [--dry-run]

```text
requires backend: no
requires target: no
success:
  verify contain core/runtime files
  show the selected persistent setup plan
  require consent before profile or PATH mutation
  apply shell lazy-loader or PATH setup idempotently
  run contain version and contain check
  exit 0
failure:
  invalid mode exits 1
  missing required runtime file exits 1
  profile or PATH write failure exits 1
dry-run:
  show the complete plan
  do not mutate profile, PATH, or launcher
```

### contain discover <breadth|engine|show>

```text
requires backend: detection for breadth; selected engine for depth
requires target: no
success:
  breadth inspects only local provider indicators after consent
  engine <engine> enumerates read-only targets after separate consent
  show reads persisted observations without probing
  exit 0
failure:
  invalid or unsupported depth adapter exits 1
  failed approved probe exits 1 and records stable error evidence
authorization:
  setup consent does not grant breadth discovery
  breadth consent does not grant engine depth discovery
```

See `discovery.md` for the observation schema and complete boundary.

### contain target <action>

```text
requires backend: no for empty creation; discovery evidence for adoption
requires target: according to action
success:
  create writes an immutable UUID trunk and mutable state
  adopt copies discovery evidence into the trunk
  list shows logical targets
  status shows logical lifecycle and attachment history
  check verifies trunk and history-node hashes
  quarantine, release, detach, and retire update mutable state only
  exit 0
failure:
  invalid or reserved name exits 1
  case-insensitive collision exits 1
  missing discovery evidence exits 1
  trunk or history-node integrity failure exits 1
  lock or atomic publication failure exits 1
```

See `target-registry.md` and the JSON schemas for the complete model.

### contain check

```text
requires backend: detection only
requires target: no
success:
  print core readiness
  print backend detection status
  exit 0 when optional backends are missing
failure:
  required runtime failure exits 1
optional backend probe failures are reported, not thrown
```

### contain setup wsl <os> --name <instance> [options]

```text
requires backend: wsl.exe
requires target: no
success:
  show the provider, exact install command, registered name, and destructive undo command
  require consent before invoking wsl.exe --install
  install from the WSL catalog, a packaged WSL image, or a rootfs tar
  keep OS source identity separate from the registered instance name
  hash local images and persist a provenance receipt after verification
  install without launching and verify that the instance is registered
  print separate discovery and adoption commands; setup consent does not imply discovery consent
  exit 0
failure:
  invalid arguments, missing WSL, name collision, install failure, or failed verification exits 1
dry-run:
  show the complete plan
  do not install or register a distribution
```

Supported options:

```text
--name <name>
--location <path>
--from-file <packaged-wsl-image>
--rootfs <tar-archive>
--version <1|2>
--web-download
--yes | -y
--dry-run
```

### contain list [category]

```text
default category: target
requires target: no
success:
  print the requested category list
  exit 0
failure:
  unknown category exits 1
  target category with active backend unavailable exits 1
  target category with active backend lacking list capability exits 1
```

Supported category names:

```text
contain list                 same as contain list target
contain list target          backend workloads
contain list engine          available backend adapters
contain list engine verbose
contain list engine --verbose
                            backend adapter capability matrix, including missing/planned adapters
contain list snap            recorded snapshot artifacts
contain list plugin          loaded contain command plugins
contain list targetSession   runtime session records
contain list list            available list categories
```

`contain list engine` is breadth-first discovery. It should show engines that
exist on the host. `contain list engine verbose` is the portable developer/audit
view and may show adapters that are missing, detection-only, or planned.
`contain list engine --verbose` is also accepted where the shell passes it
through cleanly.

Depth-first target discovery happens after engine selection or user consent.

### contain status <target>

```text
requires backend capability: inspect one target
requires target: yes
success:
  print target identity, backend, mechanism, and state
  exit 0
failure:
  missing target argument exits 1
  target not found exits 1
  backend unavailable exits 1
```

### contain start <target>

```text
requires backend capability: start target
requires target: yes
success:
  start target durably or report already-running as stable success when backend supports it
  exit 0
failure:
  missing target argument exits 1
  target not found exits 1
  backend unavailable exits 1
  unsafe mutation without explicit test opt-in exits 1 in tests
```

### contain stop <target>

```text
requires backend capability: stop target
requires target: yes
success:
  stop target or report already-stopped as stable success when backend supports it
  exit 0
failure:
  missing target argument exits 1
  target not found exits 1
  backend unavailable exits 1
```

### contain enter <target>

Optional non-interactive form:

```text
contain enter <target> <command> [args...]
```

```text
requires backend capability: interactive shell
requires target: yes
success:
  enter target shell/session
  return backend session exit code where meaningful
  non-interactive form runs command in target and returns command exit code
failure:
  missing target argument exits 1
  target not found exits 1
  backend unavailable exits 1
test note:
  full behavior may require manual or pseudo-interactive tests
```

### contain snap <target> [name]

```text
requires backend capability: snapshot or export artifact
requires target: yes
success:
  create snapshot/export with stable name
  print artifact identity/path where applicable
  exit 0
failure:
  missing target argument exits 1
  target not found exits 1
  artifact already exists exits 1 unless overwrite is explicitly supported
  backend unavailable exits 1
```

### contain events [group] [limit]

```text
requires backend: no
success:
  print selected event stream
  exit 0
failure:
  invalid group exits 1
```

### contain timing [group] [limit]

```text
requires backend: no
success:
  print selected timing stream
  exit 0
failure:
  invalid group exits 1
```
