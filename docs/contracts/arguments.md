# arguments

Arguments refine a command after the target and action are known.

## Required arguments

Required arguments use angle brackets:

```text
contain status <target>
```

Example:

```text
contain status red.beam
```

## Optional arguments

Optional arguments use square brackets:

```text
contain snap <target> [name]
```

Examples:

```text
contain snap red.beam
contain snap red.beam before-upgrade
```

## Remaining command arguments

Some actions pass remaining arguments into the target:

```text
contain enter <target> [command...]
```

Examples:

```text
contain enter kali-linux
contain enter kali-linux uname -s
contain kali-linux enter uname -s
```

## Category arguments

Some commands accept category arguments:

```text
contain list [category]
```

Examples:

```text
contain list
contain list engine
contain list engine verbose
contain list engine --verbose
contain list snap
contain list plugin
```

`verbose` expands category output for developer/audit work. `--verbose` is also
accepted where the shell passes it cleanly. For engine lists, verbose mode shows
missing and planned adapters plus command capability columns.
