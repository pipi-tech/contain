# backend contract audit

This file records backend findings against the command contract.

Use this format for each backend:

```text
Backend:
OS:
Adapter:
Backend tools:

check:
  implemented:
  tested:
  gaps:

list:
  implemented:
  tested:
  gaps:

status:
  implemented:
  tested:
  gaps:

start:
  implemented:
  tested:
  gaps:

stop:
  implemented:
  tested:
  gaps:

enter:
  implemented:
  tested:
  gaps:

snap:
  implemented:
  tested:
  gaps:

events/timing:
  implemented:
  tested:
  gaps:
```

## Finding format

```text
[P1] Command can crash or corrupt state.
[P2] Command works but violates output, exit-code, or cross-platform contract.
[P3] Documentation, coverage, or clarity gap.
```

Example:

```text
[P3] docs say Docker works but only detection exists
backend: docker
os: Windows
evidence: check can detect docker.exe, but list/status/start/stop/enter/snap are not implemented.
next action: mark as detect/planned in the capability matrix until command support exists.
```

## WSL audit stub

```text
Backend: wsl
OS: Windows
Adapter: lib-win/Contain.Backends/Wsl.psm1
Backend tools: wsl.exe

check:
  implemented: partial
  tested: Tier 1 smoke
  gaps: confirm no raw PowerShell exceptions leak from probe failures

list:
  implemented: partial
  tested: skipped unless WSL exists
  gaps: real distro test needed

status:
  implemented: partial
  tested: skipped unless WSL exists
  gaps: missing target wording needs contract check

start:
  implemented: partial
  tested: gated real-backend smoke
  gaps: idempotency needs contract check

stop:
  implemented: partial
  tested: gated real-backend smoke
  gaps: idempotency needs contract check

enter:
  implemented: partial
  tested: manual needed
  gaps: interactive behavior needs separate test policy

snap:
  implemented: partial
  tested: gated real-backend smoke
  gaps: artifact naming and overwrite behavior need real target verification

events/timing:
  implemented: yes
  tested: Tier 0 smoke
  gaps: confirm backend command failures still write records
```
