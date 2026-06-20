# target and snap tree model

The target model is the source of truth for user-facing environments.

Backends are adapters. Config files provide defaults. A target record carries the
identity, data lineage, containment intent, engine branches, and snap leaves.

## Tree shape

```text
target
  trunk: init recipe and user intent
  branch: engine=wsl
    node: history/version
      leaf: snap artifact or diff
  branch: engine=docker
    node: history/version
      leaf: snap artifact or diff
```

## Concepts

| Concept | Meaning |
|---|---|
| target | User-facing environment name, such as `red.beam`. |
| trunk | Initial recipe, trust intent, stable UUID, source evidence, and attachment history. |
| engine branch | Backend-specific realization of the same target. |
| history node | A version/time point inside an engine branch. |
| snap leaf | A concrete artifact, export, diff, or recorded state. |
| layer | Recipe, cold, hot, cooking, or concept data partition. |

## Data portability rule

The data layer should stay portable across backend adapters.

```text
data/content identity != backend runtime identity
```

Changing engine should create or select an engine branch. It should not blindly
mutate global config.

## Identity and state separation

The immutable trunk and mutable current state are separate JSON documents.

```text
lifecycle: attached, detached, quarantined, retired
attachment.mode: new, old
display state: attached_new, attached_old, detached, quarantined, retired
```

`attached_new` means the realization begins a new history branch.
`attached_old` means it resumes an existing branch. Quarantine and retirement
do not erase the attachment mode or history ancestry.

Quarantine is a containment policy state. Later backend-connected commands must
refuse start, enter, network exposure, and mutation for a quarantined logical
target until an explicit release operation succeeds.

## Engine-provided names

Common identity fields are stable across engines. Each adapter may add provider
names and attributes under its own `trunk.source.engine_attributes.<engine>`
object. Adding an engine never changes the common schema or another engine's
namespace.

## Target manifest shape

The normative JSON schemas live under `docs/contracts/schemas/`. Committed
examples live under `docs/contracts/examples/`.

## Filesystem layout

Runtime target state should live under ignored data paths:

```text
data/targets/by-id/<uuid>/trunk/init.json
data/targets/by-id/<uuid>/trunk/init.sha256
data/targets/by-id/<uuid>/trunk/recipe/
data/targets/by-id/<uuid>/state/current.json
data/targets/by-id/<uuid>/branches/<engine>/<branch-id>/branch.json
data/targets/by-id/<uuid>/branches/<engine>/<branch-id>/nodes/<node-id>/node.json
data/targets/by-id/<uuid>/branches/<engine>/<branch-id>/nodes/<node-id>/node.sha256
data/targets/by-id/<uuid>/branches/<engine>/<branch-id>/leaves/<leaf>/
data/registry/targets/names.tsv
data/registry/targets/aliases.tsv
data/locks/targets/<uuid>.lock
```

Committed examples and schemas belong under docs/contracts.

## Engine command meaning

```text
contain red.beam engine docker
```

means:

```text
select or create the docker engine branch for red.beam
preserve target identity
preserve portable data lineage
do not mutate global defaults as the source of truth
```

Backend-connected routing is implemented one adapter at a time in C5. Windows
WSL is the first adapter. Engine changes and cross-engine movement remain
unimplemented and require their own reviewed adapter work.
