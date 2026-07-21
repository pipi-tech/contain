# discovery contract

## Purpose

Discovery builds an evidence-backed local inventory without treating setup,
breadth inspection, and depth inspection as the same authorization.

## Commands

```text
contain discover breadth [--yes] [--dry-run]
contain discover engine <engine> [--yes] [--dry-run]
contain discover show
```

`--yes` applies only to the command where it appears. Consent for setup never
grants breadth discovery. Consent for breadth discovery never grants depth
inspection.

## Breadth boundary

Breadth discovery may inspect:

```text
host OS identity
command presence and command path
module/framework presence
cheap local feature indicators that do not enumerate workloads
configured adapter names without contacting remote hosts
```

Breadth discovery must not:

```text
list VM/container targets
enter a target
inspect packages inside a target
contact an unapproved remote host
start a daemon or workload
enable an OS feature
install software
```

## Depth boundary

Depth discovery is approved one engine at a time. It may enumerate targets and
read target identity, state, and provider version through that engine's
read-only interface.

Depth discovery must not enter, start, stop, snapshot, import, export, or mutate
a target.

## Observation schema

Discovery records are TSV with these stable fields:

```text
observed_at
host
os
scope
engine
target
parent_target
layer
capability
availability
permission
version
evidence
source_kind
source_ref
source_digest
os_id
```

The final four provenance fields are optional. Setup-created workloads populate
them from the local setup receipt; workloads created outside contain leave them
empty. `source_ref` may be a catalog identifier or a local image path.

Runtime records live under:

```text
data/registry/<os>/discovery/engines.tsv
data/registry/<os>/discovery/targets.tsv
```

They are ignored runtime state, not source code.

## Availability

```text
available
permission-required
disabled
missing-installable
unsupported
unknown
error
```

## Permission

```text
not-required
granted
required-for-breadth
required-for-depth
denied
```

Refused access is not reported as a missing engine. A failed probe is not
reported as an absent engine.

## Output and exit codes

```text
0  scan completed, dry-run completed, show completed, or user declined
1  invalid arguments, unsupported depth adapter, or probe/runtime failure
```

Declining consent performs no probe. The command prints stable cancellation
text and may present the unprobed catalog as permission-required in memory.

## Interactive flow

```text
contain init
  -> setup and core verification
  -> contain discover breadth asks for breadth consent
  -> breadth results are shown
  -> each depth-capable available engine is offered separately
  -> approved engines enumerate targets
  -> observations are shown through contain discover show
```
