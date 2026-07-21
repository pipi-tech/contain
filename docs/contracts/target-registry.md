# target registry contract

## Commands

Developer form:

```text
contain target create <name> [options]
contain target adopt <name> --engine <engine> --source <native-id> [options]
contain target list
contain target status <name>
contain target check <name>
contain target quarantine <name> [reason]
contain target release <name>
contain target retire <name>
contain init target <name> [options]
```

Object form:

```text
contain <name> init [options]
contain <name> status
contain <name> check
contain <name> quarantine [reason]
contain <name> release
contain <name> retire
```

`contain init` without `target` remains host setup.

## Creation options

```text
--engine <engine>
--source <native-id>
--source-kind <empty|template|discovered|history|import|peer>
--origin <local|peer|remote|imported|unknown>
--trust <trusted|review-required|untrusted|unknown>
--level <non-negative integer>
--attachment <new|old>
--history-root <id>
--parent-node <id>
--quarantine [reason]
--yes
--dry-run
```

An empty target may omit engine and source. A discovered or history target must
identify its engine and native source. An old attachment must identify a history
root or parent node.

## Naming

Target names:

```text
1 to 63 ASCII characters
first character is a letter or number
remaining characters are letters, numbers, dot, dash, or underscore
case-preserving and case-insensitive for uniqueness
```

These command names are reserved:

```text
help version plugins check list status start stop enter snap events timing setup examples
init discover target engine quarantine release retire
```

The UUID is the identity. Names and future aliases are lookup keys.

## Source evidence

Adoption copies the selected discovery row into the immutable trunk and records
the SHA-256 digest of the copied record. It does not retain only a pointer to the
mutable discovery registry.

An engine adapter may populate only its namespaced JSON object:

```text
trunk.source.engine_attributes.<engine>
```

## Attachment history

```text
new  begins a new history root or sub-branch
old  resumes an existing history root or node
```

Every attached target receives an engine branch ID and an immutable attachment
node. A new attachment creates a new history root. An old attachment records the
existing history root and parent node while creating a local continuation node.

The stored attachment mode remains available while lifecycle changes to
quarantined, detached, or retired.

## Quarantine

Quarantine is reversible target state. It records reason, time, and previous
lifecycle. Adapter routing must enforce quarantine before any backend mutation
or entry. Read-only live status remains available for an attached quarantined
target so operators can inspect it before release.

## Adapter routing

The explicit registry command remains metadata-only:

```text
contain target status <name>
```

The normal command surfaces resolve an attached logical identity to its current
engine branch and immutable attachment node:

```text
contain status <name>
contain <name> status
contain start <name>
contain stop <name>
contain enter <name> [command...]
```

The mutable state route must match the engine and native ID in immutable
attachment history. Integrity failure, quarantine, detachment, retirement, a
missing history node, or an unsupported adapter exits 1 before a backend tool is
invoked. Windows WSL is the first completed logical-target adapter. Logical
snapshot routing remains reserved for the C6 Snap hook.

## Immutability and writes

```text
write into a temporary UUID directory
write the exact init.json bytes once
hash those bytes into init.sha256
write mutable current.json separately
atomically rename the temporary directory into by-id/<uuid>
append or rebuild name indexes only after publication
never rewrite init.json
```

Indexes are caches. The immutable target directories are the source of truth.

## Exit codes

```text
0  operation completed or dry-run completed
1  usage, validation, collision, integrity, lock, or write failure
```
