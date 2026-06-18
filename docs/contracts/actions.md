# actions

Actions are verbs or selectors applied to a target.

## Core actions

| Action | User Form | Developer Form | Meaning |
|---|---|---|---|
| status | `contain red.beam status` | `contain status red.beam` | Inspect state. |
| enter | `contain red.beam enter` | `contain enter red.beam` | Attach to the target. |
| start | `contain red.beam start` | `contain start red.beam` | Start target. |
| stop | `contain red.beam stop` | `contain stop red.beam` | Stop target. |
| snap | `contain red.beam snap` | `contain snap red.beam` | Record or create snap state. |
| engine | `contain red.beam engine docker` | planned debug form | Select or create an engine branch. |
| level | `contain red.beam level 2` | planned debug form | Set or inspect containment level intent. |
| list | `contain list snap` | `contain list` | List targets or categories. |

## Default action

```text
contain red.beam
```

means:

```text
if red.beam is running:
  enter red.beam
else:
  show red.beam status
```

This keeps the default safe while making it easy to return to work.

## Planned category list actions

```text
contain list target
contain list engine
contain list engine verbose
contain list engine --verbose
contain list snap
contain list plugin
contain list targetSession
```

Default:

```text
contain list
```

means:

```text
contain list target
```

`contain list engine` is breadth-first discovery and should stay safe for end
users. It lists available engines by default. `contain list engine verbose`
is the portable developer/audit view with missing and planned adapters.
`contain list engine --verbose` is also accepted where the shell passes it
cleanly.
