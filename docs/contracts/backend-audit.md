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
  implemented: yes
  tested: Tier 1 smoke
  gaps: none for the current contract

list:
  implemented: yes
  tested: real WSL smoke
  gaps: none for the current contract

status:
  implemented: yes
  tested: native and logical targets in real WSL smoke
  gaps: none for the current contract

start:
  implemented: yes
  tested: gated real-backend smoke, including logical routing and idempotency
  gaps: none for the current contract

stop:
  implemented: yes
  tested: gated real-backend smoke, including logical routing and idempotency
  gaps: none for the current contract

enter:
  implemented: yes
  tested: native and logical non-interactive real WSL smoke; interactive manual smoke
  gaps: interactive automation is intentionally out of scope

snap:
  implemented: partial
  tested: gated real-backend smoke
  gaps: logical target routing waits for the C6 Snap hook

events/timing:
  implemented: yes
  tested: Tier 0 smoke
  gaps: confirm backend command failures still write records
```
