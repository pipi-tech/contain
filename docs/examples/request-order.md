# contain request-order protocol

Use this file to define what should be done before asking a model to generate,
review, or implement a contain workflow. It exists to prevent overloaded chat
history, accidental naming conventions, and capability drift.

Print this protocol with:

```text
contain examples request --verbose
```

## Rule zero — names are opaque

Contain must treat user-provided names as exact opaque strings.

```text
ubuntu-linux
blue-otter
red.beam
dev-api-wsl
101
```

None of the substrings above has a role unless the user separately assigns one.
In particular, a suffix such as `native`, `wsl`, `vm`, `linux`, or `prod` is not
metadata and must not become a naming convention by accident.

Keep these concepts separate:

| Concept | Example | Meaning |
|---|---|---|
| OS/source identifier | `archlinux` | Catalog ID or user-supplied provenance label. |
| Provider registration name | `ubuntu-linux` | Exact name WSL or another backend knows. |
| Logical contain target | `top` | Optional stable identity in contain's target registry. |
| Group/topology name | `dev.stack` | Aggregate identity; currently architectural unless explicitly implemented. |

The role comes from its field, not its spelling.

## Input order

Give a model the request in this order. Do not start with a command dump.

### 1. Outcome

State the final observable result.

```text
Create an Arch Linux WSL instance, attach it to a logical contain target, run a
full lifecycle, explain every command, and leave it stopped.
```

### 2. Mutation authority

State whether the response should only document, dry-run, implement code, or
actually mutate workloads.

```text
mode: documentation-only | dry-run | implement | execute
```

### 3. Host/runtime

```text
host_os: windows | linux | macos
shell: powershell | bash | other
contain_runtime: windows-native | posix
```

### 4. Backend and containment level

```text
backend: wsl | virsh | proxmox | docker | hyperv | other
containment_level: 0 | 1 | 2 | 3 | 4 | 5
```

The model must check the capability matrix and label unsupported work instead
of inventing a working command.

### 5. Source

```text
source_kind: catalog | wsl-package | rootfs | existing | snapshot | other
os_id: archlinux
source_ref: archlinux | C:\images\archlinux.wsl | C:\images\archlinux.tar
source_digest: optional expected SHA-256
```

### 6. Exact identities

```text
provider_name: ubuntu-linux
logical_target: top
group_name: optional
```

Repeat: these are exact opaque values. The model must not rename them, split
them, or infer roles from their words.

### 7. Trust and protection

```text
origin: local | peer | remote | imported | unknown
trust: trusted | review-required | untrusted | unknown
protection: required | preferred | off
quarantine: true | false
quarantine_reason: optional
```

### 8. Topology

```text
topology: single | many-in-one | many-into-one | parallel-dual
components:
  - exact component names
dependencies:
  - start/stop ordering constraints
```

Definitions:

```text
many-in-one   many components inside one containment boundary
many-into-one multiple independent targets assembled into one system
parallel-dual both topologies operated side by side
```

### 9. Lifecycle order

Select and order the requested phases.

```text
bootstrap
preflight
plan
provision
verify registration
discover
adopt/create identity
integrity check
release/quarantine
start
verify running
enter or execute
snapshot
stop
verify stopped
detach
retire
telemetry review
```

### 10. Parallelism

```text
parallelize: none | reads-only | lifecycle | specified phases
throttle_limit: integer
ordered_shutdown: exact dependency order
```

Do not assume provisioning or snapshot/export is safe in parallel.

### 11. Explanation depth

```text
explanation: adjacent-per-command | section-level | terse
include_expected_result: true | false
include_failure_meaning: true | false
include_undo: true | false
```

For the ordered example catalog, use `adjacent-per-command`.

### 12. Verification and final state

```text
verification:
  - exact status checks
  - identity/integrity checks
  - required test suites
final_state: running | stopped | detached | retired | unchanged
```

## Canonical request record

Copy and fill this record before handing work to another model:

```yaml
request_version: contain.request.v1

outcome: ""
mode: documentation-only

host:
  os: windows
  shell: powershell
  runtime: windows-native

placement:
  backend: wsl
  containment_level: 2

source:
  kind: catalog
  os_id: archlinux
  ref: archlinux
  expected_sha256: null

identities:
  provider_name: arch-lab
  logical_target: top
  group_name: null

policy:
  origin: local
  trust: review-required
  protection: required
  quarantine: true
  quarantine_reason: "new source awaiting review"

topology:
  kind: single
  components: []
  dependencies: []

lifecycle:
  - bootstrap
  - preflight
  - plan
  - provision
  - verify registration
  - discover
  - adopt identity
  - integrity check
  - release
  - start
  - verify running
  - execute
  - snapshot
  - stop
  - verify stopped
  - telemetry review

parallelism:
  phases: []
  throttle_limit: 1
  ordered_shutdown: []

explanation:
  depth: adjacent-per-command
  expected_result: true
  failure_meaning: true
  undo: true

verification:
  tests: []
  final_state: stopped
```

## Required response order

Ask the model to return the result in this order:

1. Restated outcome and explicit assumptions.
2. Identity map: source ID, provider name, logical target, aggregate names.
3. Capability status: `RUNNABLE`, `PARTIAL`, or `ARCHITECTURE`.
4. Preconditions and mutation boundary.
5. One ordered front-to-back command table.
6. For every command: what it does, expected result, failure meaning, and undo.
7. Alternate command forms only after the primary run.
8. Verification commands and tests.
9. Final state and any work intentionally not performed.

Do not present developer/debug and object forms as two different workloads.
They are alternate grammar for the same target.

## Bounded handoff prompt for another model

Copy the prompt below into a new conversation. Replace the request record with
your filled version. This keeps the new model focused and avoids sending the
entire existing conversation.

```text
You are reviewing or generating a contain workflow in an existing repository.

Read only these files first:
1. docs/examples/request-order.md
2. docs/examples/ordered-sets.md
3. docs/contracts/commands.md
4. docs/contracts/backend-capability-matrix.md

Do not scan the whole repository unless one of those files identifies a concrete
implementation fact that must be verified.

Task:
Produce or revise the requested contain ordered run from the request record
below. Keep names opaque. Do not infer semantics from hyphens, dots, suffixes,
or words inside a name. Distinguish OS/source ID, provider registration name,
logical contain target, and aggregate topology identity.

Non-negotiable requirements:
- Give one front-to-back primary run in execution order.
- Put an explanation adjacent to every command.
- Include expected result, failure meaning, and undo where relevant.
- Put alternate grammar after the primary run, not mixed into it.
- Label every unsupported command PARTIAL or ARCHITECTURE.
- Never present planned grammar as runnable.
- Preserve setup, discovery, and mutation as separate consent boundaries.
- State the final workload state.

Deliverable order:
1. Assumptions and identity map.
2. Capability classification.
3. Ordered command/explanation table.
4. Alternate forms.
5. Verification and cleanup.
6. Proposed documentation patch or exact replacement section.

Request record:
[PASTE FILLED contain.request.v1 YAML HERE]
```

## Focused Set 03 rewrite prompt

Use this shorter prompt when the task is only to review the lifecycle section:

```text
Read docs/examples/request-order.md and the Set 03 section of
docs/examples/ordered-sets.md. Review Set 03 for one concern: a workload name is
an opaque exact string and must not imply a naming convention. Rewrite Set 03
as one front-to-back lifecycle using `ubuntu-linux`. Explain every command in an
adjacent table. Put object-form equivalents afterward. Keep Linux alternatives
separate and label them PARTIAL. Do not modify other sets.
```
