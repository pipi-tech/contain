# contain documentation

Start here when reading or changing contain docs.

## Primary docs

| File | Purpose |
|---|---|
| `../README.md` | Project overview, install entrypoints, and current command surface. |
| `backends.md` | Backend taxonomy grouped by containment level. |
| `contracts/README.md` | Index for command contracts and phase plan. |
| `contracts/command-string-structure.md` | Left-to-right command token order, parser decisions, and accepted/cut shapes. |
| `contracts/grammar.md` | User/object grammar and developer/debug grammar. |
| `contracts/lexicon.md` | End-user vocabulary: target, snap, engine, layers, lifecycle. |
| `contracts/common-rules.md` | Numbered rules for exit codes, output, diagnostics, and tests. |
| `contracts/backend-capability-matrix.md` | Backend command capability matrix. |
| `contracts/discovery.md` | Consented breadth/depth discovery and observation records. |
| `examples/ordered-sets.md` | Exhaustive cumulative examples from one command through parallel dev-box composition. |
| `examples/request-order.md` | Input-order protocol and bounded prompt for handing a workflow to another model. |
| `contracts/smoke-tiers.md` | Tiered smoke test model and execution order. |
| `os/README.md` | BEM schema, status values, and OS-page rules. |
| `os/windows.md` | Windows engine capability catalog. |
| `os/linux.md` | Linux engine capability catalog. |
| `os/macos.md` | macOS engine capability catalog and port boundary. |
| `seeds/system-direction.md` | Shared direction and project ownership boundaries. |
| `seeds/contain-phase-spec.md` | Full contain phase sequence and review gates. |
| `seeds/snap-phase-spec.md` | Full snap phase sequence and review gates. |
| `seeds/installed-phase-spec.md` | Full installed phase sequence and review gates. |
| `worktrees.md` | Worktree and branch workflow for parallel runtime work. |
| `../shell/` | Lazy-loader scripts for PowerShell, cmd.exe, and POSIX shells. |
| `../windows/README.md` | Windows-native usage and WSL smoke details. |

## Documentation rules

Committed docs should describe contain itself:

```text
project behavior
command grammar
backend contracts
test tiers
install/runtime usage
```

Do not commit generated logs, local scratch files, or implementation-provider
instructions.
