# types of target

A target is the thing contain operates on.

Targets can be user environments, backend engines, system objects, or project
state categories. The parser decides meaning from command position.

## Target categories

| Target Type | Example | Meaning |
|---|---|---|
| environment target | `red.beam` | A named contain environment. |
| backend-native target | `kali-linux` | A target known by a backend such as WSL. |
| engine target | `engine wsl` | A backend adapter as the object of a command. |
| snap target | `snap red.beam` | A snap tree, snap leaf, or snap category. |
| plugin target | `plugin check` | A plugin or plugin category. |
| target session | `targetSession red.beam` | A running or historical session view. |
| contain target | `contain` | contain's own config/state as a target. |

`backend-native` describes where an identifier is resolved; it is not a naming
pattern. A provider name such as `ubuntu-linux` is an opaque exact string.
Contain never requires or assigns a `-native` suffix and never infers metadata
from words, dots, or hyphens inside a name.

## Examples

User/object form:

```text
contain red.beam status
contain kali-linux enter uname -s
```

Developer/debug form:

```text
contain status red.beam
contain enter kali-linux uname -s
```

Category form:

```text
contain list engine
contain list snap
contain list plugin
contain list targetSession
```

Engine-as-target form:

```text
contain status engine wsl
contain snap engine wsl
```

Self-target form:

```text
contain snap contain
```

`contain snap contain` means "record contain's own relevant config/state",
subject to the snap hook contract. contain does not become the Snap project.
