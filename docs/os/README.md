# contain OS capability pages

These pages are the OS slices of the contain Backend Engine Matrix (BEM).

```text
windows.md  engines that can run on or be controlled from Windows
linux.md    engines that can run on or be controlled from Linux
macos.md    engines that can run on or be controlled from macOS
```

## Status values

```text
wired               adapter commands are implemented and tested
detection           contain can detect the engine but cannot operate it fully
catalog             known candidate with no adapter yet
unsupported-native  cannot run natively on this OS; remote/nested use may exist
```

## Capability values

```text
yes      implemented by contain and verified
partial  only part of the contract is implemented or provider semantics differ
detect   detection exists without the command adapter
planned  candidate capability, not implemented
no       provider does not offer the capability in this scope
```

The matrix is evidence-driven. A provider moves to `wired` only after adapter
tests and real-target smoke exist. Developer mode may show every row. Normal
user mode shows only engines usable on the current host.

## Discovery state

Provider support and local discovery are separate fields. A supported provider
can be locally missing, disabled, permission-gated, or in error.

```text
available
permission-required
disabled
missing-installable
unsupported
unknown
error
```

