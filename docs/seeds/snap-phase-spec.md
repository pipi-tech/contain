# snap phase seed

## Mission

snap provides one language for snapshot, checkpoint, export, clone, rollback,
retention, and lineage providers. It manages the management of snapshots.

snap owns provider selection, policy, lineage, and recovery intent. The owning
domain retains private payloads. For a contain target, contain retains the VM or
container image and performs engine mutations.

## Current state

Working now:

```text
Bash plugin runtime
ZFS create/list/info/clone/rollback/destroy commands
events and timing
initial Windows/provider experiments in an uncommitted original worktree
```

Missing:

```text
provider capability matrix
scope/provider grammar
Windows and macOS runtime strategy
logical package/project snapshots
opaque artifact receipts
authorization envelope
contain and installed integration
portable lineage records
```

## Stable concepts

```text
subject   object being protected
scope     package, project, filesystem, container, VM, engine, host, or cluster
provider  native mechanism used to create or restore state
artifact  provider result, represented outside its owner by an opaque ID
lineage   parent/child and before/after relationships
policy    retention, naming, verification, and recovery requirements
```

## Phase S1: Grammar and snapshot levels

Define explicit forms such as:

```text
snap list provider
snap list capability
snap create <subject-ref> [name] [using <provider>]
snap restore <snapshot-ref>
snap clone <snapshot-ref> <new-subject-ref>
snap destroy <snapshot-ref>
```

Snapshot levels:

```text
0 declaration/manifest
1 package transaction
2 project/data
3 filesystem/volume
4 container
5 VM/guest
6 engine inventory/configuration
7 host/pool/cluster
```

Review gate: approve scope names, escalation rules, and destructive grammar.

## Phase S2: OS snapshot matrices

Create `docs/os/windows.md`, `docs/os/linux.md`, and `docs/os/macos.md`.

Capability columns:

```text
detect list create restore clone destroy export import incremental quiesce
online encrypted verifiable permission install-source
```

The matrix distinguishes true point-in-time snapshots from exports, manifests,
backups, and checkpoints.

Review gate: approve provider taxonomy before adding adapters.

## Phase S3: Provider adapter contract

Every provider implements preflight, plan, execute, verify, and receipt. Plan is
read-only. Execute and destructive operations require scoped authorization.

Review gate: prove the contract with ZFS plus one non-ZFS provider.

## Phase S4: Lineage and retention

Store opaque artifact IDs, parent IDs, subject references, provider identity,
checksums where available, timestamps, and verification state. Do not store
private payload bytes received from another owner.

Review gate: test branching, pruning, retained init ancestry, and failed
operation recovery.

## Phase S5: contain integration

For contain-owned subjects:

```text
snap plans and names the operation
contain authorizes and executes the backend operation
contain retains the artifact and private path
snap receives an opaque receipt and updates lineage
restore intent returns to contain for execution
```

Review gate: real WSL export/restore test without exposing the artifact path to
the snap registry.

## Phase S6: installed integration

installed requests the least expensive snapshot level that can satisfy its
rollback policy. snap may recommend escalation from a package manifest to a
filesystem, container, or VM provider.

Review gate: one successful package transaction and one forced rollback.

## Phase S7: Pth transport

Replace direct integration with versioned Pth references, authorization
envelopes, operation events, and receipts.

