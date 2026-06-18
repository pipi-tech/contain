# contain demo templates

These templates are examples for contract discussion. They are not active runtime
state.

## Templates

| File | Purpose |
|---|---|
| `red.beam.target.json` | Example target/snap tree manifest. |

## Quiz demo

The VM terms quiz is read-only and does not touch any backend:

```powershell
pwsh -File demo/vm-terms-quiz.ps1 -Answers
```

```bash
bash demo/vm-terms-quiz.sh --answers
```

Use these to reason about target identity, engine branches, layers, and snap
leaves before runtime wiring is implemented.
