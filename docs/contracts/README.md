# contain contracts

This directory defines the cross-platform command language for contain.

The purpose of these files is to keep Linux and Windows implementations tied to
the same behavior instead of letting any single backend define the command
contract.

## Phase plan

The current working sequence is:

1. Create command contract doc.
2. Create backend capability matrix grouped by capability family.
3. Refactor Windows smoke labels into tiers without changing behavior.
4. Add Linux smoke tier plan or scaffold after checking current Linux test layout.
5. Run smoke.
6. Commit Phase 2.
7. Begin Phase 3: real WSL backend smoke.

Update this list when the plan changes. Keep each phase independently
committable.

## Files

```text
commands.md                    Command grammar and required behavior.
backend-capability-matrix.md   Backend support matrix, grouped by capability.
backend-audit.md               Backend audit checklist and findings format.
smoke-tiers.md                 Test tiers for backend-free and real-backend smoke.
```
