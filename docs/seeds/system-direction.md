# system direction seed

## Purpose

The project family provides one stable language over tools that solve the same
class of problem at different operating-system and isolation layers.

```text
contain    normalizes VM and container engines
snap       normalizes snapshot and recovery providers
installed  normalizes package managers and package transactions
pth        routes typed object references and operation records
hydra      transports approved objects between systems
```

Each project owns its own domain. A project may request work from another
project, but it must not take ownership of that project's private data.

## Shared model

Every observation uses stable dimensions rather than a fixed table shape:

```text
host
operating_system
engine
target
parent_target
layer
provider
capability
availability
permission
version
observed_at
evidence
```

These sparse records can be rendered as matrices or joined as tensor views.
The storage model remains records until fleet scale demonstrates a need for a
specialized tensor representation.

## Shared availability states

```text
available
permission-required
disabled
missing-installable
unsupported
unknown
error
```

The user interface may summarize these states with colors. Scripts consume the
stable text values, never colors.

## Discovery order

```text
bootstrap
core self-check
identify host OS
ask for read-only breadth discovery
detect top-level providers
show findings and permission boundaries
ask per provider before depth discovery
enumerate targets and nested layers
record evidence and observation time
offer explicit setup paths for selected missing providers
```

No deep scan, package installation, feature enablement, or target mutation is
implicit.

## Object ownership

```text
contain owns target identity, engine adapters, and containment artifacts
snap owns snapshot provider selection, lineage, policy, and recovery intent
installed owns package-manager selection and package transaction history
pth owns routing identities and message delivery, not payload contents
hydra owns approved network transport, not object semantics
```

Provider-native snapshots are not automatically portable. Portability requires
a separate bundle contract containing data, configuration, dependency
declarations, checksums, and an explicit destination realization plan.

## OS pages

Each project maintains these pages in its own repository:

```text
docs/os/windows.md
docs/os/linux.md
docs/os/macos.md
```

Each page records providers that are built in, detectable, installable,
unsupported, or permission-gated on that OS. The pages share schemas but do not
claim identical capabilities.

## Delivery order

1. Complete and review contain.
2. Complete and review snap.
3. Complete and review installed.
4. Define the Pth typed-reference and operation-envelope contract.
5. Integrate the three tools through Pth.
6. Define portable bundles and Hydra transport only after local ownership and
   authorization are proven.

