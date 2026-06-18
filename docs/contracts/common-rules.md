# common command rules

Common rules are numbered so failures can be traced to a specific contract row.

## Rule table

| Rule ID | Name | Applies To | Success | Failure | Exit Code | Output Contract | Test Tier | Notes |
|---|---|---|---|---|---:|---|---|---|
| RULE-COMMON-001 | Successful completion is zen | all commands | command completes requested operation | n/a | 0 | stable success output | Tier 0+ | Exit code 0 is the universal success signal. |
| RULE-COMMON-002 | Usage errors are not zen | all commands | valid grammar and required args are present | missing or invalid user input | 1 | usage text names required shape | Tier 0 | Example: missing `<target>`. |
| RULE-COMMON-003 | Missing target is not zen | target commands | target exists or can be resolved | target cannot be found | 1 | stable not-found text and next step | Tier 2+ | Should not leak backend parser errors. |
| RULE-COMMON-004 | Backend unavailable is not zen | backend commands | backend exists and can be used | backend missing or unavailable | 1 | stable backend-unavailable text | Tier 1+ | Optional backends may be missing during `check`. |
| RULE-COMMON-005 | Backend probe failure is diagnostic | check, engine commands | probe reports status | probe throws or backend tool fails | 0 or 1 | probe failure is reported, not thrown | Tier 1 | `check` exits 0 if only optional backend probes fail. |
| RULE-COMMON-006 | Raw tool errors are details | backend commands | backend output is normalized | tool emits noisy/raw failure | 1 | contain message first, raw detail second | Tier 1+ | Applies to wsl.exe, docker, virsh, pvesh, etc. |
| RULE-COMMON-007 | Events and timing are recorded | all initialized commands | records are written | runtime cannot initialize records | 0 or 1 | failures are visible in check/audit | Tier 0+ | Bootstrap failures may occur before records exist. |
| RULE-COMMON-008 | Object form status-or-enter default | object commands | `contain <target>` enters only when target is running | target missing or backend unavailable | 0 or 1 | status first; enter only on running state | Tier 2+ | Safe default for returning to work. |
| RULE-COMMON-009 | Developer form remains stable | explicit commands | `contain start <target>` works | command misuse or backend failure | 0 or 1 | script-safe output | Tier 0+ | Existing grammar remains for scripts/debugging. |
| RULE-COMMON-010 | Mutating tests require opt-in | lifecycle/artifact tests | mutation allowed explicitly | mutation attempted without opt-in | skip or 1 | skip reason or refusal text | Tier 3+ | Protects real targets from accidental state changes. |

## Debug meaning

```text
exit 0: zen
exit 1: not zen
skip: test precondition not present or not explicitly allowed
```

The command contract should reference these IDs when adding or changing tests.
