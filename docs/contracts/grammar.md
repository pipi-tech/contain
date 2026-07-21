# contain grammar

The left-to-right command string contract lives in
`command-string-structure.md`. This file summarizes the two command surfaces.

contain has two command surfaces:

1. User/object grammar.
2. Developer/debug grammar.

The developer/debug grammar exists today. Object grammar is being added per
runtime. The target/snap tree model defines how engine branches and snap leaves
will be recorded before backend-connected movement is implemented.

Windows supports object-form translations for `enter`, `status`, `start`,
`stop`, `snap`, and safe `engine` planning. Attached WSL logical targets now
route status and lifecycle commands to their immutable native attachment.
Engine reassignment and cross-engine movement remain planning-only.

## User/object grammar

Primary shape:

```text
contain <target>
contain <target> <action>
contain <target> <action> [args]
contain <target> engine <engine>
contain <target> level <level>
```

Default action:

```text
contain <target>
```

means:

```text
if target is running:
  contain <target> enter
else:
  contain <target> status
```

Examples:

```text
contain red.beam
contain red.beam start
contain red.beam stop
contain red.beam snap
contain red.beam engine docker
contain red.beam engine podman
contain red.beam level 2
```

## User actions

| Action | Meaning | Backend Capability |
|---|---|---|
| enter | enter or attach to the target | interactive shell |
| start | start the target | start target |
| stop | stop the target | stop target |
| status | inspect target state | inspect target |
| snap | create or record a snap node | snapshot/export |
| engine | set or inspect the target engine | backend selection |
| level | set or inspect containment level intent | backend selection |
| recipe | inspect or edit the recipe layer | metadata |
| prune | clean concept layer or artifact space | artifact cleanup |
| list | list related nodes/history | enumerate targets |

## Developer/debug grammar

Existing shape:

```text
contain help
contain version
contain plugins
contain examples [set|all|inventory] [--verbose]
contain check
contain list
contain status <target>
contain start <target>
contain stop <target>
contain enter <target>
contain snap <target> [name]
contain events [group] [limit]
contain timing [group] [limit]
```

Backend debug shape:

```text
contain engine list
contain engine check
contain engine <engine> check
contain engine <engine> list
contain engine <engine> status <target>
```

This shape is planned. It separates backend diagnostics from user target
selection.

Category list shape:

```text
contain list
contain list target
contain list engine
contain list engine verbose
contain list engine --verbose
contain list snap
contain list plugin
contain list targetSession
contain list list
```

Default `contain list` means `contain list target`.
It lists logical contained identities. Native backend targets available for
adoption are listed through `contain discover engine <engine>`.
`contain list list` lists the list categories themselves.
Default `contain list engine` is user-facing and only lists available engines.
`contain list engine verbose` is the portable developer/audit capability matrix.
`contain list engine --verbose` is an alias where the shell passes it cleanly.

## Parser rule

When the first token is a known command, dispatch developer/debug grammar.

When the first token is not a known command, treat it as a target name and use
user/object grammar.

```text
contain start red.beam
  -> command=start, target=red.beam

contain red.beam start
  -> target=red.beam, action=start

contain red.beam
  -> target=red.beam, action=status-or-enter
```

This preserves script compatibility while adding the user-facing language.
