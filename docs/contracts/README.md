# contain contracts

This directory defines the cross-platform command language for contain.

The purpose of these files is to keep Linux and Windows implementations tied to
the same behavior instead of letting any single backend define the command
contract.

## Phase plan

Completed:

1. Phase 2: Create cross-platform backend contracts.
2. Phase 3: Add real WSL backend smoke.
3. Phase 4: Define user-facing lexicon, grammar, and numbered common rules.
4. Phase 5A: Create worktree layout and document workflow.
5. Phase 5B: Windows PATH/install command experience.
6. Phase 5C: Windows object-first parser.
7. Phase 5D: Linux object-first parser.
8. Phase 6: Add target/snap tree model.
9. Contain C1: Add consented shell/PATH initialization.
10. Contain C2 seed: Add Windows, Linux, and macOS BEM pages.
11. Review contain seeds and initialization behavior.
12. Contain C3: Add consented breadth/depth discovery.
13. Review C3 discovery output, consent language, and adapter evidence.
14. Contain C4: Persist immutable target trunks, history, and quarantine state.
15. Review C4 target identity, history, quarantine, and retention behavior.

Current review boundary:

16. Contain C5: Complete adapters one engine per commit. Windows WSL is the
    first completed adapter with real-target lifecycle verification.

Next after review:

17. Select Hyper-V or Docker for the next Windows adapter only after matrix
    review, or begin the Linux virsh audit as a separate commit.

Update this list when the plan changes. Keep each phase independently
committable.

The full forward specifications now live under `docs/seeds/`.

## Files

```text
commands.md                    Command grammar and required behavior.
common-rules.md                Numbered rules for output, exit codes, and diagnostics.
command-string-structure.md    Left-to-right token slots, parser decisions, and accepted/cut shapes.
grammar.md                     User and developer command grammar.
lexicon.md                     End-user vocabulary for targets, snaps, layers, and engines.
notation.md                    Meaning of `<value>`, `[value]`, `{a|b}`, and `...`.
type-of-target.md              Target categories and examples.
actions.md                     User and developer actions.
arguments.md                   Required, optional, remaining, and category arguments.
command-forms.md               User/object, developer/debug, and category forms.
install-trust-model.md         Lazy loader, PATH launcher, and launcher candidate model.
discovery.md                   Breadth/depth consent gates and observation schema.
backend-capability-matrix.md   Backend support matrix, grouped by capability.
backend-audit.md               Backend audit checklist and findings format.
smoke-tiers.md                 Test tiers for backend-free and real-backend smoke.
target-model.md                Target/snap tree model and portability rule.
target-registry.md             Target commands, naming, history, and quarantine rules.
schemas/                       Normative immutable trunk and mutable state JSON schemas.
examples/                      Example target manifests.
../worktrees.md                Worktree layout for parallel runtime work.
```
