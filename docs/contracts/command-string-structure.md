# command string structure

This file defines how a typed `contain ...` string is read from left to right.
It answers three questions for every token:

```text
where is this token in the command?
what kind of token is it?
when is it allowed to trigger work?
```

The command contract is independent of backend. Backends execute resolved
actions; they do not define the language.

## Token slots

```text
contain <slot-1> <slot-2> <slot-3> <slot-4...>
```

| Slot | Name | What it can be | Meaning |
|---:|---|---|---|
| 0 | invoker | `contain` | Starts the contain language. |
| 1 | head | command verb, category noun, or target noun | Chooses command form. |
| 2 | selector | target, action, category, backend, or subcommand | Depends on slot 1. |
| 3 | refinement | action argument, category mode, or backend source | Depends on slots 1 and 2. |
| 4+ | remaining args | command arguments or payload command | Passed only after the action is known. |

Slot 1 is the important split. It is not always a verb and not always a noun.
It is resolved by the parser.

## Slot-1 resolution

The parser must resolve slot 1 in this order:

1. If slot 1 is empty, run `contain help`.
2. If slot 1 is a registered command word, use command-first form.
3. Otherwise, treat slot 1 as an exact target name and use object-first form.

```text
contain start ubuntu-linux
  slot 1 = registered command word: start
  form   = command-first
  target = ubuntu-linux

contain ubuntu-linux start
  slot 1 = target name: ubuntu-linux
  form   = object-first
  action = start

contain ubuntu-linux
  slot 1 = target name: ubuntu-linux
  form   = object-first
  action = safe default
```

Names are opaque. A target called `top-native`, `ubuntu-linux`, `dev.api`, or
`101` is not split into meaning by hyphens, dots, digits, or words.

## Command-first form

Command-first form starts with a registered command word.

```text
contain <command> [command-args...]
```

Use this form for scripting, diagnostics, explicit lifecycle verbs, and command
trees.

| Shape | Meaning | Status |
|---|---|---|
| `contain help` | Show usage. | RUNNABLE |
| `contain version` | Show contain version. | RUNNABLE |
| `contain plugins` | Show loaded command/plugin registry. | RUNNABLE |
| `contain check` | Check runtime and backend readiness. | RUNNABLE |
| `contain examples [selector] [--verbose]` | Print ordered examples or handoff protocol. | RUNNABLE |
| `contain init [options]` | Configure contain access. | RUNNABLE |
| `contain setup wsl <os> --name <instance> [options]` | Plan or create a named WSL instance. | RUNNABLE for WSL |
| `contain discover <breadth|engine|show> [args]` | Consent-gated discovery. | RUNNABLE |
| `contain target <action> [args]` | Manage logical target identity metadata. | RUNNABLE |
| `contain list [category]` | List targets, engines, plugins, snaps, sessions, or categories. | RUNNABLE |
| `contain status <target>` | Read workload state. | RUNNABLE where backend supports status |
| `contain start <target>` | Start workload. | RUNNABLE where backend supports start |
| `contain stop <target>` | Stop workload. | RUNNABLE where backend supports stop |
| `contain enter <target> [command...]` | Enter workload or run one command in it. | RUNNABLE where backend supports enter |
| `contain snap <target> [name]` | Snapshot/export target. | PARTIAL |
| `contain events [group] [limit]` | Read event stream. | RUNNABLE |
| `contain timing [group] [limit]` | Read timing stream. | RUNNABLE |

The command word owns the meaning of later slots. For example:

```text
contain list engine verbose
```

is not target `engine` with action `verbose`; it is command `list`, category
`engine`, mode `verbose`.

## Object-first form

Object-first form starts with a target name.

```text
contain <target> [action] [action-args...]
```

Use this form for normal operator work once the thing being worked on is known.

| Shape | Meaning | Current routing |
|---|---|---|
| `contain <target>` | Safe default: status if stopped, enter if running. | RUNNABLE |
| `contain <target> status` | Read target state. | RUNNABLE |
| `contain <target> start` | Start target. | RUNNABLE |
| `contain <target> stop` | Stop target. | RUNNABLE |
| `contain <target> enter [command...]` | Enter target or run one command. | RUNNABLE |
| `contain <target> snap [name]` | Snapshot/export target. | PARTIAL |
| `contain <target> init [options]` | Create logical target identity. | RUNNABLE |
| `contain <target> check` | Verify target registry integrity. | RUNNABLE |
| `contain <target> quarantine [reason]` | Mark target unsafe for mutation/entry. | RUNNABLE |
| `contain <target> release` | Release quarantine. | RUNNABLE |
| `contain <target> detach` | Detach realization while retaining identity. | RUNNABLE |
| `contain <target> retire` | Retire logical identity. | RUNNABLE |
| `contain <target> engine [engine]` | Inspect or plan engine branch selection. | PLANNED |

Unknown object actions must fail as object-action errors, not fall through into
other command trees.

## Category nouns and listing

Some command-first verbs take category nouns.

```text
contain list [category] [mode]
```

| Command string | Meaning |
|---|---|
| `contain list` | Same as `contain list target`. |
| `contain list target` | List logical contain targets. |
| `contain list engine` | List available backend adapters. |
| `contain list engine verbose` | Show full capability audit, including missing/planned adapters. |
| `contain list engine --verbose` | Alias for verbose engine audit. |
| `contain list snap` | List recorded snapshot/export artifacts. |
| `contain list plugin` | List command plugins. |
| `contain list targetSession` | List target session records. |
| `contain list list` | List valid list categories. |

Discovery is separate:

```text
contain discover engine wsl --yes
```

`list engine` answers "what engines are available?" Discovery answers "what
workloads does this engine expose after consent?"

## Session and previous-work questions

Questions like "what was I last working on?" must not be overloaded onto target
names. They need explicit category words.

Current and planned split:

| Need | Shape | Status |
|---|---|---|
| list logical targets | `contain list target` | RUNNABLE |
| list target sessions | `contain list targetSession` | RUNNABLE placeholder |
| list runtime sessions | `contain list session` | RUNNABLE placeholder |
| return to a known target | `contain <target>` | RUNNABLE |
| return to last session | `contain session last` or `contain last` | CUT until session model is real |

Do not make `contain <some-name>` guess "last session" semantics. A one-token
object command is always a target lookup plus safe default action.

## Setup, discovery, and adoption boundaries

Provisioning, discovery, and logical identity adoption are separate consent
boundaries.

```text
contain setup wsl archlinux --name top
contain discover engine wsl --yes
contain target adopt top --engine wsl --source top --trust trusted --yes
```

Meaning:

| Step | What it does | What it does not grant |
|---|---|---|
| `setup` | Creates or imports a provider workload. | Does not grant discovery. |
| `discover` | Reads provider workload identities after consent. | Does not adopt or trust. |
| `target adopt` | Creates contain logical identity metadata. | Does not start/enter workload. |

## Hits, fits, and cuts

Use this table when deciding whether a proposed command belongs in the grammar.

| Proposed string | Decision | Reason |
|---|---|---|
| `contain help` | hit | Registered command. |
| `contain list engine` | hit | Command-first category form. |
| `contain status ubuntu-linux` | hit | Command-first lifecycle form. |
| `contain ubuntu-linux status` | hit | Object-first lifecycle form. |
| `contain ubuntu-linux` | hit | Object-first safe default. |
| `contain setup wsl archlinux --name top` | hit | Explicit provider provisioning boundary. |
| `contain target adopt top --engine wsl --source top` | hit | Explicit logical identity boundary. |
| `contain ubuntu-linux wsl start` | cut | Backend word is in the wrong slot. Backend is selected by config, setup, discovery, or target metadata. |
| `contain start ubuntu-linux wsl` | cut | `start` operates on an existing target; it does not create or select backend by trailing word. |
| `contain native status` | cut as convention | `native` may be a literal target name, but never a suffix/role convention. |
| `contain last` | cut for now | Session-last semantics are not implemented. |
| `contain session last` | fit, not runnable | Good shape, but session model needs a real contract first. |
| `contain engine wsl start ubuntu-linux` | fit, not runnable | Good debug shape, but engine command tree is planned. |

## Files affected by command-string changes

When changing this grammar, check these files in order:

| File | Why it may change |
|---|---|
| `docs/contracts/command-string-structure.md` | Source of truth for token order and parser decisions. |
| `docs/contracts/grammar.md` | Summary grammar and parser rule. |
| `docs/contracts/commands.md` | Command behavior contract for implemented verbs. |
| `docs/contracts/command-forms.md` | User/object vs developer/debug examples. |
| `docs/contracts/actions.md` | Action list and equivalent forms. |
| `docs/contracts/arguments.md` | Argument position and remaining-args rules. |
| `docs/contracts/target-registry.md` | Target identity actions and object-form metadata actions. |
| `docs/examples/ordered-sets.md` | Runnable examples that prove the grammar. |
| `docs/examples/request-order.md` | Handoff protocol for asking another model. |
| `lib-win/Contain.Core/Plugins.psm1` | Windows parser and object-form dispatcher. |
| `lib-win/Contain.Plugins/*.psm1` | Windows command implementations and usage errors. |
| `lib/core/plugins/invoke.sh` | POSIX parser/dispatcher. |
| `lib/plugins/*/plugin.sh` | POSIX command implementations. |
| `tests/windows/smoke.ps1` | Windows CLI grammar smoke. |
| `tests/linux/lazy-loader.sh` | POSIX lazy-loader and grammar smoke. |

Do not change backend adapters unless the command-string change requires a new
backend capability call after parsing.
