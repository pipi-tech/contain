# contain worktree workflow

contain uses worktrees when Windows, Linux, and core grammar work need to move
in parallel without mixing runtime-specific edits.

## Active worktrees

| Worktree | Branch | Purpose |
|---|---|---|
| `contain` | `windows-native-v1` | Integration branch and reviewed commits. |
| `contain-core` | `codex/core-target-model` | Shared contracts, target model, snap/tree metadata. |
| `contain-win` | `codex/windows-object-parser` | Windows PowerShell parser/runtime work. |
| `contain-linux` | `codex/linux-object-parser` | Linux Bash parser/runtime work. |

All worktrees start from `windows-native-v1`.

## Rules

Keep commits scoped to the worktree purpose:

```text
core-target-model       docs/contracts, shared target/snap model
windows-object-parser   bin/contain.ps1, lib-win, tests/windows
linux-object-parser     bin/contain, lib/core, lib/plugins, tests/linux
windows-native-v1       integration only
```

Do not use worktrees for generated logs or local artifacts.

## Phase flow

```text
Phase 5A: Create worktree layout and document workflow.
Phase 5B: Windows PATH/install command experience.
Phase 5C: Windows object-first parser.
Phase 5D: Linux object-first parser.
Phase 6: Target/snap tree model.
Phase 7: Stop before connecting object grammar to backend adapters.
```

At Phase 7, pause for review before implementing backend-connected target
movement, engine branch creation, or snap portability.

## Useful commands

```bash
git worktree list
git status --short --branch
```

Push each branch only after its phase passes validation.
