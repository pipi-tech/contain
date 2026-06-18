# command forms

contain has two primary forms.

## User/object form

User/object form puts the target first.

```text
contain <target> [action] [args...]
```

Examples:

```text
contain red.beam
contain red.beam status
contain red.beam start
contain red.beam snap before-upgrade
contain red.beam engine docker
contain kali-linux enter uname -s
```

This form is for normal use.

## Developer/debug form

Developer/debug form puts the verb first.

```text
contain <command> [target] [args...]
```

Examples:

```text
contain check
contain list
contain status red.beam
contain start red.beam
contain enter kali-linux uname -s
contain snap red.beam before-upgrade
```

This form is for scripts, testing, and backend debugging.

## Category form

Category form lets a command operate on a type of thing.

```text
contain list engine
contain list snap
contain list plugin
contain list targetSession
```

Planned forms:

```text
contain status engine wsl
contain snap engine wsl
contain snap contain
```

## Worked example

Base environment:

```text
red.beam
```

Inspect it:

```text
contain red.beam status
contain status red.beam
```

Enter it if running:

```text
contain red.beam
```

Create a named snap:

```text
contain red.beam snap before-upgrade
contain snap red.beam before-upgrade
```

Select a different engine branch:

```text
contain red.beam engine docker
```

That does not mean "mutate global config". It means "select or create the Docker
engine branch for the same target tree."
