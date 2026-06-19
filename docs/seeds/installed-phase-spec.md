# installed phase seed

## Mission

installed provides one language for package managers. It detects the relevant
manager, normalizes package operations, records before/after state, and requests
appropriate snapshot protection.

installed does not own VM/container images and does not pretend that every
package manager offers transactional rollback.

## Current state

Working now:

```text
Bash plugin runtime
add, remove, list, history, classify, rollback, and check commands
apt, pip, npm, cargo, conda, and uv wrapper candidates
package classification file
events and timing
```

Missing:

```text
manager capability matrix
Windows and macOS runtime strategy
stable transaction receipt
reliable manager-specific inventory diffs
snapshot escalation contract
contain target execution contract
Pth integration
```

## Stable concepts

```text
package
manager
scope: host, target, project, environment, or user
declaration: lockfile or dependency manifest
transaction: requested and observed package changes
protection: snapshot policy requested before mutation
receipt: normalized outcome and manager-native evidence
```

## Phase I1: Grammar and transaction contract

```text
installed list [manager|scope]
installed add <package> [using <manager>] [in <scope-ref>]
installed remove <package> [using <manager>] [in <scope-ref>]
installed plan <add|remove> <package>
installed history [scope-ref]
installed rollback <transaction-ref>
installed check
```

Plan is read-only. Add, remove, and rollback require explicit authorization.

Review gate: approve manager selection, scope grammar, and exit codes.

## Phase I2: OS manager matrices

Create `docs/os/windows.md`, `docs/os/linux.md`, and `docs/os/macos.md`.

Capability columns:

```text
detect search list add remove upgrade pin lockfile inventory-diff rollback
admin-required network-required permission install-source
```

Manager availability is OS-specific. Language and environment managers may be
available on several operating systems while native system managers are not.

Review gate: approve manager inventory and trusted install sources per OS.

## Phase I3: Manager adapter split

Each manager receives its own adapter and tests. Shared orchestration must not
hide manager-native output needed for diagnosis.

Priority starts with managers already represented in the repository:

```text
apt pip npm cargo conda uv
```

Review gate: one adapter per commit with dry-run, mutation, failure, and
inventory-diff tests.

## Phase I4: Transaction history

Record requested action, resolved manager, scope reference, before inventory,
native command, exit code, after inventory, observed diff, and protection
receipt. Secrets and unrelated package metadata are excluded.

Review gate: replay and audit a transaction without performing it again.

## Phase I5: snap protection

Before mutation, installed asks snap for a protection plan. The user can accept
the proposed level, request escalation, or proceed without protection when
policy allows it.

Review gate: package-manifest protection plus one full filesystem/VM-backed
rollback.

## Phase I6: contain target execution

When scope is a contain target, contain authorizes entry and command execution.
installed receives only the execution scope and package operation it needs.

Review gate: install and remove a harmless test package inside a disposable real
target with before/after evidence.

## Phase I7: Pth transport

Replace direct process coupling with typed scope references, operation
envelopes, events, and receipts routed through Pth.

