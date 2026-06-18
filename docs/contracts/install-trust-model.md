# install trust model

contain should support two install models.

## Model A: Lazy loader

The lazy loader is the lowest-trust install model.

The user adds one small shell file to their terminal profile. That file defines a
`contain` function only when the shell starts. It does not mutate global PATH and
is easy to inspect or remove.

Targets:

```text
Windows PowerShell profile
Windows cmd launcher
Git Bash profile
Linux shell profile
macOS shell profile
Termux shell profile
```

Expected user experience:

```text
contain help
contain check
contain red.beam status
```

PowerShell profile:

```powershell
. C:\path\to\contain\shell\contain.ps1
```

cmd.exe session:

```bat
call C:\path\to\contain\shell\contain.cmd
```

Git Bash, Linux, macOS, and Termux:

```sh
. "$HOME/path/to/contain/shell/contain.sh"
```

## Model B: PATH launcher

The PATH launcher is the convenience install model.

The user adds `bin/` or a small shim directory to PATH.

Targets:

```text
bin/contain
bin/contain.cmd
future cscript launcher candidate
```

This is easier to type but modifies shell or user environment state.

## Model C: Runtime-selecting launcher

This is a planned launcher model.

On Windows, compare:

```text
cmd.exe launcher
cscript.exe launcher
PowerShell launcher
```

The best launcher should be selected by behavior:

```text
preinstalled availability
argument passing correctness
error reporting
ability to find repo root
ability to select runtime
compatibility with PowerShell 7 requirement
```

Until fallback runtime compatibility is tested, PowerShell 7 remains the Windows
runtime requirement.

## Termux notes

Termux should use the same lazy-loader idea as Linux/macOS shells:

```sh
. "$HOME/path/to/contain/shell/contain.sh"
```

Termux backend support is separate from shell loading. The lazy loader only makes
the command available.
