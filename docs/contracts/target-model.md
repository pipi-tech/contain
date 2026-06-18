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
| trunk | Initial recipe, trust intent, and stable identity. |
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

## Target manifest shape

This is the intended model shape. Runtime wiring comes after this contract.

```json
{
  "schema": "contain.target.v1",
  "name": "red.beam",
  "level": 2,
  "default_engine": "wsl",
  "trunk": {
    "recipe": "recipe.md",
    "created_from": "template-or-history-node",
    "trust": "local"
  },
  "layers": {
    "recipe": "targets/red.beam/recipe",
    "cold": "targets/red.beam/cold",
    "hot": "targets/red.beam/hot",
    "cooking": "targets/red.beam/cooking",
    "concept": "targets/red.beam/concept"
  },
  "branches": {
    "wsl": {
      "engine": "wsl",
      "current": "2026-06-17T000000Z",
      "nodes": {
        "2026-06-17T000000Z": {
          "state": "created",
          "leaves": []
        }
      }
    }
  }
}
```

## Filesystem layout

Runtime target state should live under ignored data paths:

```text
data/targets/<target>/target.json
data/targets/<target>/recipe/
data/targets/<target>/cold/
data/targets/<target>/hot/
data/targets/<target>/cooking/
data/targets/<target>/concept/
data/targets/<target>/branches/<engine>/nodes/<node>/
data/targets/<target>/branches/<engine>/leaves/<leaf>/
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

Actual backend-connected movement is Phase 7 and must stop for review before
implementation.
